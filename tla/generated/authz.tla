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
  @type: ((Str) => Bool);
*)
isPrivileged(kind_99) ==
  ((((((kind_99 = "invite" \/ kind_99 = "remove") \/ kind_99 = "grant")
            \/ kind_99 = "revoke")
          \/ kind_99 = "enable_disband")
        \/ kind_99 = "enable_account_devices")
      \/ kind_99 = "disband")
    \/ kind_99 = "reinit"

(*
  @type: (({ committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Str);
*)
effectKind(c_568) ==
  IF c_568["kind"] = "invite"
  THEN "members+"
  ELSE IF c_568["kind"] = "remove"
  THEN "members-"
  ELSE IF c_568["kind"] = "same_account_remove"
  THEN "leave_leaf"
  ELSE IF c_568["kind"] = "grant"
  THEN "admins+"
  ELSE IF c_568["kind"] = "revoke"
  THEN "admins-"
  ELSE IF c_568["kind"] = "self_remove"
  THEN "self_remove_leaf"
  ELSE IF c_568["kind"] = "enable_disband"
  THEN "enable_disband"
  ELSE IF c_568["kind"] = "enable_account_devices"
  THEN "enable_account_devices"
  ELSE IF c_568["kind"] = "disband"
  THEN "disband"
  ELSE IF c_568["kind"] = "reinit" THEN "reinit" ELSE "self_update"

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, Str) => Set(Int));
*)
leavesOf(st_121, acct_121) ==
  { l_119 \in DOMAIN (st_121["leaves"]): st_121["leaves"][l_119] = acct_121 }

VARIABLE
  (*
    @type: { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int };
  *)
  s

(*
  @type: (() => Str);
*)
Stale == "stale"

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
Deferred == "deferred"

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: (({ committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }) => Bool);
*)
validCommit(c_472, st_472) ==
  LET (*
    @type: (() => Bool);
  *)
  committerLeafOk ==
    c_472["committer_leaf"] \in DOMAIN (st_472["leaves"])
      /\ st_472["leaves"][c_472["committer_leaf"]] = c_472["committer"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  senderLeafOk ==
    c_472["sender_leaf"] \in DOMAIN (st_472["leaves"])
      /\ st_472["leaves"][c_472["sender_leaf"]] = c_472["sender"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  admin == c_472["committer"] \in st_472["admins"]
  IN
  ~(st_472["terminal"])
    /\ st_472["pending_terminal_id"] = 0
    /\ c_472["source_epoch"] = st_472["epoch"]
    /\ committerLeafOk
    /\ c_472["committer"] \in st_472["members"]
    /\ (((c_472["kind"] = "self_update" \/ c_472["kind"] = "self_remove")
        \/ c_472["kind"] = "same_account_remove")
      \/ isPrivileged(c_472["kind"]))
    /\ (c_472["kind"] = "invite"
      => (admin /\ ~(c_472["target"] \in st_472["members"]))
        /\ ~(c_472["target_leaf"] \in DOMAIN (st_472["leaves"])))
    /\ (c_472["kind"] = "grant"
      => (admin /\ c_472["target"] \in st_472["members"])
        /\ ~(c_472["target"] \in st_472["admins"]))
    /\ (c_472["kind"] = "revoke"
      => (admin /\ c_472["target"] \in st_472["admins"])
        /\ Cardinality(st_472["admins"]) > 1)
    /\ (c_472["kind"] = "remove"
      => (admin /\ c_472["target"] \in st_472["members"])
        /\ c_472["target"] /= c_472["committer"])
    /\ (c_472["kind"] = "same_account_remove"
      => (((AccountDevicesComponent \in st_472["required"]
              /\ c_472["target_leaf"] \in DOMAIN (st_472["leaves"]))
            /\ st_472["leaves"][c_472["target_leaf"]] = c_472["committer"])
          /\ c_472["target_leaf"] /= c_472["committer_leaf"])
        /\ c_472["target"] = c_472["committer"])
    /\ (c_472["kind"] = "self_remove"
      => ((senderLeafOk /\ c_472["target"] = c_472["sender"])
          /\ ~(c_472["sender"] \in st_472["admins"]))
        /\ c_472["committer_leaf"] /= c_472["sender_leaf"])
    /\ (c_472["kind"] = "enable_disband"
      => (admin /\ c_472["shape"] /= "standalone") /\ c_472["enable_component"])
    /\ (c_472["kind"] = "enable_account_devices" => admin)
    /\ (c_472["kind"] = "disband"
      => (((admin /\ c_472["shape"] = "inline") /\ c_472["lifecycle_required"])
          /\ DisbandComponent \in st_472["required"])
        /\ c_472["result_admins"] = {c_472["committer"]})
    /\ (c_472["kind"] = "reinit" => admin /\ c_472["shape"] = "inline")

(*
  @type: (() => Bool);
*)
dropPending ==
  s["pending_terminal_id"] /= 0
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["dispositions"] =
                LET (*
                  @type: (() => (Int -> Str));
                *)
                __quint_var0 == s["dispositions"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var1 == DOMAIN __quint_var0
                IN
                [
                  __quint_var2 \in
                    {s["pending_terminal_id"]} \union __quint_var1 |->
                    IF __quint_var2 = s["pending_terminal_id"]
                    THEN Stale
                    ELSE (__quint_var0)[__quint_var2]
                ]
          ] EXCEPT
            !["pending_terminal_id"] = 0
        ] EXCEPT
          !["pending_terminal_kind"] = ""
      ]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [leaves |->
          SetAsFun({ <<0, "a0">>, <<1, "a1">>, <<2, "a2">>, <<3, "a2">> }),
        members |-> { "a0", "a1", "a2" },
        admins |-> {"a0"},
        epoch |-> 1,
        required |-> {},
        ever_required_disband |-> FALSE,
        terminal |-> FALSE,
        terminal_lifecycle |-> 0,
        terminal_at_epoch |-> -1,
        pending_terminal_id |-> 0,
        pending_terminal_kind |-> "",
        dispositions |-> SetAsFun({}),
        commits |-> SetAsFun({}),
        applied |-> {},
        last_from_epoch |-> 1,
        last_effect |-> "",
        rejected_count |-> 0,
        nextId |-> 1]

