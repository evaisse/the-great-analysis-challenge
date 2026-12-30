# Toolchain manifest

## Inputs and refresh

The shell block below configures the original five-engine pilot and gives the
base digest used by the complete-image build.

```sh
BASE=debian:trixie-slim@sha256:faa19aad47c2bab02ff384beff2e98af8a452d6a089015a639b502e123d48979
COMMON="gcc=4:14.2.0-1 make=4.4.1-2 libc6-dev"
BOOTSTRAP="golang-go=2:1.24~2"
TOOLS="python3=3.13.5-1 lua5.4=5.4.7-1+b2 crystal=1.14.0+dfsg-1 ghc=9.6.6-4"
GO_VERSION=1.23.12
GO_SHA256=e1cce9379a24e895714a412c7ddd157d2614d9edbe83a84449b6e1840b4f1226
```

Docker resolves the official Debian
13 slim multi-platform index by SHA-256. APT verifies Debian InRelease and
package hashes with the base keyring (main, updates and security via
deb.debian.org). Direct tool packages are version constrained. libc6-dev and
transitive packages follow signed distro updates, including the compiler
behind gcc and the bootstrap behind golang-go. This is **not** a snapshot
lock. Keep the resolved dpkg list with each platform digest, and use that
digest for comparisons. Before release, freeze signed snapshots or lock the
full closure including build-only packages. Debian package license texts
are in /usr/share/doc/<package>/copyright.

