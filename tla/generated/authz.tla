--------------------------------- MODULE authz ---------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
Accounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (() => Str);
*)
DisbandComponent == "0x800c"

(*
  @type: (() => Str);
*)
AccountDevicesComponent == "0x800d"

(*
  @type: (() => Str);
*)
OutboundBlocked == "outbound_blocked"

(*
  @type: ((Str) => Bool);
*)
isPrivileged(kind_110) ==
  ((((((kind_110 = "invite" \/ kind_110 = "remove") \/ kind_110 = "grant")
            \/ kind_110 = "revoke")
          \/ kind_110 = "enable_disband")
        \/ kind_110 = "enable_account_devices")
      \/ kind_110 = "disband")
    \/ kind_110 = "reinit"

(*
  @type: ((Str) => Bool);
*)
isTerminalKind(kind_122) == kind_122 = "disband" \/ kind_122 = "reinit"

(*
  @type: (((Int -> Str), Set(Int)) => (Int -> Str));
*)
withoutLeaves(leaves_171, gone_171) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA0(acc_169, l_169) ==
    LET (*@type: (() => (Int -> Str)); *) __quint_var0 == acc_169 IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {l_169} \union __quint_var1 |->
        IF __quint_var2 = l_169
        THEN leaves_171[l_169]
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN leaves_171 \ gone_171)))

(*
  @type: (((Int -> Str)) => Set(Str));
*)
leafAccounts(leaves_272) == { (leaves_272[l_270]): l_270 \in DOMAIN leaves_272 }

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, Str) => Set(Int));
*)
leavesOf(st_144, acct_144) ==
  { l_142 \in DOMAIN (st_144["leaves"]): st_144["leaves"][l_142] = acct_144 }

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Set(Str));
*)
resultAdmins(st_324, c_324) ==
  IF c_324["policy_update"] \/ c_324["kind"] = "disband"
  THEN c_324["result_admins"]
  ELSE IF c_324["kind"] = "grant"
  THEN st_324["admins"] \union {c_324["target"]}
  ELSE IF c_324["kind"] = "revoke"
  THEN st_324["admins"] \ {c_324["target"]}
  ELSE st_324["admins"]

VARIABLE
  (*
    @type: { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int };
  *)
  s

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }) => Bool);
*)
outboundBlocked(c_713, st_713) ==
  (c_713["local"] /\ st_713["disbanding_gate"]) /\ c_713["kind"] /= "disband"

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
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => (Int -> Str));
*)
resultLeaves(st_256, c_256) ==
  IF c_256["kind"] = "invite"
  THEN LET (*@type: (() => (Int -> Str)); *) __quint_var3 == st_256["leaves"] IN
  LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
  [
    __quint_var5 \in {c_256["target_leaf"]} \union __quint_var4 |->
      IF __quint_var5 = c_256["target_leaf"]
      THEN c_256["target"]
      ELSE (__quint_var3)[__quint_var5]
  ]
  ELSE IF c_256["kind"] = "remove"
  THEN withoutLeaves(st_256["leaves"], (leavesOf(st_256, c_256["target"])))
  ELSE IF c_256["kind"] = "same_account_remove"
  THEN withoutLeaves(st_256["leaves"], {c_256["target_leaf"]})
  ELSE IF c_256["kind"] = "self_remove"
  THEN withoutLeaves(st_256["leaves"], {c_256["sender_leaf"]})
  ELSE IF c_256["kind"] = "disband"
  THEN SetAsFun({<<c_256["committer_leaf"], c_256["committer"]>>})
  ELSE st_256["leaves"]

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
        nextId |-> 1]

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Bool);
*)
resultingAdminPolicyOk(st_346, c_346) ==
  Cardinality((resultAdmins(st_346, c_346))) > 0
    /\ resultAdmins(st_346, c_346)
      \subseteq leafAccounts((resultLeaves(st_346, c_346)))

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
*)
applyCommit(st_785, c_785) ==
  LET (*
    @type: (() => (Int -> Str));
  *)
  newLeaves == resultLeaves(st_785, c_785)
  IN
  [
    [
      [
        [
          [
            [ st_785 EXCEPT !["leaves"] = newLeaves ] EXCEPT
              !["members"] = leafAccounts((newLeaves))
          ] EXCEPT
            !["admins"] = resultAdmins(st_785, c_785)
        ] EXCEPT
          !["epoch"] = st_785["epoch"] + 1
      ] EXCEPT
        !["required"] =
          IF c_785["kind"] = "enable_disband"
          THEN st_785["required"] \union {(DisbandComponent)}
          ELSE IF c_785["kind"] = "enable_account_devices"
          THEN st_785["required"] \union {(AccountDevicesComponent)}
          ELSE st_785["required"]
    ] EXCEPT
      !["ever_required_disband"] =
        st_785["ever_required_disband"] \/ c_785["kind"] = "enable_disband"
  ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }) => Bool);
