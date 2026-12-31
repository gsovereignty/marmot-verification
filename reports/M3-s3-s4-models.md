# M3 — Identity, authorization, components, KeyPackages and ReInit (S3/S4) — SUPERSEDED / HISTORICAL RECORD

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

Date: 2026-12-30 (UTC). S3 active claims are `model-checked-bounded`; S4 ReInit claims are proposed/draft (`C-REINIT-01`, `C-REINIT-02`, `C-SEC-03`) and cannot support active guarantees until protocol adoption. Model actions are atomic only at declared contract boundaries.

## Models, properties and bounds

| Model | Claims | Config | TLC generated / distinct | Apalache length |
| --- | --- | --- | --- | --- |
| `protocol/identity.qnt` | C-ID-01 | `tla/cfg/M3/identity.cfg` | 125 / 27 | 10 |
| `protocol/keypackages.qnt` | C-KP-01, C-KP-02 | `tla/cfg/M3/keypackages.cfg` | 271 / 65 | 10 |
| `protocol/authz.qnt` | C-AUTH-01, C-AUTH-02 | `tla/cfg/M3/authz.cfg` | 71 / 32 | 10 |
| `protocol/components.qnt` | C-COMP-01, C-COMP-02 | `tla/cfg/M3/components.cfg` | 410 / 91 | 10 |
| `protocol/reinit.qnt` (draft boundary) | C-REINIT-01, C-REINIT-02 | `tla/cfg/M3/reinit.cfg` | 80 / 30 | 10 |

All generated TLA+ is committed and regeneration is checked in each run.

## S3 claims, witnesses and negative controls

| Claim | Short statement | Witnesses | Mutant / result |
| --- | --- | --- | --- |
| C-ID-01 | Accepted leaf binds credential account to exact MLS leaf key via valid proof; accepted app sender matches authenticated MLS sender account/leaf key; invalid/forged rejected without acceptance | `WitnessValidLeaf`, `WitnessRejectBadProof`, `WitnessRejectWrongKey`, `WitnessValidMessage`, `WitnessForgedSenderRejected` | MUT-ID-01 (`AcceptedMessageHasAuthenticatedSender`) killed |
| C-KP-01 | Published KeyPackages have valid owner/slot bindings, required identity proof/capabilities, consistent last-resort marker, correct ciphersuite slot derivation, never publish private init_key | `WitnessPublishPrimary`, `WitnessRejectWrongOwner`, `WitnessRejectMissingComponent` | MUT-KP-01 (`PublishedHasValidOwner`) killed |
| C-KP-02 | KeyPackage consumed at most once per generation; reuse rejected; refresh keeps superseded packages acceptable under grace; no double consumption | `WitnessConsumeOnce`, `WitnessRejectReuse`, `WitnessRefresh` | MUT-KP-02 (`ConsumedAtMostOnce`) killed |
| C-AUTH-01 | Accepted state-changing admin action authorized against candidate parent policy; no self-bootstrap; non-admin rejected without mutation; admin subset of members | `WitnessAdminAdd`, `WitnessNonAdminRejected`, `WitnessGrantAndRemove`, `WitnessRevokeAdmin`, `WitnessNoSelfBootstrap` | MUT-AUTH-01 (`AdminsSubsetMembers`) killed |
| C-AUTH-02 | Removal eliminates removed member/admin authority; self-removal limited to self; terminal disband absorbing without epoch/membership mutation | `WitnessGrantAndRemove`, `WitnessSelfRemove`, `WitnessDisbandTerminal` | MUT-AUTH-02 (`NoTerminalMutation`) killed |
| C-COMP-01 | Component usage requires registered ids, support by every non-blank leaf before activation, required-list closure, no borrowing support from state it creates | `WitnessActivate`, `WitnessDropSupport`, `WitnessRejectUnsupported` | MUT-COMP-01 (`RequiredSupportedByAll`) killed |
| C-COMP-02 | Dictionary updates deterministic/duplicate-safe; data only for required registered components; unknown data fails closed; new required components have no borrowed authority | `WitnessUnknownFailClosed`, `WitnessUpdateDeterministic`, `WitnessDuplicateIgnored` | MUT-COMP-02 (`UnknownNeverActivated`) killed |
| C-KP-03 | Open KeyPackage lifecycle items (`#411` automatic eviction/last-resort removal ambiguity, `#413`/`#562` PQ expansion) not promoted; remaining lifecycle/draft obligations uncovered | n/a (`uncovered`) | blocked by `#411`, `#413/#562` |

