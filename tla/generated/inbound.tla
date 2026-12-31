-------------------------------- MODULE inbound --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }));
*)
IdentityChoices ==
  <<
    [carried_bytes |-> 42,
      receive_order |-> 1,
      transport_source |-> 1,
      subscription_id |-> 1,
      storage_id |-> 1,
      basis |-> "protocol_bytes"], [carried_bytes |-> 42,
      receive_order |-> 9,
      transport_source |-> 7,
      subscription_id |-> 5,
      storage_id |-> 3,
      basis |-> "protocol_bytes"], [carried_bytes |-> 42,
      receive_order |-> 2,
      transport_source |-> 8,
      subscription_id |-> 6,
      storage_id |-> 4,
      basis |-> "stable_message_id"], [carried_bytes |-> 42,
      receive_order |-> 1,
      transport_source |-> 1,
      subscription_id |-> 1,
      storage_id |-> 1,
      basis |-> "receive_order"], [carried_bytes |-> 42,
      receive_order |-> 9,
      transport_source |-> 1,
      subscription_id |-> 1,
      storage_id |-> 1,
      basis |-> "receive_order"], [carried_bytes |-> 42,
      receive_order |-> 1,
      transport_source |-> 7,
      subscription_id |-> 1,
      storage_id |-> 1,
      basis |-> "transport_source_order"], [carried_bytes |-> 42,
      receive_order |-> 1,
      transport_source |-> 1,
      subscription_id |-> 5,
      storage_id |-> 1,
      basis |-> "subscription_id"], [carried_bytes |-> 42,
      receive_order |-> 1,
      transport_source |-> 1,
      subscription_id |-> 1,
      storage_id |-> 3,
      basis |-> "storage_id"]
  >>

(*
  @type: (() => Seq({ apply_requested: Bool, seen_before: Bool }));
*)
DupChoices ==
  <<
    [seen_before |-> TRUE, apply_requested |-> TRUE], [seen_before |-> TRUE,
      apply_requested |-> FALSE], [seen_before |-> FALSE,
      apply_requested |-> TRUE]
  >>

(*
  @type: (() => Seq({ malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }));
*)
ClassifyChoices ==
  <<
    [malformed |-> TRUE,
      unsupported_required |-> FALSE,
      policy_requires_support |-> FALSE], [malformed |-> FALSE,
      unsupported_required |-> TRUE,
      policy_requires_support |-> TRUE], [malformed |-> FALSE,
      unsupported_required |-> TRUE,
      policy_requires_support |-> FALSE], [malformed |-> FALSE,
      unsupported_required |-> FALSE,
      policy_requires_support |-> FALSE]
  >>

(*
  @type: (() => Seq({ context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }));
*)
DeferChoices ==
  <<
    [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> TRUE,
      retry_choice |-> "retry",
      label_choice |-> "transport_deferred"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> TRUE,
      retry_choice |-> "suppress",
      label_choice |-> "transport_deferred"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> FALSE,
      could_change_result |-> TRUE,
      retry_choice |-> "suppress",
      label_choice |-> "transport_deferred"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> TRUE,
      retry_choice |-> "retry",
      label_choice |-> "stale_epoch"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> TRUE,
      retry_choice |-> "retry",
      label_choice |-> "invalid_encoding"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> TRUE,
      retry_choice |-> "retry",
      label_choice |-> "duplicate"], [retained |-> TRUE,
      decryptable_now |-> FALSE,
      later_context_possible |-> TRUE,
      context_changed |-> TRUE,
      could_change_result |-> FALSE,
      retry_choice |-> "suppress",
      label_choice |-> "transport_deferred"]
  >>

