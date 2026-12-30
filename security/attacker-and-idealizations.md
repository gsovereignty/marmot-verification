# Attacker model and idealizations — HISTORICAL / NON-ASSURANCE RECORD

> **Status note (2026-12-31 remediation).** This record belongs to the legacy v1
> security milestone. Legacy claims `C-SEC-01/02/03` and `C-LEAN-01..03` are now
> `status: deprecated` (0 active) in `claims/claims/*.yaml`; their legacy `evidence/`
> paths are gitignored and absent in clean checkouts. `C-SEC-01` is draft/non-normative
> because `spec-source/features/device-pairing.md` is `Status: draft` and fully
> uncovered. Tamarin and Lean results are manual, out-of-band artifacts outside
> `verify_all.py` and do not count as active assurance; the descriptions below remain
> as historical attacker/idealization documentation, not current proof claims.

Date: 2026-12-30 (UTC). Scope: the three Tamarin theories under `security/`. This record is part of T5.1 and the D11 criterion 5 evidence. It states exactly what each symbolic theory assumes, what it proves, and what it does not establish. Symbolic machine-checked results are `proved-under-assumptions` only; they never imply computational, post-quantum or metadata-privacy security.

## Global symbolic/computational boundary

- All Tamarin theories use a symbolic (Dolev-Yao or scoped restricted) attacker with ideal cryptographic functions (signatures, hashing, KDF/AEAD abstractions). No computational or post-quantum reduction is attempted (`C-CRYPTO-01` remains uncovered; A1/A2 are inherited assumptions).
- Ideal signatures/hashes/code comparison are not computational unforgeability/indistinguishability proofs; collisions, guessing, side channels, implementation bugs and hardware compromises are outside the theories.
- No theory models Rust/OpenMLS/MLS byte-level internals, storage, SQLite, timers, crashes, Move semantics or metadata observability. Those boundaries connect to the abstract contracts and bounded TLA+ models, not to a refinement proof.
- G7 metadata privacy/anonymity/traffic-analysis resistance/linkability is explicitly **not verified** (`C-PRIV-01` uncovered). ProVerif is not used (optional and unbudgeted; no complementary symbolic claim was approved via ADR).
- A1 (MLS/cryptographic primitives), A2 (randomness/key custody/deletion), A3 (account signatures) remain assumptions. No theory discharges SC-046/047/048/050/055 (all remain `External assumption`).

## Theory 1: `security/pairing/device_pairing_v1.spthy` (C-SEC-01)

Retained verbatim from MDK at pinned correspondence `ef619c9b5b2e31cc69f7effdcffc877fa16f5a4d`.

| Aspect | Record |
| --- | --- |
| Attacker | Fully adversarial network, including the account-key holder. Honest device-local ephemeral keys, KeyPackage `init_key`s, MLS signing keys and the founder-originated account ML-DSA-44 PQ seed are not compromised. |
| Idealizations | `CodeCompare` checks equality of independently derived SAS terms, idealizing the 42-bit SAS: guessing, collisions and careless user approvals are excluded. Signatures/hashing/asymmetric encryption/KDF/MAC are ideal symbolic functions. |
| Modeled properties | SAS confirmation order and GroupId/Welcome-signer authentication; indirect MLS `KeyPackageRef` binding via HPKE-sealed `joiner_secret` -> `confirmation_tag` -> `GroupInfo` signature (instead of GroupInfo signing ref); `marmot#521` device-roster key binding at Welcome admission (slot, ref, leaf signing key); `marmot#565` 0x0020 link-profile enforcement (device-group GroupContext requires 0x8011 and 0x800d; missing-profile Welcomes rejected without consuming expectation or ReservedKeyPackage); D41 cross-group KeyPackage reservation (reserved until withdrawn); withdrawal before admission and Device-Group Move pairing across groups; kind 478 account PQ seed handoff (linked_by sender authentication, leaf 0x8011 `pq_pk` verification, seed confidentiality inside the PQ device group). |
| Lemmas/results | 21/21 lemmas verified in 1 Tamarin task (193.5s), including `pairing_successful_link_and_welcome`, `pairing_distinct_honest_approvers_share_a_group`, `pairing_confirmed_group_and_sender_agree`, `pairing_new_confirmation_follows_existing_confirmation`, `pairing_welcome_sender_matches_confirmation`, `pairing_welcome_requires_authenticated_existing_link`, `pairing_welcome_indirect_kp_binding`, `pairing_welcome_binds_roster_key`, `pairing_welcome_requires_pq_link_profile`, `pairing_pq_seed_requires_authenticated_linker`, `pairing_pq_seed_secret`, `pairing_d41_reserved_kp_blocks_other_group`, `pairing_withdrawn_link_rejects_welcome`, plus reachability/sensitivity lemmas. Full list in `evidence/C-SEC-01/run-2026-12-30/tamarin-summary.json`. |
| Explicit exclusions | Timers, deadlines, crashes, quarantine, durable cancel markers, `SEED_HOLD_SECS` finite-hold release, roster admission policy, and MLS crypto internals belong to MDK `DeviceLinking.tla` and Rust tests (implementation-side); no Rust refinement; no 42-bit SAS guessing quantification. |
| Mapping | Claim C-SEC-01; threat refs G2/T3/T4/SC-002/SC-066; assumptions A1/A2/A3; contracts authentication/randomness. Support for SC-002/SC-066 does not change their `Unverified` baseline status because no P5.3 SC-status PR was approved/merged. |
| Mutation controls | The retained MDK pairing harness (`mdk/formal/pairing/verify_pairing.py`) was re-run locally on 2026-12-30 against the identical theory hash: baseline 21/21 lemmas verified (188.2s), and **12 unique mutations produced 13/13 falsified targeted lemmas (all killed, no timeouts)**. Evidence: `evidence/C-SEC-01/mutants/20261230T064521.110375Z/report.json` and normalized `evidence/C-SEC-01/mutants/summary.json`. |
| Evidence | `evidence/C-SEC-01/run-2026-12-30/manifest.json`, `tamarin-summary.json`, `chunk-00.log`; mutation controls `evidence/C-SEC-01/mutants/summary.json` and per-control logs under `evidence/C-SEC-01/mutants/20261230T064521.110375Z/`; theory hash `19510b4dda5e8b1e4bf78872460a90785d1df282c0c6ce03325ee92c514c5a7b`. |

