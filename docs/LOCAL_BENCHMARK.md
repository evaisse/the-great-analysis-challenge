# Local feedback latency

Use a clean checkout of trusted code, native Bun, Make, and a local Linux Docker
engine with cgroup v2 (Docker Desktop on Apple Silicon). Run from the root after
`bun install --frozen-lockfile`. No runner registration, upload or scheduling.

```sh
make benchmark-local
make benchmark-local ARGS="--impl python --phases analyze --modes fresh,warm,edit"
make benchmark-local ARGS="--profile reference --impl go,rust --phases build,analyze,test --modes fresh,warm,edit --runs 20 --warmups 2 --cpus 2 --memory 2048"
```

The same flags work with `./workflow local-benchmark`. Smoke defaults to Python,
all phases, fresh only, one round without warmup. Reference defaults to all
modes, two warmup rounds and 20 measured rounds. Both default to a 2 CPU quota
and 2048 MiB RAM per container. Set positive whole numbers within the Docker VM
budget. The runner checks cpu.max and memory.max inside every trial before timing.
Quotas do not reserve physical cores, control VM load, disable swap or guarantee
clock speed. Keep the machine idle, plugged in and on a consistent power profile.
Only smoke accepts `--unlimited` for functional checks without timings on hosts
without cgroups.

## Protocol

* Build each image once with `make image DIR=...` before sampling. This refreshes
  local chess-* tags. Use native Bun and Docker on the same machine. The runner
  matches daemon and image architecture, requests the native Linux platform and
  pins the resulting ID. Missing ARM64 builds fail. Avoid custom builders,
  translated binaries inside images and remote contexts, which cannot be
  reliably detected. Compare only like hardware, versions, quotas and protocols.
* Rotate the implementation/phase/mode list left by one each round, serially.
  Every trial starts its own network-disabled container with image sources,
  no checkout mount and no shared writable cache. Requires sh, sleep, cat and
  /app. Time wall clock around `docker exec -w /app ID sh -c COMMAND` including
  CLI, shell, output capture and process exit. COMMAND comes from the inspected
  org.chess phase label. Exclude image preparation, startup, priming, edits,
  recovery and teardown. No extra build is added before tests or analysis.
* **fresh** starts with a cold writable layer. Baked artifacts and host page
  caches may be hot. This does not measure a fully cold toolchain.
* **warm** runs the identical command successfully once before timing it again
  in the same container without source edits. Tools may still redo all work.
* **edit** primes analysis, applies the error-analysis bugit label, times
  analysis expecting exit 1–124, applies fix and requires successful reanalysis
  in that same container. This measures a changed input, without claiming the
  analyzer supports incremental caching or checking diagnostic identity.
  Unsupported combinations and metadata-excluded builds are skipped.

## Reading results

The console and ignored reports/local-benchmark/*.json summarize each case.
Schema 1 stores the ordered trials, raw milliseconds for successful limited runs,
Git state, host and engine budgets, image IDs, available digests, declared
versions and commands. Toolchain probes cover Python, Go, Rust and Node for
TypeScript. Null means unavailable. Mutable base tags and untracked build inputs
can change images even at identical commits. Inspect IDs before comparing.

Successful measured trials alone contribute to median, arithmetic mean,
nearest-rank P95 and population SD in ms. Failures and skips include warmups
and mark the export incomplete. Failures or no measured successes return nonzero.
Review errors locally before sharing logs. Never rank partial or smoke results.
Run harness tests with `bun test test/local-benchmark.test.ts`.

A Linux AMD64 functional smoke with Python and all modes produced five successes
(analysis in all three modes and tests fresh/warm), three excluded builds and
one unsupported test edit. Its rootless daemon lacked cgroups, so no reference
timings were collected. Quota enforcement and native Mac execution still need
verification on the reference host.
