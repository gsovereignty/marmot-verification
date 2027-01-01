# Attacker model and idealizations

Status: active Phase 5 symbolic security record. The active Tamarin theories, property lemmas,
paired executability witnesses, and killing mutants are registered in `spec/tamarin.yaml` and
checked by `CHECK-TAMARIN` (`scripts/run_tamarin_checks.py`) and `CHECK-TAMARIN-MUTANTS`
(`scripts/run_tamarin_mutation_controls.py`) inside `verify_all.py`. Upstream security statements
and their dispositions are recorded in `spec/claims.yaml` under `security_claims`.

The legacy v1 record at the bottom of this file is retained for history only. Its legacy
`C-SEC-01/02/03` claims are deprecated, its old evidence paths were never part of the active
`verify_all.py` bundle, and its old theories (`security/pairing/device_pairing_v1.spthy`,
`security/tamarin/distributed_convergence_v0.spthy`,
`security/tamarin/reinit_keypackage_auth_v1.spthy` and `MUT-TAMARIN-*` mutants) are not active
Phase 5 evidence.

## Upstream attacker model and trust boundaries

Source: `spec-source/security-considerations.md` "Actors and trust boundaries" (L43-56) and
"Assumptions" A1-A8 (L62-64 and following). No actor is strengthened or removed below; the table
states what the symbolic theories and Phase 4 executable properties actually cover.

| Upstream actor / boundary | Capabilities in the spec | Treatment in active Phase 5 evidence |
| --- | --- | --- |
| Network observer or active attacker | Observes traffic and may delay, partition, replay, inject or suppress it; colluding observation points. | Modelled as the Dolev-Yao network attacker in all seven active Tamarin theories (`In`/`Out` with ideal cryptography). Replay/order/deferred-input behavior also checked by Phase 4 transport properties (`P-NOSTR-*`, convergence properties). |
| Relay or discovery provider | Can serve stale/incomplete/reordered/duplicated/hostile objects, discard accepted bytes, censor, correlate. | Network-level injection/suppression is within the Dolev-Yao attacker; relay availability, equivocation, completeness, dedup and metadata limits are outside the symbolic theories and are reported honestly as out-of-scope or bounded Phase 4 properties. |
| Outsider | Can discover public coordinates, submit transport objects/invitations, cause validation work. | Treated as the network attacker. Resource exhaustion/rate limits and trial-decryption cost are outside the symbolic models (Phase 4 properties track candidate-set confinement only). |
| Current member | Knows its group secrets/plaintext, may disclose them, issue permitted operations, withhold or compete with input. | App/agent/content models allow a current member to send and disclose its own view; confidentiality is proved against non-members/network attacker, not against current members. Agent local-policy model permits any member to send arbitrary requests and checks the owner/agent rights rule. Disclosing group secrets is accepted and outside scope. |
| Active administrator | May exercise harmful but authorized membership/policy changes. | Admin authority and resulting-state invariants are Phase 4 state properties/conformance, not symbolic cryptographic lemmas; no Tamarin claim prevents authorized harmful changes. |
| Former member | Retains copied plaintext, old keys, files and external credentials. | Removal transition lemma `T-GM-REMOVED` proves a removed member cannot authenticate in the new epoch; retained copies, old plaintext and external service access are outside symbolic scope. |
| Compromised device | Exposes private state and current protocol authority; continued compromise differs from past compromise plus recovery. | `T-EPOCH-PCS` models compromise of an epoch state followed by an honest update and proves later-epoch secrecy symbolically. Endpoint compromise of arbitrary storage/plaintext and recovery outside the modelled update are outside scope; A2 still requires honest erasure/custody. |
| Compromised account key | Can authorize new account-to-leaf proofs and published KeyPackages; signature does not prove device user-approval. | `T-AUTHZ-UNFORG`/`T-AUTHZ-ENABLED` assume account signing keys are not compromised; a compromised key can produce valid proofs, which is accepted and outside the unforgeability claim. Device pairing models an attacker holding the account key as able to read/drop/inject pairing messages but not to authenticate a device without the compared SAS code. |
| Blob, broker, notification or endpoint service | Controls delivery/storage/dispatch, sees service metadata, may attack clients. | Outside the ML/S/Marmot symbolic models. Media/transport validation and metadata limits are Phase 4 properties and explicit out-of-scope claims; local destination policy is A8/Phase 6. |
| Local host and application | Controls presentation, key custody, network policy, recovery and effective observation. | Outside the symbolic models (A2/A8). Tamarin assumes honest local state and ideal random generation/erasure only where modelled; no OS, storage, side-channel or implementation proof is claimed. |