(*
  @type: (({ admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }, { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
*)
applyNonTerminal(st_807, c_807) ==
  LET (*
    @type: (() => (Int -> Str));
  *)
  newLeaves ==
    IF c_807["kind"] = "invite"
    THEN LET (*
      @type: (() => (Int -> Str));
    *)
    __quint_var3 == st_807["leaves"]
    IN
    LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
    [
      __quint_var5 \in {c_807["target_leaf"]} \union __quint_var4 |->
        IF __quint_var5 = c_807["target_leaf"]
        THEN c_807["target"]
        ELSE (__quint_var3)[__quint_var5]
    ]
    ELSE IF c_807["kind"] = "remove"
    THEN (LET (*
      @type: (((Int -> Str), Int) => (Int -> Str));
    *)
    __QUINT_LAMBDA0(acc_622, l_622) ==
      LET (*@type: (() => (Int -> Str)); *) __quint_var6 == acc_622 IN
      LET (*@type: (() => Set(Int)); *) __quint_var7 == DOMAIN __quint_var6 IN
      [
        __quint_var8 \in {l_622} \union __quint_var7 |->
          IF __quint_var8 = l_622
          THEN st_807["leaves"][l_622]
          ELSE (__quint_var6)[__quint_var8]
      ]
    IN
    ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), {
      l_609 \in DOMAIN (st_807["leaves"]):
        st_807["leaves"][l_609] /= c_807["target"]
    }))
    ELSE IF c_807["kind"] = "same_account_remove"
    THEN (LET (*
      @type: (((Int -> Str), Int) => (Int -> Str));
    *)
    __QUINT_LAMBDA1(acc_652, l_652) ==
      LET (*@type: (() => (Int -> Str)); *) __quint_var9 == acc_652 IN
      LET (*@type: (() => Set(Int)); *) __quint_var10 == DOMAIN __quint_var9 IN
      [
        __quint_var11 \in {l_652} \union __quint_var10 |->
          IF __quint_var11 = l_652
          THEN st_807["leaves"][l_652]
          ELSE (__quint_var9)[__quint_var11]
      ]
    IN
    ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), {
      l_639 \in DOMAIN (st_807["leaves"]):
        l_639 /= c_807["target_leaf"]
    }))
    ELSE IF c_807["kind"] = "self_remove"
    THEN (LET (*
      @type: (((Int -> Str), Int) => (Int -> Str));
    *)
    __QUINT_LAMBDA2(acc_682, l_682) ==
      LET (*@type: (() => (Int -> Str)); *) __quint_var12 == acc_682 IN
      LET (*@type: (() => Set(Int)); *) __quint_var13 == DOMAIN __quint_var12 IN
      [
        __quint_var14 \in {l_682} \union __quint_var13 |->
          IF __quint_var14 = l_682
          THEN st_807["leaves"][l_682]
          ELSE (__quint_var12)[__quint_var14]
      ]
    IN
    ApaFoldSet(__QUINT_LAMBDA2, (SetAsFun({})), {
      l_669 \in DOMAIN (st_807["leaves"]):
        l_669 /= c_807["sender_leaf"]
    }))
    ELSE st_807["leaves"]
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  newMembers == { ((newLeaves)[l_698]): l_698 \in DOMAIN newLeaves }
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  baseAdmins == { a_708 \in st_807["admins"]: a_708 \in newMembers }
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  newAdmins ==
    IF c_807["kind"] = "grant"
    THEN baseAdmins \union {c_807["target"]}
    ELSE IF c_807["kind"] = "revoke"
    THEN baseAdmins \ {c_807["target"]}
    ELSE baseAdmins
  IN
  [
    [
      [
        [
          [
            [
              [
                [ st_807 EXCEPT !["leaves"] = newLeaves ] EXCEPT
                  !["members"] = newMembers
              ] EXCEPT
                !["admins"] = newAdmins
            ] EXCEPT
              !["epoch"] = st_807["epoch"] + 1
          ] EXCEPT
            !["required"] =
              IF c_807["kind"] = "enable_disband"
              THEN st_807["required"] \union {(DisbandComponent)}
              ELSE IF c_807["kind"] = "enable_account_devices"
              THEN st_807["required"] \union {(AccountDevicesComponent)}
              ELSE st_807["required"]
        ] EXCEPT
          !["ever_required_disband"] =
            st_807["ever_required_disband"] \/ c_807["kind"] = "enable_disband"
      ] EXCEPT
        !["last_from_epoch"] = st_807["epoch"]
    ] EXCEPT
      !["last_effect"] = effectKind(c_807)
  ]

