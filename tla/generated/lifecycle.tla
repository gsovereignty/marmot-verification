------------------------------- MODULE lifecycle -------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Str);
*)
LocalAccount == "me"

(*
  @type: (({ candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) }, Int, Str) => { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) });
*)
moved(st_109, dst_109, cause_109) ==
  [
    [
      st_109 EXCEPT
        !["history"] =
          Append(st_109["history"], [src |-> st_109["lifecycle"],
            dst |-> dst_109,
            cause |-> cause_109,
            candidates |-> st_109["candidates"]])
    ] EXCEPT
      !["lifecycle"] = dst_109
  ]

(*
  @type: (({ candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) }, Str) => { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) });
*)
bumped(st_137, cause_137) ==
  [
    [ st_137 EXCEPT !["canonical_epoch"] = st_137["canonical_epoch"] + 1 ] EXCEPT
      !["epoch_events"] =
        Append(st_137["epoch_events"], [cause |-> cause_137,
          state |-> st_137["lifecycle"]])
  ]

(*
  @type: (({ candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) }, { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }) => { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) });
*)
present(st_276, r_276) ==
  LET (*
    @type: (() => Bool);
  *)
  already == r_276["commit"] \in DOMAIN (st_276["realized"])
  IN
  LET (*
    @type: (() => Seq({ commit: Int, kind: Str, subject: Str }));
  *)
  newRows ==
    IF r_276["disband"]
    THEN <<
      [kind |-> "group_disbanded", commit |-> r_276["commit"], subject |-> ""]
    >>
    ELSE (LET (*
      @type: ((Seq({ commit: Int, kind: Str, subject: Str }), Str) => Seq({ commit: Int, kind: Str, subject: Str }));
    *)
    __QUINT_LAMBDA0(acc_185, m_185) ==
      Append(acc_185, [kind |-> "member_removed",
        commit |-> r_276["commit"],
        subject |-> m_185])
    IN
    ApaFoldSet(__QUINT_LAMBDA0, <<>>, r_276["removed"]))
  IN
  LET (*
    @type: (() => { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) });
  *)
  base ==
    [ st_276 EXCEPT !["presentation_runs"] = st_276["presentation_runs"] + 1 ]
  IN
  IF already
  THEN base
  ELSE [
    [
      [
        [
          [
            (base) EXCEPT
              !["realized"] =
                LET (*
                  @type: (() => (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }));
                *)
                __quint_var0 == st_276["realized"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var1 == DOMAIN __quint_var0
                IN
                [
                  __quint_var2 \in {r_276["commit"]} \union __quint_var1 |->
                    IF __quint_var2 = r_276["commit"]
                    THEN r_276
                    ELSE (__quint_var0)[__quint_var2]
                ]
          ] EXCEPT
            !["rows"] = st_276["rows"] \o newRows
        ] EXCEPT
          !["notifications"] =
            IF r_276["local_removed"]
            THEN Append(st_276["notifications"], [kind |-> "self-removed",
              commit |-> r_276["commit"]])
            ELSE st_276["notifications"]
      ] EXCEPT
        !["membership_outcomes"] =
          IF r_276["local_removed"]
          THEN st_276["membership_outcomes"] \union {r_276["commit"]}
          ELSE st_276["membership_outcomes"]
    ] EXCEPT
      !["evidence"] =
        IF r_276["local_removed"]
        THEN st_276["evidence"] \union {r_276["commit"]}
        ELSE st_276["evidence"]
  ]

VARIABLE
  (*
    @type: { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) };
  *)
  s

(*
  @type: (() => Int);
*)
Disbanded == 5

(*
  @type: (() => Int);
*)
Reinitialized == 6

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
Recovering == 3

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
Unrecoverable == 4

(*
  @type: ((Int) => Bool);
*)
isTerminalLifecycle(l_77) == l_77 = Disbanded \/ l_77 = Reinitialized