## S4 ReInit (draft boundary)

| Claim | Short statement | Witnesses | Mutant / result | Status/blocker |
| --- | --- | --- | --- | --- |
| C-REINIT-01 | Draft ReInit model: device groups reject ReInit, ciphersuite downgrade rejected, creator binding/old-group terminalization hold, G_new installation atomically erases resumption PSK and unused offers per erasure contract assumption, aborted offers produce no partial G_new | `WitnessRejectDeviceGroup`, `WitnessRejectDowngrade`, `WitnessSelectPhase1`, `WitnessInstallGnew`, `WitnessAbortNoPartialGnew`, `WitnessRestartPreservesInfo` | MUT-REINIT-01 (`NoReinitForDeviceGroup`) killed | proposed/draft; blocked by `protocol-core/reinit.md` adoption (`#572`/`#5252`) |
| C-REINIT-02 | Draft ReInit model: accepted ReInit Welcome deduplication and durable restart do not install an accepted Welcome twice or resurrect erased resumption PSK material | `WitnessDuplicateWelcome`, `WitnessRestartPreservesInfo` | MUT-REINIT-02 (`AcceptedWelcomeDedup`) killed | proposed/draft; same blocker |

SC-087 and SC-088 map to draft ReInit/Tamarin evidence plus C-CONV-04/C-CRYPTO-01 limits; SC-069..071 are recorded with their existing owners/limits and remain Unverified. The ReInit PSK/key secrecy is explicitly not claimed in v1; atomic-erasure is modeled only at the declared durable-recovery boundary, not as a storage/cryptographic erasure proof. The expanded symbolic ReInit/KeyPackage theory is `C-SEC-03` (proposed/draft; 8 lemmas verified under explicit Dolev-Yao/ideal primitive assumptions, 5 mutation controls killed; see `reports/M5-security-proofs.md`).

## Draft-feature boundary and codec gate

- `claims/draft-features.yaml` registers push-v2, leafnode-0x8013, account-proof-v3, provisional hybrid PQ suite 0x0020, retired preview-quic, moderation, ratchet-tree-ref, device-group/pairing (draft or mixed), group-reinit, account-sync. Draft/superseded/retired features cannot support active guarantees or SC upgrades; re-review is required on adoption/merge.
- Codec verification gate: v1-budgeted false; C-ENC-01 is `implementation-tested` byte-vector evidence only (suite-slot derivation vector `d_primary = 0x11*32`, ciphersuite 0x0020; canonical SHA-256 preimage/output matches `065cc2...014a2`); no verified codec claim. A separately funded EverParse/Dafny/F* reference evaluator remains trigger-gated.

## M3 exit gate checklist

| Gate item | Result | Evidence |
| --- | --- | --- |
| (a) S3 and S4 delivered with pinned configs, witnesses, targeted mutants, manifests | pass (S4 draft status preserved) | `claims/claims/*.yaml`, `evidence/C-{ID,KP,AUTH,COMP,REINIT}-*/run-2026-12-30/` |
| (b) Only adopted normative clauses support active claims; draft/unadopted and open `#411`/`#455`/`#413`/`#562` items recorded draft/uncovered/blocked | pass | C-REINIT-01/02/C-SEC-03 proposed; C-KP-03 uncovered; draft-features registry |
| (c) ReInit SC-087/088 mapping and SC-069..071 record present; erasure assumption documented | pass local | `claims/scenarios.yaml`, contracts/durable-recovery, M3 evidence; no SC upgraded |
| (d) Draft-feature register and codec gate recorded | pass | `claims/draft-features.yaml`, `evidence/C-ENC-01/run-2026-12-30/` |
| (e) Coverage and gate review passed | pass local; external `#457` pending | `reports/coverage-report.md`; local independent-reviewer sign-off |

## Limitations

All S3/S4 results are bounded model checks under declared constants/bounds/contracts; `C-REINIT-01/02` and `C-SEC-03` are not active guarantees; `C-KP-03` and open PQ/device-roster/ReInit adoption items stay uncovered; no cryptographic/PQ/computational or storage-erasure proof; no implementation correctness claim. SC statuses unchanged.