Assumptions A1-A8 are not discharged by this repository: A1 (inherited MLS/cryptographic
security) and A2 (randomness/key custody/erasure) underpin all symbolic proofs; A3 (account
signatures authorize the account key, not user intent) is reflected in the authz/pairing
dispositions; A4-A7 concern convergence/durability/transport and are Phase 4 assumptions; A8 is
local policy. In particular, no computational, post-quantum or metadata-privacy security is
proved here.

## Global symbolic and computational boundary

- All active Tamarin theories are Dolev-Yao symbolic models with ideal signing, hashing,
  symmetric/asymmetric encryption and Diffie-Hellman as declared per theory. Symbolic
  `proved-under-assumptions`-grade results do not imply computational or post-quantum security.
- Every active all-traces property lemma is proven unbounded (`property_options: []` for every
  theory). Each property lemma is paired with one or more `exists-trace` executability lemmas
  proven on the same theory; the pairing theory's executability witness search uses
  `--bound=20` (minimal witness 17 steps) while its four property lemmas remain unbounded.
- Every property lemma has a registered killing mutant under `security/tamarin/mutants/`.
  `CHECK-TAMARIN-MUTANTS` requires each mutant's target lemma to be falsified with rc 0,
  wellformedness success, no warnings and no timeout.
- The symbolic attacker controls network messages and may hold account/device roles as described
  per theory. Idealizations exclude computational guessing (including the pairing 2^42 SAS
  guessing bound), hash collisions, timing/side channels, crashes, storage, timers, wire parsing,
  implementation bugs, Raft/MLS tree internals and Rust/OpenMLS refinement. Those are covered only
  where an explicit Phase 4 bounded property or conformance check exists, or are recorded as
  out-of-scope.
