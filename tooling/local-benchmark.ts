import { parseArgs } from "node:util";
import os from "node:os";
import { mkdir, readFile } from "node:fs/promises";
import { runCommand, shouldSkipBuildPhase } from "./shared.ts";

export function stats(values: number[]) {
  if (!values.length) return null;
  const a = [...values].sort((a, b) => a - b),
    n = a.length;
  const mean = a.reduce((s, x) => s + x, 0) / n;
  return {
    n,
    mean,
    median: (a[Math.floor((n - 1) / 2)] + a[Math.floor(n / 2)]) / 2,
    p95: a[Math.ceil(0.95 * n) - 1],
    sd: Math.sqrt(a.reduce((s, x) => s + (x - mean) ** 2, 0) / n),
  };
}

export function schedule(keys: string[], warmups: number, runs: number) {
  return Array.from({ length: warmups + runs }, (_, round) => {
    const start = round % keys.length;
    return [...keys.slice(start), ...keys.slice(0, start)].map((key) => ({
      key,
      round,
      warmup: round < warmups,
    }));
  }).flat();
}

function list(value: string, allowed: RegExp) {
  const parts = value.split(",");
  if (
    parts.some((x) => !allowed.test(x)) ||
    new Set(parts).size !== parts.length
  )
    throw Error("Invalid selection " + value);
  return parts;
}
function count(value: string, min = 1) {
  const n = Number(value);
  if (!Number.isSafeInteger(n) || n < min || !value)
    throw Error("Invalid count " + value);
  return n;
}
export function config(args: string[]) {
  const { values: v } = parseArgs({
    args,
    options: {
      profile: { type: "string", default: "smoke" },
      impl: { type: "string", default: "python" },
      phases: { type: "string" },
      modes: { type: "string" },
      runs: { type: "string" },
      warmups: { type: "string" },
      cpus: { type: "string", default: "2" },
      memory: { type: "string", default: "2048" },
      unlimited: { type: "boolean", default: false },
    },
  });
  const full = v.profile === "reference";
  if ((!full && v.profile !== "smoke") || (full && v.unlimited))
    throw Error("Choose smoke or reference (requires quotas)");
  return {
    profile: v.profile,
    implementations: list(v.impl, /^[a-z0-9][a-z0-9_.-]*$/),
    phases: list(v.phases ?? "build,analyze,test", /^(build|analyze|test)$/),
    modes: list(
      v.modes ?? (full ? "fresh,warm,edit" : "fresh"),
      /^(fresh|warm|edit)$/,
    ),
    runs: count(v.runs ?? (full ? "20" : "1")),
    warmups: count(v.warmups ?? (full ? "2" : "0"), 0),
    limits: v.unlimited
      ? null
      : { cpus: count(v.cpus), memoryMiB: count(v.memory) },
  };
}
type Policy = ReturnType<typeof config>;
type Image = {
  id: string;
  digests: string[];
  arch: string;
  toolchain: string | null;
  metadata: Record<string, string>;
};
type Result = {
  status: "ok" | "failed" | "skipped";
  reason?: string;
  ms?: number;
  exit?: number;
};
type Trial = Result & ReturnType<typeof schedule>[number];
async function output(...args: string[]) {
  return (await runCommand(args, { check: true })).stdout.trim();
}
const docker = (...args: string[]) => output("docker", ...args);

async function prepare(impl: string, arch: string): Promise<Image> {
  const file = await readFile(
    "implementations/" + impl + "/Dockerfile",
    "utf8",
  );
  if (/^\s*FROM\s+--platform/im.test(file))
    throw Error("Pinned platform requires review");
  await runCommand(["make", "image", "DIR=" + impl], {
    check: true,
    env: { DOCKER_DEFAULT_PLATFORM: "linux/" + arch },
  });
  const [image] = JSON.parse(await docker("image", "inspect", "chess-" + impl));
  if (image.Architecture !== arch || image.Os !== "linux")
    throw Error("Non-native image " + image.Architecture);
  const metadata: Record<string, string> = {};
  for (const [key, value] of Object.entries(image.Config.Labels ?? {})) {
    if (key.startsWith("org.chess.")) metadata[key.slice(10)] = String(value);
  }
  const probes: Record<string, string[]> = {
    python: ["python3", "--version"],
    rust: ["rustc", "--version"],
    go: ["go", "version"],
    typescript: ["node", "--version"],
  };
  let toolchain: string | null = null;
  if (Object.hasOwn(probes, impl)) {
    const [binary, ...args] = probes[impl];
    const probe = await runCommand(
      [
        "docker",
        "run",
        "--rm",
        "--network",
        "none",
        "--platform",
        "linux/" + arch,
        "--entrypoint",
        binary,
        image.Id,
        ...args,
      ],
      { check: false },
    );
    if (probe.exitCode === 0) toolchain = (probe.stdout + probe.stderr).trim();
  }
  return {
    toolchain,
    id: image.Id,
    digests: image.RepoDigests ?? [],
    arch: image.Architecture,
    metadata,
  };
}

export function verifyLimits(
  raw: string,
  limits: NonNullable<Policy["limits"]>,
) {
  const [quota, period, memory] = raw.split(/\s+/).map(Number);
  if (
    !period ||
    quota / period !== limits.cpus ||
    memory !== limits.memoryMiB * 1048576
  )
    throw Error("Unverified cgroup v2 limits: " + raw);
}

