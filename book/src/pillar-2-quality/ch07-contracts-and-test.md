# Chapter 07: Provable Contracts (`pv`) & Quality Gates (`pmat`)

## What it shows

Documentation handbooks rot rapidly when prose drifts away from the code, CLI flags, and test suites they describe. To make drift structurally impossible, `paiml/qwen4-by-example` binds its build, test, coverage, script-hygiene, and receipt-integrity invariants into a machine-checked provable contract (`contracts/qwen4-by-example-v1.yaml`) validated and linted on every PR by **`pv` (`aprender-contracts-cli`)** and audited continuously by **`pmat comply`**.

Every falsification condition (`FALSIFY-Q4BE-001` through `FALSIFY-Q4BE-008`) in `contracts/qwen4-by-example-v1.yaml` is explicitly bound to a named job and step in `.github/workflows/ci.yml`:

- **`FALSIFY-Q4BE-001`**: `mdbook build book` exits non-zero (`ci.yml#shell-and-book/Build mdBook`).
- **`FALSIFY-Q4BE-002`**: Any `{{#include}}` directive targets a missing file or empty anchor (`scripts/ci-check-includes.sh`).
- **`FALSIFY-Q4BE-003`**: Crate library line coverage drops below `100%` (`cargo llvm-cov --locked --offline --lib --fail-under-lines 100`).
- **`FALSIFY-Q4BE-004`**: Any CI shell script fails `--self-test`, `bash -n`, `shellcheck -S error`, or `bashrs lint --level error`.
- **`FALSIFY-Q4BE-005`**: `pmat comply check` fails.
- **`FALSIFY-Q4BE-006`**: Any unfinished marker or placeholder text appears in `book/src`.
- **`FALSIFY-Q4BE-007`**: Any example stdout drifts from `tests/golden/*.stdout` or breaks the `examples/ch*.rs <-> tests/golden/*.stdout` bijection (`tests/golden.rs`).
- **`FALSIFY-Q4BE-008`**: `pv validate` or `pv lint` fails on `contracts/qwen4-by-example-v1.yaml`.

Notice that CI runs **both** `pv validate` (schema/syntax validity) **and** `pv lint` (multi-gate contract quality audit) so weak or malformed contract edits are caught before merge. Every ticket in `docs/roadmaps/roadmap.yaml` (`Q4BE-001` through `Q4BE-006`) carries explicit acceptance criteria validated by `pmat work validate`, closing the loop between planning, implementation, and CI enforcement.

## Command

Verified contract and compliance recipe (`scripts/recipes/ch07_contracts_and_test.sh`):

```bash
{{#include ../../../scripts/recipes/ch07_contracts_and_test.sh:contracts_and_test}}
```

Run both `pv` gates locally:

```bash
pv validate contracts/qwen4-by-example-v1.yaml
pv lint contracts/qwen4-by-example-v1.yaml
pmat comply check --checks CB-060,CB-302,CB-1204,CB-1324,CB-2131,CB-2132,CB-2133,CB-2135,CB-2136,CB-2145
```

## Real output

Header of `contracts/qwen4-by-example-v1.yaml` included verbatim:

```yaml
{{#include ../../../contracts/qwen4-by-example-v1.yaml:1:35}}
```

Running `pv validate` reports `0 error(s), 0 warning(s) / Contract is valid.` and `pv lint` reports `Summary: 0 errors, 0 warnings, 0 suppressed / Result: PASS`.

## Failure mode

- Removing a required contract field, introducing invalid YAML, or dropping a `FALSIFY-Q4BE-*` binding fails `pv validate` / `pv lint` in `.github/workflows/ci.yml#sovereign-stack-gates` and blocks PR merge via the required `gate` roll-up check.
- Committing without a valid `pmat` work ticket reference (`(Refs Q4BE-NNN)`) is rejected by the local `commit-msg` hook installed by `pmat work init`.
- Weakening `.pmat.yaml` thresholds below `coverage: 100.0` violates `FALSIFY-Q4BE-003`.

## What this does NOT prove

This chapter proves that the handbook's build, test, coverage, and documentation contracts are machine-verified on every commit. It does **not** prove formal mathematical soundness of Qwen4 attention or MoE kernels in Lean (Gates 14/18/22 in `pv lint` are explicitly reported as `Unknown(NotArmed)` because this downstream handbook repo has no Lean theorem base), nor does it verify remote hardware behavior without Track B receipts.
