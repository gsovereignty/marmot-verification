// Group-state lifecycle, convergence-status gating, canonical-state visibility,
// retained inbound handling, unrecoverable repair paths, frozen-batch abandonment,
// transport-sync independence, and staged-commit invalidation.
// Upstream: protocol-core/group-state.md.
module group_state {
  import types.* from "./types"

  pure val Syncing = 0
  pure val Resolving = 1
  pure val Settled = 2
  pure val Blocked = 3

  pure val ConvergenceStatuses = Set(Syncing, Resolving, Settled, Blocked)
  pure val RepairPaths = Set("restore", "rejoin", "future")

  type Candidate = { id: int, branch: str }
  type Event = { kind: str, state: int, status: int, outcome: str, epoch: int }
  type InboundEvent = { msg: int, state: int, status: int, outcome: str }
  type StatusEvent = { prev: int, next: int, state: int, sync_before: bool, sync_after: bool }
  type TransitionEvent = { src: int, dst: int, cause: str }
  type RepairEvent = { path: str, from: int, canonical_epoch: int }
  type AbandonEvent = { batch: Set[int], all_input: bool, abandoned: bool }
  type BranchEvent = { kind: str, from_epoch: int, to_epoch: int, applied: bool }
  type StagedEvent = { staged_epoch: int, canonical_epoch: int, outcome: str }
  type ReinitEvent = { kind: str, gnew_installed: bool, psk_present: bool, history_read_only: bool }
  type EpochEvent = { cause: str, state: int, epoch: int }

  type GSState = {
    lifecycle: int,
    convergence: int,
    canonical_id: int,
    canonical_epoch: int,
    visible: Set[int],
    candidates: List[Candidate],
    pending_id: int,
    staged_epoch: int,
    staged_valid: bool,
    retained: Set[int],
    applied: Set[int],
    delivered: List[int],
    commit_events: List[Event],
    app_events: List[Event],
    inbound_events: List[InboundEvent],
    delivery_events: List[Event],
    recovery_events: List[Event],
    status_events: List[StatusEvent],
    transitions: List[TransitionEvent],
    epoch_events: List[EpochEvent],
    repair_events: List[RepairEvent],
    abandon_events: List[AbandonEvent],
    branch_events: List[BranchEvent],
    staged_events: List[StagedEvent],
    reinit_events: List[ReinitEvent],
    transport_synced: bool,
    frozen_batch: Set[int],
    all_input_restart: bool,
    reinit_info: bool,
    psk_present: bool,
    gnew_installed: bool,
    history_read_only: bool,
    terminal_epoch: int,
    replays: int,
    next_id: int
  }

  var s: GSState

  pure def isTerminal(l: int): bool = l == Disbanded or l == Reinitialized

  pure def legalStatusPair(l: int, st: int): bool =
    (st == Syncing and (l == Stable or l == Recovering)) or
    (st == Resolving and (l == Stable or l == Recovering)) or
    (st == Settled and (l == Stable or l == Disbanded or l == Reinitialized)) or
    (st == Blocked and (l == Stable or l == Recovering or l == Unrecoverable))

  pure def moved(st: GSState, dst: int, cause: str): GSState =
    st.with("lifecycle", dst)
      .with("transitions", st.transitions.append({ src: st.lifecycle, dst: dst, cause: cause }))

  pure def setStatus(st: GSState, ns: int): GSState =
    if (ns == st.convergence) st
    else st.with("convergence", ns)
      .with("status_events", st.status_events.append({
        prev: st.convergence, next: ns, state: st.lifecycle,
        sync_before: st.transport_synced, sync_after: st.transport_synced
      }))

  pure def newCanonical(st: GSState, cause: str): GSState = {
    val nid = st.next_id
    st.with("canonical_id", nid)
      .with("canonical_epoch", st.canonical_epoch + 1)
      .with("visible", Set(nid))
      .with("next_id", nid + 1)
      .with("epoch_events", st.epoch_events.append({ cause: cause, state: st.lifecycle, epoch: st.canonical_epoch + 1 }))
  }

  pure def commitPreparable(st: GSState): bool =
    st.lifecycle == Stable and st.convergence == Settled

  pure def appPreparable(st: GSState): bool =
    (st.lifecycle == Stable and st.convergence == Settled) or
    (st.lifecycle == PendingPublish and st.convergence == Settled) or
    (st.lifecycle == Merging and st.convergence == Settled)

