# qwen4-by-example

A public mdBook and runnable Rust examples for Qwen4-35B-A3B with `paiml/aprender`.
Everything here is public: no host name, user name, home path or inner address. Name a machine by its kind.

## Layout
- `book/src/` the chapters; `ci-check-chapters.sh` requires the same five sections in each
- `examples/ch*.rs` offline examples on zero-weight fixtures; their output is pinned in `tests/golden/`
- `scripts/recipes/` the commands for chapters that need the real model; the pages include them
- `evidence/` receipts of real runs, every bundle with a `SHA256SUMS`
- `contracts/` two provable contracts, checked with `pv`

## What a page may claim
- Output is shown only from a run whose file lies under `evidence/`, and the page names that file.
- No run yet: write "not measured yet". Never type an output block by hand.
- A figure keeps the program version it was measured with. The release a reader installs is pinned in `Cargo.toml`.
- `ci-check-claims.sh` refuses a number written with a tokens-per-second unit in `README.md` and `book/`.
- Never delete or move an evidence file. A redacted receipt gets its new digest and says "redacted".

## Checks before a pull request
```text
cargo fmt --all -- --check
cargo clippy --locked --offline --all-targets -- -D warnings
cargo build --locked --offline --examples && cargo test --locked --offline
cargo llvm-cov --locked --offline --lib --fail-under-lines 100
cargo deny check
bash scripts/ci-check-<name>.sh --self-test && bash scripts/ci-check-<name>.sh   # all eight
mdbook build book
pv lint contracts/ && pmat comply check
bashrs lint --level error <each script under scripts/>
```

## Git and search
- `main` is protected: a branch, a pull request, and the required check `gate`.
- For code search use `pmat query`.
