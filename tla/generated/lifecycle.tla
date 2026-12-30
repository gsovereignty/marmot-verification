------------------------------- MODULE lifecycle -------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (((Int -> Set(Int)), Int, Int) => (Int -> Set(Int)));
*)
addEdge(edges_163, src_163, dst_163) ==
  IF src_163 \in DOMAIN edges_163
  THEN LET (*@type: (() => (Int -> Set(Int))); *) __quint_var0 == edges_163 IN
  LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
  [
    __quint_var2 \in {src_163} \union __quint_var1 |->
      IF __quint_var2 = src_163
      THEN edges_163[src_163] \union {dst_163}
      ELSE (__quint_var0)[__quint_var2]
  ]
  ELSE LET (*@type: (() => (Int -> Set(Int))); *) __quint_var3 == edges_163 IN
  LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
  [
    __quint_var5 \in {src_163} \union __quint_var4 |->
      IF __quint_var5 = src_163 THEN {dst_163} ELSE (__quint_var3)[__quint_var5]
  ]

VARIABLE
  (*
    @type: { candidate_kind: Str, canonical_epoch: Int, group_disbanded_rows: Int, last_from: Int, last_present_added: Bool, last_present_duplicate: Bool, last_to: Int, leaf_removal_outcomes: Int, lifecycle: Int, member_removal_rows: Int, member_rows_suppressed: Int, observed_edges: (Int -> Set(Int)), pending_commit: Bool, presentation_attempts: Int, recovering_observable: Bool, recovering_observed: Bool, suppressed_duplicates: Int, terminal: Bool, terminal_epoch: Int, terminal_lifecycle: Int };
  *)
  s

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
PendingPublish == 1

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
Merging == 2

(*
  @type: (() => Int);
*)
Disbanded == 5

(*
  @type: (() => Int);
*)
Reinitialized == 6

(*
  @type: ((Int, Int) => Bool);
*)
isLegalTransition(src_117, dst_117) ==
  (((((src_117 = Stable
              /\ ((dst_117 = PendingPublish \/ dst_117 = Recovering)
                \/ dst_117 = Unrecoverable))
            \/ (src_117 = PendingPublish
              /\ ((dst_117 = Merging \/ dst_117 = Stable)
                \/ dst_117 = Unrecoverable)))
          \/ (src_117 = Merging /\ (dst_117 = Stable \/ dst_117 = Unrecoverable)))
        \/ (src_117 = Recovering
          /\ (((dst_117 = Stable \/ dst_117 = Disbanded)
              \/ dst_117 = Reinitialized)
            \/ dst_117 = Unrecoverable)))
      \/ (src_117 = Unrecoverable /\ dst_117 = Stable))
    \/ ((src_117 = Disbanded \/ src_117 = Reinitialized) /\ dst_117 = src_117)

(*
  @type: ((Int) => Bool);
*)
isTerminalLifecycle(l_129) == l_129 = Disbanded \/ l_129 = Reinitialized

(*
  @type: (() => Bool);
*)
init ==
  s
      = [lifecycle |-> Stable,
        candidate_kind |-> "",
        recovering_observable |-> FALSE,
        recovering_observed |-> FALSE,
        canonical_epoch |-> 1,
        pending_commit |-> FALSE,
        terminal |-> FALSE,
        terminal_lifecycle |-> 0,
        terminal_epoch |-> 0,
        last_from |-> -1,
        last_to |-> -1,
        observed_edges |-> SetAsFun({}),
        group_disbanded_rows |-> 0,
        member_removal_rows |-> 0,
        member_rows_suppressed |-> 0,
        leaf_removal_outcomes |-> 0,
        presentation_attempts |-> 0,
        suppressed_duplicates |-> 0,
        last_present_duplicate |-> FALSE,
        last_present_added |-> FALSE]

