# Chapter 07: Provable Contracts (`pv`) & Tensor Testing (`apr test`)

## 1. Goal & Prerequisites

Enforce repository and model contracts using `pv` (`aprender-contracts-cli`), `apr validate`, `apr lint`, and `apr test tensor` (`aprender-test` / `probador` lineage).

## 2. Track A — Executable Contract Verification

```bash
pv validate contracts/qwen4-by-example-v1.yaml
```

## 3. Verified Recipe (`scripts/recipes/ch07_contracts_and_test.sh`)

```bash
{{#include ../../../scripts/recipes/ch07_contracts_and_test.sh:contracts_and_test}}
```

## 4. Active Repository Contract (`contracts/qwen4-by-example-v1.yaml`)

```yaml
{{#include ../../../contracts/qwen4-by-example-v1.yaml:1:35}}
```

## 5. Failure Modes & Refusals

- `pv validate` rejects malformed YAML, missing invariants, or missing falsification predicates.
- `apr test tensor --golden <dir> --assert` exits non-zero whenever cosine similarity falls below threshold (`0.98`).
