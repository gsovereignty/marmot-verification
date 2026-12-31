--------------------------- MODULE retained_history ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (({ canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }) => Bool);
*)
storeWithinHorizon(x_1026) ==
  x_1026["canonical_tip"] - x_1026["fork_epoch"] <= 5
    /\ x_1026["fork_epoch"] >= x_1026["retained_anchor"]

(*
  @type: (({ available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }) => Bool);
*)
materialUsable(x_1079) ==
  IF x_1079["material_kind"] = "exporter_stored"
  THEN x_1079["owning_use_in_window"]
  ELSE IF x_1079["material_kind"] = "exporter_derived_on_demand"
  THEN x_1079["derived_from_mls_state_available"] /\ x_1079["needed_now"]
  ELSE x_1079["function_remaining"]

(*
  @type: (({ replay_choice: Bool, retained_anchor: Int, source_epoch: Int }) => Bool);
*)
lateReplayEligible(x_1102) ==
  x_1102["source_epoch"] >= x_1102["retained_anchor"]

(*
  @type: (({ canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }) => Bool);
*)
futureIsFuture(x_1125) == x_1125["message_epoch"] > x_1125["canonical_tip"]

(*
  @type: (() => Seq({ canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }));
*)
StoreChoices ==
  <<
    [canonical_tip |-> 6,
      fork_epoch |-> 1,
      retained_anchor |-> 1,
      needs_replay_inside_horizon |-> TRUE,
      state_retained_choice |-> FALSE], [canonical_tip |-> 6,
      fork_epoch |-> 0,
      retained_anchor |-> 1,
      needs_replay_inside_horizon |-> TRUE,
      state_retained_choice |-> FALSE], [canonical_tip |-> 6,
      fork_epoch |-> 5,
      retained_anchor |-> 6,
      needs_replay_inside_horizon |-> TRUE,
      state_retained_choice |-> FALSE], [canonical_tip |-> 6,
      fork_epoch |-> 6,
      retained_anchor |-> 1,
      needs_replay_inside_horizon |-> FALSE,
      state_retained_choice |-> TRUE], [canonical_tip |-> 9,
      fork_epoch |-> 4,
      retained_anchor |-> 2,
      needs_replay_inside_horizon |-> TRUE,
      state_retained_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }));
*)
MaterialChoices ==
  <<
    [material_kind |-> "candidate",
      function_remaining |-> TRUE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> FALSE,
      needed_now |-> FALSE,
      snapshot_contains_material |-> TRUE,
      available_choice |-> TRUE], [material_kind |-> "candidate",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> FALSE,
      needed_now |-> FALSE,
      snapshot_contains_material |-> TRUE,
      available_choice |-> TRUE], [material_kind |-> "app_payload",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> FALSE,
      needed_now |-> FALSE,
      snapshot_contains_material |-> TRUE,
      available_choice |-> TRUE], [material_kind |-> "exporter_stored",
      function_remaining |-> FALSE,
      owning_use_in_window |-> TRUE,
      derived_from_mls_state_available |-> FALSE,
      needed_now |-> FALSE,
      snapshot_contains_material |-> TRUE,
      available_choice |-> TRUE], [material_kind |-> "exporter_stored",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> TRUE,
      needed_now |-> TRUE,
      snapshot_contains_material |-> TRUE,
      available_choice |-> TRUE], [material_kind |->
        "exporter_derived_on_demand",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> TRUE,
      needed_now |-> TRUE,
      snapshot_contains_material |-> FALSE,
      available_choice |-> TRUE], [material_kind |->
        "exporter_derived_on_demand",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> TRUE,
      needed_now |-> FALSE,
      snapshot_contains_material |-> FALSE,
      available_choice |-> TRUE], [material_kind |->
        "exporter_derived_on_demand",
      function_remaining |-> FALSE,
      owning_use_in_window |-> FALSE,
      derived_from_mls_state_available |-> FALSE,
      needed_now |-> TRUE,
      snapshot_contains_material |-> FALSE,
      available_choice |-> TRUE]
  >>