(*
  @type: (() => Seq({ another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }));
*)
ResourceChoices ==
  <<
    [bound_exceeded |-> TRUE,
      choice |-> "retain",
      another_delivery_opportunity |-> FALSE,
      claim_synchronized |-> FALSE], [bound_exceeded |-> TRUE,
      choice |-> "refuse",
      another_delivery_opportunity |-> FALSE,
      claim_synchronized |-> FALSE], [bound_exceeded |-> TRUE,
      choice |-> "refuse",
      another_delivery_opportunity |-> FALSE,
      claim_synchronized |-> TRUE], [bound_exceeded |-> TRUE,
      choice |-> "refuse",
      another_delivery_opportunity |-> TRUE,
      claim_synchronized |-> TRUE], [bound_exceeded |-> FALSE,
      choice |-> "refuse",
      another_delivery_opportunity |-> TRUE,
      claim_synchronized |-> TRUE], [bound_exceeded |-> TRUE,
      choice |-> "refuse_as_duplicate",
      another_delivery_opportunity |-> TRUE,
      claim_synchronized |-> TRUE], [bound_exceeded |-> TRUE,
      choice |-> "refuse_as_invalid",
      another_delivery_opportunity |-> TRUE,
      claim_synchronized |-> TRUE], [bound_exceeded |-> TRUE,
      choice |-> "refuse_permanently_unreadable",
      another_delivery_opportunity |-> TRUE,
      claim_synchronized |-> TRUE]
  >>

(*
  @type: (() => Seq({ choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }));
*)
InvalidationChoices ==
  <<
    [supersedes_previously_applied |-> TRUE,
      superseded_commit |-> 7,
      notification_visible |-> TRUE,
      choice |-> "invalidate"], [supersedes_previously_applied |-> TRUE,
      superseded_commit |-> 7,
      notification_visible |-> FALSE,
      choice |-> "invalidate"], [supersedes_previously_applied |-> TRUE,
      superseded_commit |-> 7,
      notification_visible |-> TRUE,
      choice |-> "keep"], [supersedes_previously_applied |-> FALSE,
      superseded_commit |-> 0,
      notification_visible |-> TRUE,
      choice |-> "keep"]
  >>

(*
  @type: (() => Seq({ input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }));
*)
LiveChoices ==
  <<
    [input_id |-> 1,
      old_disposition |-> "deferred",
      trigger |-> "missing_state_arrives",
      proposed_disposition |-> "accepted"], [input_id |-> 2,
      old_disposition |-> "accepted",
      trigger |-> "later_pass_selects_branch",
      proposed_disposition |-> "invalidated"], [input_id |-> 3,
      old_disposition |-> "deferred",
      trigger |-> "missing_state_arrives",
      proposed_disposition |-> "deferred"], [input_id |-> 4,
      old_disposition |-> "accepted",
      trigger |-> "none",
      proposed_disposition |-> "stale"], [input_id |-> 5,
      old_disposition |-> "stale",
      trigger |-> "none",
      proposed_disposition |-> "stale"]
  >>

(*
  @type: (({ branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }) => Str);
*)
outcomePreCategory(x_386) ==
  IF x_386["malformed"]
  THEN "invalid_encoding"
  ELSE IF ~(x_386["group_known"])
  THEN "unknown_group"
  ELSE IF x_386["duplicate"]
  THEN "duplicate"
  ELSE IF x_386["own_echo"]
  THEN "own_echo"
  ELSE IF x_386["wrong_recipient"]
  THEN "wrong_recipient"
  ELSE IF x_386["unsupported_required_feature"]
  THEN "unsupported_required_feature"
  ELSE IF ~(x_386["branch_sig_ok"]) THEN "invalid_signature" ELSE "none"

(*
  @type: ((Str) => Bool);
*)
identityBasisAllowed(basis_440) ==
  basis_440 = "protocol_bytes" \/ basis_440 = "stable_message_id"

(*
  @type: ((Str) => Bool);
*)
identityBasisLocal(basis_460) ==
  ((basis_460 = "receive_order" \/ basis_460 = "transport_source_order")
      \/ basis_460 = "subscription_id")
    \/ basis_460 = "storage_id"

(*
  @type: (({ basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }) => Int);
*)
identityCompute(x_536) ==
  IF x_536["basis"] = "protocol_bytes" \/ x_536["basis"] = "stable_message_id"
  THEN x_536["carried_bytes"] * 10
  ELSE IF x_536["basis"] = "receive_order"
  THEN x_536["receive_order"] * 1000 + x_536["carried_bytes"]
  ELSE IF x_536["basis"] = "transport_source_order"
  THEN x_536["transport_source"] * 1000 + x_536["carried_bytes"]
  ELSE IF x_536["basis"] = "subscription_id"
  THEN x_536["subscription_id"] * 1000 + x_536["carried_bytes"]
  ELSE x_536["storage_id"] * 1000 + x_536["carried_bytes"]