async function trial(
  image: Image,
  phase: string,
  mode: string,
  limits: Policy["limits"],
): Promise<Result> {
  const m = image.metadata;
  if (phase === "build" && shouldSkipBuildPhase(m))
    return { status: "skipped", reason: "metadata excludes build" };
  if (
    !m[phase] ||
    (mode === "edit" && (phase !== "analyze" || !m.bugit || !m.fix))
  )
    return { status: "skipped", reason: "unsupported phase or edit hooks" };
  const flags = limits
    ? ["--cpus", String(limits.cpus), "--memory", limits.memoryMiB + "m"]
    : [];
  const id = await docker(
    "run",
    "-d",
    "--rm",
    "--network",
    "none",
    "--platform",
    "linux/" + image.arch,
    ...flags,
    "--entrypoint",
    "sh",
    image.id,
    "-c",
    "while :; do sleep 3600; done",
  );
  try {
    if (limits)
      verifyLimits(
        await docker(
          "exec",
          id,
          "cat",
          "/sys/fs/cgroup/cpu.max",
          "/sys/fs/cgroup/memory.max",
        ),
        limits,
      );
    const command = (name: string) => [
      "docker",
      "exec",
      "-w",
      "/app",
      id,
      "sh",
      "-c",
      m[name],
    ];
    const setup = async (name: string) => output(...command(name));
    if (mode !== "fresh") await setup(phase);
    if (mode === "edit") await setup("bugit");
    const cmd = command(phase);
    const start = performance.now();
    const result = await runCommand(cmd, { check: false });
    const ms = performance.now() - start;
    const exit = result.exitCode;
    if (mode === "edit") {
      await setup("fix");
      await setup(phase);
    }
    if (mode === "edit" ? exit <= 0 || exit >= 125 : exit !== 0)
      return {
        status: "failed",
        exit,
        reason:
          "Unexpected verdict " + (result.stderr || result.stdout).slice(-500),
      };
    return { status: "ok", exit, ...(limits ? { ms } : {}) };
  } finally {
    await docker("rm", "-f", id);
  }
}

export function summarize(keys: string[], trials: Trial[]) {
  return keys.map((key) => {
    const rows = trials.filter((t) => t.key === key);
    return {
      key,
      failed: rows.filter((t) => t.status === "failed").length,
      skipped: rows.filter((t) => t.status === "skipped").length,
      ok: rows.filter((t) => !t.warmup && t.status === "ok").length,
      ms: stats(
        rows.flatMap((t) =>
          !t.warmup && t.status === "ok" && t.ms !== undefined ? [t.ms] : [],
        ),
      ),
    };
  });
}

export function results(keys: string[], trials: Trial[]) {
  const summary = summarize(keys, trials);
  return {
    schemaVersion: 1,
    trials,
    summary,
    complete: !trials.some((t) => t.status !== "ok"),
  };
}

export async function benchmark(args: string[]) {
  const policy = config(args);
  const arch = process.arch === "x64" ? "amd64" : process.arch;
  const info = JSON.parse(await docker("info", "--format", "{{json .}}"));
  if (
    !["amd64", "arm64"].includes(arch) ||
    info.Architecture.replace(/^x86_64$/, "amd64").replace(
      /^aarch64$/,
      "arm64",
    ) !== arch
  )
    throw Error("Native ARM64 or AMD64 required");
  if (
    process.platform === "darwin" &&
    arch === "amd64" &&
    (
      await runCommand(["sysctl", "-n", "hw.optional.arm64"], { check: false })
    ).stdout.trim() === "1"
  )
    throw Error("Run native Bun");
  if (policy.limits && info.CgroupDriver === "none")
    throw Error("No cgroups. Functional smoke only with --unlimited");
  const host = {
    os: os.platform(),
    release: os.release(),
    arch,
    cpu: os.cpus()[0]?.model,
    threads: os.cpus().length,
    memory: os.totalmem(),
    bun: Bun.version,
    make: (await output("make", "--version")).split("\n")[0],
  };
  const engine = {
    version: info.ServerVersion,
    client: await docker("--version"),
    arch: info.Architecture,
    cpus: info.NCPU,
    memory: info.MemTotal,
    cgroups: info.CgroupDriver,
  };
  const git = {
    sha: await output("git", "rev-parse", "HEAD"),
    dirty: Boolean(await output("git", "status", "--porcelain")),
  };
  const images: Record<string, Image> = {},
    errors: Record<string, string> = {};
  for (const impl of policy.implementations) {
    console.log("Preparing", impl);
    try {
      images[impl] = await prepare(impl, arch);
    } catch (e) {
      errors[impl] = String(e).slice(-1000);
    }
  }
  const keys = policy.implementations.flatMap((i) =>
    policy.phases.flatMap((p) => policy.modes.map((m) => [i, p, m].join("/"))),
  );
  const trials: Trial[] = [];
  for (const step of schedule(keys, policy.warmups, policy.runs)) {
    const [impl, phase, mode] = step.key.split("/");
    let result: Result;
    try {
      result = Object.hasOwn(images, impl)
        ? await trial(images[impl], phase, mode, policy.limits)
        : { status: "failed", reason: errors[impl] };
    } catch (e) {
      result = { status: "failed", reason: String(e).slice(-1000) };
    }
    trials.push({ ...step, ...result });
    if (result.status === "failed") console.error(step.key, result.reason);
  }
  const data = results(keys, trials);
  const { summary } = data;
  const report = {
    ...data,
    git,
    host,
    engine,
    policy,
    order: "rotate-left",
    boundary:
      "docker exec -w /app <id> sh -c <phase> through exit and output capture",
    images,
    errors,
  };
  const dir = "reports/local-benchmark";
  await mkdir(dir, { recursive: true });
  const path = dir + "/" + Date.now() + ".json";
  await Bun.write(path, JSON.stringify(report, null, 2) + "\n");
  console.table(summary.map(({ ms, ...row }) => ({ ...row, ...ms })));
  console.log(path);
  return trials.some((t) => t.status === "failed") || !summary.some((s) => s.ok)
    ? 1
    : 0;
}