(*
  @type: (() => Bool);
*)
observeRecovering ==
  s["lifecycle"] = Recovering
    /\ s["recovering_observable"]
    /\ s'
      := [
        [
          [ s EXCEPT !["recovering_observed"] = TRUE ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
preparePublish ==
  s["lifecycle"] = Stable
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [ s EXCEPT !["last_from"] = Stable ] EXCEPT
                    !["last_to"] = PendingPublish
                ] EXCEPT
                  !["observed_edges"] =
                    addEdge(s["observed_edges"], (Stable), (PendingPublish))
              ] EXCEPT
                !["lifecycle"] = PendingPublish
            ] EXCEPT
              !["pending_commit"] = TRUE
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
confirmPublish ==
  s["lifecycle"] = PendingPublish
    /\ ~(s["terminal"])
    /\ s["pending_commit"]
    /\ s'
      := [
        [
          [
            [
              [
                [ s EXCEPT !["last_from"] = PendingPublish ] EXCEPT
                  !["last_to"] = Merging
              ] EXCEPT
                !["observed_edges"] =
                  addEdge(s["observed_edges"], (PendingPublish), (Merging))
            ] EXCEPT
              !["lifecycle"] = Merging
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
failPublish ==
  s["lifecycle"] = PendingPublish
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [ s EXCEPT !["last_from"] = PendingPublish ] EXCEPT
                    !["last_to"] = Stable
                ] EXCEPT
                  !["observed_edges"] =
                    addEdge(s["observed_edges"], (PendingPublish), (Stable))
              ] EXCEPT
                !["lifecycle"] = Stable
            ] EXCEPT
              !["pending_commit"] = FALSE
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
applyLocal ==
  s["lifecycle"] = Merging
    /\ ~(s["terminal"])
    /\ s["pending_commit"]
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [ s EXCEPT !["last_from"] = Merging ] EXCEPT
                      !["last_to"] = Stable
                  ] EXCEPT
                    !["observed_edges"] =
                      addEdge(s["observed_edges"], (Merging), (Stable))
                ] EXCEPT
                  !["lifecycle"] = Stable
              ] EXCEPT
                !["pending_commit"] = FALSE
            ] EXCEPT
              !["canonical_epoch"] = s["canonical_epoch"] + 1
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
enterUnrecoverable ==
  (((s["lifecycle"] = Stable \/ s["lifecycle"] = PendingPublish)
        \/ s["lifecycle"] = Merging)
      \/ s["lifecycle"] = Recovering)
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
                      [ s EXCEPT !["last_from"] = s["lifecycle"] ] EXCEPT
                        !["last_to"] = Unrecoverable
                    ] EXCEPT
                      !["observed_edges"] =
                        addEdge(s["observed_edges"], s["lifecycle"], (Unrecoverable))
                  ] EXCEPT
                    !["lifecycle"] = Unrecoverable
                ] EXCEPT
                  !["pending_commit"] = FALSE
              ] EXCEPT
                !["recovering_observable"] = FALSE
            ] EXCEPT
              !["candidate_kind"] = ""
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
repairUnrecoverable ==
  s["lifecycle"] = Unrecoverable
    /\ ~(s["terminal"])
    /\ s'
      := [
        [
          [
            [
              [
                [ s EXCEPT !["last_from"] = Unrecoverable ] EXCEPT
                  !["last_to"] = Stable
              ] EXCEPT
                !["observed_edges"] =
                  addEdge(s["observed_edges"], (Unrecoverable), (Stable))
            ] EXCEPT
              !["lifecycle"] = Stable
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
terminalNoop ==
  s["terminal"]
    /\ s'
      := [
        [
          [ s EXCEPT !["last_from"] = s["lifecycle"] ] EXCEPT
            !["last_to"] = s["lifecycle"]
        ] EXCEPT
          !["observed_edges"] =
            addEdge(s["observed_edges"], s["lifecycle"], s["lifecycle"])
      ]

(*
  @type: ((Str) => Bool);
*)
admitCandidate(kind_281) ==
  LET (*@type: (() => Int); *) nextLifecycle == Recovering IN
  s["lifecycle"] = Stable
    /\ ~(s["terminal"])
    /\ ~(s["pending_commit"])
    /\ ((kind_281 = "fork" \/ kind_281 = "disband") \/ kind_281 = "reinit")
    /\ nextLifecycle = Recovering
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [ s EXCEPT !["last_from"] = Stable ] EXCEPT
                        !["last_to"] = nextLifecycle
                    ] EXCEPT
                      !["observed_edges"] =
                        addEdge(s["observed_edges"], (Stable), (nextLifecycle))
                  ] EXCEPT
                    !["lifecycle"] = nextLifecycle
                ] EXCEPT
                  !["candidate_kind"] = kind_281
              ] EXCEPT
                !["recovering_observable"] = TRUE
            ] EXCEPT
              !["recovering_observed"] = FALSE
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
selectContinue ==
  LET (*@type: (() => Int); *) destination == Stable IN
  s["lifecycle"] = Recovering
    /\ s["recovering_observable"]
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [ s EXCEPT !["last_from"] = Recovering ] EXCEPT
                      !["last_to"] = destination
                  ] EXCEPT
                    !["observed_edges"] =
                      addEdge(s["observed_edges"], (Recovering), (destination))
                ] EXCEPT
                  !["lifecycle"] = destination
              ] EXCEPT
                !["recovering_observable"] = FALSE
            ] EXCEPT
              !["candidate_kind"] = ""
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
selectTerminal ==
  LET (*
    @type: (() => Int);
  *)
  target == IF s["candidate_kind"] = "disband" THEN Disbanded ELSE Reinitialized
  IN
  s["lifecycle"] = Recovering
    /\ s["recovering_observable"]
    /\ (s["candidate_kind"] = "disband" \/ s["candidate_kind"] = "reinit")
    /\ (target = Disbanded \/ target = Reinitialized)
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
                        [
                          [ s EXCEPT !["last_from"] = Recovering ] EXCEPT
                            !["last_to"] = target
                        ] EXCEPT
                          !["observed_edges"] =
                            addEdge(s["observed_edges"], (Recovering), (target))
                      ] EXCEPT
                        !["lifecycle"] = target
                    ] EXCEPT
                      !["recovering_observable"] = FALSE
                  ] EXCEPT
                    !["terminal"] = TRUE
                ] EXCEPT
                  !["terminal_lifecycle"] = target
              ] EXCEPT
                !["terminal_epoch"] = s["canonical_epoch"]
            ] EXCEPT
              !["candidate_kind"] = ""
          ] EXCEPT
            !["last_present_duplicate"] = FALSE
        ] EXCEPT
          !["last_present_added"] = FALSE
      ]

