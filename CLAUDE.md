# qwen4-by-example

A public mdBook and runnable Rust examples for Qwen4-35B-A3B with `paiml/aprender`.
Everything here is public: no host name, user name, home path or inner address. Name a machine by its kind.

## Layout
- `book/src/` the chapters; `ci-check-chapters.sh` requires the same five sections in each
- `examples/ch*.rs` offline examples on zero-weight fixtures; their output is pinned in `tests/golden/`
- `scripts/recipes/` the commands for chapters that need the real model; the pages include them
- `evidence/` receipts of real runs; each bundle under `evidence/receipts/` has a `SHA256SUMS`
- `contracts/` two provable contracts, checked with `pv`

## What a page may claim
- Output is shown only from a run whose file lies under `evidence/`, and the page names that file.
- No run yet: write "not measured yet". Never type an output block by hand.
- A figure keeps the program version it was measured with. The release a reader installs stands in `APR_VERSION`.
- A new release also needs one line with its binary digest in `ci-check-receipts.sh` and one bundle under `evidence/receipts/` that names it and holds its `help.txt`.
- `ci-check-claims.sh` refuses a number written with a tokens-per-second unit in `README.md` and `book/`.
- Never delete or move an evidence file. A redacted receipt gets its new digest and says "redacted".

## Checks before a pull request
```text
cargo fetch --locked
cargo deny check
cargo fmt --all -- --check
cargo clippy --locked --offline --all-targets -- -D warnings
cargo build --locked --offline --examples
cargo test --locked --offline
cargo llvm-cov --locked --offline --lib --fail-under-lines 100
find scripts -type f -name '*.sh' -exec bash -n {} +
find scripts -type f -name '*.sh' -exec shellcheck -S error {} +
scripts/ci-cli-pin.sh --self-test
scripts/ci-check-deps.sh --self-test && scripts/ci-check-deps.sh
scripts/ci-check-includes.sh --self-test && scripts/ci-check-includes.sh
scripts/ci-check-cli-verbs.sh --self-test && scripts/ci-check-cli-verbs.sh
scripts/ci-check-receipts.sh --self-test && scripts/ci-check-receipts.sh
scripts/ci-check-cited-hashes.sh --self-test && scripts/ci-check-cited-hashes.sh
scripts/ci-check-chapters.sh --self-test && scripts/ci-check-chapters.sh
scripts/ci-check-claims.sh --self-test && scripts/ci-check-claims.sh
scripts/ci-check-readme-structure.sh --self-test && scripts/ci-check-readme-structure.sh
mdbook build book
pv validate contracts/qwen4-by-example-v1.yaml
pv validate contracts/qwen4-by-example-readme-v1.yaml
pv lint contracts/
pmat comply check --checks CB-060,CB-302,CB-1204,CB-1324,CB-2131,CB-2132,CB-2133,CB-2135,CB-2136,CB-2145
find scripts -type f -name '*.sh' -exec bashrs lint --level error {} +
```

## Git and search
- `main` is protected: a branch, a pull request, and the required check `gate`.
- For code search use `pmat query`.
