------------------------------ MODULE group_state ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
RepairPaths == { "restore", "rejoin", "future" }

(*
  @type: (() => Int);
*)
Syncing == 0

(*
  @type: (() => Int);
*)
Resolving == 1

(*
  @type: (() => Int);
*)
Settled == 2

(*
  @type: (() => Int);
*)
Blocked == 3

VARIABLE
  (*
    @type: { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) };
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
Unrecoverable == 4

(*
  @type: (({ abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) }, Int, Str) => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
*)
moved(st_241, dst_241, cause_241) ==
  [
    [ st_241 EXCEPT !["lifecycle"] = dst_241 ] EXCEPT
      !["transitions"] =
        Append(st_241["transitions"], [src |-> st_241["lifecycle"],
          dst |-> dst_241,
          cause |-> cause_241])
  ]

(*
  @type: (({ abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) }, Int) => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
*)
setStatus(st_284, ns_284) ==
  IF ns_284 = st_284["convergence"]
  THEN st_284
  ELSE [
    [ st_284 EXCEPT !["convergence"] = ns_284 ] EXCEPT
      !["status_events"] =
        Append(st_284["status_events"], [prev |-> st_284["convergence"],
          next |-> ns_284,
          state |-> st_284["lifecycle"],
          sync_before |-> st_284["transport_synced"],
          sync_after |-> st_284["transport_synced"]])
  ]

(*
  @type: (({ abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) }, Str) => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
*)
newCanonical(st_335, cause_335) ==
  LET (*@type: (() => Int); *) nid == st_335["next_id"] IN
  [
    [
      [
        [
          [ st_335 EXCEPT !["canonical_id"] = nid ] EXCEPT
            !["canonical_epoch"] = st_335["canonical_epoch"] + 1
        ] EXCEPT
          !["visible"] = {(nid)}
      ] EXCEPT
        !["next_id"] = nid + 1
    ] EXCEPT
      !["epoch_events"] =
        Append(st_335["epoch_events"], [cause |-> cause_335,
          state |-> st_335["lifecycle"],
          epoch |-> st_335["canonical_epoch"] + 1])
  ]

(*
  @type: (() => Int);
*)
PendingPublish == 1

(*
  @type: (() => Int);
*)
Merging == 2

(*
  @type: (() => Set(Int));
*)
ConvergenceStatuses == { (Syncing), (Resolving), (Settled), (Blocked) }

(*
  @type: ((Int) => Bool);
*)
isTerminal(l_151) == l_151 = Disbanded \/ l_151 = Reinitialized

(*
  @type: ((Int, Int) => Bool);
*)
legalStatusPair(l_213, st_213) ==
  (((st_213 = Syncing /\ (l_213 = Stable \/ l_213 = Recovering))
        \/ (st_213 = Resolving /\ (l_213 = Stable \/ l_213 = Recovering)))
      \/ (st_213 = Settled
        /\ ((l_213 = Stable \/ l_213 = Disbanded) \/ l_213 = Reinitialized)))
    \/ (st_213 = Blocked
      /\ ((l_213 = Stable \/ l_213 = Recovering) \/ l_213 = Unrecoverable))

(*
  @type: (({ abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) }) => Bool);
*)
commitPreparable(st_351) ==
  st_351["lifecycle"] = Stable /\ st_351["convergence"] = Settled

(*
  @type: (({ abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) }) => Bool);
*)
appPreparable(st_391) ==
  ((st_391["lifecycle"] = Stable /\ st_391["convergence"] = Settled)
      \/ (st_391["lifecycle"] = PendingPublish
        /\ st_391["convergence"] = Settled))
    \/ (st_391["lifecycle"] = Merging /\ st_391["convergence"] = Settled)

(*
  @type: (() => Bool);
*)
confirmPublish ==
  s["lifecycle"] = PendingPublish
    /\ s["pending_id"] /= 0
    /\ s' := moved(s, (Merging), "publish_confirmed")

