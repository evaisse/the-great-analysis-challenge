"""Offline smoke checks for the common image, invoked from the root Makefile."""
import hashlib
import json
import os
from pathlib import Path
import re
import shlex
import subprocess
import sys

IMAGE = "tgac-common:pilot"
ROOT = Path("implementations")
MANIFEST = Path("toolchains/manifest.md").read_text()
TARGETS = dict(re.findall(r"^\| (\w+) \| [^|]+ \| [^|]+ \| (A/B|A-probe) \|", MANIFEST, re.M))


def require(ok, message):
    if not ok:
        raise SystemExit(message)


def commands(dockerfile):
    # Only the single-line LABEL and exec-form CMD syntax used by the pilot.
    phases = {}
    for line in dockerfile.splitlines():
        if line.startswith("LABEL org.chess."):
            name, _, value = line.partition("=")
            phase = name.split(".")[-1]
            if phase in ("build", "analyze", "test", "run"):
                command, = shlex.split(value)
                phases[phase] = command
        elif line.startswith("CMD "):
            phases.setdefault("run", shlex.join(json.loads(line[4:])))
    require(all(phases.get(k) for k in ("build", "analyze", "test", "run")),
            "Incomplete Dockerfile metadata")
    return phases


def check():
    manifest = MANIFEST
    for pattern in [r"BASE=debian:trixie-slim@sha256:[a-f0-9]{64}",
                    r"GO_SHA256=[a-f0-9]{64}", r"GO_VERSION=\d+\.\d+\.\d+"]:
        require(re.search("^" + pattern + "$", manifest, re.M), pattern)
    archive = Path("toolchains/go.tar.gz")
    if archive.exists():
        digest = hashlib.sha256(archive.read_bytes()).hexdigest()
        require("GO_SHA256=" + digest in manifest, "Go digest mismatch")
    inventory = manifest
    files = sorted(ROOT.glob("*/Dockerfile"))
    for path in files:
        name = path.parent.name
        version = re.search(r'LABEL org.chess.version="([^"]+)"', path.read_text())[1]
        recipe = path.parent / "docker-images/toolchain/Dockerfile"
        base = re.search(r"^FROM (\S+)", recipe.read_text(), re.M)[1]
        require(f"| {name} | {version} | {base} |" in inventory, f"Inventory drift: {name}")
        commands(path.read_text())
        subprocess.run(["bash", "-n", path.parent / "toolchain.sh"], check=True)
    require("A/B" in TARGETS.values(), "Missing pilot targets")
    print(f"{len(files)} inventory entries, recipes and phase contracts")


def smoke(lang, image=IMAGE):
    path = ROOT / lang
    # Archive and commands come from the same commit, never from host build output.
    revision = subprocess.check_output(["git", "rev-parse", "HEAD"], text=True).strip()
    tree = f"{revision}:{path}"
    metadata = subprocess.check_output(["git", "show", tree + "/Dockerfile"], text=True)
    phases = commands(metadata)
    archive = subprocess.check_output(["git", "archive", tree])
    script = """
set -eo pipefail
tar -xf -
exec </dev/null
mkdir -p "$HOME"
"""
    if image != IMAGE:
        prefix = f"/opt/tgac/{lang}"
        script += f'export TGAC_PREFIX={prefix}\nexport PATH="{prefix}/bin:$PATH"\n'
        script += f'if [[ -f {prefix}/env.sh ]]; then source {prefix}/env.sh; fi\n'
        script += f'if [[ -f {prefix}/prepare.sh ]]; then bash {prefix}/prepare.sh; fi\n'
    for phase in ("build", "analyze", "test"):
        script += f'echo "== {lang} {phase} =="\n'
        script += "bash -o pipefail -c " + shlex.quote(phases[phase]) + "\n"
    script += f'echo "== {lang} run =="\n'
    script += r"printf 'new\nperft 2\nquit\n' | bash -c " + shlex.quote(phases["run"])
    script += r" | tee /tmp/output && grep -iw 400 /tmp/output"
    subprocess.run(["docker", "run", "--pull=never", "--rm", "-i", "--network=none",
                    "--read-only", "--tmpfs", "/app:exec,mode=1777",
                    "--tmpfs", "/tmp:exec,mode=1777", "--user", "1000:1000",
                    "-e", "HOME=/tmp/home", image, "bash", "-c", script],
                   input=archive, check=True)


if __name__ == "__main__":
    args = sys.argv[1:]
    full = args[0] == "--all-image"
    if full:
        args.pop(0)
    requested, = args
    selected_image = os.environ.get("TGAC_IMAGE", "tgac-common:all") if full else IMAGE
    if requested == "--check":
        check()
        sys.exit()
    os.environ.pop("DOCKER_DEFAULT_PLATFORM", None)
    daemon = subprocess.check_output(["docker", "info", "--format", "{{.Architecture}}"],
                                     text=True).strip()
    arch = {"x86_64": "amd64", "aarch64": "arm64"}.get(daemon, daemon)
    image = subprocess.check_output(["docker", "image", "inspect", selected_image, "--format",
                                     "{{.Architecture}}"], text=True).strip()
    require(arch in ("amd64", "arm64") and arch == image, "Native image required")
    enabled = [name for name, target in TARGETS.items() if target == "A/B"]
    if requested and arch == "amd64" and TARGETS.get(requested) == "A-probe":
        print(f"Diagnostic only: {requested} is known to fail", flush=True)
        enabled.append(requested)
    if full:
        expected = sorted(path.parent.name for path in ROOT.glob("*/Dockerfile"))
        included = subprocess.check_output(
            ["docker", "image", "inspect", selected_image, "--format",
             '{{index .Config.Labels "org.chess.toolchains"}}'], text=True).split()
        enabled = included if requested else expected
        if not requested:
            require(sorted(included) == expected, "Full smoke requires every recipe in the image")
    require(not requested or requested in enabled, f"Supported on {arch}: {enabled}")
    failed = []
    for language in ([requested] if requested else enabled):
        try:
            smoke(language, selected_image)
        except subprocess.CalledProcessError:
            failed.append(language)
    require(not failed, f"Failed smoke checks: {', '.join(failed)}")
