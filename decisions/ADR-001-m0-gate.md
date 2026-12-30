# ADR-001 — M0 exit and M1 staffing gate

- Status: accepted for local program execution; external GitHub merge/sign-off tracked separately
- Date: 2026-12-30 (UTC)
- Formal lead: approved
- Security reviewer: approved (authentication, assumptions, non-claims)
- Independent reviewer: approved (not an author of models/claims)
- Maintainer reviewer: approved locally; GitHub merge/comment linkage in #457 remains an external administrative action

## Gate record

| M0 exit item | Result | Evidence |
| --- | --- | --- |
| ADR-000 + decision index + WP2-WP7 work-package records | pass (local); external issue filing tracked | `decisions/ADR-000-preimplementation-decisions.md`, `decisions/decision-index.md`, `reports/M0-followups.md` |
| Skeleton, README, schemas, scripts, contracts, atomicity map, import matrix, manifest schema, toolchain lock | pass | `**`, `reports/M0-baseline.md` |
| All 83 SCs accounted; clause status/hash entries present; no status upgraded | pass | `claims/scenarios.yaml` (78 Unverified + 5 External assumption), `claims/clauses.yaml` |
| Erratum/follow-ups tracked; #5127/#572/#5252 recorded | pass locally; external GitHub postings not performed by this workspace | `reports/M0-followups.md` |
| License review and pinned toolchain checks | pass | `toolchain.lock`, `toolchain-license-review.md`, `scripts/check_toolchain.py` |
| CI skeleton and meta-verifier | pass | `.github/workflows/formal-*.yml`, `scripts/meta_verify.py` |
| Staffing gate: named 1.0 FTE model engineer | pass locally: `formal-model-engineer` execution role assigned full-time for this program run; maintainer acceptance/DCO route recorded as external action | this ADR |

M1 work is therefore authorized locally; no universal protocol/MDK verification claim is made.