## Theory 2: `security/tamarin/distributed_convergence_v0.spthy` (C-SEC-02)

Retained/refreshed from MDK at pinned correspondence `e9ff4bf6f907740a88a1ffede141ae50101fbbe2` (closed-fixture rule-composition model).

| Aspect | Record |
| --- | --- |
| Attacker | **Zero network adversary**: the theory has zero `In`/`Out` rules and starts at the engine convergence boundary. Instead it checks deterministic rule composition over 24 bounded closed scenarios (17 hand-written + 7 generated from `policy_cases.json`). This is a scenario-composition policy check, not an adversarial protocol proof. |
| Idealizations / bounds | Candidates, scores, eligibility, quorum and retained anchors are supplied by scenario initializers. Scores use bounded symbolic classes: `dN` (commit/effective depth), `wN` (app-witness score), `qyes/qno` (witness quorum), `p0/p1` (commit priority, lower wins), `cHEX` (authenticated committer rank, lower wins), `g00/gff` (digest rank, lower wins final ties). Branch eligibility/ordering facts are scenario-local; retained-anchor availability is a separate lifecycle gate. |
| Lemmas/results | 74/74 lemmas verified across 10 independent Tamarin tasks (156.8s), including `same_input_set_converges`, `selected_branches_are_eligible`, `applied_branch_requires_prior_selection`, `accepted_app_output_requires_applied_branch`, `losing_app_invalidation_requires_applied_different_branch`, `invalidated_apps_are_never_application_visible`, `accepted_app_output_once_per_client_app`, `delivery_reordered_clients_select_same_branch`, `welcome_acceptance_requires_matching_commit_context`, `retained_anchor_replay_requires_available_anchor_and_policy`, `beyond_anchor_invalidated_commits_are_never_selected`, `stale_branches_are_never_selected`, `settled_publish_requires_lifecycle_stable_state`, `three_branch_selection_requires_dominance`, `late_withheld_rejection_requires_publish_after_anchor_and_stale`, and executable scenario cases. Full list in `evidence/C-SEC-02/run-2026-12-30/tamarin-summary.json`. |
| Explicit exclusions | No network adversary; no MLS/crypto/OpenMLS/wire-level modeling; no signatures/encryption validation; no timers, crashes, Move semantics or Rust refinement; no unbounded convergence proof (the unbounded selector/confluence properties are covered separately by bounded TLA+ and Lean targets C-LEAN-01/02). |
| Mapping | Claim C-SEC-02; threat refs G4/T2/SC-016/SC-061; assumptions A1/A4/A5; contracts mls-operations/clocks. Supports convergence reasoning without upgrading SC statuses. |
| Mutation controls | 1 local control `MUT-TAMARIN-CONV-SPOOF-OUTPUT` (emits `AcceptedAppOutput` without applied branch/decryption binding), target lemma `accepted_app_output_requires_applied_branch`: **falsified/found trace (5 steps)**, result killed; `evidence/C-SEC-02/mutants/summary.json`. |
| Evidence | `evidence/C-SEC-02/run-2026-12-30/manifest.json`, `tamarin-summary.json`, `chunk-00..09.log`; mutation logs under `security/tamarin/mutants/` and `evidence/C-SEC-02/mutants/`; theory hash `485e3e97a68c4b7d56eb19c0ef4b448bec505eedcaeb1e2b2dec543d64bc58c3`. |

