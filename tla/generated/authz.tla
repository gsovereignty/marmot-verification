--------------------------------- MODULE authz ---------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
AccountDevicesComponent == "0x800d"

(*
  @type: (() => Str);
*)
OutboundBlocked == "outbound_blocked"

(*
  @type: (() => Int);
*)
MaxSafeTimestamp == 9007199254740991

(*
  @type: (() => Seq({ alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool }));
*)
ProduceChoices ==
  <<
    [fields_exact |-> TRUE,
      event_id_exact |-> TRUE,
      signature_valid |-> TRUE,
      extra_tags |-> FALSE,
      alternate_content |-> FALSE,
      stale |-> FALSE], [fields_exact |-> FALSE,
      event_id_exact |-> TRUE,
      signature_valid |-> TRUE,
      extra_tags |-> FALSE,
      alternate_content |-> FALSE,
      stale |-> FALSE], [fields_exact |-> TRUE,
      event_id_exact |-> FALSE,
      signature_valid |-> TRUE,
      extra_tags |-> FALSE,
      alternate_content |-> FALSE,
      stale |-> FALSE], [fields_exact |-> TRUE,
      event_id_exact |-> TRUE,
      signature_valid |-> FALSE,
      extra_tags |-> FALSE,
      alternate_content |-> FALSE,
      stale |-> FALSE], [fields_exact |-> TRUE,
      event_id_exact |-> TRUE,
      signature_valid |-> TRUE,
      extra_tags |-> TRUE,
      alternate_content |-> FALSE,
      stale |-> FALSE], [fields_exact |-> TRUE,
      event_id_exact |-> TRUE,
      signature_valid |-> TRUE,
      extra_tags |-> FALSE,
      alternate_content |-> TRUE,
      stale |-> FALSE], [fields_exact |-> TRUE,
      event_id_exact |-> TRUE,
      signature_valid |-> TRUE,
      extra_tags |-> FALSE,
      alternate_content |-> FALSE,
      stale |-> TRUE]
  >>

(*
  @type: (() => Seq({ bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool }));
*)
ValidateChoices ==
  <<
    [signer_pubkey_valid |-> TRUE,
      created_at |-> 1700000000,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 1,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> FALSE,
      created_at |-> 1700000000,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 0,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 9007199254740991,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 9007199254740992,
      signature_valid |-> TRUE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 1700000000,
      signature_valid |-> FALSE,
      bounded_time_rule |-> FALSE,
      local_clock |-> 1700000000], [signer_pubkey_valid |-> TRUE,
      created_at |-> 1,
      signature_valid |-> TRUE,
      bounded_time_rule |-> TRUE,
      local_clock |-> 1700000000]
  >>

(*
  @type: (() => Set(Str));
*)
Accounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (() => Str);
*)
DisbandComponent == "0x800c"

(*
  @type: ((Str) => Bool);
*)
isPrivileged(kind_322) ==
  ((((((kind_322 = "invite" \/ kind_322 = "remove") \/ kind_322 = "grant")
            \/ kind_322 = "revoke")
          \/ kind_322 = "enable_disband")
        \/ kind_322 = "enable_account_devices")
      \/ kind_322 = "disband")
    \/ kind_322 = "reinit"

(*
  @type: ((Str) => Bool);
*)
isTerminalKind(kind_334) == kind_334 = "disband" \/ kind_334 = "reinit"

(*
  @type: (((Int -> Str), Set(Int)) => (Int -> Str));
*)
withoutLeaves(leaves_383, gone_383) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA0(acc_381, l_381) ==
    LET (*@type: (() => (Int -> Str)); *) __quint_var0 == acc_381 IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {l_381} \union __quint_var1 |->
        IF __quint_var2 = l_381
        THEN leaves_383[l_381]
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN leaves_383 \ gone_383)))

(*
  @type: (((Int -> Str)) => Set(Str));
*)
leafAccounts(leaves_484) == { (leaves_484[l_482]): l_482 \in DOMAIN leaves_484 }

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }, Str) => Set(Int));
*)
leavesOf(st_356, acct_356) ==
  { l_354 \in DOMAIN (st_356["leaves"]): st_356["leaves"][l_354] = acct_356 }

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Set(Str));
*)
resultAdmins(st_536, c_536) ==
  IF c_536["policy_update"] \/ c_536["kind"] = "disband"
  THEN c_536["result_admins"]
  ELSE IF c_536["kind"] = "grant"
  THEN st_536["admins"] \union {c_536["target"]}
  ELSE IF c_536["kind"] = "revoke"
  THEN st_536["admins"] \ {c_536["target"]}
  ELSE st_536["admins"]

