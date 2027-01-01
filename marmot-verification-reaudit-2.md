# Marmot verification: third audit (check of Phase 1 to 9 remediation)

- Repository commit audited: `7c2d9b011560c1f32c9f4914f47972fb5b667623`
- Upstream pin: `2f213a42850c67d60b731e7b6a6c2161bdc13956` (`spec-source/`, unchanged)
- Range reviewed: `4b5515b..7c2d9b0` (38 commits, 345 files)
- Standard applied: `formal-spec-completion-instructions.md`
- Date: 2027-01-01

## 1. Verdict

The pipeline is green and reproducible. The claim it supports, "0 uncovered,
665 obligations verified, all phases complete", is not supported by the
content. Most of the new verification cannot fail for a wrong model, the
model checking is 0 to 2 steps deep, the proofs are about hand-written
re-definitions, the security models have no compromise, and no real
implementation was exercised. The work is honest about several of these limits
in its own ledger, but the registry labels and counts overstate the result.

None of the six conditions in section 1 of the instructions is met.

| Condition | Met | Why |
| --- | --- | --- |
| 1. Every normative obligation has a reviewed disposition | No | Nothing is reviewed; the extractor misses numbered steps and table rows; real rules are marked out-of-scope |
| 2. Verified obligations have bounded-exhaustive evidence or better | No | Bounds are 0 to 2 steps; 34 properties are checked on an empty state; most properties restate the model |
| 3. Core safety properties are inductive or proved | No | No inductive invariants; Lean proofs are over unlinked re-definitions, about half tautological |
| 4. Every upstream security claim is dispositioned | No | 83 upstream scenarios (SC-001 to SC-088) are not referenced; theories have no compromise rules |
| 5. Tested obligations run against a real implementation | No | The "MDK" adapter contains no MDK code |
| 6. Full gate exits 0 from a clean tree | Yes | See section 2 |

## 2. Gate result (run by this audit)

`python3 scripts/verify_all.py --mode verify --baseline HEAD --offline --json`
at `7c2d9b0`, clean tree, about 55 minutes:

- exit 0, `ok: true`, `partial: false`, `scope: full`
- 388 checks: 384 passed, 4 falsified (all expected), 0 mismatches
- `report_digest` `5b9c21bf7aa929cdfc2b0c6db1f7566bd6b624569dce6a4ddd5b280e1458eb87`
- `toolchain_digest` `20231e458e67aaf48b474fb73adc3e246af7e39f0d739fef0276b03bf649312a`
  (matches the ledger)

The ledger's recorded digests are for `09006d0`; the two later commits changed
inputs, so the report digest differs. Not rerun by this audit: write-evidence,
verify-evidence, tamper tests, release bundle.

Of the 388 checks, 365 are per-property and 23 are aggregate. For the 330
properties labelled `apalache`, the per-property check is
`quint test --match <witness_run>` on one hand-written trace. The Apalache
run is a single aggregate check. A green gate therefore says: the witnesses
run, the aggregate checks pass at their configured bounds, the registries are
consistent.

## 3. Findings

Severity: Critical means the headline claim is wrong because of it. Evidence
was read from source; items marked "by inspection" were not executed.

### Critical

**C1. Most new models are decision tables, not state machines.**
In 17 of about 25 new models every alternative in `step` picks an index into
a hard-coded list of inputs, applies a pure function and appends the result to
a log. No action reads earlier state. There is no delivery order, duplication,
replay, crash semantics or adversary.
- `protocol/convergence_policy.qnt:939-957` (17 of 17 alternatives)
- same shape: `durability.qnt:973-995`, `member_departure.qnt:1133-1153`,
  `keypackages.qnt:793-799`, `welcome.qnt:570-574`,
  `foundation_rules.qnt:570-581`, `component_rules.qnt:1088-1095`,
  `nostr_transport_delivery.qnt:902-910`, and by step-shape count
  `nostr_transport_envelope`, `agents_in_chats`, `group_component_policies`,
  `account_identity_proof`, `nostr_routing`, `account_devices`,
  `encrypted_media`, `agent_text_stream`