Only Go needs an extra archive in the original pilot. Debian ships Go 1.24, while the engine image
uses 1.23. Check the src entry in the [official release index](https://go.dev/dl/?mode=json&include=all)
and review both version and SHA-256 before updating the manifest. build.sh
fetches only dl.google.com/go/go<VERSION>.src.tar.gz over HTTPS, never follows
redirects and verifies even cached bytes. Remove the ignored go.tar.gz on
updates. Docker verifies again before extraction. Debian Go bootstraps the
upstream make.bash offline. Only /opt/go (BSD-3-Clause, see LICENSE) crosses
from that stage. Go toolchain switching and module proxy access are disabled.
Go 1.23 is a legacy compatibility pin for isolated tests only.

For a refresh inspect the Docker Hub Debian index with
`docker buildx imagetools inspect debian:trixie-slim`, check both platforms,
review apt-cache policy for each architecture in that base and change
manifest pins together. Rebuild on each native daemon, compare package lists,
run both checks above and review any phase changes. Never bypass signature
or hash failures. BuildKit caches the layers locally. No engine tree enters
the build context.

## Inventory

Baseline fbc7a42. Columns show org.chess.version and the local
docker-images/toolchain/Dockerfile FROM, **not** resolved GHCR versions.
All except Dart currently reference mutable tgac-<language>-toolchain:latest
in ghcr.io/evaisse. Dart uses dart:stable directly. A/B targets Linux amd64 and arm64, A-probe marks an explicit amd64-only diagnostic. A dash means neither
architecture is enabled or certified here. No emulator fallback.

| Engine | Label | Existing recipe | Target | Pilot provenance/license or remaining work |
|---|---|---|---|---|
| c | C11 | gcc:14 | A/B | Debian GCC 14 (GPL-3+ with runtime exception for runtime libraries), Make (GPL-3+), glibc (LGPL-2.1+) |
| crystal | 1.14.0 | crystallang/crystal:latest | A-probe | Build fails at src/ai.cr:83 (Time.instant missing). Debian Crystal (Apache-2.0), LLVM. No matching arm64 package in checked index. Needs trusted native seed compiler there. |
| dart | 3.0 | dart:stable | - | Resolve SDK within pubspec 3.x, pin Dart bootstrap SDK and VM build dependencies. |
| elixir | 1.17 | elixir:1.17 | - | Debian 1.18 differs. Pin 1.17 source and verify OTP compatibility with Gleam. |
| elm | 0.19.1 | node:22-alpine | - | Replace npm elm@0.19.1-5 binary installer with Debian elm-compiler, stage Elm packages and Node 22 offline. |
| gleam | 1.3.1 | ghcr.io/gleam-lang/gleam:v1.3.1-erlang | - | Pin Rust/Cargo dependency closure and OTP. Project includes vendored Gleam dependencies. |
| go | 1.23 | golang:1.23 | A/B | Upstream source via Debian Go, BSD-3-Clause. go.mod specifies 1.21. |
| haskell | 9.0 | haskell:9.6 | A/B | Debian GHC 9.6 (BSD-3-Clause plus bundled libraries), follows recipe. |
| imba | 2.0 | node:22-alpine | - | Global npm imba is floating, project requests ^2.0.0-alpha.247. Lock graph and Node 22. |
| javascript | ES2023 | oven/bun:1.2.22-alpine | - | Bun commands require Bun, pin Zig/LLVM and WebKit inputs before source build. |
| julia | 1.11 | julia:1.11-bookworm | - | Pin source, LLVM and numerical dependencies, disable binary artifact downloads. |
| kotlin | 1.9.10 | zenika/kotlin:latest | - | Resolve floating compiler, prior Kotlin compiler, JDK and Gradle artifacts. |
| lua | 5.4 | nickblah/lua:5.4-alpine | A/B | Debian Lua (MIT), glibc instead of musl. |
| nim | 2.0 | nimlang/nim:latest-alpine | - | Pin 2.0 and verify generated C bootstrap sources for both targets. |
| php | 8.3 | php:8.3-cli | - | Debian 8.4 differs. Pin 8.3 CLI source, extensions and configure flags. |
| python | 3.11 | python:3.13-slim | A/B | Debian CPython 3.13 (PSF), follows recipe. Optional pip linters omitted, labels use py_compile. |
| rescript | 10.0 | node:22-alpine | - | package.json requests ^11.1.0. Resolve conflict, verify OCaml bootstrap and platform npm artifacts. |
| ruby | 3.4 | ruby:3.4-bookworm | - | Debian 3.3 differs. Pin Ruby source, bootstrap Ruby, Bundler, RSpec and RuboCop gems. |
| rust | 1.70 | rust:1.84-slim | - | Debian 1.85 differs. Verify 1.84 stage0 compiler, Cargo, LLVM and vendored build crates. |
| swift | 5.5 | swift:6.0-jammy | - | Reconcile 6.0, pin prior Swift compiler and matching LLVM/Clang sources. |
| typescript | 5.0 | oven/bun:1.2.22-alpine | - | Project requests ^5.9.2. Needs Bun as above and offline dependency cache. |
| zig | latest | ziglings/ziglang:latest | - | Resolve compiler compatible with build.zig, pin bootstrap C/Wasm and LLVM before parity checks. |

## Complete image recipes

Each implementation has a `toolchain.sh` with its exact source, SHA-256,
package pins and bootstrap notes. The pilot target column above describes the
original image. The complete build attempts all engines on both architectures.

| Provisioning | Engines and versions |
|---|---|
| Signed Debian packages | C with GCC 14, Haskell with GHC 9.6.6, Lua 5.4.7, Python 3.13, Elm 0.19.1 with the Debian Node 20 bridge, Rust/Cargo 1.85.1 |
| Native source build | Go 1.23.12 with Debian Go 1.24, Elixir 1.17.3 with Debian OTP 27, Gleam 1.3.1 with Debian Rust and locked crates, Nim 2.0.16 with generated C, PHP 8.3.38, Ruby 3.4.13 with locked gems, Julia 1.11.9 with bundled dependencies, Crystal with the upstream seed compiler, Zig with its upstream source bootstrap |
| Verified SDK/runtime exception | Swift 6.0.3 (Swift release signature), Dart 3.12.2 (Dart archive SHA-256), Kotlin 1.9.10 (JetBrains SHA-256 and Debian JDK 21), Bun 1.2.22 (official npm architecture artifacts) |
| Project locks | Imba, ReScript and TypeScript use checked npm lock tarballs. ReScript and the Imba esbuild dependency include platform binaries. JavaScript and TypeScript use Bun. |

The SDK exceptions carry the published bootstrap when recreating its source
dependency graph is still open. Debian package transitive dependencies follow
signed security updates. Source builds are isolated from the network and all
smoke phases run with Docker networking disabled.