(*
  @type: (() => Bool);
*)
failPublish ==
  s["lifecycle"] = PendingPublish
    /\ s'
      := [ (moved(s, (Stable), "publish_failed")) EXCEPT !["pending_id"] = 0 ]

(*
  @type: (() => Bool);
*)
applyPending ==
  s["lifecycle"] = Merging
    /\ s["pending_id"] /= 0
    /\ s'
      := [
        [
          (newCanonical((moved(s, (Stable), "staged_commit_applied")), "local_apply"))
            EXCEPT
            !["pending_id"] = 0
        ] EXCEPT
          !["staged_valid"] = FALSE
      ]

(*
  @type: (() => Bool);
*)
enterUnrecoverable ==
  s["lifecycle"] \in { (Stable), (PendingPublish), (Merging), (Recovering) }
    /\ s'
      := [
        (setStatus((moved(s, (Unrecoverable), "unrecoverable")), (Blocked))) EXCEPT
          !["pending_id"] = 0
      ]

(*
  @type: ((Bool) => Bool);
*)
setAllInputRestart(flag_1642) ==
  s' := [ s EXCEPT !["all_input_restart"] = flag_1642 ]

(*
  @type: ((Bool) => Bool);
*)
observeTransport(synced_1698) ==
  s' := [ s EXCEPT !["transport_synced"] = synced_1698 ]

(*
  @type: (() => Bool);
*)
installGNew ==
  LET (*
    @type: (() => { gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool });
  *)
  event ==
    [kind |-> "install_gnew",
      gnew_installed |-> TRUE,
      psk_present |-> FALSE,
      history_read_only |-> TRUE]
  IN
  s["lifecycle"] = Reinitialized
    /\ s["reinit_info"]
    /\ ~(s["gnew_installed"])
    /\ s'
      := [
        [
          [ s EXCEPT !["gnew_installed"] = TRUE ] EXCEPT
            !["psk_present"] = FALSE
        ] EXCEPT
          !["reinit_events"] = Append(s["reinit_events"], (event))
      ]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [lifecycle |-> Stable,
        convergence |-> Settled,
        canonical_id |-> 1,
        canonical_epoch |-> 1,
        visible |-> {1},
        candidates |-> <<>>,
        pending_id |-> 0,
        staged_epoch |-> 0,
        staged_valid |-> FALSE,
        retained |-> {},
        applied |-> {},
        delivered |-> <<>>,
        commit_events |-> <<>>,
        app_events |-> <<>>,
        inbound_events |-> <<>>,
        delivery_events |-> <<>>,
        recovery_events |-> <<>>,
        status_events |-> <<>>,
        transitions |-> <<>>,
        epoch_events |-> <<>>,
        repair_events |-> <<>>,
        abandon_events |-> <<>>,
        branch_events |-> <<>>,
        staged_events |-> <<>>,
        reinit_events |-> <<>>,
        transport_synced |-> FALSE,
        frozen_batch |-> {},
        all_input_restart |-> FALSE,
        reinit_info |-> FALSE,
        psk_present |-> FALSE,
        gnew_installed |-> FALSE,
        history_read_only |-> FALSE,
        terminal_epoch |-> -1,
        replays |-> 0,
        next_id |-> 2]

(*
  @type: (() => Bool);
*)
startPass ==
  s["lifecycle"] \in { (Stable), (Recovering) }
    /\ s["convergence"] = Settled
    /\ s' := setStatus(s, (Syncing))

(*
  @type: (() => Bool);
*)
freezeBatch ==
  s["lifecycle"] \in { (Stable), (Recovering) }
    /\ s["convergence"] = Syncing
    /\ s["frozen_batch"] = {}
    /\ s'
      := [
        (setStatus(s, (Resolving))) EXCEPT
          !["frozen_batch"] = s["retained"]
      ]

(*
  @type: (() => Bool);
*)
resolvePass ==
  s["lifecycle"] = Stable
    /\ s["convergence"] = Resolving
    /\ s' := setStatus(s, (Settled))