(*
  @type: (({ apply_requested: Bool, seen_before: Bool }) => Bool);
*)
duplicateShouldDeduplicate(x_544) == x_544["seen_before"]

(*
  @type: (({ malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }) => Str);
*)
classifyOutcome(x_564) ==
  IF x_564["malformed"]
  THEN "invalid_encoding"
  ELSE IF x_564["unsupported_required"] /\ x_564["policy_requires_support"]
  THEN "unsupported_required_feature"
  ELSE "admitted"

(*
  @type: (({ context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }) => Bool);
*)
deferLabelAllowed(x_574) == x_574["label_choice"] = "transport_deferred"

(*
  @type: (({ context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }) => Bool);
*)
deferRetryAllowed(x_597) ==
  IF (x_597["retained"] /\ x_597["context_changed"])
    /\ x_597["could_change_result"]
  THEN x_597["retry_choice"] = "retry"
  ELSE TRUE

(*
  @type: (({ another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }) => Bool);
*)
resourceActionAllowed(x_617) ==
  x_617["choice"] = "retain"
    \/ (x_617["choice"] = "refuse" /\ x_617["bound_exceeded"])

(*
  @type: (({ another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }) => Bool);
*)
resourceSynchronized(x_629) ==
  x_629["claim_synchronized"] /\ x_629["another_delivery_opportunity"]

(*
  @type: (({ choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }) => Bool);
*)
invalidationAllowed(x_644) ==
  ~(x_644["supersedes_previously_applied"]) \/ x_644["choice"] = "invalidate"

(*
  @type: (({ input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }) => Bool);
*)
liveChangeAllowed(x_660) ==
  x_660["trigger"] = "missing_state_arrives"
    \/ x_660["trigger"] = "later_pass_selects_branch"

(*
  @type: (() => Seq({ branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }));
*)
OutcomeChoices ==
  <<
    [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> TRUE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> TRUE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "deferred",
      reason_category |-> "duplicate",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "stale",
      reason_category |-> "stale_epoch",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "invalidated",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> TRUE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> TRUE,
      payload_accepted |-> TRUE], [group_known |-> FALSE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> TRUE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> TRUE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> FALSE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> TRUE,
      own_echo |-> FALSE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> TRUE,
      wrong_recipient |-> FALSE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE], [group_known |-> TRUE,
      malformed |-> FALSE,
      duplicate |-> FALSE,
      own_echo |-> FALSE,
      wrong_recipient |-> TRUE,
      unsupported_required_feature |-> FALSE,
      branch_sig_ok |-> TRUE,
      disposition_choice |-> "accepted",
      reason_category |-> "none",
      canonical_changed |-> FALSE,
      payload_accepted |-> FALSE]
  >>

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Str);
*)
Invalidated == "invalidated"

VARIABLE
  (*
    @type: { accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) };
  *)
  s

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: ((Int, Int) => Bool);
*)
deferredExpired(sourceEpoch_194, tip_194) ==
  tip_194 - sourceEpoch_194 > MaxRewind

(*
  @type: ((Str) => Bool);
*)
isDisposition(c_282) ==
  ((c_282 = Accepted \/ c_282 = Deferred) \/ c_282 = Stale)
    \/ c_282 = Invalidated

(*
  @type: (({ branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }) => Str);
*)
outcomeCategory(x_414) ==
  IF outcomePreCategory(x_414) /= "none"
  THEN outcomePreCategory(x_414)
  ELSE IF x_414["disposition_choice"] = "stale"
    \/ x_414["disposition_choice"] = "deferred"
  THEN x_414["reason_category"]
  ELSE "none"

(*
  @type: (({ branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }) => Str);
*)
outcomeDisposition(x_428) ==
  IF outcomePreCategory(x_428) = "none"
  THEN x_428["disposition_choice"]
  ELSE "none"