(*
  @type: (() => Bool);
*)
init ==
  s
      = [lifecycle |-> Stable,
        candidates |-> {},
        retained |-> {},
        canonical_epoch |-> 1,
        pending_commit |-> FALSE,
        terminal_epoch |-> -1,
        history |-> <<>>,
        traffic |-> <<>>,
        epoch_events |-> <<>>,
        realized |-> SetAsFun({}),
        rows |-> <<>>,
        notifications |-> <<>>,
        membership_outcomes |-> {},
        evidence |-> {},
        presentation_runs |-> 0,
        nextCommit |-> 1]

(*
  @type: (() => Bool);
*)
admitRetained ==
  s["lifecycle"] = Stable
    /\ Cardinality(s["retained"]) > 0
    /\ s'
      := [
        [
          (moved(s, (Recovering), "retained")) EXCEPT
            !["candidates"] = s["retained"]
        ] EXCEPT
          !["retained"] = {}
      ]

(*
  @type: (() => Bool);
*)
selectContinue ==
  s["lifecycle"] = Recovering
    /\ "fork" \in s["candidates"]
    /\ s'
      := [
        (moved((bumped(s, "branch_applied")), (Stable), "branch_selected")) EXCEPT
          !["candidates"] = {}
      ]

(*
  @type: (() => Bool);
*)
preparePublish ==
  s'
      := (IF s["lifecycle"] = Stable
      THEN [
        [
          (moved(s, (PendingPublish), "local_commit_prepared")) EXCEPT
            !["pending_commit"] = TRUE
        ] EXCEPT
          !["traffic"] =
            Append(s["traffic"], [kind |-> "local_commit",
              state |-> s["lifecycle"],
              outcome |-> "prepared"])
      ]
      ELSE [
        s EXCEPT
          !["traffic"] =
            Append(s["traffic"], [kind |-> "local_commit",
              state |-> s["lifecycle"],
              outcome |-> "rejected"])
      ])

(*
  @type: (() => Bool);
*)
confirmPublish ==
  s["lifecycle"] = PendingPublish
    /\ s["pending_commit"]
    /\ s' := moved(s, (Merging), "publish_confirmed")