- No Tamarin theory models metadata privacy, traffic analysis, anonymity or linkability (G7).
  No computational or post-quantum security claim is made (G1's computational layer rests on A1).
- Phase 5 proves symbolic security shapes only. Real implementation conformance is Phase 6 and is
  not yet available in this record.

## Active Tamarin theories (registered in `spec/tamarin.yaml`)

| Theory | Property lemmas (all-traces, unbounded) | Paired executability witnesses | Killing mutants | Notes / exclusions |
| --- | --- | --- | --- | --- |
| `security/tamarin/group_messages_v1.spthy` | 3 | 3 (`group_message_executable`, `app_confidentiality_executable`, `removal_transition_executable`) | 3 | Ideal signatures/hash/symmetric encryption; epoch-scoped keys abstract MLS tree mechanics. Proves current-member app auth, non-member confidentiality, removed-member rejection. |
| `security/tamarin/epoch_secrecy_v1.spthy` | 2 | 2 (`forward_secrecy_executable`, `pcs_executable`) | 2 | Ideal hashing/signing ratchet abstraction; proves forward secrecy after advance and post-compromise secrecy after an honest update. Endpoint compromise/erasure outside update not modelled. |
| `security/tamarin/welcome_keypackage_v1.spthy` | 4 | 3 (`keypackage_accept_executable`, `welcome_accept_executable`, `welcome_accept_after_publish_executable`) | 4 | Ideal signing/hash/public-key encryption; proves KeyPackage authenticity/non-reuse, Welcome confidentiality and intended joiner/inviter binding. First-contact group continuity not proved. |
| `security/tamarin/reinit_psk_v1.spthy` | 3 | 2 (`reinit_psk_executable`, `reinit_new_group_key_executable`) | 3 | Draft scope; ideal hash/sign/symmetric encryption over one survivor and honest primary creator. Proves PSK/new Epoch-1 key secrecy and predecessor binding; admin/leaf-proof/anti-downgrade/receiver-state/timers are not in this theory. |
| `security/tamarin/authorization_proof_v1.spthy` | 2 | 2 (`authorization_proof_accept_executable`, `authorization_proof_enabled_class_executable`) | 2 | Ideal account signatures over v2/v3 classical proof production/acceptance; proves unforgeability and enabled-class requirement. Account-key custody, proof encoding details/external signer/clocks are outside. |
| `security/tamarin/agent_delegation_v1.spthy` | 3 | 3 (`agent_action_executable`, `listed_agent_action_executable`, `agent_delegation_executable`) | 3 | Symbolic local-policy model assuming MLS request authentication; proves owner-granted right enforcement, owner listing for other agents, and one-hop delegation not exceeding delegator rights. Computational enforcement/UI/other-member verification not claimed. |
| `security/tamarin/pairing_security_v1.spthy` | 4 | 2 (`pairing_handshake_executable`, `pairing_secret_compared_executable`) with `--bound=20` | 4 | Draft scope; ideal DH/hash/signatures; proves mutual confirmation authentication, shared secret secrecy and neutral-DH rejection. Honest code comparison assumed; 2^42 guessing, timers, cancellation, competing requests, storage erasure and NIP-59 delivery outside. |

Totals: 21 all-traces property lemmas, 17 executability lemmas (2 shared witnesses), 21 killing
mutants across 7 theories. `spec/claims.yaml` disposes 108 security claims: 27 `tamarin`,
13 `inherit-mls`, 68 `out-of-scope` (57 active, 18 draft, 33 proposed by upstream document
status). Counts are derived from the registry at report generation.

### Per-theory attacker and idealization summary

- **`group_messages_v1`** — Attacker: Dolev-Yao network attacker plus current-member and removed-member roles that may send and observe messages. Idealization: ideal signatures/hashing/symmetric encryption, epoch-scoped keys abstracting MLS tree/ratchet mechanics; no computational crypto, metadata or implementation model.
- **`epoch_secrecy_v1`** — Attacker: network attacker that may learn an old-epoch state or compromise a current epoch state and observe later traffic. Idealization: ideal hash/signature ratchet derivation; recovery modelled as an honest update rule; endpoint compromise outside the update, storage erasure and timers are excluded.
- **`welcome_keypackage_v1`** — Attacker: network attacker controlling Welcome/KeyPackage delivery with arbitrary (re)delivery, plus outsider/forger without honest keys. Idealization: ideal signing/hashing/public-key encryption and single-use KeyPackage state; first-contact group continuity, computational HPKE/PQ and status/roster policy are excluded.
- **`reinit_psk_v1`** — Attacker: draft-scope network attacker observing/suppressing ReInit traffic. Idealization: ideal hash/sign/symmetric encryption with one surviving member and an honest primary creator; admin policy, leaf proofs, anti-downgrade, receiver state machine, timers and offline erasure are excluded.
- **`authorization_proof_v1`** — Attacker: network/forgery attacker without honest account signing keys, plus requests presenting disabled proof classes. Idealization: ideal account signatures over exact proof bytes; compromised account keys, proof serialization edge cases, external signers and clocks are excluded.
- **`agent_delegation_v1`** — Attacker: any group member (person or agent) sending arbitrary requests; MLS author authentication is assumed from `T-GM-AUTH`. Idealization: symbolic local policy with fixed person/agent classes, ideal one-hop delegation; computational enforcement, UI, timers and other-member verification are excluded.
- **`pairing_security_v1`** — Attacker: network attacker and account-key holder able to read/drop/replay/inject and answer as either role, but unable to authenticate a device without the compared SAS code. Idealization: ideal DH/hash/signatures and honest code comparison; 2^42 guessing, careless approval, timers, cancellation, competing requests, rate limits, storage erasure and NIP-59 delivery are excluded.

### Registered property lemmas

| Lemma ID | Theory | Lemma | Claim disposition |
| --- | --- | --- | --- |
| T-GM-AUTH | group_messages_v1 | `app_message_auth_to_current_member` | Symbolic authentication of app sender in current epoch. |
| T-GM-CONF | group_messages_v1 | `app_message_confidentiality` | Payload not known to network attacker/non-members. |
| T-GM-REMOVED | group_messages_v1 | `removed_member_cannot_authenticate` | Removed member cannot authenticate after epoch advance. |
| T-EPOCH-FS | epoch_secrecy_v1 | `forward_secrecy_after_advance` | Old-epoch exposure does not reveal next epoch secret. |
| T-EPOCH-PCS | epoch_secrecy_v1 | `post_compromise_epoch_secrecy` | Honest update after compromise restores later-epoch secrecy. |
| T-WELCOME-KP-AUTH | welcome_keypackage_v1 | `keypackage_authenticity` | Accepted KeyPackage authenticates publishing account. |
| T-WELCOME-BIND | welcome_keypackage_v1 | `welcome_binds_intended_joiner_and_inviter` | Accepted Welcome binds intended joiner and inviter. |
| T-WELCOME-CONF | welcome_keypackage_v1 | `welcome_confidentiality` | Welcome secrets unknown to network attacker. |
| T-WELCOME-NONREUSE | welcome_keypackage_v1 | `keypackage_non_reuse` | Consumed KeyPackage cannot accept a second Welcome. |
| T-REINIT-PSK | reinit_psk_v1 | `reinit_psk_secrecy` | Resumption PSK unknown to network attacker (draft). |
| T-REINIT-NEWKEY | reinit_psk_v1 | `reinit_new_group_key_secrecy` | New group Epoch-1 key unknown (draft). |
| T-REINIT-BIND | reinit_psk_v1 | `reinit_binds_new_group_to_predecessor` | New group bound to predecessor and creator commit (draft). |
| T-AUTHZ-UNFORG | authorization_proof_v1 | `authorization_proof_unforgeable` | Proof acceptance requires account signature over exact proof. |
| T-AUTHZ-ENABLED | authorization_proof_v1 | `authorization_proof_requires_enabled_class` | Proof class must be enabled for the account. |
| T-AGENT-ACTS | agent_delegation_v1 | `agent_acts_only_with_owner_granted_right` | Agent actions require owner-granted right. |
| T-AGENT-LISTED | agent_delegation_v1 | `listed_agent_request_requires_listing_and_right` | Other-agent class requires owner listing plus right. |
| T-AGENT-DELEG | agent_delegation_v1 | `agent_delegation_cannot_exceed_delegator_rights` | Delegator must hold the exact right delegated. |
| T-PAIR-NEW-AUTH | pairing_security_v1 | `pairing_new_authenticates_existing` | New device verification implies existing device sent confirmation (draft). |
| T-PAIR-EXISTING-AUTH | pairing_security_v1 | `pairing_existing_authenticates_new` | Existing device link implies new device sent confirmation (draft). |
| T-PAIR-SECRECY | pairing_security_v1 | `pairing_shared_secret_secrecy` | SAS shared secret unknown to network/account attacker (draft). |
| T-PAIR-NEUTRAL | pairing_security_v1 | `pairing_rejects_neutral_shared_secret` | Neutral DH secret rejected (draft). |

### Claim disposition categories

- `tamarin`: symbolic lemma(s) above with paired executability and killing mutant; active claims are
  backed by the active `CHECK-TAMARIN`/`CHECK-TAMARIN-MUTANTS` checks, draft claims by the same
  checks but remain draft status.
- `inherit-mls`: relies on RFC 9420 MLS/cryptographic security under A1/A2 (for example group
  CGKA, encrypted-media exporter/AEAD, Nostr outer encryption/degradation boundaries) and lists
  the Phase 4 properties checking the Marmot-specific derivation/validation/state rules. This is
  an inherited assumption, not a computational proof.
- `out-of-scope`: accepted design limits (metadata, DoS, 2^42 pairing guessing, agent identity
  limits, PQ/HNDL rationale, probabilistic nonce bounds) or protocol-state/format rules checked by
  named Phase 4 properties. Each claim records a reason and supporting properties where applicable.

## Active controls and verification entry points

- `python3 scripts/run_tamarin_checks.py --json`: static registry validation, all-traces property
  proofs and paired exists-trace witnesses; fails on warnings, incomplete analyses, timeouts,
  missing summaries, unregistered lemmas or unbounded options on properties.
- `python3 scripts/run_tamarin_mutation_controls.py --json --jobs 4`: every registered mutant must
  falsify its target all-traces lemma; survivor/timeout fails closed.
- `python3 scripts/property_checks.py --json`: static upstream citation/status/disposition and
  registry bidirectional validation for `spec/claims.yaml#security_claims`.
- `python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`: includes both
  checks in the evidence bundle; `scripts/validate_evidence.py` re-validates manifest details,
  executable witnesses, mutant kills and report security-claim evidence.

## Honest gaps and limitations

| Gap / limitation | Where recorded | Impact |
| --- | --- | --- |
| No computational or post-quantum proof | `security-considerations.md` A1/A2, PQ section; `SEC-SC-PQ-SUITE`, `SEC-NOSTR-PQ-*` out-of-scope claims | Computational/PQ security is inherited design rationale, never established by symbolic Tamarin. |
| No metadata-privacy/anonymity/traffic-analysis proof | `SEC-SC-G7-METADATA`, `SEC-NOSTR-METADATA-*`, `SEC-PAIR-METADATA` out-of-scope; G7 limit | Metadata exposure is documented as accepted residual risk; not verified. |
| Qualitative symbolic idealizations | Theory headers and scope notes | Ideal crypto, no collisions/timing/side channels/crashes/storage/Rust refinement. |
| Draft ReInit and device-pairing claims | `SEC-REINIT-*` and `SEC-PAIR-*` status `draft`; `spec-source` status draft | Draft-scope symbolic evidence only; not active normative assurance. |
| Agent identity and local enforcement limits | `SEC-AGENTS-NO-IDENTITY`, `SEC-AGENTS-DELEGATION`, `SEC-AGENTS-SECRET-ANSWERS` | Only MLS author authentication and local rights policy are modelled; no identity proof or computational enforcement. |
| 2^42 pairing guessing / careless approval / DoS | `SEC-PAIR-GUESS`, `SEC-PAIR-DOS` out-of-scope | Accepted design limits; not quantified by symbolic proofs. |
| Real implementation conformance | Phase 6 pending; `conformance` adapters reflect Phase 4 corpus/oracle only | No live MDK/Android/iOS/TypeScript implementation exercised or proved equivalent yet. |
| Legacy theories and evidence paths | Historical section below | Not active evidence and not counted by `verify_all.py`. |

## Historical legacy record (deprecated, not active assurance)

Date: 2026-12-30 (UTC). Scope: the three Tamarin theories under `security/`. This record is part of T5.1 and the D11 criterion 5 evidence. It states exactly what each symbolic theory assumes, what it proves, and what it does not establish. Symbolic machine-checked results are `proved-under-assumptions` only; they never imply computational, post-quantum or metadata-privacy security.

### Global symbolic/computational boundary

- All Tamarin theories use a symbolic (Dolev-Yao or scoped restricted) attacker with ideal cryptographic functions (signatures, hashing, KDF/AEAD abstractions). No computational or post-quantum reduction is attempted (`C-CRYPTO-01` remains uncovered; A1/A2 are inherited assumptions).
- Ideal signatures/hashes/code comparison are not computational unforgeability/indistinguishability proofs; collisions, guessing, side channels, implementation bugs and hardware compromises are outside the theories.
- No theory models Rust/OpenMLS/MLS byte-level internals, storage, SQLite, timers, crashes, Move semantics or metadata observability. Those boundaries connect to the abstract contracts and bounded TLA+ models, not to a refinement proof.
- G7 metadata privacy/anonymity/traffic-analysis resistance/linkability is explicitly **not verified** (`C-PRIV-01` uncovered). ProVerif is not used (optional and unbudgeted; no complementary symbolic claim was approved via ADR).
- A1 (MLS/cryptographic primitives), A2 (randomness/key custody/deletion), A3 (account signatures) remain assumptions. No theory discharges SC-046/047/048/050/055 (all remain `External assumption`).

### Theory 1: `security/pairing/device_pairing_v1.spthy` (C-SEC-01)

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

### Theory 2: `security/tamarin/distributed_convergence_v0.spthy` (C-SEC-02)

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

### Theory 3: `security/tamarin/reinit_keypackage_auth_v1.spthy` (C-SEC-03, draft boundary)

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

### Gap and limitation register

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