## Theory 3: `security/tamarin/reinit_keypackage_auth_v1.spthy` (C-SEC-03, draft boundary)

New expanded symbolic model drafted locally under the draft ReInit boundary; it does not replace or retire either existing MDK theory.

| Aspect | Record |
| --- | --- |
| Attacker | Dolev-Yao symbolic attacker with ideal signatures/hashing. |
| Idealizations | Ideal signatures, KDF/authenticated-encryption abstractions; draft ReInit semantics only; no MLS/OpenMLS internals, timers, crashes or Rust refinement. |
| Modeled properties | KeyPackage publication authentication; ReInit creator-commit binding; offer/PSK creation and creator-authenticated acceptance; rejection of pq->classical downgrade; ReInit Welcome and offer accepted at most once; executable draft path. |
| Lemmas/results | 8/8 lemmas verified in 1 task (4.0s): `keypackage_accept_requires_authentic_publication`, `reinit_accept_requires_creator_commit`, `reinit_accept_no_downgrade`, `offer_accept_requires_creator_offer`, `psk_accept_requires_creator_psk`, `reinit_welcome_accepted_at_most_once`, `reinit_offer_accepted_at_most_once`, `draft_reinit_executable`. |
| Explicit exclusions / non-claim | **No PSK/key secrecy or computational claim** in v1; secret erasure at storage level is not proved; draft semantics require protocol adoption/re-review before any active guarantee. `C-SEC-03` is `proposed` and `needs_reverification: true`. |
| Mapping | Draft claim C-SEC-03; threat refs G2/G3/T4/SC-087/SC-088; assumptions A1/A2/A3; contracts authentication/mls-operations. Supports draft SC-087/SC-088 mapping without status change. |
| Mutation controls | 5/5 local controls falsified targeted lemmas (all killed): `MUT-TAMARIN-KP-NO-VERIFY`, `MUT-TAMARIN-REINIT-NO-COMMIT-VERIFY`, `MUT-TAMARIN-REINIT-NO-OFFER-BINDING`, `MUT-TAMARIN-REINIT-DOWNGRADE`, `MUT-TAMARIN-REINIT-DUP-WELCOME`; `evidence/C-SEC-03/mutants/summary.json`. |
| Evidence | `evidence/C-SEC-03/run-2026-12-30/manifest.json`, `tamarin-summary.json`, `chunk-00.log`; theory hash `ed665a1e3e7ca04c732bb48538757571ff0580b5114c44f097f096e9ae2c90fd`. |

## Gap and limitation register

| Gap / limitation | Where recorded | Impact on claims |
| --- | --- | --- |
| Pairing mutation campaign (resolved locally 2026-12-30) | This file, `security-report.md`, `evidence/C-SEC-01/mutants/summary.json` | Harness re-run passed: baseline 21/21 verified; 13/13 controls falsified targeted lemmas (12 unique mutations, no timeouts); C-SEC-01 remains `proved-under-assumptions` (mutation control does not change class). |
| Convergence theory is zero-network-adversary scenario composition, not adversarial protocol proof | This file, C-SEC-02 assumptions | Bounded symbolic result only; network/MLS/wire/crypto/OpenMLS/Rust behavior out of scope. |
| ReInit/KeyPackage theory is draft and claims no PSK/key secrecy | This file, C-SEC-03 proposed/blocked; draft-features | Draft-only; no active guarantee; no secret-erasure/computational claim. |
| Ideal signatures/hashes/code comparison; no 42-bit SAS guessing quantification; no timers/crashes/Move/Rust refinement | Theory headers and table rows | Symbolic vs computational boundary explicit; A1/A2 not discharged. |
| No computational or post-quantum proof | `C-CRYPTO-01` uncovered; P5.6 trigger criteria in assumptions.yaml | SC-046/047/048/050/055 remain `External assumption`; G1 not verified. |
| No metadata-privacy/anonymity/traffic-analysis proof | `C-PRIV-01` uncovered; ADR-002 residual metadata limits | G7 explicitly not verified; trace conformance is not privacy proof. |
| ProVerif not attempted | This file; plan says optional/unbudgeted | No complementary symbolic claim; no silent downgrade of existing Tamarin results. |
| MDK/OpenMLS/Rust refinement and Move semantics absent | This file; contracts; import matrix | No implementation correctness/refinement claim. |