(*
  @type: (() => Bool);
*)
failPublish ==
  s["lifecycle"] = PendingPublish
    /\ s'
      := [
        (moved(s, (Stable), "publish_failed")) EXCEPT
          !["pending_commit"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
applyLocal ==
  s["lifecycle"] = Merging
    /\ s["pending_commit"]
    /\ s'
      := [
        (moved((bumped(s, "local_apply")), (Stable), "staged_commit_applied")) EXCEPT
          !["pending_commit"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
enterUnrecoverable ==
  (((s["lifecycle"] = Stable \/ s["lifecycle"] = PendingPublish)
        \/ s["lifecycle"] = Merging)
      \/ s["lifecycle"] = Recovering)
    /\ s'
      := [
        [
          [
            (moved(s, (Unrecoverable), "state_lost")) EXCEPT
              !["pending_commit"] = FALSE
          ] EXCEPT
            !["retained"] = s["retained"] \union s["candidates"]
        ] EXCEPT
          !["candidates"] = {}
      ]

(*
  @type: (() => Bool);
*)
repairUnrecoverable ==
  s["lifecycle"] = Unrecoverable /\ s' := moved(s, (Stable), "repaired")

(*
  @type: ((Int) => Bool);
*)
replayPresentation(commit_801) ==
  commit_801 \in DOMAIN (s["realized"])
    /\ s' := present(s, s["realized"][commit_801])

(*
  @type: ((Str, Set(Str), Bool) => Bool);
*)
selectTerminal(kind_525, removed_525, localRemoved_525) ==
  LET (*
    @type: (() => Int);
  *)
  target == IF kind_525 = "disband" THEN Disbanded ELSE Reinitialized
  IN
  LET (*
    @type: (() => { candidates: Set(Str), canonical_epoch: Int, epoch_events: Seq({ cause: Str, state: Int }), evidence: Set(Int), history: Seq({ candidates: Set(Str), cause: Str, dst: Int, src: Int }), lifecycle: Int, membership_outcomes: Set(Int), nextCommit: Int, notifications: Seq({ commit: Int, kind: Str }), pending_commit: Bool, presentation_runs: Int, realized: (Int -> { commit: Int, disband: Bool, local_removed: Bool, removed: Set(Str) }), retained: Set(Str), rows: Seq({ commit: Int, kind: Str, subject: Str }), terminal_epoch: Int, traffic: Seq({ kind: Str, outcome: Str, state: Int }) });
  *)
  applied ==
    [
      [
        [
          (moved((bumped(s, "branch_applied")), (target), "branch_selected")) EXCEPT
            !["candidates"] = {}
        ] EXCEPT
          !["terminal_epoch"] = s["canonical_epoch"] + 1
      ] EXCEPT
        !["nextCommit"] = s["nextCommit"] + 1
    ]
  IN
  s["lifecycle"] = Recovering
    /\ (kind_525 = "disband" \/ kind_525 = "reinit")
    /\ kind_525 \in s["candidates"]
    /\ s'
      := (IF kind_525 = "disband"
      THEN present((applied), [commit |-> s["nextCommit"],
        disband |-> TRUE,
        removed |-> removed_525,
        local_removed |-> localRemoved_525])
      ELSE applied)

(*
  @type: ((Str) => Bool);
*)
observeCandidate(kind_392) ==
  ((kind_392 = "fork" \/ kind_392 = "disband") \/ kind_392 = "reinit")
    /\ s'
      := (IF s["lifecycle"] = Stable
      THEN [
        (moved(s, (Recovering), kind_392)) EXCEPT
          !["candidates"] = {kind_392}
      ]
      ELSE IF s["lifecycle"] = Recovering
      THEN [ s EXCEPT !["candidates"] = s["candidates"] \union {kind_392} ]
      ELSE IF isTerminalLifecycle(s["lifecycle"])
      THEN [
        s EXCEPT
          !["traffic"] =
            Append(s["traffic"], [kind |-> "inbound",
              state |-> s["lifecycle"],
              outcome |-> "rejected"])
      ]
      ELSE [ s EXCEPT !["retained"] = s["retained"] \union {kind_392} ])

(*
  @type: ((Set(Str)) => Bool);
*)
inboundCommit(removed_719) ==
  s'
      := (IF s["lifecycle"] = Stable
      THEN [
        [
          (present((bumped(s, "inbound_linear")), [commit |-> s["nextCommit"],
            disband |-> FALSE,
            removed |-> removed_719,
            local_removed |-> FALSE])) EXCEPT
            !["traffic"] =
              Append(s["traffic"], [kind |-> "inbound",
                state |-> s["lifecycle"],
                outcome |-> "applied"])
        ] EXCEPT
          !["nextCommit"] = s["nextCommit"] + 1
      ]
      ELSE IF isTerminalLifecycle(s["lifecycle"])
      THEN [
        s EXCEPT
          !["traffic"] =
            Append(s["traffic"], [kind |-> "inbound",
              state |-> s["lifecycle"],
              outcome |-> "rejected"])
      ]
      ELSE [
        s EXCEPT
          !["traffic"] =
            Append(s["traffic"], [kind |-> "inbound",
              state |-> s["lifecycle"],
              outcome |-> "retained"])
      ])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
step ==
  \E kind \in { "fork", "disband", "reinit" }:
    \E removed \in { {}, {"m1"}, { "m1", "m2" } }:
      \E localRemoved \in { TRUE, FALSE }:
        \E back \in { 1, 2 }:
          observeCandidate(kind)
            \/ admitRetained
            \/ selectContinue
            \/ selectTerminal(kind, removed, localRemoved)
            \/ preparePublish
            \/ confirmPublish
            \/ failPublish
            \/ applyLocal
            \/ inboundCommit(removed)
            \/ enterUnrecoverable
            \/ repairUnrecoverable
            \/ replayPresentation((s["nextCommit"] - back))

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