(*
  @type: (() => Seq({ replay_choice: Bool, retained_anchor: Int, source_epoch: Int }));
*)
LateReplayChoices ==
  <<
    [source_epoch |-> 5, retained_anchor |-> 1, replay_choice |-> TRUE], [source_epoch |->
        0,
      retained_anchor |-> 1,
      replay_choice |-> TRUE], [source_epoch |-> 1,
      retained_anchor |-> 1,
      replay_choice |-> TRUE], [source_epoch |-> 2,
      retained_anchor |-> 1,
      replay_choice |-> FALSE]
  >>

(*
  @type: (() => Seq({ canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }));
*)
FutureChoices ==
  <<
    [message_epoch |-> 9,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> FALSE,
      expired |-> FALSE,
      deliver_choice |-> TRUE], [message_epoch |-> 9,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> TRUE,
      expired |-> FALSE,
      deliver_choice |-> TRUE], [message_epoch |-> 9,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> FALSE,
      expired |-> TRUE,
      deliver_choice |-> FALSE], [message_epoch |-> 4,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> FALSE,
      expired |-> FALSE,
      deliver_choice |-> TRUE], [message_epoch |-> 6,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> FALSE,
      expired |-> FALSE,
      deliver_choice |-> TRUE], [message_epoch |-> 9,
      canonical_tip |-> 6,
      selected_branch_decrypts |-> FALSE,
      expired |-> FALSE,
      deliver_choice |-> FALSE]
  >>

(*
  @type: (() => Int);
*)
PendingPublish == 1

(*
  @type: (() => Int);
*)
Merging == 2

(*
  @type: (() => Int);
*)
Recovering == 3

(*
  @type: (() => Int);
*)
Unrecoverable == 4

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

VARIABLE
  (*
    @type: { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) };
  *)
  s

(*
  @type: (() => Str);
*)
BeyondAnchor == "BeyondAnchor"

(*
  @type: (() => Str);
*)
MissingRetainedAnchor == "MissingRetainedAnchor"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (({ canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }) => Bool);
*)
storeNeedsRetention(x_1037) ==
  x_1037["needs_replay_inside_horizon"] /\ storeWithinHorizon(x_1037)

(*
  @type: (({ available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }) => Bool);
*)
materialAvailable(x_1090) ==
  x_1090["available_choice"] /\ materialUsable(x_1090)

(*
  @type: (({ replay_choice: Bool, retained_anchor: Int, source_epoch: Int }) => Bool);
*)
lateReplayPermitted(x_1113) ==
  x_1113["replay_choice"] /\ lateReplayEligible(x_1113)

(*
  @type: (({ canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }) => Bool);
*)
futureDeferred(x_1142) ==
  (futureIsFuture(x_1142) /\ ~(x_1142["selected_branch_decrypts"]))
    /\ ~(x_1142["expired"])

(*
  @type: (({ canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }) => Bool);
*)
futureDelivered(x_1163) ==
  (x_1163["deliver_choice"] /\ ~(x_1163["expired"]))
    /\ (~(futureIsFuture(x_1163)) \/ x_1163["selected_branch_decrypts"])

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
pruneActiveLifecycle(x_1191) ==
  ((x_1191["active_lifecycle"] = PendingPublish
        \/ x_1191["active_lifecycle"] = Merging)
      \/ x_1191["active_lifecycle"] = Recovering)
    \/ x_1191["active_lifecycle"] = Unrecoverable

