# Phase 9 maintenance review

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b730e7b6a6c2161bdc13956`.

## 1. Pin advance — not performed

No go-ahead from the maintainer was given to advance the `spec-source/` pin,
and none was attempted. The submodule gitlink, `spec/obligations.yaml` and
`README.md` continue to name `2f213a42850c67d60b730e7b6a6c2161bdc13956`; no
upstream diff was reviewed, no new gitlink was staged, and
`scripts/affected_claims.py --check` against a new pin was not run because
there is no new pin.

## 2. Continuous integration — Linux toolchain manifest blocked offline

`toolchain-offline-manifest.json` pins content hashes for the macOS offline
tool bundle (host `python3` 3.15.2 with PyYAML, `node` 26.5.0, `quint`
0.35.1, OpenJDK 21.0.12, Apalache 0.62.4, TLC 1.7.4, Tamarin 1.12.0,
Maude 3.5.1 and Z3 4.16.0). No Linux copies of those binaries exist locally,
and obtaining them from the network is prohibited by Section 15 of the
instructions. Generating a Linux manifest would therefore require inventing
hashes, which was not done. The second-platform full-gate reproduction and
cross-platform evidence-digest comparison were not performed and remain to be
done once a pinned Linux tool bundle is supplied.

## 3. Release bundle — unsigned, built and checked separately

`scripts/release_bundle.py` builds a self-contained release bundle from a
clean committed tree plus a complete v2 evidence bundle; its manifest declares
`integrity.signed: false` because signing needs the maintainer's private key.
The release bundle for the final Phase 9 commit is built only after the final
clean-tree gate and checked with the default re-execution (`--check`, not
`--no-reexecute`); the exact result and digests are recorded in the closing
work items of `audit-remediation.md`. No release bundle is committed to the
repository; build output goes to a new or empty external directory per the
tool's contract.

## 4. Independent review packets

- Generator: `scripts/generate_review_packets.py` (deterministic). Its
  `--check` mode is wired into `verify_all.py` as
  `CHECK-REVIEW-PACKETS` and into `.github/workflows/formal-pr.yml`.
- Output: one packet per upstream document under
  `reports/review-packets/`, 56 document packets plus `INDEX.md`
  (57 files).
- Each packet presents the document's obligations with cited requirement
  sentences and line ranges, dispositions, owning property ids and conformance
  case ids; the owning properties with formal statements side by side with the
  cited sentences, evidence class and bounds; models; claims and security
  claims; and a blank reviewer sign-off block.
- Packet set digest: `f7f2890054177fe54c17bfb8c789c2cf7df3988de47811485c7a2dccf3b94edb`.
- Review state: every packet is explicitly **UNREVIEWED**.
  `reviewed_true = 0`; every obligation mapping remains `reviewed: false`,
  and the generator fails if any obligation is marked `reviewed: true`. No
  person other than the author has signed off, so `reviewed: true` was not
  set for any mapping or model.

## 5. Registry reporting at the pin

### Obligations by disposition

Total: 1,711 obligations. Normative: 1,081 (`verified` 665, `tested` 151,
`inherited` 0, `out-of-scope` 265, `uncovered` 0). Draft: 630, all
`uncovered` and not counted as assurance. Total by disposition:
`verified` 665, `tested` 151, `inherited` 0, `out-of-scope` 265,
`uncovered` 630. (The instructions' starting-state table lists 524 draft
obligations; the current registry records 630 across the same 14 draft
documents.)

| Upstream document | verified | tested | inherited | out-of-scope | uncovered | total |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `README.md` | 1 | 0 | 0 | 6 | 0 | 7 |
| `app-components/README.md` | 54 | 11 | 0 | 28 | 0 | 93 |
| `app-components/account-devices-v1.md` | 26 | 0 | 0 | 2 | 0 | 28 |
| `app-components/account-identity-proof-v2.md` | 30 | 4 | 0 | 1 | 0 | 35 |
| `app-components/account-identity-proof-v3.md` | 0 | 0 | 0 | 0 | 64 | 64 |
| `app-components/admin-policy-v1.md` | 20 | 0 | 0 | 0 | 0 | 20 |
| `app-components/agent-text-stream-quic-v1.md` | 19 | 2 | 0 | 10 | 0 | 31 |
| `app-components/device-roster-v1.md` | 0 | 0 | 0 | 0 | 27 | 27 |
| `app-components/device-tag-v1.md` | 0 | 0 | 0 | 0 | 11 | 11 |
| `app-components/group-avatar-url-v1.md` | 7 | 3 | 0 | 2 | 0 | 12 |
| `app-components/group-blossom-image-v1.md` | 11 | 1 | 0 | 2 | 0 | 14 |
| `app-components/group-encrypted-media-v2.md` | 8 | 7 | 0 | 1 | 0 | 16 |
| `app-components/group-lifecycle-v1.md` | 6 | 1 | 0 | 1 | 0 | 8 |
| `app-components/group-profile-v1.md` | 3 | 1 | 0 | 2 | 0 | 6 |
| `app-components/group-reinit-v1.md` | 0 | 0 | 0 | 0 | 19 | 19 |
| `app-components/leaf-instance-v1.md` | 0 | 0 | 0 | 0 | 12 | 12 |
| `app-components/message-retention-v1.md` | 5 | 1 | 0 | 1 | 0 | 7 |
| `app-components/nostr-routing-v1.md` | 18 | 0 | 0 | 4 | 0 | 22 |
| `app-components/nostr-welcome-wrap-key-v1.md` | 0 | 0 | 0 | 0 | 26 | 26 |
| `features/README.md` | 0 | 0 | 0 | 4 | 0 | 4 |
| `features/account-sync.md` | 0 | 0 | 0 | 0 | 36 | 36 |
| `features/agents-in-chats.md` | 31 | 8 | 0 | 31 | 0 | 70 |
| `features/content-moderation.md` | 0 | 0 | 0 | 0 | 18 | 18 |
| `features/device-group.md` | 0 | 0 | 0 | 0 | 182 | 182 |
| `features/device-pairing.md` | 0 | 0 | 0 | 0 | 25 | 25 |
| `features/encrypted-media.md` | 15 | 9 | 0 | 5 | 0 | 29 |
| `features/group-reinit.md` | 0 | 0 | 0 | 0 | 30 | 30 |
| `features/push-notifications.md` | 0 | 0 | 0 | 0 | 110 | 110 |
| `features/ratchet-tree-reference.md` | 0 | 0 | 0 | 0 | 30 | 30 |
| `foundation/README.md` | 0 | 0 | 0 | 2 | 0 | 2 |
| `foundation/application-messages.md` | 6 | 5 | 0 | 18 | 0 | 29 |
| `foundation/authorization-proofs.md` | 5 | 6 | 0 | 4 | 0 | 15 |
| `foundation/canonical-encoding.md` | 1 | 20 | 0 | 9 | 0 | 30 |
| `foundation/conformance.md` | 2 | 0 | 0 | 6 | 0 | 8 |
| `foundation/errors.md` | 5 | 0 | 0 | 3 | 0 | 8 |
| `foundation/identity.md` | 9 | 1 | 0 | 5 | 0 | 15 |
| `foundation/key-packages.md` | 46 | 3 | 0 | 6 | 0 | 55 |
| `foundation/mls-protocol.md` | 1 | 8 | 0 | 15 | 0 | 24 |
| `foundation/registries.md` | 0 | 8 | 0 | 7 | 0 | 15 |
| `foundation/wire-envelopes.md` | 5 | 0 | 0 | 3 | 0 | 8 |
| `layout.md` | 0 | 0 | 0 | 8 | 0 | 8 |
| `principles.md` | 2 | 0 | 0 | 29 | 0 | 31 |
| `protocol-core/README.md` | 1 | 0 | 0 | 0 | 0 | 1 |
| `protocol-core/convergence.md` | 45 | 1 | 0 | 1 | 0 | 47 |
| `protocol-core/durability.md` | 39 | 0 | 0 | 2 | 0 | 41 |
| `protocol-core/group-messaging.md` | 8 | 0 | 0 | 0 | 0 | 8 |
| `protocol-core/group-setup.md` | 38 | 1 | 0 | 5 | 0 | 44 |
| `protocol-core/group-state.md` | 21 | 0 | 0 | 0 | 0 | 21 |
| `protocol-core/inbound-processing.md` | 19 | 0 | 0 | 0 | 0 | 19 |
| `protocol-core/joining.md` | 23 | 0 | 0 | 6 | 0 | 29 |
| `protocol-core/member-departure.md` | 48 | 0 | 0 | 9 | 0 | 57 |
| `protocol-core/publish-lifecycle.md` | 6 | 0 | 0 | 3 | 0 | 9 |
| `protocol-core/reinit.md` | 0 | 0 | 0 | 0 | 40 | 40 |
| `protocol-core/retained-history.md` | 11 | 0 | 0 | 2 | 0 | 13 |
| `transports/README.md` | 0 | 0 | 0 | 4 | 0 | 4 |
| `transports/nostr.md` | 70 | 50 | 0 | 18 | 0 | 138 |
| **Total** | **665** | **151** | **0** | **265** | **630** | **1711** |

### Properties by evidence class

365 properties: `model-checked-bounded` 332, `proved-under-assumptions`
21, `model-checked-liveness` 9, `ambiguity-probe` 2,
`reference-oracle-self-test` 1. By status: active 361, draft 4
(`P-REINIT-DEADLINE-01`, `P-REINIT-ATOMIC-01`, `P-REINIT-WELCOME-01`,
`P-AMB-REINIT-01`).

### Mutants

`spec/mutant-targets.yaml` registers 355 mutants; `CHECK-MUTATION-GATE`
passed on the clean-tree gates (all targeted mutants killed; typecheck-invalid
mutants are classified separately). 21 Tamarin mutants are registered and
checked by `CHECK-TAMARIN-MUTANTS`.

### Security claims by disposition

108 security claims: `tamarin` 27, `inherit-mls` 13, `out-of-scope` 68.
15 claims are registered in `spec/claims.yaml`.

### New findings and ambiguities

Both registered ambiguities (`AMB-PAYLOAD-01`, `AMB-REINIT-01`; two withdrawn
entries `AMB-FORK-01`, `AMB-TIP-01` keep their regression traces) remain
unresolved, and all four registered expected-falsified results
(`P-CONV-DEPTH-01`, `P-CONV-PART-01`, `P-AMB-PAYLOAD-01`,
`P-AMB-REINIT-01`) have self-contained notes under `reports/`. No note was
sent upstream and no selected reading was encoded.

### Skipped, inconclusive or not rerun

- Pin advance: not attempted (requires maintainer go-ahead).
- Linux toolchain manifest and cross-platform digest comparison: blocked
  offline, not performed.
- Release bundle signing: not performed (requires the maintainer key).
- Independent human review sign-off: not performed; all mappings
  `reviewed: false`.
- Upstream answers to the two ambiguities: not available; selected readings
  not encoded.
- Draft-document models: not added (maintainer has not requested them); the
  four draft properties remain draft.
- MDK adapter conformance: the standalone schema-2.0 adapter executes all 409
  obligation cases (409/409 matched, 0 divergences) but does not link
  MDK/OpenMLS crate internals; the 180 base corpus cases remain oracle-only.

## 6. Limits that remain

- The models are an interpretation of prose. Review reduces the risk of a
  wrong reading; it does not remove it.
- Bounded results hold within their bounds. Only inductive invariants and
  proofs are unbounded.
- Symbolic security proofs assume perfect cryptography. They say nothing
  about computational security, side channels or implementation bugs.
- Inherited MLS results hold only under the conditions of the cited analyses.
- Conformance results hold for the implementation versions tested.
- Out-of-scope obligations are unverified by definition; the count is part of
  the result.
