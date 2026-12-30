import { expect, test } from "bun:test";
import {
  config,
  results,
  schedule,
  stats,
  verifyLimits,
} from "../tooling/local-benchmark.ts";

test("nearest rank p95, population deviation and median", () => {
  expect(stats([4, 1, 1, 4])).toEqual({
    n: 4,
    median: 2.5,
    mean: 2.5,
    p95: 4,
    sd: 1.5,
  });
  expect(stats(Array.from({ length: 20 }, (_, i) => i + 1))?.p95).toBe(19);
  expect(stats([])).toBeNull();
});
test("rotating rounds include warmup", () => {
  const steps = schedule(["a", "b", "c"], 1, 2);
  expect(steps.map((t) => t.key).join("")).toBe("abcbcacab");
  expect(steps.filter((t) => t.warmup)).toHaveLength(3);
});
test("versioned export keeps failures and skips out of statistics", () => {
  const keys = ["a", "b"];
  const steps = schedule(keys, 1, 1);
  const report = JSON.parse(
    JSON.stringify(
      results(keys, [
        { ...steps[0], status: "ok", ms: 500 },
        { ...steps[1], status: "failed", reason: "setup" },
        { ...steps[2], status: "skipped", reason: "unsupported" },
        { ...steps[3], status: "ok", ms: 10 },
      ]),
    ),
  );
  expect(report.schemaVersion).toBe(1);
  expect(report.complete).toBe(false);
  expect(report.trials[1].reason).toBe("setup");
  expect(report.summary[0].ms.mean).toBe(10);
  expect(report.summary[1]).toMatchObject({ failed: 1, skipped: 1, ms: null });
});
test("reference cannot bypass CPU or RAM enforcement", () => {
  expect(() => config(["--profile", "reference", "--unlimited"])).toThrow();
  expect(() => config(["--impl", "../tmp"])).toThrow();
  const limits = config([]).limits!;
  verifyLimits("200000 100000\n2147483648", limits);
  for (const raw of [
    "max 100000\n2147483648",
    "200000 100000\nmax",
    "100000 100000\n2147483648",
  ])
    expect(() => verifyLimits(raw, limits)).toThrow();
});
