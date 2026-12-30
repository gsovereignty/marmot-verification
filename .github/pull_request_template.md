## Task / plan linkage

- Task ID(s): <!-- T0.1 ... T6.6 -->
- Plan section(s):
- ADR link (required when a decision/toolchain/scope changes):

## Claim and clause impact

- Affected claim ID(s):
- Changed clause ref(s) / heading anchor(s) / hashes (path#anchor@sha256:...):
- Evidence class change(s) (if any):
- Evidence bundle / normalized report reference (generated outside the tree or attached to CI artifacts):
- Negative control / witness evidence:
- `python3 scripts/affected_claims.py --check --base <base-ref> --json` output:

## Weakening / evidence-upgrade checklist (mandatory when any box applies)

- [ ] This PR weakens a property, strengthens a precondition, shrinks a bound/domain, adds/changes an assumption or contract, removes/disables a check, or raises an evidence class.
- [ ] Rationale recorded and two approvals obtained (formal lead + independent maintainer; author cannot self-approve).
- [ ] If a maintainer override permits stale evidence: override reason recorded, claim downgraded (`needs_reverification: true`, class lowered), tracking issue opened.
- [ ] If touching `spec-source/security-considerations.md` or the `spec-source/` submodule pointer: formal lead + security reviewer + maintainer approval and SC status evidence linked (P5.3).

## Hygiene and governance

- [ ] No secrets, private keys, payload plaintext, tokens or real identities in code, logs, traces or artifacts.
- [ ] Committed corpora are synthetic with deterministic seeds; live-trace ingestion remains disabled unless ADR-002 is amended.
- [ ] Claim/model/evidence authors did not self-approve weakening or evidence upgrades.
- [ ] DCO sign-off present if external contributor/contractor.
- [ ] Docs/report links updated and the fast gate passes (`python3 scripts/generate_spec_artifacts.py --check`, `python3 scripts/property_checks.py`, `python3 scripts/validate_bounds.py`, `python3 scripts/generate_scenarios.py --check`, `python3 scripts/generate_regressions.py --check`, `python3 scripts/sync_codeowners.py --check`).