  action init = all {
    s' = {
      lifecycle: Stable, convergence: Settled, canonical_id: 1, canonical_epoch: 1,
      visible: Set(1), candidates: List(), pending_id: 0, staged_epoch: 0, staged_valid: false,
      retained: Set(), applied: Set(), delivered: List(),
      commit_events: List(), app_events: List(), inbound_events: List(), delivery_events: List(),
      recovery_events: List(), status_events: List(), transitions: List(), epoch_events: List(),
      repair_events: List(), abandon_events: List(), branch_events: List(), staged_events: List(),
      reinit_events: List(), transport_synced: false, frozen_batch: Set(), all_input_restart: false,
      reinit_info: false, psk_present: false, gnew_installed: false, history_read_only: false,
      terminal_epoch: -1, replays: 0, next_id: 2
    }
  }

  // Fork detection or admission of a disband/ReInit candidate from Stable.
  action enterRecovering(kind: str): bool = {
    val cand = { id: s.next_id, branch: kind }
    val advanced = moved(s, Recovering, "candidate_admitted")
      .with("candidates", s.candidates.append(cand))
      .with("next_id", s.next_id + 1)
    all {
      Set("fork", "disband", "reinit").contains(kind),
      s.lifecycle == Stable,
      kind == "fork" implies s.convergence == Settled,
      s' = setStatus(advanced, Syncing)
    }
  }

  // Input arriving while Recovering and before the frozen-batch cutoff is folded in.
  action foldRecoveringInput(kind: str): bool = {
    val cand = { id: s.next_id, branch: kind }
    all {
      Set("fork", "disband", "reinit").contains(kind),
      s.lifecycle == Recovering,
      s.convergence == Syncing,
      s' = s.with("candidates", s.candidates.append(cand)).with("next_id", s.next_id + 1)
    }
  }

  // A bounded convergence pass begins collecting input.
  action startPass: bool = all {
    Set(Stable, Recovering).contains(s.lifecycle),
    s.convergence == Settled,
    s' = setStatus(s, Syncing)
  }

  // Freeze the admitted input batch.
  action freezeBatch: bool = all {
    Set(Stable, Recovering).contains(s.lifecycle),
    s.convergence == Syncing,
    s.frozen_batch == Set(),
    s' = setStatus(s, Resolving).with("frozen_batch", s.retained)
  }

  // Fixed point reached in Stable without selecting a divergent branch.
  action resolvePass: bool = all {
    s.lifecycle == Stable,
    s.convergence == Resolving,
    s' = setStatus(s, Settled)
  }

  // Resource or permanent-material block. Permanent loss with no repair path
  // moves the lifecycle to Unrecoverable (group-state.md L187-196).
  action blockPass(cause: str): bool = {
    val blocked = setStatus(s, Blocked)
    all {
      Set("resource", "permanent").contains(cause),
      Set(Stable, Recovering).contains(s.lifecycle),
      Set(Syncing, Resolving).contains(s.convergence),
      s' = if (cause == "permanent")
          setStatus(moved(s, Unrecoverable, "blocked_permanent"), Blocked)
        else blocked
    }
  }

  action resumeBlocked: bool = all {
    Set(Stable, Recovering).contains(s.lifecycle),
    s.convergence == Blocked,
    s' = setStatus(s, Syncing)
  }

  // Select and apply the canonical branch while Recovering.
  action selectBranch(kind: str): bool = {
    val applied = newCanonical(s, "branch_applied")
    val base = moved(applied, Stable, "branch_selected")
      .with("candidates", List())
      .with("next_id", s.next_id + 1)
      .with("branch_events", s.branch_events.append({
        kind: kind, from_epoch: s.canonical_epoch, to_epoch: applied.canonical_epoch, applied: true
      }))
    all {
      Set("fork", "disband", "reinit").contains(kind),
      s.lifecycle == Recovering,
      Set(Syncing, Resolving).contains(s.convergence),
      s.candidates.indices().exists(i => s.candidates[i].branch == kind),
      s' = if (kind == "disband")
          setStatus(moved(applied, Disbanded, "branch_selected"), Settled)
            .with("candidates", List())
            .with("next_id", s.next_id + 1)
            .with("terminal_epoch", applied.canonical_epoch)
            .with("branch_events", s.branch_events.append({
              kind: kind, from_epoch: s.canonical_epoch, to_epoch: applied.canonical_epoch, applied: true
            }))
        else if (kind == "reinit")
          setStatus(moved(applied, Reinitialized, "branch_selected"), Settled)
            .with("candidates", List())
            .with("next_id", s.next_id + 1)
            .with("terminal_epoch", applied.canonical_epoch)
            .with("reinit_info", true)
            .with("psk_present", true)
            .with("history_read_only", true)
            .with("branch_events", s.branch_events.append({
              kind: kind, from_epoch: s.canonical_epoch, to_epoch: applied.canonical_epoch, applied: true
            }))
        else setStatus(base, Settled)
    }
  }

  // Local commit preparation. Only Stable at Settled may prepare.
  action prepareLocalCommit: bool = {
    val event = { kind: "commit", state: s.lifecycle, status: s.convergence, outcome: "prepared", epoch: s.canonical_epoch }
    val reject = { kind: "commit", state: s.lifecycle, status: s.convergence, outcome: "rejected", epoch: s.canonical_epoch }
    all {
      if (commitPreparable(s))
        s' = moved(s, PendingPublish, "local_commit_prepared")
          .with("pending_id", s.next_id)
          .with("next_id", s.next_id + 1)
          .with("staged_epoch", s.canonical_epoch)
          .with("staged_valid", true)
          .with("commit_events", s.commit_events.append(event))
      else
        s' = s.with("commit_events", s.commit_events.append(reject))
    }
  }

  // Local intent while convergence is unresolved or the lifecycle forbids it.
  action requestLocalCommit(mode: str): bool = {
    val outcome =
      if (commitPreparable(s)) "prepared"
      else if (s.lifecycle == Stable and s.convergence != Settled)
        if (mode == "queue") "queued" else "rejected"
      else "rejected"
    val event = { kind: "commit", state: s.lifecycle, status: s.convergence, outcome: outcome, epoch: s.canonical_epoch }
    all {
      Set("queue", "reject").contains(mode),
      if (outcome == "prepared")
        s' = moved(s, PendingPublish, "local_commit_prepared")
          .with("pending_id", s.next_id)
          .with("next_id", s.next_id + 1)
          .with("staged_epoch", s.canonical_epoch)
          .with("staged_valid", true)
          .with("commit_events", s.commit_events.append(event))
      else
        s' = s.with("commit_events", s.commit_events.append(event))
    }
  }

  action requestAppPayload(mode: str): bool = {
    val outcome =
      if (appPreparable(s)) "prepared"
      else if (Set(Disbanded, Reinitialized, Unrecoverable).contains(s.lifecycle)) "rejected"
      else if (mode == "queue") "queued" else "rejected"
    val event = { kind: "app", state: s.lifecycle, status: s.convergence, outcome: outcome, epoch: s.canonical_epoch }
    all {
      Set("queue", "reject").contains(mode),
      s' = s.with("app_events", s.app_events.append(event))
    }
  }

  // Emit/attempt delivery of an app payload.
  action emitApp(msg: int): bool = {
    val outcome =
      if (s.lifecycle == Stable and s.convergence == Settled) "delivered"
      else if (Set(Disbanded, Reinitialized, Unrecoverable).contains(s.lifecycle)) "rejected"
      else if (s.lifecycle == Recovering) "held"
      else "held"
    val event = { kind: "app_delivery", state: s.lifecycle, status: s.convergence, outcome: outcome, epoch: s.canonical_epoch }
    all {
      Set(1, 2, 3).contains(msg),
      s' = s.with("delivery_events", s.delivery_events.append(event))
        .with("delivered", if (outcome == "delivered") s.delivered.append(msg) else s.delivered)
    }
  }

  action confirmPublish: bool = all {
    s.lifecycle == PendingPublish,
    s.pending_id != 0,
    s' = moved(s, Merging, "publish_confirmed")
  }

  action failPublish: bool = all {
    s.lifecycle == PendingPublish,
    s' = moved(s, Stable, "publish_failed").with("pending_id", 0)
  }

  action applyPending: bool = all {
    s.lifecycle == Merging,
    s.pending_id != 0,
    s' = newCanonical(moved(s, Stable, "staged_commit_applied"), "local_apply")
      .with("pending_id", 0).with("staged_valid", false)
  }

  action receiveInbound(msg: int): bool = {
    val outcome =
      if (s.lifecycle == Stable and s.convergence == Settled) "applied"
      else if (isTerminal(s.lifecycle)) "rejected"
      else "retained"
    val event = { msg: msg, state: s.lifecycle, status: s.convergence, outcome: outcome }
    all {
      Set(1, 2, 3).contains(msg),
      if (outcome == "applied")
        s' = newCanonical(s.with("inbound_events", s.inbound_events.append(event)).with("applied", s.applied.union(Set(msg))), "inbound_linear")
      else if (outcome == "retained")
        s' = s.with("inbound_events", s.inbound_events.append(event)).with("retained", s.retained.union(Set(msg)))
      else
        s' = s.with("inbound_events", s.inbound_events.append(event))
    }
  }

  action applyRetainedInbound(msg: int): bool = {
    val event = { msg: msg, state: s.lifecycle, status: s.convergence, outcome: "applied_retained" }
    all {
      Set(1, 2, 3).contains(msg),
      s.lifecycle == Stable,
      s.convergence == Settled,
      s.retained.contains(msg),
      s' = newCanonical(s.with("inbound_events", s.inbound_events.append(event))
        .with("retained", s.retained.exclude(Set(msg)))
        .with("applied", s.applied.union(Set(msg))), "retained_applied")
    }
  }

  action replayRetained(msg: int): bool = {
    val event = { kind: "replay_retained", state: s.lifecycle, status: s.convergence, outcome: "candidate_material", epoch: s.canonical_epoch }
    all {
      Set(1, 2, 3).contains(msg),
      s.lifecycle == Recovering,
      s.retained.contains(msg),
      s' = s.with("recovery_events", s.recovery_events.append(event)).with("replays", s.replays + 1)
    }
  }

  // A staged commit is attempted for reuse. It is valid only while the canonical
  // epoch it was staged against is still current (group-state.md L220-221).
  action reuseStaged: bool = {
    val outcome = if (s.staged_epoch == s.canonical_epoch) "accepted" else "rejected"
    val event = { staged_epoch: s.staged_epoch, canonical_epoch: s.canonical_epoch, outcome: outcome }
    all {
      s.staged_valid,
      s' = s.with("staged_events", s.staged_events.append(event))
    }
  }

  action enterUnrecoverable: bool = all {
    Set(Stable, PendingPublish, Merging, Recovering).contains(s.lifecycle),
    s' = setStatus(moved(s, Unrecoverable, "unrecoverable"), Blocked).with("pending_id", 0)
  }

  // Explicit repair path. Unrecoverable never chooses the current local state.
  action repairUnrecoverable(path: str): bool = {
    val event = { path: path, from: s.lifecycle, canonical_epoch: s.canonical_epoch }
    all {
      RepairPaths.contains(path),
      s.lifecycle == Unrecoverable,
      s' = setStatus(moved(s, Stable, "repair"), Settled)
        .with("repair_events", s.repair_events.append(event))
    }
  }

  action setAllInputRestart(flag: bool): bool = all {
    s' = s.with("all_input_restart", flag)
  }

  // Abandon a wholly unapplied frozen batch; permitted only under the all-input
  // restart exception (group-state.md L162-163).
  action abandonFrozenBatch: bool = {
    val event = { batch: s.frozen_batch, all_input: s.all_input_restart, abandoned: s.all_input_restart }
    all {
      s.frozen_batch.size() > 0,
      s' = s.with("abandon_events", s.abandon_events.append(event))
        .with("frozen_batch", if (s.all_input_restart) Set() else s.frozen_batch)
    }
  }

  action observeTransport(synced: bool): bool = all {
    s' = s.with("transport_synced", synced)
  }

  // Successor group installation on a Reinitialized predecessor: erases
  // resumption_psk_secret immediately (group-state.md L122-126).
  action installGNew: bool = {
    val event = { kind: "install_gnew", gnew_installed: true, psk_present: false, history_read_only: true }
    all {
      s.lifecycle == Reinitialized,
      s.reinit_info,
      not(s.gnew_installed),
      s' = s.with("gnew_installed", true).with("psk_present", false)
        .with("reinit_events", s.reinit_events.append(event))
    }
  }

  action step = {
    nondet kind = Set("fork", "disband", "reinit").oneOf()
    nondet msg = Set(1, 2, 3).oneOf()
    nondet mode = Set("queue", "reject").oneOf()
    nondet path = RepairPaths.oneOf()
    nondet flag = Set(true, false).oneOf()
    nondet cause = Set("resource", "permanent").oneOf()
    any {
      enterRecovering(kind), foldRecoveringInput(kind), startPass, freezeBatch, resolvePass,
      blockPass(cause), resumeBlocked, selectBranch(kind), prepareLocalCommit,
      requestLocalCommit(mode), requestAppPayload(mode), emitApp(msg), confirmPublish, failPublish,
      applyPending, receiveInbound(msg), applyRetainedInbound(msg), replayRetained(msg), reuseStaged,
      enterUnrecoverable, repairUnrecoverable(path), setAllInputRestart(flag), abandonFrozenBatch,
      observeTransport(flag), installGNew
    }
  }
}
