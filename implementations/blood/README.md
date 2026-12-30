# Blood Chess Engine

A standard-library-only chess engine implementation written in [Blood](https://blood-lang.org/) (`v0.0.26`, `anomalyco/blood`), conforming to `CHESS_ENGINE_SPECS.md` (v1 + progressive v2 & v3-book tracks) and `AI_ALGORITHM_SPEC.md` (Level 2 deterministic minimax with alpha-beta pruning).

> **Note:** Blood is an early pre-alpha language (`v0.0.26`) with no backward-compatibility guarantee before 1.0.

## Language Features Showcased

- **Origin-inferred ownership without lifetimes**: borrows by default, explicit `mut` and `move` at call sites, zero garbage collector, zero reference counting on buffers/strings.
- **Zero-cost value types**: `@derive(Copy, std.Eq)` on `Color`, `PieceType`, `Piece`, `CastlingRights`, `Move`, `UndoRecord`, and `@derive(Copy)` on `SearchStats`/`SearchResult`.
- **Checked arithmetic by default**: explicit `wrapping_add` / `wrapping_mul` for SplitMix64 Zobrist keys and FNV-1a concurrency checksums.
- **Typed effects (`needs` / `fails` / `provide`)**: `main()` and REPL helpers explicitly declare `needs { std.sys.Stdio, std.sys.Clock, std.sys.Fs }`, allowing end-to-end REPL tests in `src/chess_tests.blood` to swap in `std.sys.Stdio.Capture`, `std.sys.Clock.Fixed`, and `std.sys.MemFs` with zero real filesystem or process spawning.
- **Built-in static analysis & testing**: `blood check`, `blood lint`, and `blood test` run directly inside the single toolchain binary.
- **Standard library only**: zero external dependencies (`deps`), zero `ffi`.

## Project Layout

```text
implementations/blood/
├── Dockerfile
├── Makefile
├── README.md
├── package.blood
├── docker-images/
│   └── toolchain/
│       └── Dockerfile
└── src/
    ├── types.blood
    ├── zobrist.blood
    ├── attack_tables.blood
    ├── board.blood
    ├── move_generator.blood
    ├── fen.blood
    ├── perft.blood
    ├── eval.blood
    ├── ai.blood
    ├── chess960.blood
    ├── trace.blood
    ├── book.blood
    ├── pgn.blood
    ├── engine.blood
    ├── main.blood
    └── chess_tests.blood
```

## Docker-First Commands (from repo root)

```bash
make verify DIR=blood
make image DIR=blood
make build DIR=blood
make analyze DIR=blood
make test DIR=blood
make test-chess-engine DIR=blood
make test-chess-engine DIR=blood TRACK=v2-foundation
make test-chess-engine DIR=blood TRACK=v2-functional
make test-chess-engine DIR=blood TRACK=v2-system
make test-chess-engine DIR=blood TRACK=v3-book
```

### Build Toolchain Image Locally

```bash
docker build -t ghcr.io/evaisse/tgac-blood-toolchain:latest implementations/blood/docker-images/toolchain
```

The toolchain image installs Ubuntu 24.04 (`clang` 18, `lld`) and downloads the official Blood `v0.0.26` Linux archive via BuildKit `ADD --checksum=sha256:...` for both `amd64` and `arm64`.

### Manual Interactive Run

```bash
docker run --network none -it chess-blood
```

## Measured Performance (Blood v0.0.26, release build)

| Benchmark | Result |
| --- | --- |
| `perft 4` (starting position) | `197281` nodes (`32ms`) |
| `ai 3` (starting position) | `b1c3`, eval `50` (`0ms`) |
| `ai 5` (starting position) | `e2e4`, eval `70` (`52ms`) |

## Supported Commands

- **v1**: `new`, `move <from><to>[promo]`, `undo`, `status`, `ai <1-5>`, `fen <string>`, `export`, `eval`, `perft <depth>`, `divide <depth>`, `help`, `quit`
- **v2-foundation**: `hash`, `draws`, `history`, `go movetime <ms>`, `go infinite`, `stop`
- **v2-functional**: `pgn load|show|moves|comment|variation`, `uci`, `isready`, `ucinewgame`, `new960 [n]`, `position960`
- **v2-system**: `trace on|off|level|report|reset|export|chrome`, `concurrency quick|full`
- **v3-book**: `book load|on|off|stats`