*)
validCommit(c_693, st_693) ==
  LET (*
    @type: (() => Bool);
  *)
  committerLeafOk ==
    c_693["committer_leaf"] \in DOMAIN (st_693["leaves"])
      /\ st_693["leaves"][c_693["committer_leaf"]] = c_693["committer"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  senderLeafOk ==
    c_693["sender_leaf"] \in DOMAIN (st_693["leaves"])
      /\ st_693["leaves"][c_693["sender_leaf"]] = c_693["sender"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  admin == c_693["committer"] \in st_693["admins"]
  IN
  ~(st_693["terminal"])
    /\ c_693["source_epoch"] = st_693["epoch"]
    /\ committerLeafOk
    /\ c_693["committer"] \in st_693["members"]
    /\ (((c_693["kind"] = "self_update" \/ c_693["kind"] = "self_remove")
        \/ c_693["kind"] = "same_account_remove")
      \/ isPrivileged(c_693["kind"]))
    /\ (c_693["policy_update"] => admin)
    /\ resultingAdminPolicyOk(st_693, c_693)
    /\ (c_693["kind"] = "invite"
      => (admin /\ ~(c_693["target"] \in st_693["members"]))
        /\ ~(c_693["target_leaf"] \in DOMAIN (st_693["leaves"])))
    /\ (c_693["kind"] = "grant"
      => (admin /\ c_693["target"] \in st_693["members"])
        /\ ~(c_693["target"] \in st_693["admins"]))
    /\ (c_693["kind"] = "revoke"
      => admin /\ c_693["target"] \in st_693["admins"])
    /\ (c_693["kind"] = "remove"
      => (admin /\ c_693["target"] \in st_693["members"])
        /\ c_693["target"] /= c_693["committer"])
    /\ (c_693["kind"] = "same_account_remove"
      => (((AccountDevicesComponent \in st_693["required"]
              /\ c_693["target_leaf"] \in DOMAIN (st_693["leaves"]))
            /\ st_693["leaves"][c_693["target_leaf"]] = c_693["committer"])
          /\ c_693["target_leaf"] /= c_693["committer_leaf"])
        /\ c_693["target"] = c_693["committer"])
    /\ (c_693["kind"] = "self_remove"
      => ((senderLeafOk /\ c_693["target"] = c_693["sender"])
          /\ ~(c_693["sender"] \in st_693["admins"]))
        /\ c_693["committer_leaf"] /= c_693["sender_leaf"])
    /\ (c_693["kind"] = "enable_disband"
      => (admin /\ c_693["shape"] /= "standalone") /\ c_693["enable_component"])
    /\ (c_693["kind"] = "enable_account_devices" => admin)
    /\ (c_693["kind"] = "disband"
      => (((admin /\ c_693["shape"] = "inline") /\ c_693["lifecycle_required"])
          /\ DisbandComponent \in st_693["required"])
        /\ c_693["result_admins"] = {c_693["committer"]})
    /\ (c_693["kind"] = "reinit" => admin /\ c_693["shape"] = "inline")

(*
  @type: ((Int) => Bool);
*)
resolve(cid_1165) ==
  LET (*
    @type: (() => { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
  *)
  c == s["commits"][cid_1165]
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
  *)
  after == applyCommit(s, (c))
  IN
  LET (*@type: (() => Bool); *) isTerminal == isTerminalKind((c)["kind"]) IN
  cid_1165 \in s["pending"]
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
                __QUINT_LAMBDA1(acc_1130, p_1130) ==
                  LET (*
                    @type: (() => (Int -> Str));
                  *)
                  __quint_var6 == acc_1130
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var7 == DOMAIN __quint_var6
                  IN
                  [
                    __quint_var8 \in {p_1130} \union __quint_var7 |->
                      IF __quint_var8 = p_1130
                      THEN IF p_1130 = cid_1165 THEN Accepted ELSE Stale
                      ELSE (__quint_var6)[__quint_var8]
                  ]
                IN
                ApaFoldSet(__QUINT_LAMBDA1, s["dispositions"], s["pending"]))
          ] EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }));
              *)
              __quint_var9 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {cid_1165} \union __quint_var10 |->
                  IF __quint_var11 = cid_1165
                  THEN [
                    [ (c) EXCEPT !["post_members"] = (after)["members"] ] EXCEPT
                      !["post_admins"] = (after)["admins"]
                  ]
                  ELSE (__quint_var9)[__quint_var11]
              ]
        ] EXCEPT
          !["applied"] = s["applied"] \union {cid_1165}
      ]