VARIABLE
  (*
    @type: { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) };
  *)
  s

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }) => Bool);
*)
outboundBlocked(c_925, st_925) ==
  (c_925["local"] /\ st_925["disbanding_gate"]) /\ c_925["kind"] /= "disband"

(*
  @type: (() => Int);
*)
Disbanded == 5

(*
  @type: (() => Int);
*)
Reinitialized == 6

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: (() => Bool);
*)
init ==
  s
      = [leaves |->
          SetAsFun({ <<0, "a0">>, <<1, "a1">>, <<2, "a2">>, <<3, "a2">> }),
        members |-> { "a0", "a1", "a2" },
        admins |-> { "a0", "a1" },
        epoch |-> 1,
        required |-> {},
        ever_required_disband |-> FALSE,
        terminal |-> FALSE,
        terminal_lifecycle |-> 0,
        terminal_at_epoch |-> -1,
        pending |-> {},
        disbanding_gate |-> FALSE,
        dispositions |-> SetAsFun({}),
        commits |-> SetAsFun({}),
        applied |-> {},
        nextId |-> 1,
        produce_events |-> <<>>,
        validate_events |-> <<>>]

(*
  @type: (({ alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool }) => Bool);
*)
attemptProduce(input_1433) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted ==
    ((((input_1433["fields_exact"] /\ input_1433["event_id_exact"])
            /\ input_1433["signature_valid"])
          /\ ~(input_1433["extra_tags"]))
        /\ ~(input_1433["alternate_content"]))
      /\ ~(input_1433["stale"])
  IN
  LET (*
    @type: (() => { accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } });
  *)
  ev == [input |-> input_1433, accepted |-> accepted]
  IN
  s' := [ s EXCEPT !["produce_events"] = Append(s["produce_events"], (ev)) ]

(*
  @type: (({ bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool }) => Bool);
*)
attemptValidate(env_1478) ==
  LET (*
    @type: (() => Bool);
  *)
  accepted ==
    ((env_1478["signer_pubkey_valid"] /\ env_1478["created_at"] >= 1)
        /\ env_1478["created_at"] <= MaxSafeTimestamp)
      /\ env_1478["signature_valid"]
  IN
  LET (*
    @type: (() => { accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } });
  *)
  ev == [envelope |-> env_1478, accepted |-> accepted]
  IN
  s' := [ s EXCEPT !["validate_events"] = Append(s["validate_events"], (ev)) ]

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => (Int -> Str));
*)
resultLeaves(st_468, c_468) ==
  IF c_468["kind"] = "invite"
  THEN LET (*@type: (() => (Int -> Str)); *) __quint_var3 == st_468["leaves"] IN
  LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
  [
    __quint_var5 \in {c_468["target_leaf"]} \union __quint_var4 |->
      IF __quint_var5 = c_468["target_leaf"]
      THEN c_468["target"]
      ELSE (__quint_var3)[__quint_var5]
  ]
  ELSE IF c_468["kind"] = "remove"
  THEN withoutLeaves(st_468["leaves"], (leavesOf(st_468, c_468["target"])))
  ELSE IF c_468["kind"] = "same_account_remove"
  THEN withoutLeaves(st_468["leaves"], {c_468["target_leaf"]})
  ELSE IF c_468["kind"] = "self_remove"
  THEN withoutLeaves(st_468["leaves"], {c_468["sender_leaf"]})
  ELSE IF c_468["kind"] = "disband"
  THEN SetAsFun({<<c_468["committer_leaf"], c_468["committer"]>>})
  ELSE st_468["leaves"]

(*
  @type: (() => Bool);
*)
randomProduce ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN ProduceChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((ProduceChoices)))}:
    attemptProduce((ProduceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomValidate ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN ValidateChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((ValidateChoices)))}:
    attemptValidate((ValidateChoices)[(idx + 1)])

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Bool);
*)
resultingAdminPolicyOk(st_558, c_558) ==
  Cardinality((resultAdmins(st_558, c_558))) > 0
    /\ resultAdmins(st_558, c_558)
      \subseteq leafAccounts((resultLeaves(st_558, c_558)))

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) });
*)
applyCommit(st_997, c_997) ==
  LET (*
    @type: (() => (Int -> Str));
  *)
  newLeaves == resultLeaves(st_997, c_997)
  IN
  [
    [
      [
        [
          [
            [ st_997 EXCEPT !["leaves"] = newLeaves ] EXCEPT
              !["members"] = leafAccounts((newLeaves))
          ] EXCEPT
            !["admins"] = resultAdmins(st_997, c_997)
        ] EXCEPT
          !["epoch"] = st_997["epoch"] + 1
      ] EXCEPT
        !["required"] =
          IF c_997["kind"] = "enable_disband"
          THEN st_997["required"] \union {(DisbandComponent)}
          ELSE IF c_997["kind"] = "enable_account_devices"
          THEN st_997["required"] \union {(AccountDevicesComponent)}
          ELSE st_997["required"]
    ] EXCEPT
      !["ever_required_disband"] =
        st_997["ever_required_disband"] \/ c_997["kind"] = "enable_disband"
  ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) }) => Bool);