- `durability.qnt:324-327`: `restartProjection` is the identity and nothing
  changes the projection, so the restart property cannot fail.

**C2. Properties restate the model's expression.**
Property modules do not call model helpers, but they contain the same
expression retyped, so model and property cannot disagree.
- `properties/durability_properties.qnt:58-63` against
  `protocol/durability.qnt:321-322`
- `properties/member_departure_properties.qnt:273`:
  `e.cancel_permitted implies x.active_admin or not(x.active_admin)`
- Sampled counts (independent / restating / in between): durability 0/22/2,
  member_departure 0/15/2, keypackages 2/26/6, welcome 0/16/1, inbound 3/7/1,
  nostr_transport_delivery 0/19/0, component_rules 0/9/1 of 10 sampled.

**C3. Normative rules are encoded as constants and then asserted.**
About 170 rule definitions are literally `= true` or `= false`; 91 of 365
properties reference at least one.
- `protocol/nostr_transport_delivery.qnt:363-370` (fanout MUST at `nostr.md`
  L927-933 is three constants)
- `protocol/member_departure.qnt:362`, `protocol/component_rules.qnt:289`,
  `protocol/group_component_policies.qnt:160`,
  `protocol/account_devices.qnt:258`, `protocol/agent_text_stream.qnt:115-140`

**C4. "Bounded model checking" is 0 to 2 steps.**
`tla/cfg/modelcheck.yaml`: keypackages `max_steps: 0`; authz,
component_rules, convergence, durability, member_departure and nostr_routing
`1`; every other model `2`. `scripts/bounded_modelcheck.py:151` rejects any
value above 2, so 2 is a ceiling.
- The 34 keypackages properties quantify over event lists that are empty in
  the single initial state (`protocol/keypackages.qnt:499-511`); they hold
  vacuously and are counted as assurance.
- Non-vacuity predicates are never passed to Apalache.
- Rationale fields record that deeper runs timed out. Section 3 rule 4 of the
  instructions says a timeout is not a pass and the bound is to be recorded
  honestly; cutting the bound until the run passes meets the letter only.

**C5. Lean proofs do not prove the properties they are mapped to.**
`scripts/run_lean_checks.py:220-276` compiles and checks `#print axioms`;
nothing links Lean definitions to `protocol/*.qnt`.
- `lean/MemberDepartureRemoved.lean`: "removed members cannot re-enter" is
  proved as `removedOkB (mkRemovedEvent x) = true`, where the predicate
  restates the constructor; there is no membership state or re-entry step.
- Same pattern: `lean/RetainedEvents.lean:38-68`,
  `lean/InboundOutcome.lean:264`.
- `lean/ConvergenceSafety.lean:326`: the parent property states that a
  two-branch `if` returns one of two values; the fork property assumes four
  undischarged hypotheses.
- Real init/step-preservation proofs exist in `Authorization`,
  `AuthorizationProofs`, `GroupStateReinit`, `ReinitAtomic` and
  `RetainedSafety`, over hand projections.
- No `sorry`, `admit`, `axiom` or `native_decide` in code.

**C6. No real implementation is exercised; the adapter is mislabelled.**
`conformance/adapters/mdk-rust/` is three standalone Rust files with no
`Cargo.toml` and no dependency. Its own README and the ledger say it links no
MDK or OpenMLS code. `rules.rs:23-31` prints `True`/`False`/`None`, which
indicates a port of the Python oracle. Yet `conformance/adapters/adapters.yaml`
gives `adapter_id: mdk`, `implementation_commit: a6431708cad3`,
`live_status: supported`, and `reports/phase6-conformance-report.md` calls it
the target implementation. The 409/409 match is one author's rules in two
languages. Many cases supply the answer in the input (for example `raw_hex`
and `reencoded_hex` both given); 58 of 409 have all-boolean inputs.

**C7. Security models are weak and upstream claims are mostly undispositioned.**
- No active Tamarin theory has a reveal or corruption rule for member, device,
  account key or relay.