(*
  @type: (({ committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Bool);
*)
attempt(c_1034) ==
  LET (*@type: (() => Bool); *) blocked == outboundBlocked(c_1034, s) IN
  LET (*@type: (() => Bool); *) ok == ~blocked /\ validCommit(c_1034, s) IN
  LET (*
    @type: (() => Bool);
  *)
  immediate ==
    (ok /\ ~(isTerminalKind(c_1034["kind"]))) /\ Cardinality(s["pending"]) = 0
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, local: Bool, parent_admins: Set(Str), parent_gate: Bool, parent_leaves: (Int -> Str), parent_members: Set(Str), parent_required: Set(Str), policy_update: Bool, post_admins: Set(Str), post_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), disbanding_gate: Bool, dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending: Set(Int), required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
  *)
  appliedState == IF immediate THEN applyCommit(s, c_1034) ELSE s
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
                [ c_1034 EXCEPT !["parent_leaves"] = s["leaves"] ] EXCEPT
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
  ~(c_1034["id"] \in DOMAIN (s["commits"]))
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
                      __quint_var12 == s["commits"]
                      IN
                      LET (*
                        @type: (() => Set(Int));
                      *)
                      __quint_var13 == DOMAIN __quint_var12
                      IN
                      [
                        __quint_var14 \in {c_1034["id"]} \union __quint_var13 |->
                          IF __quint_var14 = c_1034["id"]
                          THEN mc
                          ELSE (__quint_var12)[__quint_var14]
                      ]
                ] EXCEPT
                  !["dispositions"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var15 == s["dispositions"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var16 == DOMAIN __quint_var15
                    IN
                    [
                      __quint_var17 \in {c_1034["id"]} \union __quint_var16 |->
                        IF __quint_var17 = c_1034["id"]
                        THEN IF blocked
                        THEN OutboundBlocked
                        ELSE IF immediate
                        THEN Accepted
                        ELSE IF ok THEN Deferred ELSE AuthorizationFailed
                        ELSE (__quint_var15)[__quint_var17]
                    ]
              ] EXCEPT
                !["applied"] =
                  IF immediate
                  THEN s["applied"] \union {c_1034["id"]}
                  ELSE s["applied"]
            ] EXCEPT
              !["pending"] =
                IF ok /\ ~immediate
                THEN s["pending"] \union {c_1034["id"]}
                ELSE s["pending"]
          ] EXCEPT
            !["disbanding_gate"] =
              s["disbanding_gate"]
                \/ ((ok /\ c_1034["local"]) /\ c_1034["kind"] = "disband")
        ] EXCEPT
          !["nextId"] =
            IF c_1034["id"] >= s["nextId"]
            THEN c_1034["id"] + 1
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
step == \E back \in { 1, 2, 3 }: randomAttempt \/ resolve((s["nextId"] - back))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