(*
  @type: ((Bool, Int) => Bool);
*)
presentDisband(localRemoved_810, memberRows_810) ==
  LET (*@type: (() => Bool); *) duplicate == s["group_disbanded_rows"] > 0 IN
  s["lifecycle"] = Disbanded
    /\ s["terminal"]
    /\ memberRows_810 >= 0
    /\ memberRows_810 <= 4
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [ s EXCEPT !["last_present_duplicate"] = duplicate ] EXCEPT
                    !["last_present_added"] = ~duplicate
                ] EXCEPT
                  !["presentation_attempts"] = s["presentation_attempts"] + 1
              ] EXCEPT
                !["suppressed_duplicates"] =
                  IF duplicate
                  THEN s["suppressed_duplicates"] + 1
                  ELSE s["suppressed_duplicates"]
            ] EXCEPT
              !["group_disbanded_rows"] =
                IF duplicate
                THEN s["group_disbanded_rows"]
                ELSE s["group_disbanded_rows"] + 1
          ] EXCEPT
            !["member_rows_suppressed"] =
              IF duplicate
              THEN s["member_rows_suppressed"]
              ELSE s["member_rows_suppressed"] + memberRows_810
        ] EXCEPT
          !["leaf_removal_outcomes"] =
            IF duplicate
            THEN s["leaf_removal_outcomes"]
            ELSE s["leaf_removal_outcomes"]
              + (IF localRemoved_810 THEN 1 ELSE 0)
      ]

(*
  @type: (() => Bool);
*)
step ==
  admitCandidate("fork")
    \/ admitCandidate("disband")
    \/ admitCandidate("reinit")
    \/ observeRecovering
    \/ selectContinue
    \/ selectTerminal
    \/ preparePublish
    \/ confirmPublish
    \/ failPublish
    \/ applyLocal
    \/ enterUnrecoverable
    \/ repairUnrecoverable
    \/ terminalNoop
    \/ presentDisband(TRUE, 2)
    \/ presentDisband(FALSE, 1)

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
