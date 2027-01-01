# Marmot formal verification

This repository is the standalone Marmot formal methods and verification suite. Its purpose is repeatable, independent discovery of architectural protocol errors and implementation deviance from the specified protocol model. It does not claim universal protocol, MDK, client, cryptographic or metadata-privacy correctness.

The normative specification is pinned as the `spec-source/` git submodule from the upstream `marmot-protocol/marmot` specification repository. Formal models, registries, obligations, oracle, conformance corpus, scripts and evidence tooling live at this repository root.

### Pinned specification source

- Upstream repository: `https://github.com/marmot-protocol/marmot.git`
- Pinned commit: `2f213a42850c67d60b731e7b6a6c2161bdc13956` (`master`)
- Submodule path: `spec-source/`

The submodule gitlink is the exact pin. `spec/obligations.yaml` records the same commit, and `scripts/hermetic.py` fails closed if the `.gitmodules` URL, submodule checkout, gitlink, registry pin and README pin disagree.

**Pin-change policy:** do not advance or repoint this pin without reviewing the upstream protocol diff and updating the formal specification, models, properties, claims and registries to reflect any upstream protocol changes. Stage the updated submodule gitlink, regenerate `spec/obligations.yaml` with `python3 scripts/generate_spec_artifacts.py`, update the commit hash in this README, and run `python3 scripts/affected_claims.py --check --base <base-ref> --json` plus full `verify_all.py`. CI treats any `spec-source` pointer change as affecting all normative documents and fails unless the formal registries/claims are updated and re-validated.

## Six-layer architecture

| Layer | Location | Role |
|---|---|---|
| 1. Normative specification and registries | normative `*.md` documents in `spec-source/` (git submodule); `spec/` | Sentence-level obligations (`obligations.yaml`, `obligations-review.yaml`), property bindings (`properties.yaml`), claims (`claims.yaml`), assumptions, ambiguities, mutant targets. |
| 2. Executable models and bounded checks | `protocol/`, `properties/`, `tla/`, `lean/`, `security/` | Generative Quint models (convergence, inbound, retained_history, app_witness, lifecycle, reinit, authz, components, payload_encoding, agents, publication, welcome, identity, keypackages), named safety/relational properties, concrete witness runs, bounded invariant simulation over `step`, TLA+ compiled from Quint for drift checking (bounds schema v3), unbounded Lean kernel-checked proofs, and registered Tamarin symbolic proofs with paired executability witnesses and killing mutants (see `spec/tamarin.yaml`). |
| 3. Independent oracle and ambiguity layer | `oracle/spec-ref/`, `oracle/variants/` | Spec-derived independent reference semantics with no MDK dependency, known-answer tests, and explicit parameterized competing-interpretation probes whose disagreements are reported findings. |
| 4. Implementation conformance layer | `conformance/` | Semantic trace schema 2.0, validator/replayer, generator/shrinker, obligation-case corpus for all tested obligations, negative controls per case family, independent codec vectors, model-based ITF replay, committed regression ledger for evaluation findings, fixture defect modes and pinned adapter registry. The standalone MDK Rust adapter is built offline with host `rustc` and records its obligation-case results; it is derived from the MDK adapter lineage without linking MDK/OpenMLS crate internals. Other live implementation adapters not built by the offline harness are explicitly `unsupported` and never count as passed. |
| 5. Verification and mutation scripts | `scripts/` | Registry/property validation, bounds validation, model typecheck, bounded invariant checks, TLA+ drift check, ambiguity checks, mutation gate, conformance runner, report generation, hermetic runner/verifier. |
| 6. Hermetic evidence and CI | `scripts/verify_all.py`, `scripts/validate_evidence.py`, `scripts/release_bundle.py`, `toolchain-*`, `.github/workflows/formal-*.yml` | Single offline entry point, deterministic normalized evidence bundles v2 (including raw diagnostic logs), independent re-execution verifier, tamper/negative-control tests, release bundle + SBOM, generated evaluation report and assurance case. |

## Evidence classes and outcomes

Evidence class and outcome are recorded separately and are never conflated:

- Evidence classes: `trace-witness` (single concrete Quint witness run), `bounded-simulation-invariant` (bounded `quint run --invariant` simulation over a model's `step` relation; non-exhaustive), `reference-oracle-self-test` (reference oracle/known-answer self-test), `ambiguity-probe`, `proved-under-assumptions`, `model-checked-bounded`, `implementation-conformance`, `trace-validated`, `uncovered`.
- Outcomes: `passed`, `falsified`, `failed`, `inconclusive`, `unsupported`, `skipped`, `uncovered`.

Only active claims whose bound properties all have outcome `passed` and whose owned obligations are all mapped count as assurance. In the current tree no claim's evidence class counts for assurance: witness runs, bounded simulation, ambiguity probes and reference-oracle self-tests are all reported with `counts_for_assurance: false`. `falsified` is a reported defect/finding, never hidden assurance. Timeouts, killed processes, skipped checks, unsupported tools, truncated output and missing summaries never pass; the verifier and gate fail closed. Uncovered obligations are listed separately with owner, blocker and expiry (expiry is enforced by the registry gate) and never count as assurance.

Legacy TLC/Apalache model-checking and paired fair/unfair liveness configurations are retired (`retired-not-evidence`) and are no longer run or accepted as evidence. TLA+ is retained only as a byte-level compile artifact of the current Quint models and is checked for drift by `scripts/generate_tla.py --check`. Bounded invariant simulation is random, non-exhaustive simulation, not model checking or proof.

## Hermetic toolchain

`toolchain-descriptor.json` pins tool identities, version prefixes, resolution rules and normalized environment values. `toolchain-offline-manifest.json` records content hashes for the pinned offline bundle (including payload trees for Quint, JDK, Apalache, Tamarin and Maude), and `toolchain-sbom.json` inventories tool licenses. The toolchain digest covers the descriptor, offline manifest and required tools: python3 3.15.2, node 26.5.0, quint 0.35.1, OpenJDK 21 (`jdk-21/bin/java`), TLC 1.7.4 (`tlc/tla2tools-v1.7.4.jar`) and Apalache 0.62.4 (`apalache-0.62.4/apalache/bin/apalache-mc`). Apalache is used by `quint compile --target tlaplus` to generate the committed TLA+ files. Optional tools (Lean 4.33.1, Tamarin 1.12.0, Maude 3.5.1, Z3 4.16.0) are verified when present.

Requirements for a local run:

- Checked-out normative specification submodule: clone with `git clone --recurse-submodules <url>` or run `git submodule update --init --recursive` after cloning. Normative documents are resolved from `spec-source/`; verification fails closed if required specification files are missing.
- Python 3.15.2 with PyYAML installed (for example PyYAML 6.0.4 in the user site; do not disable user site with `PYTHONNOUSERSITE`).
- Node.js v26.5.0 and Quint 0.35.1.
- The offline tool bundle matching the manifest, pointed to by `MARMOT_FORMAL_TOOLS` (or the fallback `../.formal-tools`), including the pinned JDK 21 at `jdk-21/bin/java`. Java-based checks prepend the descriptor-pinned JDK to `PATH` so a different host JVM cannot be used silently.

No absolute host paths, hostnames, usernames or wall-clock timestamps enter commands, inputs or hashed outputs; timestamps/host diagnostics are permitted only in untrusted sidecar metadata. Verification runs offline: `--offline` is mandatory for verify/evidence modes, proxy variables are poisoned, and a process-level offline guard is installed in the parent Python process and propagated to child Python processes (with loopback permitted only for Quint's local Apalache gRPC channel).

## Commands

Run from the repository root:

```sh
# Full read-only independent verification (clean git tree, pinned baseline commit, offline required)
python3 scripts/verify_all.py --mode verify --baseline <commit> --offline --json

# Regenerate evidence deliberately outside the tree, plus evaluation report and assurance case
python3 scripts/verify_all.py --mode write-evidence --baseline <commit> --offline \
  --out-dir /tmp/evidence-bundle --evaluation-dir /tmp/evaluation \
  --assurance-case-out /tmp/evaluation/assurance-case.md --json

# Verify a released evidence bundle by full independent re-execution
python3 scripts/verify_all.py --mode verify-evidence --bundle /tmp/evidence-bundle --offline --json

# Tamper and negative-control self-tests
python3 scripts/verify_all.py --mode tamper-tests --json

# Build and verify a self-contained release/evaluation bundle (check re-executes by default)
python3 scripts/release_bundle.py --root . --evidence-bundle /tmp/evidence-bundle \
  --out-dir /tmp/release-bundle --baseline <commit> --json
python3 scripts/release_bundle.py --check --bundle /tmp/release-bundle --json

# Individual validators and checks
python3 scripts/generate_spec_artifacts.py --check
python3 scripts/property_checks.py --json
python3 scripts/property_checks.py --self-test
python3 scripts/validate_bounds.py --json
python3 scripts/invariant_checks.py --json --jobs 8
python3 scripts/generate_tla.py --check --json
python3 scripts/generate_tla.py --write --json
python3 scripts/hermetic.py --json
python3 scripts/generate_sbom.py --check --json
python3 scripts/model_typecheck.py --json
python3 scripts/mutation_gate.py --json --jobs 8 --timeout 90
python3 scripts/ambiguity_check.py --all --offline --json
python3 scripts/generate_scenarios.py --check --json
python3 scripts/generate_regressions.py --check --json
python3 conformance/run_conformance_tests.py --json
python3 conformance/codec_vectors_test.py
python3 scripts/conformance_model_replay.py --json
python3 conformance/adapters/run_rule_port_adapter.py --check --json
python3 oracle/spec-ref/test_known_answers.py
python3 scripts/affected_claims.py --check --base <base-ref> --json
python3 scripts/validate_claims.py
python3 scripts/coverage_report.py --write-report --json

# Direct tool-check entry points (also run inside verify_all.py)
python3 scripts/run_lean_checks.py --json
python3 scripts/run_tamarin_checks.py --json
python3 scripts/run_tamarin_mutation_controls.py --json

# Validate an implementation trace against the specification model
python3 conformance/validate_trace.py --trace <trace.json> --model protocol/convergence.qnt
```

`verify_all.py` writes only to a temporary directory outside the source tree in `verify` mode; evidence is written to the repository only by explicit `--mode write-evidence --out-dir` and evaluation-copy flags. Legacy scripts (`modelcheck_checks.py`, `run_checks.py`, `run_liveness_checks.py`, `verify_manifest.py`, `meta_verify.py`, `build_bundles.py`, `export_claims.py`, `check_toolchain.py`, `check_frozen_fallback.py`, `gate_demos.py`, `install_toolchain.py`) are retired with explicit guards and exit non-zero if invoked.

## Generated artifacts

- `evaluation/report.json`, `evaluation/report.md`: deterministic machine report and summary derived from executed checks, including check outcomes/evidence classes, bounds, bounded-simulation results, TLA+ drift status, coverage accounting, claims/findings, uncovered obligations and non-claims.
- `evaluation/counterexamples/`: counterexample traces for findings and ambiguity probes.
- `assurance-case.md`: generated from structured results and obligation/property coverage; contains no hand-maintained result claims.
- `evaluation/assurance-case.md` (when generated with an evaluation directory).
- `reports/coverage-report.md`: generated coverage accounting from the v2 registries (totals, heuristic vs reviewed mappings, draft obligations uncovered, zero-coverage documents, properties without obligations, unclaimed models, claim register status).
- `toolchain-sbom.json`: toolchain license inventory.
- `reports/migration-format-v2.md`: migration diff from legacy JSON/manifest formats and old claims.

The evidence manifest is self-consistent SHA-256 hashing only; it is not digitally signed. The release manifest declares this limitation (`integrity.signed: false`), and `release_bundle.py --check` re-executes verification from the embedded clean source snapshot by default. `--no-reexecute` performs structural inspection only and is not authoritative.

## CI gates

- `.github/workflows/formal-pr.yml` is the fast required gate on spec/implementation pull requests (checkout initializes `spec-source/`): schema/registry/property-obligation bindings, bounds validation, SBOM check, model compilation, generated corpus/regression ledger checks, ambiguity probes, known-answer tests, conformance contract tests, codec vectors, model replay, standalone MDK adapter check, bounded invariant simulation (offline TypeScript backend, no runtime evaluator download), the full registered mutation gate, pinned adapter/regression contract check and affected-claim/spec-change coupling. No step is skippable.
- `.github/workflows/formal-deep.yml` runs on merge to main, schedule and dispatch from a clean checkout: full `verify_all.py --mode verify --offline` (witnesses, bounded invariant simulation, TLA+ drift check, conformance, mutation gate, validators), `write-evidence`, `verify-evidence`, tamper tests, release bundle build/check (with default re-execution) and an independent second-directory reproducibility comparison. It requires the pinned offline toolchain archive via repository variables `MARMOT_FORMAL_TOOLS_URL` and `MARMOT_FORMAL_TOOLS_SHA256`. When both variables are unset, preflight emits an explicit skip notice and step summary (the required formal-pr gate still runs); partially configured variables and configured-but-missing/altered archives fail closed.
- `.github/workflows/formal-weekly.yml` runs the weekly full campaign and publishes the release bundle/report/assurance case artifact; it uses the same pinned archive variables and the same explicit-skip-when-both-unset / fail-closed-when-configured behavior.
- `.github/workflows/formal-upgrade.yml` is the manual toolchain upgrade/security review campaign: clean candidate checkout, pinned toolchain verification, SBOM check, full verification, evidence re-execution, release bundle and rollback record; it fails closed when the pinned archive variables are unset.

## Change coupling and maintenance

- Changing a normative document must update or explicitly disposition affected obligations/properties/claims; `affected_claims.py` plus registry drift validation fail merge when stale.
- Changing a model, property module, bounds config, oracle, conformance generator, adapter or verification script maps to affected properties/claims and requires fresh evidence for release.
- Changing a model or property module also requires regenerating `tla/generated/` with `scripts/generate_tla.py --write`; `generate_tla.py --check` fails on any byte-level drift.
- Changing MDK or client behavior requires the corresponding adapter conformance corpus and pinned regression ledger; live adapters that are not delivered offline remain explicitly unsupported.
- Every discovered defect becomes a committed regression case and, where possible, a rule-level model mutant; the mutation gate must kill all targeted mutants and classifies typecheck-invalid mutants separately.
- Bounds reductions require a documented soundness note and cannot back universal claims; universal claims require proof-scope artifacts. Review toolchain descriptor/manifest/SBOM every release or on security changes.

## Review roles and independence

- Specification model author owns `protocol/` and obligation extraction/binding.
- Property/assurance author owns `spec/properties.yaml` and claim binding.
- Oracle author owns `oracle/spec-ref/` and ambiguity variants and must not be the same person/process implementing an implementation adapter.
- Adapter owners own implementation adapters and regression traces.
- Independent evaluator/reviewer starts from a clean checkout or release bundle, re-executes offline, audits models for tautologies/scenario hardness and reports deviations. Self-signing in the same authoring process is not independent evaluation.

## Non-claims

- Implementation conformance, fixture defect-mode regressions and trace validation are evidence that the behavior matches the specification model for the generated/specified corpus and trace subset; they are not a proof of the Rust/OpenMLS/storage/FFI implementation. The standalone MDK adapter exercises the contracted obligation-case rule surface only and does not link MDK/OpenMLS crate internals; the reference conforming adapter and synthetic defect fixtures exercise classification contracts.
- Bounded invariant simulation explores generated executions up to declared sample/step bounds and is non-exhaustive; it does not prove general protocol correctness outside the documented bounds and assumptions. Trace witnesses establish only their concrete trace, and reference-oracle self-tests validate the oracle against itself.
- The mutation gate runs each registered mutant only against the bound property's witness run (not against bounded invariant simulation), so it measures witness-level mutation sensitivity rather than bounded-simulation mutation adequacy. Typecheck-invalid mutants are classified separately as `invalid_mutant`; equivalent-mutant waivers are not accepted.
- Lean results carry explicit assumptions and Tamarin results are symbolic Dolev-Yao proofs checked by `CHECK-TAMARIN` and `CHECK-TAMARIN-MUTANTS` inside `verify_all.py`; every Tamarin property lemma has a paired executable witness and a killing mutant. Neither proves computational or post-quantum security, and metadata privacy remains outside scope unless separately specified and proved.
- Draft features remain labeled draft and are not counted as active normative assurance; draft obligations are always dispositioned uncovered.
- Uncovered obligations are excluded from assurance; falsified properties are reported findings. Coverage accounting (including keyword-regex mappings) is not assurance.
- The evidence bundle's SHA-256 hashes are self-consistent integrity checks only, not a signature or third-party attestation.

## Legacy files

Legacy v1 claim registers (`claims/claims/*.yaml`, 37 claims) are deprecated with 0 active: their legacy `evidence/` directory is gitignored and absent from clean checkouts. Legacy claim/evidence/report formats, retired scripts and their migration disposition are described in [reports/migration-format-v2.md](reports/migration-format-v2.md). Historical reports (`reports/completion-package.md`, `reports/independent-evaluation-report.md`, `reports/M5-security-proofs.md`, `security/*.md`) carry status/provenance banners and are not current assurance. Remediation status is tracked in [audit-remediation.md](audit-remediation.md).