(*
  @type: (() => Bool);
*)
init ==
  s
      = [messages |-> SetAsFun({}),
        dispositions |-> SetAsFun({}),
        rejections |-> SetAsFun({}),
        accepted |-> {},
        stale |-> {},
        deferred |-> {},
        was_deferred |-> {},
        ingest_tip |-> SetAsFun({}),
        anchor |-> 1,
        tip_epoch |-> 6,
        canonicalMutations |-> 0,
        externalAdvances |-> 0,
        nextId |-> 1,
        outcome_events |-> <<>>,
        identity_events |-> <<>>,
        dup_events |-> <<>>,
        classify_events |-> <<>>,
        defer_events |-> <<>>,
        resource_events |-> <<>>,
        invalidation_events |-> <<>>,
        live_events |-> <<>>]

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }) => Bool);
*)
arrive(m_1466) ==
  ~(m_1466["id"] \in DOMAIN (s["messages"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["messages"] =
              LET (*
                @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
              *)
              __quint_var0 == s["messages"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {m_1466["id"]} \union __quint_var1 |->
                  IF __quint_var2 = m_1466["id"]
                  THEN m_1466
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_1466["id"] >= s["nextId"]
            THEN m_1466["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (({ basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }) => Bool);
*)
attemptIdentity(x_1857) ==
  LET (*
    @type: (() => Bool);
  *)
  valid == identityBasisAllowed(x_1857["basis"])
  IN
  LET (*@type: (() => Bool); *) local == identityBasisLocal(x_1857["basis"]) IN
  LET (*
    @type: (() => { allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool });
  *)
  ev ==
    [input |-> x_1857,
      allowed |-> valid,
      valid_basis |-> valid,
      depends_on_local |-> local,
      stable_for_bytes |-> valid,
      computed_id |-> identityCompute(x_1857)]
  IN
  s' := [ s EXCEPT !["identity_events"] = Append(s["identity_events"], (ev)) ]

(*
  @type: (({ malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }) => Bool);
*)
attemptClassify(x_1946) ==
  LET (*@type: (() => Str); *) outcome == classifyOutcome(x_1946) IN
  LET (*
    @type: (() => { failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool });
  *)
  ev ==
    [input |-> x_1946,
      outcome |-> outcome,
      failed_closed |-> outcome /= "admitted",
      reached_convergence |-> outcome = "admitted"]
  IN
  s' := [ s EXCEPT !["classify_events"] = Append(s["classify_events"], (ev)) ]

(*
  @type: (({ context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }) => Bool);
*)
attemptDefer(x_2027) ==
  LET (*@type: (() => Bool); *) labelOk == deferLabelAllowed(x_2027) IN
  LET (*@type: (() => Bool); *) retryOk == deferRetryAllowed(x_2027) IN
  LET (*
    @type: (() => { category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool });
  *)
  ev ==
    [input |-> x_2027,
      label_permitted |-> labelOk,
      category |-> IF labelOk THEN "transport_deferred" ELSE "none",
      disposition |-> "none",
      recorded_duplicate |-> labelOk /\ x_2027["label_choice"] = "duplicate",
      recorded_stale |-> labelOk /\ x_2027["label_choice"] = "stale_epoch",
      recorded_invalid |->
        labelOk /\ x_2027["label_choice"] = "invalid_encoding",
      retry_permitted |-> retryOk,
      retried |-> retryOk /\ x_2027["retry_choice"] = "retry",
      suppressed |-> retryOk /\ x_2027["retry_choice"] = "suppress"]
  IN
  s' := [ s EXCEPT !["defer_events"] = Append(s["defer_events"], (ev)) ]

(*
  @type: (({ apply_requested: Bool, seen_before: Bool }) => Bool);
*)
attemptDup(x_1910) ==
  LET (*@type: (() => Bool); *) dup == duplicateShouldDeduplicate(x_1910) IN
  LET (*
    @type: (() => Int);
  *)
  applied == IF dup THEN 0 ELSE IF x_1910["apply_requested"] THEN 1 ELSE 0
  IN
  LET (*
    @type: (() => { applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int });
  *)
  ev ==
    [input |-> x_1910,
      category |-> IF dup THEN "duplicate" ELSE "none",
      disposition |-> IF dup THEN "none" ELSE "accepted",
      deduplicated_before_apply |-> dup,
      applied_count |-> applied,
      state_mutations |-> applied]
  IN
  s' := [ s EXCEPT !["dup_events"] = Append(s["dup_events"], (ev)) ]

(*
  @type: (({ another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }) => Bool);
*)
attemptResource(x_2102) ==
  LET (*@type: (() => Bool); *) allowed == resourceActionAllowed(x_2102) IN
  LET (*
    @type: (() => Bool);
  *)
  refused == allowed /\ x_2102["choice"] = "refuse"
  IN
  LET (*
    @type: (() => { category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool });
  *)
  ev ==
    [input |-> x_2102,
      permitted |-> allowed,
      refused |-> refused,
      category |-> IF refused THEN "resource_refused" ELSE "none",
      disposition |-> "none",
      terminal_duplicate |-> allowed /\ x_2102["choice"] = "refuse_as_duplicate",
      rejected_as_invalid |-> allowed /\ x_2102["choice"] = "refuse_as_invalid",
      permanently_unreadable |->
        allowed /\ x_2102["choice"] = "refuse_permanently_unreadable",
      history_synchronized |-> refused /\ resourceSynchronized(x_2102)]
  IN
  s' := [ s EXCEPT !["resource_events"] = Append(s["resource_events"], (ev)) ]

(*
  @type: (({ choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }) => Bool);
*)
attemptInvalidation(x_2175) ==
  LET (*@type: (() => Bool); *) allowed == invalidationAllowed(x_2175) IN
  LET (*
    @type: (() => Bool);
  *)
  emitted ==
    (allowed /\ x_2175["choice"] = "invalidate")
      /\ x_2175["supersedes_previously_applied"]
  IN
  LET (*
    @type: (() => { contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool });
  *)
  ev ==
    [input |-> x_2175,
      permitted |-> allowed,
      invalidation_emitted |-> emitted,
      named_superseded_commit |->
        IF emitted THEN x_2175["superseded_commit"] ELSE 0,
      notification_withdrawn |-> emitted /\ x_2175["notification_visible"],
      contradictory_notification_visible |->
        ((allowed /\ x_2175["supersedes_previously_applied"])
            /\ x_2175["notification_visible"])
          /\ ~(emitted /\ x_2175["notification_visible"])]
  IN
  s'
      := [
        s EXCEPT
          !["invalidation_events"] = Append(s["invalidation_events"], (ev))
      ]

(*
  @type: (({ input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }) => Bool);
*)
attemptLive(x_2227) ==
  LET (*@type: (() => Bool); *) allowed == liveChangeAllowed(x_2227) IN
  LET (*
    @type: (() => Bool);
  *)
  changed ==
    allowed /\ x_2227["proposed_disposition"] /= x_2227["old_disposition"]
  IN
  LET (*
    @type: (() => { active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool });
  *)
  ev ==
    [input |-> x_2227,
      permitted |-> allowed,
      changed |-> changed,
      current_disposition |->
        IF changed
        THEN x_2227["proposed_disposition"]
        ELSE x_2227["old_disposition"],
      active_disposition_count |-> 1]
  IN
  s' := [ s EXCEPT !["live_events"] = Append(s["live_events"], (ev)) ]

(*
  @type: (({ authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }, Int, Int) => Str);
*)
classifyMessage(m_262, anchor_262, tip_262) ==
  IF m_262["malformed"]
  THEN "invalid_encoding"
  ELSE IF ~(m_262["group_known"])
  THEN "unknown_group"
  ELSE IF m_262["duplicate"]
  THEN "duplicate"
  ELSE IF m_262["own_echo"]
  THEN "own_echo"
  ELSE IF m_262["source_epoch"] < anchor_262
  THEN Stale
  ELSE IF ~(m_262["parent_present"]) \/ ~(m_262["parent_auth_ok"])
  THEN IF deferredExpired(m_262["source_epoch"], tip_262)
  THEN Stale
  ELSE Deferred
  ELSE IF ~(m_262["sender_sig_ok"])
  THEN "invalid_signature"
  ELSE IF ~(m_262["authz_ok"]) THEN AuthorizationFailed ELSE Accepted

(*
  @type: ((Str) => Bool);
*)
isRejection(c_290) == ~(isDisposition(c_290))

(*
  @type: (({ accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) }, Int) => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
*)
sweepDeferred(st_343, tip_343) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expired ==
    {
      id_310 \in st_343["deferred"]:
        deferredExpired(st_343["messages"][id_310]["source_epoch"], tip_343)
    }
  IN
  [
    [
      [
        st_343 EXCEPT
          !["dispositions"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA0(acc_325, id_325) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var3 == acc_325 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {id_325} \union __quint_var4 |->
                  IF __quint_var5 = id_325
                  THEN Stale
                  ELSE (__quint_var3)[__quint_var5]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA0, st_343["dispositions"], (expired)))
      ] EXCEPT
        !["deferred"] = st_343["deferred"] \ expired
    ] EXCEPT
      !["stale"] = st_343["stale"] \union expired
  ]

(*
  @type: (({ branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }) => Bool);
*)
attemptOutcome(x_1812) ==
  LET (*@type: (() => Str); *) category == outcomeCategory(x_1812) IN
  LET (*@type: (() => Str); *) disposition == outcomeDisposition(x_1812) IN
  LET (*
    @type: (() => { category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool });
  *)
  ev ==
    [input |-> x_1812,
      category |-> category,
      disposition |-> disposition,
      pre_convergence_rejected |-> disposition = "none",
      state_notification |->
        disposition = "accepted" /\ x_1812["canonical_changed"],
      payload_output |-> disposition = "accepted" /\ x_1812["payload_accepted"]]
  IN
  s' := [ s EXCEPT !["outcome_events"] = Append(s["outcome_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomIdentity ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN IdentityChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((IdentityChoices)))}:
    attemptIdentity((IdentityChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomClassify ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN ClassifyChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((ClassifyChoices)))}:
    attemptClassify((ClassifyChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDefer ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var8 == DOMAIN DeferChoices
  IN
  IF __quint_var8 = {}
  THEN {}
  ELSE (__quint_var8 \union {0}) \ {(Len((DeferChoices)))}:
    attemptDefer((DeferChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
arriveRandom ==
  \E bad \in 0 .. 11:
    \E sourceEp \in { 0, 1, 4, 5, 6, 7, 8 }:
      \E parentPresent \in { TRUE, FALSE }:
        \E sigDraw \in 0 .. 3:
          \E authzDraw \in 0 .. 2:
            LET (*
              @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
            *)
            m ==
              [id |-> s["nextId"],
                group_known |-> bad /= 0,
                malformed |-> bad = 1,
                duplicate |-> bad = 2,
                own_echo |-> bad = 3,
                source_epoch |-> sourceEp,
                parent_present |-> parentPresent,
                parent_auth_ok |-> parentPresent,
                sender_sig_ok |-> sigDraw > 0,
                authz_ok |-> authzDraw > 0]
            IN
            s["nextId"] < 100 /\ arrive((m))

(*
  @type: (() => Bool);
*)
randomDup ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var10 == DOMAIN DupChoices
  IN
  IF __quint_var10 = {}
  THEN {}
  ELSE (__quint_var10 \union {0}) \ {(Len((DupChoices)))}:
    attemptDup((DupChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomResource ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var11 == DOMAIN ResourceChoices
  IN
  IF __quint_var11 = {}
  THEN {}
  ELSE (__quint_var11 \union {0}) \ {(Len((ResourceChoices)))}:
    attemptResource((ResourceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomInvalidation ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var12 == DOMAIN InvalidationChoices
  IN
  IF __quint_var12 = {}
  THEN {}
  ELSE (__quint_var12 \union {0}) \ {(Len((InvalidationChoices)))}:
    attemptInvalidation((InvalidationChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomLive ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var13 == DOMAIN LiveChoices
  IN
  IF __quint_var13 = {}
  THEN {}
  ELSE (__quint_var13 \union {0}) \ {(Len((LiveChoices)))}:
    attemptLive((LiveChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: ((Int) => Bool);
*)
advanceTip(newTip_1758) ==
  newTip_1758 > s["tip_epoch"]
    /\ s'
      := sweepDeferred([
        [ s EXCEPT !["tip_epoch"] = newTip_1758 ] EXCEPT
          !["externalAdvances"] =
            s["externalAdvances"] + newTip_1758 - s["tip_epoch"]
      ], newTip_1758)

(*
  @type: (() => Bool);
*)
randomOutcome ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var9 == DOMAIN OutcomeChoices
  IN
  IF __quint_var9 = {}
  THEN {}
  ELSE (__quint_var9 \union {0}) \ {(Len((OutcomeChoices)))}:
    attemptOutcome((OutcomeChoices)[(idx + 1)])

(*
  @type: (({ accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) }, Int, { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }) => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
*)
classified(st_1652, id_1652, m_1652) ==
  LET (*
    @type: (() => Str);
  *)
  c == classifyMessage(m_1652, st_1652["anchor"], st_1652["tip_epoch"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  linear == c = Accepted /\ m_1652["source_epoch"] = st_1652["tip_epoch"]
  IN
  LET (*
    @type: (() => Int);
  *)
  newTip == IF linear THEN st_1652["tip_epoch"] + 1 ELSE st_1652["tip_epoch"]
  IN
  LET (*
    @type: (() => { accepted: Set(Int), anchor: Int, canonicalMutations: Int, classify_events: Seq({ failed_closed: Bool, input: { malformed: Bool, policy_requires_support: Bool, unsupported_required: Bool }, outcome: Str, reached_convergence: Bool }), defer_events: Seq({ category: Str, disposition: Str, input: { context_changed: Bool, could_change_result: Bool, decryptable_now: Bool, label_choice: Str, later_context_possible: Bool, retained: Bool, retry_choice: Str }, label_permitted: Bool, recorded_duplicate: Bool, recorded_invalid: Bool, recorded_stale: Bool, retried: Bool, retry_permitted: Bool, suppressed: Bool }), deferred: Set(Int), dispositions: (Int -> Str), dup_events: Seq({ applied_count: Int, category: Str, deduplicated_before_apply: Bool, disposition: Str, input: { apply_requested: Bool, seen_before: Bool }, state_mutations: Int }), externalAdvances: Int, identity_events: Seq({ allowed: Bool, computed_id: Int, depends_on_local: Bool, input: { basis: Str, carried_bytes: Int, receive_order: Int, storage_id: Int, subscription_id: Int, transport_source: Int }, stable_for_bytes: Bool, valid_basis: Bool }), ingest_tip: (Int -> Int), invalidation_events: Seq({ contradictory_notification_visible: Bool, input: { choice: Str, notification_visible: Bool, superseded_commit: Int, supersedes_previously_applied: Bool }, invalidation_emitted: Bool, named_superseded_commit: Int, notification_withdrawn: Bool, permitted: Bool }), live_events: Seq({ active_disposition_count: Int, changed: Bool, current_disposition: Str, input: { input_id: Int, old_disposition: Str, proposed_disposition: Str, trigger: Str }, permitted: Bool }), messages: (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }), nextId: Int, outcome_events: Seq({ category: Str, disposition: Str, input: { branch_sig_ok: Bool, canonical_changed: Bool, disposition_choice: Str, duplicate: Bool, group_known: Bool, malformed: Bool, own_echo: Bool, payload_accepted: Bool, reason_category: Str, unsupported_required_feature: Bool, wrong_recipient: Bool }, payload_output: Bool, pre_convergence_rejected: Bool, state_notification: Bool }), rejections: (Int -> Str), resource_events: Seq({ category: Str, disposition: Str, history_synchronized: Bool, input: { another_delivery_opportunity: Bool, bound_exceeded: Bool, choice: Str, claim_synchronized: Bool }, permanently_unreadable: Bool, permitted: Bool, refused: Bool, rejected_as_invalid: Bool, terminal_duplicate: Bool }), stale: Set(Int), tip_epoch: Int, was_deferred: Set(Int) });
  *)
  recorded ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      st_1652 EXCEPT
                        !["dispositions"] =
                          IF isDisposition((c))
                          THEN LET (*
                            @type: (() => (Int -> Str));
                          *)
                          __quint_var14 == st_1652["dispositions"]
                          IN
                          LET (*
                            @type: (() => Set(Int));
                          *)
                          __quint_var15 == DOMAIN __quint_var14
                          IN
                          [
                            __quint_var16 \in {id_1652} \union __quint_var15 |->
                              IF __quint_var16 = id_1652
                              THEN c
                              ELSE (__quint_var14)[__quint_var16]
                          ]
                          ELSE (LET (*
                            @type: (((Int -> Str), Int) => (Int -> Str));
                          *)
                          __QUINT_LAMBDA1(acc_1535, k_1535) ==
                            LET (*
                              @type: (() => (Int -> Str));
                            *)
                            __quint_var17 == acc_1535
                            IN
                            LET (*
                              @type: (() => Set(Int));
                            *)
                            __quint_var18 == DOMAIN __quint_var17
                            IN
                            [
                              __quint_var19 \in {k_1535} \union __quint_var18 |->
                                IF __quint_var19 = k_1535
                                THEN st_1652["dispositions"][k_1535]
                                ELSE (__quint_var17)[__quint_var19]
                            ]
                          IN
                          ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), (DOMAIN (st_1652[
                            "dispositions"
                          ])
                            \ {id_1652})))
                    ] EXCEPT
                      !["rejections"] =
                        IF isRejection((c))
                        THEN LET (*
                          @type: (() => (Int -> Str));
                        *)
                        __quint_var20 == st_1652["rejections"]
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var21 == DOMAIN __quint_var20
                        IN
                        [
                          __quint_var22 \in {id_1652} \union __quint_var21 |->
                            IF __quint_var22 = id_1652
                            THEN c
                            ELSE (__quint_var20)[__quint_var22]
                        ]
                        ELSE st_1652["rejections"]
                  ] EXCEPT
                    !["accepted"] =
                      IF c = Accepted
                      THEN st_1652["accepted"] \union {id_1652}
                      ELSE st_1652["accepted"]
                ] EXCEPT
                  !["stale"] =
                    IF c = Stale
                    THEN st_1652["stale"] \union {id_1652}
                    ELSE st_1652["stale"]
              ] EXCEPT
                !["deferred"] =
                  IF c = Deferred
                  THEN st_1652["deferred"] \union {id_1652}
                  ELSE st_1652["deferred"] \ {id_1652}
            ] EXCEPT
              !["was_deferred"] =
                IF c = Deferred
                THEN st_1652["was_deferred"] \union {id_1652}
                ELSE st_1652["was_deferred"]
          ] EXCEPT
            !["ingest_tip"] =
              LET (*
                @type: (() => (Int -> Int));
              *)
              __quint_var23 == st_1652["ingest_tip"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var24 == DOMAIN __quint_var23
              IN
              [
                __quint_var25 \in {id_1652} \union __quint_var24 |->
                  IF __quint_var25 = id_1652
                  THEN st_1652["tip_epoch"]
                  ELSE (__quint_var23)[__quint_var25]
              ]
        ] EXCEPT
          !["canonicalMutations"] =
            IF linear
            THEN st_1652["canonicalMutations"] + 1
            ELSE st_1652["canonicalMutations"]
      ] EXCEPT
        !["tip_epoch"] = newTip
    ]
  IN
  IF linear THEN sweepDeferred((recorded), (newTip)) ELSE recorded

(*
  @type: (() => Bool);
*)
randomNew ==
  randomOutcome
    \/ randomIdentity
    \/ randomDup
    \/ randomClassify
    \/ randomDefer
    \/ randomResource
    \/ randomInvalidation
    \/ randomLive

(*
  @type: ((Int) => Bool);
*)
ingest(id_1688) ==
  id_1688 \in DOMAIN (s["messages"])
    /\ ~(id_1688 \in DOMAIN (s["dispositions"]))
    /\ ~(id_1688 \in DOMAIN (s["rejections"]))
    /\ s' := classified(s, id_1688, s["messages"][id_1688])

(*
  @type: ((Int, Bool) => Bool);
*)
parentArrives(id_1728, authenticated_1728) ==
  LET (*
    @type: (() => { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int });
  *)
  m ==
    [
      [ s["messages"][id_1728] EXCEPT !["parent_present"] = TRUE ] EXCEPT
        !["parent_auth_ok"] = authenticated_1728
    ]
  IN
  id_1728 \in s["deferred"]
    /\ s'
      := classified([
        s EXCEPT
          !["messages"] =
            LET (*
              @type: (() => (Int -> { authz_ok: Bool, duplicate: Bool, group_known: Bool, id: Int, malformed: Bool, own_echo: Bool, parent_auth_ok: Bool, parent_present: Bool, sender_sig_ok: Bool, source_epoch: Int }));
            *)
            __quint_var26 == s["messages"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var27 == DOMAIN __quint_var26
            IN
            [
              __quint_var28 \in {id_1728} \union __quint_var27 |->
                IF __quint_var28 = id_1728
                THEN m
                ELSE (__quint_var26)[__quint_var28]
            ]
      ], id_1728, (m))

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3 }:
    \E authDraw \in 0 .. 3:
      \E delta \in { 1, 2 }:
        LET (*@type: (() => Int); *) id == s["nextId"] - back IN
        arriveRandom
          \/ ingest((id))
          \/ parentArrives((id), (authDraw > 0))
          \/ advanceTip((s["tip_epoch"] + delta))
          \/ randomNew

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