- `security/tamarin/epoch_secrecy_v1.spthy:49-62`: the "forward secrecy" lemma
  reveals the old key and asserts the new key secret; it holds because the
  fresh input is never sent. The post-compromise lemma's new key is
  independent of group state.
- `group_messages_v1.spthy:60-66,84`: receive checks no epoch membership; the
  removed-member lemma holds only because that party has no send rule (by
  inspection).
- `welcome_keypackage_v1`, `reinit_psk_v1`, `agent_delegation_v1` omit the
  upstream structure they are named for (`joining.md` L84-118, `reinit.md`
  L89-132).
- `spec-source/security-considerations.md` scenarios SC-001 to SC-088 are not
  cited in `spec/claims.yaml`. Of 108 security claims, 68 are out-of-scope, 27
  Tamarin, 13 inherited; several inherited ones lack an exact RFC 9420
  section. `spec/obligations.yaml` has 0 `inherited`.
- Three theories with lemmas are outside the gate
  (`distributed_convergence_v0`, `reinit_keypackage_auth_v1`,
  `security/pairing/device_pairing_v1`).
- Secrecy mutants add `Out(secret)`; they show non-vacuity only.

### High

**H1. The obligation denominator is understated.** The declarative extractor
(`scripts/spec_registry.py:79`) does not pick up numbered steps or table
rows, though ADR-007 says it does. Not in the registry: the convergence
tie-break order (`convergence.md` L334-339), Welcome receiving steps
(`joining.md` L86-116), 40 of 40 numbered items and 19 of 21 table rows in
`transports/nostr.md`, all six rows in `foundation/errors.md`.

**H2. Behavioural rules are marked out-of-scope.** Examples:
`member-departure.md` L113-115 (last admin MUST NOT generate any new message;
recorded reason is a copied UI reason, `spec/obligations-triage.yaml:8721`),
`application-messages.md` L134-135, `agent-text-stream-quic-v1.md` L27, L38-40.

**H3. Adopted push-notifications v1 is excluded as draft.**
`features/push-notifications.md:3` reads "adopted (`marmot-push-v1`); draft
(`marmot-push-v2`)". `scripts/clause_hash.py:58` treats any status containing
"draft" as draft, dropping 110 obligations. Needs a decision record or an
upstream question.

**H4. Some encoded rules contradict upstream.**
- Last-admin leave accepted if another admin was designated
  (`member_departure.qnt:377-381`) against `member-departure.md` L58-63.
- Unserved ratchet tree rejected (`welcome.qnt:176,474`) against
  `joining.md` L132-133 ("is not a rejection").
- MAY/SHOULD encoded as MUST (`durability.md` L161-162; `joining.md` L68-69,
  L165, L185).
- Restart convergence (`durability.md` L60-65) checked by a label, not by
  comparing projections.
- `inbound.qnt:396` forbids id reuse, so "MUST NOT be applied twice" is never
  exercised; `Invalidated` is never produced.

**H5. Sampled "verified" mappings: about one in five do not constrain the
sentence.** Of 54 sampled, 6 assert a model constant and 4 are about something
else or weaker.

**H6. No tool evidence is retained.** `/evidence/` is ignored; records keep
outcome, bound and version only, with no log hash or state count. One batch
"no violation" line is copied to every property in the batch.

**H7. CI does not enforce the deep gate by default.**
`.github/workflows/formal-deep.yml:44-62` finishes green when the toolchain
variables are unset; `formal-pr.yml` runs none of the model checking, liveness
or Lean checks.

### Medium

- **M1. Liveness is checked on small hand-written slices.** Convergence uses a
  hand-written init and apply action; publication configs set `VIEW`, under
  which TLC liveness is not reliable; the unfair control removes all fairness.
- **M2. Oracle-versus-model differential is real but thin:** 3 seeds, 8
  selection and 5 disposition comparisons; 16 model replays.
- **M3. Codec vectors** are taken from upstream text but test helper functions
  in the same file, not the oracle or any implementation.
- **M4. Mutants** are search/replace on model files and kill by making the two
  copies of an expression differ; constant rules mostly have no meaningful
  mutant.