(*
  @type: (() => Bool);
*)
selectTerminal ==
  LET (*@type: (() => Int); *) cid == s["pending_terminal_id"] IN
  LET (*
    @type: (() => { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
  *)
  c == s["commits"][(cid)]
  IN
  LET (*
    @type: (() => Bool);
  *)
  isDisband == s["pending_terminal_kind"] = "disband"
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
  *)
  newState ==
    IF isDisband
    THEN [
      [
        [
          s EXCEPT
            !["leaves"] =
              SetAsFun({<<(c)["committer_leaf"], (c)["committer"]>>})
        ] EXCEPT
          !["members"] = {(c)["committer"]}
      ] EXCEPT
        !["admins"] = {(c)["committer"]}
    ]
    ELSE s
  IN
  cid /= 0
    /\ cid \in DOMAIN (s["commits"])
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [ (newState) EXCEPT !["epoch"] = s["epoch"] + 1 ] EXCEPT
                          !["terminal"] = TRUE
                      ] EXCEPT
                        !["terminal_lifecycle"] =
                          IF isDisband THEN Disbanded ELSE Reinitialized
                    ] EXCEPT
                      !["terminal_at_epoch"] = s["epoch"] + 1
                  ] EXCEPT
                    !["pending_terminal_id"] = 0
                ] EXCEPT
                  !["pending_terminal_kind"] = ""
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
                    __quint_var17 \in {(cid)} \union __quint_var16 |->
                      IF __quint_var17 = cid
                      THEN Accepted
                      ELSE (__quint_var15)[__quint_var17]
                  ]
            ] EXCEPT
              !["applied"] = s["applied"] \union {(cid)}
          ] EXCEPT
            !["last_from_epoch"] = s["epoch"]
        ] EXCEPT
          !["last_effect"] = IF isDisband THEN "disband" ELSE "reinit"
      ]

(*
  @type: (({ committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }) => Bool);
*)
validCommitRule(c_482, st_482) == validCommit(c_482, st_482)