(*
  @type: ((Int, { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
deferredExpiredRule(tip_151, c_151) ==
  tip_151 - c_151["source_epoch"] > MaxRewind

(*
  @type: (() => Seq({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }));
*)
PruneChoices ==
  <<
    [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Stable,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> FALSE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Stable,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> FALSE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Stable,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> TRUE,
      active_lifecycle |-> Stable,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> PendingPublish,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Merging,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Recovering,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Unrecoverable,
      prune_choice |-> TRUE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE], [settled_selected_branch |-> TRUE,
      state_older_than_horizon |-> TRUE,
      needed_for_active_state |-> FALSE,
      active_lifecycle |-> Stable,
      prune_choice |-> FALSE,
      crypto_release_choice |-> FALSE,
      release_condition_reached |-> TRUE]
  >>

(*
  @type: ((Int, Int, Int) => Bool);
*)
insideRollbackHorizon(epoch_169, anchor_169, base_169) ==
  epoch_169 >= anchor_169 /\ base_169 - epoch_169 <= MaxRewind

(*
  @type: ((Int, Int) => Bool);
*)
inAppWindow(referenceTip_181, messageEpoch_181) ==
  referenceTip_181 - messageEpoch_181 <= AppPayloadPastEpochLimit

(*
  @type: (() => Bool);
*)
init ==
  s
      = [anchor |-> 1,
        pass_open |-> FALSE,
        pass_base |-> 6,
        canonical_tip |-> 6,
        lifecycle |-> Stable,
        tip_when_unrecoverable |-> -1,
        commits |-> SetAsFun({}),
        deferred |-> {},
        stale |-> {},
        dispositions |-> SetAsFun({}),
        categories |-> SetAsFun({}),
        eval_base |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        delivered |-> {},
        expired |-> {},
        deliveredRefTip |-> SetAsFun({}),
        witnesses |-> SetAsFun({}),
        store_events |-> <<>>,
        material_events |-> <<>>,
        late_replay_events |-> <<>>,
        future_events |-> <<>>,
        prune_events |-> <<>>,
        nextId |-> 100]

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }) => Bool);
*)
addCommit(c_502) ==
  ~(c_502["id"] \in DOMAIN (s["commits"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }));
              *)
              __quint_var3 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {c_502["id"]} \union __quint_var4 |->
                  IF __quint_var5 = c_502["id"]
                  THEN c_502
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_502["id"] >= s["nextId"] THEN c_502["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ id: Int, mls_epoch: Int }) => Bool);
*)
addAppMsg(m_831) ==
  ~(m_831["id"] \in DOMAIN (s["appMsgs"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["appMsgs"] =
              LET (*
                @type: (() => (Int -> { id: Int, mls_epoch: Int }));
              *)
              __quint_var6 == s["appMsgs"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {m_831["id"]} \union __quint_var7 |->
                  IF __quint_var8 = m_831["id"]
                  THEN m_831
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF m_831["id"] >= s["nextId"] THEN m_831["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }) => Bool);
*)
storeRetainedEnough(x_1049) ==
  IF storeNeedsRetention(x_1049) THEN TRUE ELSE x_1049["state_retained_choice"]

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
pruneBlocked(x_1202) ==
  x_1202["needed_for_active_state"] \/ pruneActiveLifecycle(x_1202)

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitCategory(c_243, anchor_243, base_243, tip_243) ==
  IF c_243["source_epoch"] < anchor_243
  THEN BeyondAnchor
  ELSE IF c_243["retained_state_lost"]
    /\ insideRollbackHorizon(c_243["source_epoch"], anchor_243, base_243)
  THEN MissingRetainedAnchor
  ELSE IF c_243["retained_state_lost"]
  THEN "outside_rollback_horizon"
  ELSE IF ~(c_243["parent_present"])
  THEN IF deferredExpiredRule(tip_243, c_243)
  THEN "deferred_expired"
  ELSE Deferred
  ELSE IF c_243["fork_epoch"] > base_243
    \/ ~(insideRollbackHorizon(c_243["fork_epoch"], anchor_243, base_243))
  THEN "outside_rollback_horizon"
  ELSE Accepted

(*
  @type: (({ candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) => Bool);
*)
recordWitness(w_1004) ==
  LET (*
    @type: (() => Bool);
  *)
  counted ==
    (w_1004["mls_epoch"] > w_1004["fork_epoch"]
        /\ w_1004["mls_epoch"] <= w_1004["candidate_tip"])
      /\ inAppWindow(w_1004["candidate_tip"], w_1004["mls_epoch"])
  IN
  ~(w_1004["id"] \in DOMAIN (s["witnesses"]))
    /\ s'
      := [
        [
          s EXCEPT
            !["witnesses"] =
              LET (*
                @type: (() => (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }));
              *)
              __quint_var0 == s["witnesses"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {w_1004["id"]} \union __quint_var1 |->
                  IF __quint_var2 = w_1004["id"]
                  THEN [ w_1004 EXCEPT !["counted"] = counted ]
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_1004["id"] >= s["nextId"]
            THEN w_1004["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (({ available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }) => Bool);
*)
attemptMaterial(x_1737) ==
  LET (*@type: (() => Bool); *) usable == materialUsable(x_1737) IN
  LET (*
    @type: (() => { available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool });
  *)
  ev ==
    [input |-> x_1737,
      retention_permitted |-> usable,
      available_to_processing |-> materialAvailable(x_1737),
      release_required |-> ~usable]
  IN
  s' := [ s EXCEPT !["material_events"] = Append(s["material_events"], (ev)) ]

(*
  @type: (({ replay_choice: Bool, retained_anchor: Int, source_epoch: Int }) => Bool);
*)
attemptLateReplay(x_1765) ==
  LET (*
    @type: (() => { input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool });
  *)
  ev ==
    [input |-> x_1765,
      source_at_or_after_anchor |-> lateReplayEligible(x_1765),
      replay_permitted |-> lateReplayPermitted(x_1765)]
  IN
  s'
      := [
        s EXCEPT
          !["late_replay_events"] = Append(s["late_replay_events"], (ev))
      ]

(*
  @type: (({ canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }) => Bool);
*)
attemptFuture(x_1800) ==
  LET (*
    @type: (() => { deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool });
  *)
  ev ==
    [input |-> x_1800,
      is_future_epoch |-> futureIsFuture(x_1800),
      deferred |-> futureDeferred(x_1800),
      delivered |-> futureDelivered(x_1800),
      expired |-> x_1800["expired"]]
  IN
  s' := [ s EXCEPT !["future_events"] = Append(s["future_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
addRandomCommit ==
  \E sourceEp \in { 0, 2, 4, 5, 6, 7, 9 }:
    \E forkEp \in { 0, 1, 3, 5, 6, 7 }:
      \E parent \in { TRUE, FALSE }:
        \E lost \in 0 .. 3:
          s["nextId"] < 600
            /\ addCommit([id |-> s["nextId"],
              source_epoch |-> sourceEp,
              fork_epoch |-> forkEp,
              parent_present |-> parent,
              retained_state_lost |-> lost = 0])

(*
  @type: (({ anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) }, Int) => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
*)
reclassifyAt(st_404, newTip_404) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expiredDeferred ==
    {
      id_315 \in DOMAIN (st_404["dispositions"]):
        (st_404["dispositions"][id_315] = Deferred
            /\ st_404["categories"][id_315] /= MissingRetainedAnchor)
          /\ deferredExpiredRule(newTip_404, st_404["commits"][id_315])
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  agedCandidates ==
    {
      id_342 \in DOMAIN (st_404["dispositions"]):
        st_404["dispositions"][id_342] = Accepted
          /\ newTip_404 - st_404["commits"][id_342]["fork_epoch"] > MaxRewind
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  newlyStale == expiredDeferred \union agedCandidates
  IN
  [
    [
      [
        [
          st_404 EXCEPT
            !["dispositions"] =
              (LET (*
                @type: (((Int -> Str), Int) => (Int -> Str));
              *)
              __QUINT_LAMBDA0(acc_361, id_361) ==
                LET (*@type: (() => (Int -> Str)); *) __quint_var9 == acc_361 IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var10 == DOMAIN __quint_var9
                IN
                [
                  __quint_var11 \in {id_361} \union __quint_var10 |->
                    IF __quint_var11 = id_361
                    THEN Stale
                    ELSE (__quint_var9)[__quint_var11]
                ]
              IN
              ApaFoldSet(__QUINT_LAMBDA0, st_404["dispositions"], (newlyStale)))
        ] EXCEPT
          !["categories"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA2(acc_384, id_384) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var15 == acc_384 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var16 == DOMAIN __quint_var15
              IN
              [
                __quint_var17 \in {id_384} \union __quint_var16 |->
                  IF __quint_var17 = id_384
                  THEN "ineligible_live_tip"
                  ELSE (__quint_var15)[__quint_var17]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA2, ((LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA1(acc_376, id_376) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var12 == acc_376 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {id_376} \union __quint_var13 |->
                  IF __quint_var14 = id_376
                  THEN "deferred_expired"
                  ELSE (__quint_var12)[__quint_var14]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA1, st_404["categories"], (expiredDeferred)))),
            (agedCandidates)))
      ] EXCEPT
        !["deferred"] = st_404["deferred"] \ newlyStale
    ] EXCEPT
      !["stale"] = st_404["stale"] \union newlyStale
  ]

(*
  @type: ((Int) => Bool);
*)
deliverMsg(msgId_930) ==
  LET (*
    @type: (() => { id: Int, mls_epoch: Int });
  *)
  m == s["appMsgs"][msgId_930]
  IN
  LET (*@type: (() => Int); *) ref == s["canonical_tip"] IN
  LET (*@type: (() => Bool); *) future == (m)["mls_epoch"] > ref IN
  LET (*
    @type: (() => Bool);
  *)
  inWindow == ~future /\ inAppWindow((ref), (m)["mls_epoch"])
  IN
  msgId_930 \in DOMAIN (s["appMsgs"])
    /\ ~(msgId_930 \in s["delivered"])
    /\ ~(msgId_930 \in s["expired"])
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["delivered"] =
                IF inWindow
                THEN s["delivered"] \union {msgId_930}
                ELSE s["delivered"]
          ] EXCEPT
            !["deliveredRefTip"] =
              IF inWindow
              THEN LET (*
                @type: (() => (Int -> Int));
              *)
              __quint_var27 == s["deliveredRefTip"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var28 == DOMAIN __quint_var27
              IN
              [
                __quint_var29 \in {msgId_930} \union __quint_var28 |->
                  IF __quint_var29 = msgId_930
                  THEN ref
                  ELSE (__quint_var27)[__quint_var29]
              ]
              ELSE s["deliveredRefTip"]
        ] EXCEPT
          !["expired"] =
            IF ~future /\ ~inWindow
            THEN s["expired"] \union {msgId_930}
            ELSE s["expired"]
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
pruneEligible(x_1218) ==
  (x_1218["settled_selected_branch"] /\ x_1218["state_older_than_horizon"])
    /\ ~(pruneBlocked(x_1218))

(*
  @type: (({ canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }) => Bool);
*)
attemptStore(x_1703) ==
  LET (*
    @type: (() => { input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool });
  *)
  ev ==
    [input |-> x_1703,
      within_horizon |-> storeWithinHorizon(x_1703),
      needed |-> storeNeedsRetention(x_1703),
      retained_enough |-> storeRetainedEnough(x_1703),
      replayable |-> storeRetainedEnough(x_1703)]
  IN
  s' := [ s EXCEPT !["store_events"] = Append(s["store_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomMaterial ==
  \E i \in 0 .. Len((MaterialChoices)) - 1:
    attemptMaterial((MaterialChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomLateReplay ==
  \E i \in 0 .. Len((LateReplayChoices)) - 1:
    attemptLateReplay((LateReplayChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomFuture ==
  \E i \in 0 .. Len((FutureChoices)) - 1:
    attemptFuture((FutureChoices)[(i + 1)])

(*
  @type: (({ fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int, Int, Int) => Str);
*)
lateCommitDisposition(c_280, anchor_280, base_280, tip_280) ==
  LET (*
    @type: (() => Str);
  *)
  cat == lateCommitCategory(c_280, anchor_280, base_280, tip_280)
  IN
  IF cat = MissingRetainedAnchor
  THEN Deferred
  ELSE IF (cat = BeyondAnchor \/ cat = "deferred_expired")
    \/ cat = "outside_rollback_horizon"
  THEN Stale
  ELSE cat

(*
  @type: ((Int) => Bool);
*)
advanceTip(newTip_785) ==
  LET (*
    @type: (() => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
  *)
  stepped ==
    [
      [
        [ s EXCEPT !["canonical_tip"] = newTip_785 ] EXCEPT
          !["pass_open"] = FALSE
      ] EXCEPT
        !["pass_base"] = newTip_785
    ]
  IN
  newTip_785 >= s["canonical_tip"]
    /\ s'
      := (IF s["lifecycle"] = Unrecoverable
      THEN s
      ELSE reclassifyAt((stepped), newTip_785))

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
pruneApplied(x_1229) == x_1229["prune_choice"] /\ pruneEligible(x_1229)

(*
  @type: (() => Bool);
*)
randomStore ==
  \E i \in 0 .. Len((StoreChoices)) - 1: attemptStore((StoreChoices)[(i + 1)])

(*
  @type: (({ anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) }, Int, { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }, Int) => { anchor: Int, appMsgs: (Int -> { id: Int, mls_epoch: Int }), canonical_tip: Int, categories: (Int -> Str), commits: (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }), deferred: Set(Int), delivered: Set(Int), deliveredRefTip: (Int -> Int), dispositions: (Int -> Str), eval_base: (Int -> Int), expired: Set(Int), future_events: Seq({ deferred: Bool, delivered: Bool, expired: Bool, input: { canonical_tip: Int, deliver_choice: Bool, expired: Bool, message_epoch: Int, selected_branch_decrypts: Bool }, is_future_epoch: Bool }), late_replay_events: Seq({ input: { replay_choice: Bool, retained_anchor: Int, source_epoch: Int }, replay_permitted: Bool, source_at_or_after_anchor: Bool }), lifecycle: Int, material_events: Seq({ available_to_processing: Bool, input: { available_choice: Bool, derived_from_mls_state_available: Bool, function_remaining: Bool, material_kind: Str, needed_now: Bool, owning_use_in_window: Bool, snapshot_contains_material: Bool }, release_required: Bool, retention_permitted: Bool }), nextId: Int, pass_base: Int, pass_open: Bool, prune_events: Seq({ blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool }), stale: Set(Int), store_events: Seq({ input: { canonical_tip: Int, fork_epoch: Int, needs_replay_inside_horizon: Bool, retained_anchor: Int, state_retained_choice: Bool }, needed: Bool, replayable: Bool, retained_enough: Bool, within_horizon: Bool }), tip_when_unrecoverable: Int, witnesses: (Int -> { candidate_tip: Int, counted: Bool, fork_epoch: Int, id: Int, mls_epoch: Int }) });
*)
withVerdict(st_627, id_627, c_627, base_627) ==
  LET (*
    @type: (() => Str);
  *)
  cat ==
    lateCommitCategory(c_627, st_627["anchor"], base_627, st_627[
      "canonical_tip"
    ])
  IN
  LET (*
    @type: (() => Str);
  *)
  disp ==
    lateCommitDisposition(c_627, st_627["anchor"], base_627, st_627[
      "canonical_tip"
    ])
  IN
  LET (*
    @type: (() => Bool);
  *)
  unrecoverableNow ==
    cat = MissingRetainedAnchor /\ st_627["lifecycle"] /= Unrecoverable
  IN
  [
    [
      [
        [
          [
            [
              [
                st_627 EXCEPT
                  !["dispositions"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var18 == st_627["dispositions"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var19 == DOMAIN __quint_var18
                    IN
                    [
                      __quint_var20 \in {id_627} \union __quint_var19 |->
                        IF __quint_var20 = id_627
                        THEN disp
                        ELSE (__quint_var18)[__quint_var20]
                    ]
              ] EXCEPT
                !["categories"] =
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var21 == st_627["categories"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var22 == DOMAIN __quint_var21
                  IN
                  [
                    __quint_var23 \in {id_627} \union __quint_var22 |->
                      IF __quint_var23 = id_627
                      THEN cat
                      ELSE (__quint_var21)[__quint_var23]
                  ]
            ] EXCEPT
              !["eval_base"] =
                LET (*
                  @type: (() => (Int -> Int));
                *)
                __quint_var24 == st_627["eval_base"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var25 == DOMAIN __quint_var24
                IN
                [
                  __quint_var26 \in {id_627} \union __quint_var25 |->
                    IF __quint_var26 = id_627
                    THEN base_627
                    ELSE (__quint_var24)[__quint_var26]
                ]
          ] EXCEPT
            !["deferred"] =
              IF disp = Deferred
              THEN st_627["deferred"] \union {id_627}
              ELSE st_627["deferred"] \ {id_627}
        ] EXCEPT
          !["stale"] =
            IF disp = Stale
            THEN st_627["stale"] \union {id_627}
            ELSE st_627["stale"] \ {id_627}
      ] EXCEPT
        !["lifecycle"] =
          IF cat = MissingRetainedAnchor
          THEN Unrecoverable
          ELSE st_627["lifecycle"]
    ] EXCEPT
      !["tip_when_unrecoverable"] =
        IF unrecoverableNow
        THEN st_627["canonical_tip"]
        ELSE st_627["tip_when_unrecoverable"]
  ]

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
pruneCryptoReleased(x_1245) ==
  IF pruneApplied(x_1245) /\ x_1245["release_condition_reached"]
  THEN TRUE
  ELSE x_1245["crypto_release_choice"]

(*
  @type: ((Int) => Bool);
*)
enqueueCommit(id_675) ==
  LET (*
    @type: (() => Int);
  *)
  base == IF s["pass_open"] THEN s["pass_base"] ELSE s["canonical_tip"]
  IN
  id_675 \in DOMAIN (s["commits"])
    /\ ~(id_675 \in DOMAIN (s["dispositions"]))
    /\ s'
      := withVerdict([
        [ s EXCEPT !["pass_open"] = TRUE ] EXCEPT
          !["pass_base"] = base
      ], id_675, s["commits"][id_675], (base))

(*
  @type: ((Int) => Bool);
*)
supplyParent(id_750) ==
  LET (*
    @type: (() => Int);
  *)
  base == IF s["pass_open"] THEN s["pass_base"] ELSE s["canonical_tip"]
  IN
  LET (*
    @type: (() => { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int });
  *)
  c2 == [ s["commits"][id_750] EXCEPT !["parent_present"] = TRUE ]
  IN
  id_750 \in DOMAIN (s["commits"])
    /\ id_750 \in DOMAIN (s["dispositions"])
    /\ s["dispositions"][id_750] = Deferred
    /\ s["categories"][id_750] = Deferred
    /\ s'
      := withVerdict([
        [
          [
            s EXCEPT
              !["commits"] =
                LET (*
                  @type: (() => (Int -> { fork_epoch: Int, id: Int, parent_present: Bool, retained_state_lost: Bool, source_epoch: Int }));
                *)
                __quint_var30 == s["commits"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var31 == DOMAIN __quint_var30
                IN
                [
                  __quint_var32 \in {id_750} \union __quint_var31 |->
                    IF __quint_var32 = id_750
                    THEN c2
                    ELSE (__quint_var30)[__quint_var32]
                ]
          ] EXCEPT
            !["pass_open"] = TRUE
        ] EXCEPT
          !["pass_base"] = base
      ], id_750, (c2), (base))

(*
  @type: (({ active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }) => Bool);
*)
attemptPrune(x_1837) ==
  LET (*@type: (() => Bool); *) eligible == pruneEligible(x_1837) IN
  LET (*
    @type: (() => { blocked_by_active_state: Bool, crypto_released: Bool, eligible_for_pruning: Bool, input: { active_lifecycle: Int, crypto_release_choice: Bool, needed_for_active_state: Bool, prune_choice: Bool, release_condition_reached: Bool, settled_selected_branch: Bool, state_older_than_horizon: Bool }, pruned: Bool });
  *)
  ev ==
    [input |-> x_1837,
      eligible_for_pruning |-> eligible,
      blocked_by_active_state |-> pruneBlocked(x_1837),
      pruned |-> pruneApplied(x_1837),
      crypto_released |-> pruneCryptoReleased(x_1837)]
  IN
  s' := [ s EXCEPT !["prune_events"] = Append(s["prune_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomPrune ==
  \E i \in 0 .. Len((PruneChoices)) - 1: attemptPrune((PruneChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  \E back \in { 1, 2, 3, 4 }:
    \E delta \in { 1, 2, 3 }:
      \E ep \in { 0, 2, 4, 5, 6, 7, 9, 11 }:
        \E mlsEp \in { 0, 2, 4, 5, 6, 7, 9 }:
          \E candidateTip \in { 4, 6, 8, 9, 10 }:
            \E forkEp \in { 0, 1, 2, 4, 5 }:
              LET (*@type: (() => Int); *) id == s["nextId"] - back IN
              addRandomCommit
                \/ enqueueCommit((id))
                \/ advanceTip((s["canonical_tip"] + delta))
                \/ supplyParent((id))
                \/ (s["nextId"] < 700
                  /\ addAppMsg([id |-> s["nextId"], mls_epoch |-> ep]))
                \/ deliverMsg((id))
                \/ (s["nextId"] < 800
                  /\ recordWitness([id |-> s["nextId"],
                    mls_epoch |-> mlsEp,
                    candidate_tip |-> candidateTip,
                    fork_epoch |-> forkEp,
                    counted |-> FALSE]))
                \/ randomStore
                \/ randomMaterial
                \/ randomLateReplay
                \/ randomFuture
                \/ randomPrune

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