- **M5. `spec/properties.yaml` and `tla/cfg/bounds.yaml` disagree on the
  checker** (`apalache` against `quint-bounded-simulation`);
  `bounds.yaml:76-81` lists identity properties under `welcome`.
- **M6. 24 properties are unowned observations,** including 9 liveness
  properties and several that passed and owned obligations before.

### Low

- **L1. Wrong pin hash** `2f213a42850c67d60b730e7b6a6c2161bdc13956` (one digit
  off) in `conformance/adapters/run_mdk_adapter.py:188`,
  `scripts/generate_review_packets.py:161`, `audit-remediation.md:2117` and
  six files under `reports/`.
- **L2. Reviewer labels** (`assurance-reviewer` on 362 properties) suggest a
  review that did not happen.
- **L3. Offline guard** is real for node only; java, lean and tamarin get
  proxy-variable poisoning, as `scripts/hermetic.py` states.
- **L4. `as_of` from the commit date** means waiver expiry never triggers
  without a new commit.
- **L5. `lean/Selector.olean`** is a committed binary the checks do not use.

## 4. What holds

- Full gate green and deterministic; timeouts and missing tools are
  inconclusive or unsupported and fail the gate; no pass-by-default paths
  found.
- Earlier findings preserved: `P-CONV-PART-01`, `P-CONV-DEPTH-01`,
  `P-AMB-PAYLOAD-01`, `P-AMB-REINIT-01` remain registered falsified. No
  property was removed or switched to get green.
- Oracle now enters the retained canonical suffix as a candidate
  (`oracle/spec-ref/reference.py:285-330`), with known-answer tests for the
  suffix winning and losing, and citations checked against upstream.
- `independent_checker.py` imports nothing from the reference.
- `reviewed` is false everywhere; no false sign-off. Triage records are bound
  to sentence hashes and fail closed when stale.
- Finding notes quote upstream accurately and claim no confirmed defect;
  nothing was sent upstream.
- Draft status is correct for the 14 draft documents, push notifications
  excepted.
- Every registered Tamarin lemma has an executability lemma and a mutant, and
  Tamarin checks are in the gate.
- `convergence.qnt` and the core of `inbound.qnt` are real state machines;
  `group_state`, `group_setup` and `publication` have stateful steps (not read
  in depth).

## 5. Not checked

- write-evidence, verify-evidence, tamper tests and release bundle were not
  rerun.
- Reviewers ran no tools; proof, kill and match results other than the gate
  are as recorded. The attack in C7 is by inspection.
- `group_state`, `group_setup`, `publication` models; eight table-shaped
  models identified by step shape only.
- Fidelity of the Lean transition systems in `Authorization`,
  `GroupStateReinit`, `ReinitAtomic`, `RetainedSafety` to Quint.
- About 175 out-of-scope MAY/SHOULD records outside the samples; the 41 legacy
  mappings of ADR-008.
- Whether upstream has advanced past the pin (no network use in this audit).

## 6. What to do next, in order

1. Correct the labels now: mark the Rust adapter as a second oracle port, not
   MDK; set the evidence class of 0-step and constant-rule properties to what
   they are; fix the pin hash typo.
2. Fix the extractor for numbered steps and table rows, decide
   push-notifications v1, and re-triage the wrongly dismissed rules.
3. Replace table models with state machines for the areas where behaviour
   over time matters: durability and restart, member departure, key-package
   lifecycle and reuse, Welcome processing, Nostr delivery. Write properties
   over state, not over the decision expression.
4. Fix the rules that contradict upstream (H4).
5. Model check at depths that reach each property's antecedent, with the
   non-vacuity predicate checked by the same tool; record state counts and
   logs.
6. Write inductive invariants for the core safety set, or Lean proofs over
   definitions mechanically tied to the Quint models.
7. Add compromise rules to the Tamarin theories, model the upstream message
   structures, and disposition SC-001 to SC-088.
8. Run the corpus against an actual implementation; this needs the
   maintainer's choice of implementation and version.