(*
  @type: (({ committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }) => Bool);
*)
attempt(c_1053) ==
  LET (*
    @type: (() => { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
  *)
  mc ==
    [
      [ c_1053 EXCEPT !["parent_members"] = s["members"] ] EXCEPT
        !["parent_admins"] = s["admins"]
    ]
  IN
  LET (*@type: (() => Bool); *) ok == validCommit(c_1053, s) IN
  LET (*
    @type: (() => Bool);
  *)
  terminalCandidate ==
    ok /\ (c_1053["kind"] = "disband" \/ c_1053["kind"] = "reinit")
  IN
  LET (*
    @type: (() => { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int });
  *)
  appliedState ==
    IF ok /\ ~terminalCandidate THEN applyNonTerminal(s, (mc)) ELSE s
  IN
  ~(c_1053["id"] \in DOMAIN (s["commits"]))
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        (appliedState) EXCEPT
                          !["commits"] =
                            LET (*
                              @type: (() => (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }));
                            *)
                            __quint_var18 == s["commits"]
                            IN
                            LET (*
                              @type: (() => Set(Int));
                            *)
                            __quint_var19 == DOMAIN __quint_var18
                            IN
                            [
                              __quint_var20 \in
                                {c_1053["id"]} \union __quint_var19 |->
                                IF __quint_var20 = c_1053["id"]
                                THEN mc
                                ELSE (__quint_var18)[__quint_var20]
                            ]
                      ] EXCEPT
                        !["dispositions"] =
                          LET (*
                            @type: (() => (Int -> Str));
                          *)
                          __quint_var21 == s["dispositions"]
                          IN
                          LET (*
                            @type: (() => Set(Int));
                          *)
                          __quint_var22 == DOMAIN __quint_var21
                          IN
                          [
                            __quint_var23 \in
                              {c_1053["id"]} \union __quint_var22 |->
                              IF __quint_var23 = c_1053["id"]
                              THEN IF ok /\ ~terminalCandidate
                              THEN Accepted
                              ELSE IF ok THEN Deferred ELSE AuthorizationFailed
                              ELSE (__quint_var21)[__quint_var23]
                          ]
                    ] EXCEPT
                      !["applied"] =
                        IF ok /\ ~terminalCandidate
                        THEN s["applied"] \union {c_1053["id"]}
                        ELSE s["applied"]
                  ] EXCEPT
                    !["pending_terminal_id"] =
                      IF terminalCandidate
                      THEN c_1053["id"]
                      ELSE s["pending_terminal_id"]
                ] EXCEPT
                  !["pending_terminal_kind"] =
                    IF terminalCandidate
                    THEN c_1053["kind"]
                    ELSE s["pending_terminal_kind"]
              ] EXCEPT
                !["last_from_epoch"] =
                  IF ok /\ ~terminalCandidate
                  THEN s["epoch"]
                  ELSE s["last_from_epoch"]
            ] EXCEPT
              !["last_effect"] =
                IF ~ok
                THEN "rejected"
                ELSE IF ok /\ ~terminalCandidate
                THEN effectKind(c_1053)
                ELSE s["last_effect"]
          ] EXCEPT
            !["rejected_count"] =
              IF ok THEN s["rejected_count"] ELSE s["rejected_count"] + 1
        ] EXCEPT
          !["nextId"] =
            IF c_1053["id"] >= s["nextId"]
            THEN c_1053["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }, { admins: Set(Str), applied: Set(Int), commits: (Int -> { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int }), dispositions: (Int -> Str), epoch: Int, ever_required_disband: Bool, last_effect: Str, last_from_epoch: Int, leaves: (Int -> Str), members: Set(Str), nextId: Int, pending_terminal_id: Int, pending_terminal_kind: Str, rejected_count: Int, required: Set(Str), terminal: Bool, terminal_at_epoch: Int, terminal_lifecycle: Int }) => Bool);
*)
acceptedCommit(c_492, st_492) == validCommitRule(c_492, st_492)

(*
  @type: (() => Bool);
*)
randomAttempt ==
  \E kind \in { "invite",
    "remove",
    "grant",
    "revoke",
    "self_update",
    "self_remove",
    "same_account_remove",
    "enable_disband",
    "enable_account_devices",
    "disband",
    "reinit" }:
    \E committer \in Accounts:
      \E committerLeaf \in { 0, 1, 2, 3 }:
        \E target \in Accounts:
          \E targetLeaf \in { 4, 5 }:
            \E senderLeaf \in { 0, 1, 2, 3 }:
              \E shape \in { "inline", "by_reference", "standalone" }:
                \E enableComp \in { TRUE, FALSE }:
                  \E resultSame \in { TRUE, FALSE }:
                    LET (*
                      @type: (() => { committer: Str, committer_leaf: Int, companion_by_ref: Bool, enable_component: Bool, id: Int, kind: Str, lifecycle_required: Bool, parent_admins: Set(Str), parent_members: Set(Str), result_admins: Set(Str), sender: Str, sender_leaf: Int, shape: Str, source_epoch: Int, target: Str, target_leaf: Int });
                    *)
                    c ==
                      [id |-> s["nextId"],
                        committer |-> committer,
                        committer_leaf |-> committerLeaf,
                        source_epoch |-> s["epoch"],
                        kind |-> kind,
                        target |-> target,
                        target_leaf |-> targetLeaf,
                        sender |-> target,
                        sender_leaf |-> senderLeaf,
                        shape |-> shape,
                        companion_by_ref |-> FALSE,
                        enable_component |-> enableComp,
                        lifecycle_required |-> TRUE,
                        result_admins |->
                          IF resultSame THEN {committer} ELSE s["admins"],
                        parent_members |-> {},
                        parent_admins |-> {}]
                    IN
                    s["nextId"] < 300 /\ attempt((c))

(*
  @type: (() => Bool);
*)
step == randomAttempt \/ selectTerminal \/ dropPending

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