(*
  @type: (() => Bool);
*)
resumeBlocked ==
  s["lifecycle"] \in { (Stable), (Recovering) }
    /\ s["convergence"] = Blocked
    /\ s' := setStatus(s, (Syncing))

(*
  @type: ((Int) => Bool);
*)
applyRetainedInbound(msg_1466) ==
  LET (*
    @type: (() => { msg: Int, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [msg |-> msg_1466,
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> "applied_retained"]
  IN
  msg_1466 \in { 1, 2, 3 }
    /\ s["lifecycle"] = Stable
    /\ s["convergence"] = Settled
    /\ msg_1466 \in s["retained"]
    /\ s'
      := newCanonical([
        [
          [
            s EXCEPT
              !["inbound_events"] = Append(s["inbound_events"], (event))
          ] EXCEPT
            !["retained"] = s["retained"] \ {msg_1466}
        ] EXCEPT
          !["applied"] = s["applied"] \union {msg_1466}
      ], "retained_applied")

(*
  @type: ((Int) => Bool);
*)
replayRetained(msg_1524) ==
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [kind |-> "replay_retained",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> "candidate_material",
      epoch |-> s["canonical_epoch"]]
  IN
  msg_1524 \in { 1, 2, 3 }
    /\ s["lifecycle"] = Recovering
    /\ msg_1524 \in s["retained"]
    /\ s'
      := [
        [
          s EXCEPT
            !["recovery_events"] = Append(s["recovery_events"], (event))
        ] EXCEPT
          !["replays"] = s["replays"] + 1
      ]

(*
  @type: ((Str) => Bool);
*)
repairUnrecoverable(path_1630) ==
  LET (*
    @type: (() => { canonical_epoch: Int, from: Int, path: Str });
  *)
  event ==
    [path |-> path_1630,
      from |-> s["lifecycle"],
      canonical_epoch |-> s["canonical_epoch"]]
  IN
  path_1630 \in RepairPaths
    /\ s["lifecycle"] = Unrecoverable
    /\ s'
      := [
        (setStatus((moved(s, (Stable), "repair")), (Settled))) EXCEPT
          !["repair_events"] = Append(s["repair_events"], (event))
      ]

(*
  @type: (() => Bool);
*)
abandonFrozenBatch ==
  LET (*
    @type: (() => { abandoned: Bool, all_input: Bool, batch: Set(Int) });
  *)
  event ==
    [batch |-> s["frozen_batch"],
      all_input |-> s["all_input_restart"],
      abandoned |-> s["all_input_restart"]]
  IN
  Cardinality(s["frozen_batch"]) > 0
    /\ s'
      := [
        [ s EXCEPT !["abandon_events"] = Append(s["abandon_events"], (event)) ] EXCEPT
          !["frozen_batch"] =
            IF s["all_input_restart"] THEN {} ELSE s["frozen_batch"]
      ]

(*
  @type: ((Str) => Bool);
*)
foldRecoveringInput(kind_576) ==
  LET (*
    @type: (() => { branch: Str, id: Int });
  *)
  cand == [id |-> s["next_id"], branch |-> kind_576]
  IN
  kind_576 \in { "fork", "disband", "reinit" }
    /\ s["lifecycle"] = Recovering
    /\ s["convergence"] = Syncing
    /\ s'
      := [
        [ s EXCEPT !["candidates"] = Append(s["candidates"], (cand)) ] EXCEPT
          !["next_id"] = s["next_id"] + 1
      ]

(*
  @type: ((Str) => Bool);
*)
blockPass(cause_687) ==
  LET (*
    @type: (() => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
  *)
  blocked == setStatus(s, (Blocked))
  IN
  cause_687 \in { "resource", "permanent" }
    /\ s["lifecycle"] \in { (Stable), (Recovering) }
    /\ s["convergence"] \in { (Syncing), (Resolving) }
    /\ s'
      := (IF cause_687 = "permanent"
      THEN setStatus((moved(s, (Unrecoverable), "blocked_permanent")), (Blocked))
      ELSE blocked)

(*
  @type: ((Int) => Bool);
*)
emitApp(msg_1228) ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF s["lifecycle"] = Stable /\ s["convergence"] = Settled
    THEN "delivered"
    ELSE IF s["lifecycle"] \in { (Disbanded), (Reinitialized), (Unrecoverable) }
    THEN "rejected"
    ELSE IF s["lifecycle"] = Recovering THEN "held" ELSE "held"
  IN
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [kind |-> "app_delivery",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> outcome,
      epoch |-> s["canonical_epoch"]]
  IN
  msg_1228 \in { 1, 2, 3 }
    /\ s'
      := [
        [
          s EXCEPT
            !["delivery_events"] = Append(s["delivery_events"], (event))
        ] EXCEPT
          !["delivered"] =
            IF outcome = "delivered"
            THEN Append(s["delivered"], msg_1228)
            ELSE s["delivered"]
      ]

(*
  @type: (() => Bool);
*)
reuseStaged ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF s["staged_epoch"] = s["canonical_epoch"] THEN "accepted" ELSE "rejected"
  IN
  LET (*
    @type: (() => { canonical_epoch: Int, outcome: Str, staged_epoch: Int });
  *)
  event ==
    [staged_epoch |-> s["staged_epoch"],
      canonical_epoch |-> s["canonical_epoch"],
      outcome |-> outcome]
  IN
  s["staged_valid"]
    /\ s'
      := [ s EXCEPT !["staged_events"] = Append(s["staged_events"], (event)) ]

(*
  @type: ((Str) => Bool);
*)
enterRecovering(kind_528) ==
  LET (*
    @type: (() => { branch: Str, id: Int });
  *)
  cand == [id |-> s["next_id"], branch |-> kind_528]
  IN
  LET (*
    @type: (() => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
  *)
  advanced ==
    [
      [
        (moved(s, (Recovering), "candidate_admitted")) EXCEPT
          !["candidates"] = Append(s["candidates"], (cand))
      ] EXCEPT
        !["next_id"] = s["next_id"] + 1
    ]
  IN
  kind_528 \in { "fork", "disband", "reinit" }
    /\ s["lifecycle"] = Stable
    /\ (kind_528 = "fork" => s["convergence"] = Settled)
    /\ s' := setStatus((advanced), (Syncing))

(*
  @type: ((Str) => Bool);
*)
selectBranch(kind_889) ==
  LET (*
    @type: (() => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
  *)
  applied == newCanonical(s, "branch_applied")
  IN
  LET (*
    @type: (() => { abandon_events: Seq({ abandoned: Bool, all_input: Bool, batch: Set(Int) }), all_input_restart: Bool, app_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), applied: Set(Int), branch_events: Seq({ applied: Bool, from_epoch: Int, kind: Str, to_epoch: Int }), candidates: Seq({ branch: Str, id: Int }), canonical_epoch: Int, canonical_id: Int, commit_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), convergence: Int, delivered: Seq(Int), delivery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), epoch_events: Seq({ cause: Str, epoch: Int, state: Int }), frozen_batch: Set(Int), gnew_installed: Bool, history_read_only: Bool, inbound_events: Seq({ msg: Int, outcome: Str, state: Int, status: Int }), lifecycle: Int, next_id: Int, pending_id: Int, psk_present: Bool, recovery_events: Seq({ epoch: Int, kind: Str, outcome: Str, state: Int, status: Int }), reinit_events: Seq({ gnew_installed: Bool, history_read_only: Bool, kind: Str, psk_present: Bool }), reinit_info: Bool, repair_events: Seq({ canonical_epoch: Int, from: Int, path: Str }), replays: Int, retained: Set(Int), staged_epoch: Int, staged_events: Seq({ canonical_epoch: Int, outcome: Str, staged_epoch: Int }), staged_valid: Bool, status_events: Seq({ next: Int, prev: Int, state: Int, sync_after: Bool, sync_before: Bool }), terminal_epoch: Int, transitions: Seq({ cause: Str, dst: Int, src: Int }), transport_synced: Bool, visible: Set(Int) });
  *)
  base ==
    [
      [
        [
          (moved((applied), (Stable), "branch_selected")) EXCEPT
            !["candidates"] = <<>>
        ] EXCEPT
          !["next_id"] = s["next_id"] + 1
      ] EXCEPT
        !["branch_events"] =
          Append(s["branch_events"], [kind |-> kind_889,
            from_epoch |-> s["canonical_epoch"],
            to_epoch |-> (applied)["canonical_epoch"],
            applied |-> TRUE])
    ]
  IN
  kind_889 \in { "fork", "disband", "reinit" }
    /\ s["lifecycle"] = Recovering
    /\ s["convergence"] \in { (Syncing), (Resolving) }
    /\ (\E i_782 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var0 == DOMAIN (s["candidates"])
    IN
    IF __quint_var0 = {}
    THEN {}
    ELSE (__quint_var0 \union {0}) \ {(Len(s["candidates"]))}:
      s["candidates"][(i_782 + 1)]["branch"] = kind_889)
    /\ s'
      := (IF kind_889 = "disband"
      THEN [
        [
          [
            [
              (setStatus((moved((applied), (Disbanded), "branch_selected")), (Settled)))
                EXCEPT
                !["candidates"] = <<>>
            ] EXCEPT
              !["next_id"] = s["next_id"] + 1
          ] EXCEPT
            !["terminal_epoch"] = (applied)["canonical_epoch"]
        ] EXCEPT
          !["branch_events"] =
            Append(s["branch_events"], [kind |-> kind_889,
              from_epoch |-> s["canonical_epoch"],
              to_epoch |-> (applied)["canonical_epoch"],
              applied |-> TRUE])
      ]
      ELSE IF kind_889 = "reinit"
      THEN [
        [
          [
            [
              [
                [
                  [
                    (setStatus((moved((applied), (Reinitialized), "branch_selected")),
                    (Settled))) EXCEPT
                      !["candidates"] = <<>>
                  ] EXCEPT
                    !["next_id"] = s["next_id"] + 1
                ] EXCEPT
                  !["terminal_epoch"] = (applied)["canonical_epoch"]
              ] EXCEPT
                !["reinit_info"] = TRUE
            ] EXCEPT
              !["psk_present"] = TRUE
          ] EXCEPT
            !["history_read_only"] = TRUE
        ] EXCEPT
          !["branch_events"] =
            Append(s["branch_events"], [kind |-> kind_889,
              from_epoch |-> s["canonical_epoch"],
              to_epoch |-> (applied)["canonical_epoch"],
              applied |-> TRUE])
      ]
      ELSE setStatus((base), (Settled)))

(*
  @type: (() => Bool);
*)
prepareLocalCommit ==
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [kind |-> "commit",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> "prepared",
      epoch |-> s["canonical_epoch"]]
  IN
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  reject ==
    [kind |-> "commit",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> "rejected",
      epoch |-> s["canonical_epoch"]]
  IN
  (IF commitPreparable(s)
    THEN s'
      := [
        [
          [
            [
              [
                (moved(s, (PendingPublish), "local_commit_prepared")) EXCEPT
                  !["pending_id"] = s["next_id"]
              ] EXCEPT
                !["next_id"] = s["next_id"] + 1
            ] EXCEPT
              !["staged_epoch"] = s["canonical_epoch"]
          ] EXCEPT
            !["staged_valid"] = TRUE
        ] EXCEPT
          !["commit_events"] = Append(s["commit_events"], (event))
      ]
    ELSE s'
      := [ s EXCEPT !["commit_events"] = Append(s["commit_events"], (reject)) ])

(*
  @type: ((Str) => Bool);
*)
requestLocalCommit(mode_1078) ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF commitPreparable(s)
    THEN "prepared"
    ELSE IF s["lifecycle"] = Stable /\ s["convergence"] /= Settled
    THEN IF mode_1078 = "queue" THEN "queued" ELSE "rejected"
    ELSE "rejected"
  IN
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [kind |-> "commit",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> outcome,
      epoch |-> s["canonical_epoch"]]
  IN
  mode_1078 \in { "queue", "reject" }
    /\ (IF outcome = "prepared"
    THEN s'
      := [
        [
          [
            [
              [
                (moved(s, (PendingPublish), "local_commit_prepared")) EXCEPT
                  !["pending_id"] = s["next_id"]
              ] EXCEPT
                !["next_id"] = s["next_id"] + 1
            ] EXCEPT
              !["staged_epoch"] = s["canonical_epoch"]
          ] EXCEPT
            !["staged_valid"] = TRUE
        ] EXCEPT
          !["commit_events"] = Append(s["commit_events"], (event))
      ]
    ELSE s'
      := [ s EXCEPT !["commit_events"] = Append(s["commit_events"], (event)) ])

(*
  @type: ((Str) => Bool);
*)
requestAppPayload(mode_1140) ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF appPreparable(s)
    THEN "prepared"
    ELSE IF s["lifecycle"] \in { (Disbanded), (Reinitialized), (Unrecoverable) }
    THEN "rejected"
    ELSE IF mode_1140 = "queue" THEN "queued" ELSE "rejected"
  IN
  LET (*
    @type: (() => { epoch: Int, kind: Str, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [kind |-> "app",
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> outcome,
      epoch |-> s["canonical_epoch"]]
  IN
  mode_1140 \in { "queue", "reject" }
    /\ s' := [ s EXCEPT !["app_events"] = Append(s["app_events"], (event)) ]

(*
  @type: ((Int) => Bool);
*)
receiveInbound(msg_1396) ==
  LET (*
    @type: (() => Str);
  *)
  outcome ==
    IF s["lifecycle"] = Stable /\ s["convergence"] = Settled
    THEN "applied"
    ELSE IF isTerminal(s["lifecycle"]) THEN "rejected" ELSE "retained"
  IN
  LET (*
    @type: (() => { msg: Int, outcome: Str, state: Int, status: Int });
  *)
  event ==
    [msg |-> msg_1396,
      state |-> s["lifecycle"],
      status |-> s["convergence"],
      outcome |-> outcome]
  IN
  msg_1396 \in { 1, 2, 3 }
    /\ (IF outcome = "applied"
    THEN s'
      := newCanonical([
        [ s EXCEPT !["inbound_events"] = Append(s["inbound_events"], (event)) ] EXCEPT
          !["applied"] = s["applied"] \union {msg_1396}
      ], "inbound_linear")
    ELSE IF outcome = "retained"
    THEN s'
      := [
        [ s EXCEPT !["inbound_events"] = Append(s["inbound_events"], (event)) ] EXCEPT
          !["retained"] = s["retained"] \union {msg_1396}
      ]
    ELSE s'
      := [ s EXCEPT !["inbound_events"] = Append(s["inbound_events"], (event)) ])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
step ==
  \E kind \in { "fork", "disband", "reinit" }:
    \E msg \in { 1, 2, 3 }:
      \E mode \in { "queue", "reject" }:
        \E path \in RepairPaths:
          \E flag \in { TRUE, FALSE }:
            \E cause \in { "resource", "permanent" }:
              enterRecovering(kind)
                \/ foldRecoveringInput(kind)
                \/ startPass
                \/ freezeBatch
                \/ resolvePass
                \/ blockPass(cause)
                \/ resumeBlocked
                \/ selectBranch(kind)
                \/ prepareLocalCommit
                \/ requestLocalCommit(mode)
                \/ requestAppPayload(mode)
                \/ emitApp(msg)
                \/ confirmPublish
                \/ failPublish
                \/ applyPending
                \/ receiveInbound(msg)
                \/ applyRetainedInbound(msg)
                \/ replayRetained(msg)
                \/ reuseStaged
                \/ enterUnrecoverable
                \/ repairUnrecoverable(path)
                \/ setAllInputRestart(flag)
                \/ abandonFrozenBatch
                \/ observeTransport(flag)
                \/ installGNew

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