*)
validCommit(c_905, st_905) ==
  LET (*
    @type: (() => Bool);
  *)
  committerLeafOk ==
    c_905["committer_leaf"] \in DOMAIN (st_905["leaves"])
      /\ st_905["leaves"][c_905["committer_leaf"]] = c_905["committer"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  senderLeafOk ==
    c_905["sender_leaf"] \in DOMAIN (st_905["leaves"])
      /\ st_905["leaves"][c_905["sender_leaf"]] = c_905["sender"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  admin == c_905["committer"] \in st_905["admins"]
  IN
  ~(st_905["terminal"])
    /\ c_905["source_epoch"] = st_905["epoch"]
    /\ committerLeafOk
    /\ c_905["committer"] \in st_905["members"]
    /\ (((c_905["kind"] = "self_update" \/ c_905["kind"] = "self_remove")
        \/ c_905["kind"] = "same_account_remove")
      \/ isPrivileged(c_905["kind"]))
    /\ (c_905["policy_update"] => admin)
    /\ resultingAdminPolicyOk(st_905, c_905)
    /\ (c_905["kind"] = "invite"
      => (admin /\ ~(c_905["target"] \in st_905["members"]))
        /\ ~(c_905["target_leaf"] \in DOMAIN (st_905["leaves"])))
    /\ (c_905["kind"] = "grant"
      => (admin /\ c_905["target"] \in st_905["members"])
        /\ ~(c_905["target"] \in st_905["admins"]))
    /\ (c_905["kind"] = "revoke"
      => admin /\ c_905["target"] \in st_905["admins"])
    /\ (c_905["kind"] = "remove"
      => (admin /\ c_905["target"] \in st_905["members"])
        /\ c_905["target"] /= c_905["committer"])
    /\ (c_905["kind"] = "same_account_remove"
      => (((AccountDevicesComponent \in st_905["required"]
              /\ c_905["target_leaf"] \in DOMAIN (st_905["leaves"]))
            /\ st_905["leaves"][c_905["target_leaf"]] = c_905["committer"])
          /\ c_905["target_leaf"] /= c_905["committer_leaf"])
        /\ c_905["target"] = c_905["committer"])
    /\ (c_905["kind"] = "self_remove"
      => ((senderLeafOk /\ c_905["target"] = c_905["sender"])
          /\ ~(c_905["sender"] \in st_905["admins"]))
        /\ c_905["committer_leaf"] /= c_905["sender_leaf"])
    /\ (c_905["kind"] = "enable_disband"
      => (admin /\ c_905["shape"] /= "standalone") /\ c_905["enable_component"])
    /\ (c_905["kind"] = "enable_account_devices" => admin)
    /\ (c_905["kind"] = "disband"
      => (((admin /\ c_905["shape"] = "inline") /\ c_905["lifecycle_required"])
          /\ DisbandComponent \in st_905["required"])
        /\ c_905["result_admins"] = {c_905["committer"]})
    /\ (c_905["kind"] = "reinit" => admin /\ c_905["shape"] = "inline")

(*
  @type: ((Int) => Bool);
*)
resolve(cid_1381) ==
  LET (*
    @type: (() => { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
  *)
  c == s["commits"][cid_1381]
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) });
  *)
  after == applyCommit(s, (c))
  IN
  LET (*@type: (() => Bool); *) isTerminal == isTerminalKind((c)["kind"]) IN
  cid_1381 \in s["pending"]
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [ (after) EXCEPT !["terminal"] = isTerminal ] EXCEPT
                      !["terminal_lifecycle"] =
                        IF (c)["kind"] = "disband"
                        THEN Disbanded
                        ELSE IF (c)["kind"] = "reinit"
                        THEN Reinitialized
                        ELSE s["terminal_lifecycle"]
                  ] EXCEPT
                    !["terminal_at_epoch"] =
                      IF isTerminal
                      THEN s["epoch"] + 1
                      ELSE s["terminal_at_epoch"]
                ] EXCEPT
                  !["pending"] = {}
              ] EXCEPT
                !["disbanding_gate"] =
                  s["disbanding_gate"] /\ (c)["kind"] /= "disband"
            ] EXCEPT
              !["dispositions"] =
                (LET (*
                  @type: (((Int -> Str), Int) => (Int -> Str));
                *)
                __QUINT_LAMBDA1(acc_1346, p_1346) ==
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var8 == acc_1346
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var9 == DOMAIN __quint_var8
                  IN
                  [
                    __quint_var10 \in {p_1346} \union __quint_var9 |->
                      IF __quint_var10 = p_1346
                      THEN IF p_1346 = cid_1381 THEN Accepted ELSE Stale
                      ELSE (__quint_var8)[__quint_var10]
                  ]
                IN
                ApaFoldSet(__QUINT_LAMBDA1, s["dispositions"], s["pending"]))
          ] EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }));
              *)
              __quint_var11 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var12 == DOMAIN __quint_var11
              IN
              [
                __quint_var13 \in {cid_1381} \union __quint_var12 |->
                  IF __quint_var13 = cid_1381
                  THEN [
                    [ (c) EXCEPT !["post_members"] = (after)["members"] ] EXCEPT
                      !["post_admins"] = (after)["admins"]
                  ]
                  ELSE (__quint_var11)[__quint_var13]
              ]
        ] EXCEPT
          !["applied"] = s["applied"] \union {cid_1381}
      ]

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Bool);
*)
attempt(c_1250) ==
  LET (*@type: (() => Bool); *) blocked == outboundBlocked(c_1250, s) IN
  LET (*@type: (() => Bool); *) ok == ~blocked /\ validCommit(c_1250, s) IN
  LET (*
    @type: (() => Bool);
  *)
  immediate ==
    (ok /\ ~(isTerminalKind(c_1250["kind"]))) /\ Cardinality(s["pending"]) = 0
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), produce_events: Seq({ accepted: Bool, input: { alternate_content: Bool, event_id_exact: Bool, extra_tags: Bool, fields_exact: Bool, signature_valid: Bool, stale: Bool } }), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int, validate_events: Seq({ accepted: Bool, envelope: { bounded_time_rule: Bool, created_at: Int, local_clock: Int, signature_valid: Bool, signer_pubkey_valid: Bool } }) });
  *)
  appliedState == IF immediate THEN applyCommit(s, c_1250) ELSE s
  IN
  LET (*
    @type: (() => { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
  *)
  mc ==
    [
      [
        [
          [
            [
              [
                [ c_1250 EXCEPT !["parent_leaves"] = s["leaves"] ] EXCEPT
                  !["parent_members"] = s["members"]
              ] EXCEPT
                !["parent_admins"] = s["admins"]
            ] EXCEPT
              !["parent_required"] = s["required"]
          ] EXCEPT
            !["parent_gate"] = s["disbanding_gate"]
        ] EXCEPT
          !["post_members"] =
            IF immediate THEN (appliedState)["members"] ELSE {}
      ] EXCEPT
        !["post_admins"] = IF immediate THEN (appliedState)["admins"] ELSE {}
    ]
  IN
  ~(c_1250["id"] \in DOMAIN (s["commits"]))
    /\ s'
      := [
        [
          [
            [
              [
                [
                  (appliedState) EXCEPT
                    !["commits"] =
                      LET (*
                        @type: (() => (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }));
                      *)
                      __quint_var14 == s["commits"]
                      IN
                      LET (*
                        @type: (() => Set(Int));
                      *)
                      __quint_var15 == DOMAIN __quint_var14
                      IN
                      [
                        __quint_var16 \in {c_1250["id"]} \union __quint_var15 |->
                          IF __quint_var16 = c_1250["id"]
                          THEN mc
                          ELSE (__quint_var14)[__quint_var16]
                      ]
                ] EXCEPT
                  !["dispositions"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var17 == s["dispositions"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var18 == DOMAIN __quint_var17
                    IN
                    [
                      __quint_var19 \in {c_1250["id"]} \union __quint_var18 |->
                        IF __quint_var19 = c_1250["id"]
                        THEN IF blocked
                        THEN OutboundBlocked
                        ELSE IF immediate
                        THEN Accepted
                        ELSE IF ok THEN Deferred ELSE AuthorizationFailed
                        ELSE (__quint_var17)[__quint_var19]
                    ]
              ] EXCEPT
                !["applied"] =
                  IF immediate
                  THEN s["applied"] \union {c_1250["id"]}
                  ELSE s["applied"]
            ] EXCEPT
              !["pending"] =
                IF ok /\ ~immediate
                THEN s["pending"] \union {c_1250["id"]}
                ELSE s["pending"]
          ] EXCEPT
            !["disbanding_gate"] =
              s["disbanding_gate"]
                \/ ((ok /\ c_1250["local"]) /\ c_1250["kind"] = "disband")
        ] EXCEPT
          !["nextId"] =
            IF c_1250["id"] >= s["nextId"]
            THEN c_1250["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
randomAttempt ==
  \E k \in 0 .. 15:
    \E cl \in 0 .. 7:
      \E honest \in 0 .. 4:
        \E other \in Accounts:
          \E target \in Accounts:
            \E selfTarget \in 0 .. 3:
              \E targetLeaf \in { 0, 1, 2, 3, 4, 5 }:
                \E senderLeaf \in { 0, 1, 2, 3 }:
                  \E shapeDraw \in 0 .. 3:
                    \E enableDraw \in 0 .. 3:
                      \E resultDraw \in 0 .. 3:
                        \E local \in { TRUE, FALSE }:
                          \E policy \in 0 .. 2:
                            LET (*
                              @type: (() => Str);
                            *)
                            kind ==
                              IF k = 0
                              THEN "invite"
                              ELSE IF k <= 2
                              THEN "remove"
                              ELSE IF k = 3
                              THEN "grant"
                              ELSE IF k = 4
                              THEN "revoke"
                              ELSE IF k = 5
                              THEN "self_update"
                              ELSE IF k = 6
                              THEN "self_remove"
                              ELSE IF k <= 8
                              THEN "same_account_remove"
                              ELSE IF k <= 10
                              THEN "enable_disband"
                              ELSE IF k <= 12
                              THEN "enable_account_devices"
                              ELSE IF k <= 14 THEN "disband" ELSE "reinit"
                            IN
                            LET (*
                              @type: (() => Int);
                            *)
                            committerLeaf ==
                              IF cl < 3
                              THEN 0
                              ELSE IF cl < 5
                              THEN 2
                              ELSE IF cl = 5 THEN 3 ELSE IF cl = 6 THEN 1 ELSE 4
                            IN
                            LET (*
                              @type: (() => Str);
                            *)
                            committer ==
                              IF honest < 4
                                /\ committerLeaf \in DOMAIN (s["leaves"])
                              THEN s["leaves"][(committerLeaf)]
                              ELSE other
                            IN
                            LET (*
                              @type: (() => Str);
                            *)
                            tgt ==
                              IF selfTarget < 2 /\ kind = "same_account_remove"
                              THEN committer
                              ELSE target
                            IN
                            LET (*
                              @type: (() => { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
                            *)
                            c ==
                              [id |-> s["nextId"],
                                committer |-> committer,
                                committer_leaf |-> committerLeaf,
                                source_epoch |-> s["epoch"],
                                kind |-> kind,
                                target |-> tgt,
                                target_leaf |-> targetLeaf,
                                sender |-> tgt,
                                sender_leaf |-> senderLeaf,
                                shape |->
                                  IF shapeDraw < 2
                                  THEN "inline"
                                  ELSE IF shapeDraw = 2
                                  THEN "by_reference"
                                  ELSE "standalone",
                                enable_component |-> enableDraw < 3,
                                lifecycle_required |-> TRUE,
                                local |-> local,
                                policy_update |-> policy = 0 /\ kind = "remove",
                                result_admins |->
                                  IF kind = "remove"
                                  THEN s["admins"] \ {(tgt)}
                                  ELSE IF resultDraw < 3
                                  THEN {(committer)}
                                  ELSE s["admins"],
                                parent_leaves |-> SetAsFun({}),
                                parent_members |-> {},
                                parent_admins |-> {},
                                parent_required |-> {},
                                parent_gate |-> FALSE,
                                post_members |-> {},
                                post_admins |-> {}]
                            IN
                            s["nextId"] < 300 /\ attempt((c))

(*
  @type: (() => Bool);
*)
step ==
  \E choice \in 0 .. 13:
    \E back \in { 1, 2, 3 }:
      (choice <= 9 /\ randomAttempt)
        \/ (choice <= 11 /\ resolve((s["nextId"] - back)))
        \/ (choice = 12 /\ randomProduce)
        \/ (choice = 13 /\ randomValidate)

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
