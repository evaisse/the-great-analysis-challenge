# Shared toolchain pilot (#180)

Run from the root of a trusted checkout with GNU Make, Bash, curl, sha256sum,
Git, Python 3.9+ (orchestration only) and native Linux Docker with BuildKit.

```sh
make common-check
make common-image
make common-smoke DIR=c
make common-smoke
docker run --rm --network none tgac-common:pilot cat /opt/toolchains/packages
```

The default set is C, Go, Haskell, Lua and Python. On native amd64 these
completed all four commands and returned 400 nodes. Go reports no test files,
so its test exit status alone is weak evidence. Native arm64 remains untested.
On amd64, `make common-smoke DIR=crystal` is a separate **expected failure**
to reproduce the 1.14.0 API mismatch. No engine has been patched.

Allow room for a ~1.47 GB image plus intermediate stages and compiler tmpfs.
The Docker vfs driver copies whole layers at container startup, so allow
several times the final size in free space and avoid parallel builds there.

The smoke runner takes **committed HEAD** (including its Dockerfile), ignoring
dirty files and local caches. It streams one Git archive into a fresh non-root
container with read-only root, executable tmpfs volumes for /app (source and
build) and /tmp (HOME and caches), no host binds, no pull and no network.
Build, analyze, test and run share those volumes only within one invocation.
Single-line org.chess labels supply Bash commands, with JSON CMD as the run
fallback. No engine Dockerfile RUN instructions execute. The check expects
400 nodes from the initial position at depth 2. This is a functional probe,
not a benchmark or the full chess suite. It explicitly exercises build even
where benchmark.build says skip. Exclude image setup, archive extraction and
cache preparation from timings and keep cold and warm runs separate.

See the [manifest](manifest.md) for all 22 recipes, architecture limits,
licenses, bootstrap dependencies, pins and refresh instructions.

## Migration gates

Keep default Make targets and language images until every phase, unit contract
and shared harness passes natively on both platforms. Resolve label drift with
maintainers. Isolate incompatible LLVM, OTP and Node versions in versioned
prefixes and scope PATH per engine. Keep engine-specific dependencies in
verified separate caches. Reject missing offline inputs. For future releases
allow only reviewed toolchain changes on trusted main or a trusted dispatch
on main to publish native digests under ghcr.io/evaisse/tgac-toolchains.
Combine them into one OCI index, attach provenance and SBOMs, record immutable
digests and retain the prior index for rollback.

## Build the image with every recipe

```sh
make common-image-all
make common-smoke-all
```

The build discovers every implementation with a Dockerfile and requires its
`toolchain.sh`. With `DIR` set, Make builds or checks a single recipe for
diagnosis. Use `bash toolchains/build-full.sh c php` to include multiple
recipes. For cross-recipe dependencies pass the prerequisite first (for example `javascript typescript`).
The complete build runs in alphabetical order and records the language list
in the image. A smoke run for the complete image requires that list to
match all implementations in the checkout.

A recipe supports three actions. `fetch` runs on the host. It populates
`TGAC_SOURCES` with verified archives and, when needed, package manifests
and locks. The `packages` action declares APT packages for one signed
installation transaction. `install` runs with Docker networking disabled
and installs staged sources and tools into `TGAC_PREFIX`.
Install actions can depend on system packages declared by the same recipe.
`TGAC_ARCH` supplies the native Docker architecture and `TGAC_HELPERS`
points to the shared checksum and APT functions. During smoke checks
`TGAC_PREFIX/bin` takes precedence. An optional `env.sh` sets environment
variables and an optional `prepare.sh` stages cached engine dependencies
into the disposable application directory.

The separate **Validate and publish shared toolchains** dispatch runs only on
`main`. On native AMD64 and ARM64 it runs the inventory check, full build and
full smoke suite. With publication selected, successful native jobs push
candidate tags. The final job publishes a single `sha-<commit>` OCI index
after both pass. Use the resulting index digest for benchmarks.
