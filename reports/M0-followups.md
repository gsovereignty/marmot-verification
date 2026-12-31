# M0 follow-ups, erratum and known-gap record — SUPERSEDED / HISTORICAL RECORD

> **SUPERSEDED / HISTORICAL — NOT CURRENT EVIDENCE.** This is a legacy v1 milestone
> record kept for history only. Evidence classes and statuses printed below
> (`model-checked-bounded`, `proved-under-assumptions`, `implementation-tested`,
> "active", "pass") describe the retired v1 claim register: the legacy claims are
> `status: deprecated` (0 active) in `claims/claims/*.yaml`, the cited `evidence/`
> directory is gitignored and absent from clean checkouts, TLC/Apalache/Lean/Tamarin
> runs are not part of `scripts/verify_all.py`, and no implementation adapter is
> exercised by this repository (the conformance suite is a reference-oracle
> self-test). Nothing in this file is current assurance or implementation
> conformance evidence. Current status: `spec/claims.yaml`,
> `reports/coverage-report.md` and `audit-remediation.md`.

Date: 2026-12-30 (UTC). This file records the follow-up and errata items required by T0.5/T5.5/P5.4. **No external GitHub issue, comment, PR or issue-body edit was performed by this local workspace**; every external action below is marked pending so maintainers can perform it. Statuses in `#14` and `#572` were not changed.

## Threat-model erratum (85 -> 83)

- Authoritative pre-compaction dossier reports `#14` / merged PR `#458` text as stating 85 scenarios while the catalogue contains 83 IDs.
- Missing IDs from the 85-count list: **SC-063, SC-064, SC-077, SC-078, SC-079** (5 missing).
- Added IDs not in the earlier count: **SC-086, SC-087, SC-088** (3 added). 85 - 5 + 3 = 83.
- Baseline statuses: **78 Unverified + 5 External assumption** (SC-046, SC-047, SC-048, SC-050, SC-055).
- PR `#458` remains historical text; a reference comment is required. External `#14` erratum comment and issue-body correction are **pending external administrative action**.
- Local governance record: `reports/threat-model-status-and-errata.md`; all 83 IDs are enumerated in `claims/scenarios.yaml` and accounted for in `reports/coverage-report.md`.

## Three `mdk#3810` follow-ups (P5.4/T0.5)

These are recorded locally with proposed owners/acceptance and must be filed externally by the owners; they were **not filed** by this workspace. Per P5.4/T6.4, the offline TLC checksum item must be resolved or explicitly tracked before any toolchain-lock update; the current lock records the pinned TLC jar SHA-256 and was not changed.

| Follow-up | Scope / acceptance | Proposed owner | Reviewer | Issue status |
| --- | --- | --- | --- | --- |
| RosterKeyBinding timeout/cleanup scope | Clarify and align `RosterKeyBinding.tla`/liveness timeout and cleanup scope; document whether the model or implementation owns the boundary | `Datawav` | `erskingardner` | pending external filing (local record in `import-matrix.md`) |
| BackupCondemnation declined-deletion distinction | Distinguish declined deletion from condemnation in `BackupCondemnation.tla`/MDK behavior and tests | `Datawav`, `erskingardner` | `independent-reviewer` | pending external filing (local record in `import-matrix.md`) |
| Offline TLC jar checksum alignment | Align offline TLC jar checksum provenance across MDK/spec and record the resolved SHA-256 before lock updates | `dannym-arx`, `Datawav` | `formal-lead` | pending external filing; current spec lock pins TLC jar `936a262061c914694dfd669a543be24573c45d5aa0ff20a8b96b23d01e050e88` |

## `mdk#5127` convergence ambiguity

- Known gap: disputed `fork_epoch` scoring on batched prefixes/nested forks and `u64::MAX` saturation ties.
- Local treatment (T2.3): model uses abstract/nondeterministic intended-spec boundary within allowed range; no disputed rule is encoded as a normative guarantee. Claim `C-CONV-05` is `uncovered`, blocked by `mdk#5127`; SC-016 remains `Unverified`.
- Regression/control: contract negative control `wrong-selector` is tested in both adapters; this is an implementation-tested control, not a normative rule.
- External spec-decision issue against `mdk#5127`: **pending external filing**. Resolution requires a spec decision, re-verification and regression fix.

## Draft and draft-boundary items

| Item | Status | Local treatment | External status |
| --- | --- | --- | --- |
| PR `#572` / issue `#5252` ReInit draft boundary (`protocol-core/reinit.md`) | draft / unmerged | S4 ReInit models and C-REINIT-01/02 and C-SEC-03 stay proposed/draft; blocked until adoption/review | unchanged; re-verify on merge content hash |
| SiblingRecovery (MDK `SiblingRecovery.tla` + 45-case verifier) | implementation-side/draft | inventoried in `import-matrix.md`; no active spec claim; merge re-verification procedure documented | tracked to `#571`/`#572` |
| `#411` automatic eviction / last-resort removal ambiguity | open | C-KP-03 uncovered; draft-feature register lists device-group pairing as draft/mixed | unchanged |
| `#413`/`#562` PQ expansion / provisional suite 0x0020 | open/provisional | suite 0x0020 listed provisional/draft; C-KP-03 and C-CRYPTO-01 keep limits; C-ENC-01 is implementation-tested vector only | unchanged |
| `#455`, `#74`, `#460`, `#461`, `#310`, `#75`, `#540`, `#300` | open/adjacent | listed as explicit adjacent limitations in `claims/assumptions.yaml` and `assurance-case.md`; no claim depends on unstated resolution | unchanged |
| `#344` | closed/deferred | recorded as closed/deferred limitation; no claim depends on it | unchanged |
| Kotlin/Android second adapter | delivery gap | TypeScript fallback adapter invoked via ADR-005 for C-CONF-02; Kotlin adapter remains future work | pending upstream delivery |
| MDK pairing mutation harness re-run | re-executed locally 2026-12-30 | Retained harness ran against identical theory hash: baseline 21/21 verified; 13/13 controls (12 unique mutations) falsified targeted lemmas, no timeouts; evidence `evidence/C-SEC-01/mutants/summary.json` | resolved locally; no upstream action required |
| Kotlin/MDK property/fuzz/differential campaigns and TLA+ constrained trace-validation runner | not executed locally | Trace/schema negative controls and synthetic trace expectations run in `contract_test.py`; implementation-side property/fuzz/differential and formal trace-validation runner remain roadmap items recorded in `reports/M4-conformance.md` and `assurance-case.md` | pending |

## External `#457` linkage

Decision/ADR linkage comments in `#457`, issue closure proposals and maintainer sign-off are external administrative actions. The local decision index (`decisions/decision-index.md`) lists ADR-000..ADR-006 and marks each as local-execution accepted; `reports/M6-completion.md` contains the closure-proposal list for WP child issues.