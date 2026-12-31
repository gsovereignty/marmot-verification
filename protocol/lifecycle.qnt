// Generative group lifecycle, local/inbound traffic gating, terminality, Unrecoverable
// repair, and removal/disband presentation.
// Upstream:
//  - protocol-core/group-state.md "Legal transitions" L66-96, L100-125 (fork detection,
//    no Merging -> Recovering edge, local commit rejection, terminal traffic rules,
//    retained inbound);
//  - app-components/group-lifecycle-v1.md L99-105 (disband realization);
//  - protocol-core/member-departure.md L237-243 (disband presentation precedence).
module lifecycle {
  import types.* from "./types"

  type Transition = { src: int, dst: int, cause: str, candidates: Set[str] }
  type Traffic = { kind: str, state: int, outcome: str }
  type EpochEvent = { cause: str, state: int }
  // A realized Commit's membership effect as seen by the local client.
  type Realized = { commit: int, disband: bool, removed: Set[str], local_removed: bool }
  type Row = { kind: str, commit: int, subject: str }
  type Notification = { kind: str, commit: int }

  type LState = {
    lifecycle: int,
    // candidate kinds admitted to the open convergence pass ("fork", "disband", "reinit")
    candidates: Set[str],
    // convergence-relevant input observed while it could not be admitted
    retained: Set[str],
    canonical_epoch: int,
    pending_commit: bool,
    terminal_epoch: int,
    history: List[Transition],
    traffic: List[Traffic],
    epoch_events: List[EpochEvent],
    realized: int -> Realized,
    rows: List[Row],
    notifications: List[Notification],
    membership_outcomes: Set[int],
    evidence: Set[int],
    presentation_runs: int,
    nextCommit: int
  }

  var s: LState

  pure val LocalAccount = "me"

  pure def isTerminalLifecycle(l: int): bool =
    l == Disbanded or l == Reinitialized

  pure def moved(st: LState, dst: int, cause: str): LState =
    st.with("history", st.history.append({ src: st.lifecycle, dst: dst, cause: cause, candidates: st.candidates }))
      .with("lifecycle", dst)

  pure def bumped(st: LState, cause: str): LState =
    st.with("canonical_epoch", st.canonical_epoch + 1)
      .with("epoch_events", st.epoch_events.append({ cause: cause, state: st.lifecycle }))

  // Presentation of one realized Commit. Idempotent per Commit.
  //  - group-lifecycle-v1.md L101-102: a selected disband Commit emits one
  //    `group_disbanded` row and no member/admin removal rows for the same Commit.
  //  - member-departure.md L237-243: if that Commit removes the local leaf the client
  //    still records the membership outcome, retains its evidence and emits the
  //    `self-removed` notification, which MUST NOT synthesize a member-removal row.
  //  - otherwise each removed member gets one member-removal row.
  pure def present(st: LState, r: Realized): LState = {
    val already = st.realized.keys().contains(r.commit)
    val newRows: List[Row] =
      if (r.disband) List({ kind: "group_disbanded", commit: r.commit, subject: "" })
      else r.removed.fold(List(), (acc, m) => acc.append({ kind: "member_removed", commit: r.commit, subject: m }))
    val base = st.with("presentation_runs", st.presentation_runs + 1)
    if (already) base
    else base
      .with("realized", st.realized.put(r.commit, r))
      .with("rows", st.rows.concat(newRows))
      .with("notifications",
        if (r.local_removed) st.notifications.append({ kind: "self-removed", commit: r.commit }) else st.notifications)
      .with("membership_outcomes", if (r.local_removed) st.membership_outcomes.union(Set(r.commit)) else st.membership_outcomes)
      .with("evidence", if (r.local_removed) st.evidence.union(Set(r.commit)) else st.evidence)
  }

  action init = all {
    s' = {
      lifecycle: Stable, candidates: Set(), retained: Set(), canonical_epoch: 1, pending_commit: false,
      terminal_epoch: -1, history: List(), traffic: List(), epoch_events: List(),
      realized: Map(), rows: List(), notifications: List(), membership_outcomes: Set(), evidence: Set(),
      presentation_runs: 0, nextCommit: 1
    }
  }

  // Convergence-relevant input (a fork edge, a valid disband Commit, a valid inline sole
  // ReInit Commit) is observed.
  //  - group-state.md L82-83, L100-105: from Stable it is admitted: Stable -> Recovering.
  //  - L109-111: while already Recovering it is folded into the open pass (no new edge).
  //  - L107-109: there is no Merging -> Recovering edge; in PendingPublish, Merging or
  //    Unrecoverable the input is only retained.
  //  - L118-119: a Disbanded client rejects all inbound traffic.
  action observeCandidate(kind: str): bool = all {
    kind == "fork" or kind == "disband" or kind == "reinit",
    s' =
      if (s.lifecycle == Stable)
        moved(s, Recovering, kind).with("candidates", Set(kind))
      else if (s.lifecycle == Recovering)
        s.with("candidates", s.candidates.union(Set(kind)))
      else if (isTerminalLifecycle(s.lifecycle))
        s.with("traffic", s.traffic.append({ kind: "inbound", state: s.lifecycle, outcome: "rejected" }))
      else
        s.with("retained", s.retained.union(Set(kind)))
  }

  // group-state.md L108-109: once Stable again, retained input is admitted into a pass.
  action admitRetained: bool = all {
    s.lifecycle == Stable,
    s.retained.size() > 0,
    s' = moved(s, Recovering, "retained").with("candidates", s.retained).with("retained", Set())
  }

  // Recovering -> Stable: an active (non-terminal) branch was selected and applied.
  action selectContinue: bool = all {
    s.lifecycle == Recovering,
    s.candidates.contains("fork"),
    s' = moved(bumped(s, "branch_applied"), Stable, "branch_selected").with("candidates", Set())
  }

  // Recovering -> Disbanded / Reinitialized: only a selected terminal branch terminalizes
  // (group-state.md L86-89). A selected disband Commit is realized and presented here.
  action selectTerminal(kind: str, removed: Set[str], localRemoved: bool): bool = {
    val target = if (kind == "disband") Disbanded else Reinitialized
    val applied = moved(bumped(s, "branch_applied"), target, "branch_selected")
      .with("candidates", Set())
      .with("terminal_epoch", s.canonical_epoch + 1)
      .with("nextCommit", s.nextCommit + 1)
    all {
      s.lifecycle == Recovering,
      kind == "disband" or kind == "reinit",
      s.candidates.contains(kind),
      s' = if (kind == "disband")
          present(applied, { commit: s.nextCommit, disband: true, removed: removed, local_removed: localRemoved })
        else applied
    }
  }

  // A local group-state commit is requested. group-state.md L117-120: rejected in
  // PendingPublish, Merging, Recovering, Unrecoverable, Disbanded and Reinitialized.
  action preparePublish: bool = all {
    s' =
      if (s.lifecycle == Stable)
        moved(s, PendingPublish, "local_commit_prepared").with("pending_commit", true)
          .with("traffic", s.traffic.append({ kind: "local_commit", state: s.lifecycle, outcome: "prepared" }))
      else
        s.with("traffic", s.traffic.append({ kind: "local_commit", state: s.lifecycle, outcome: "rejected" }))
  }

  action confirmPublish: bool = all {
    s.lifecycle == PendingPublish,
    s.pending_commit,
    s' = moved(s, Merging, "publish_confirmed")
  }

  action failPublish: bool = all {
    s.lifecycle == PendingPublish,
    s' = moved(s, Stable, "publish_failed").with("pending_commit", false)
  }

  action applyLocal: bool = all {
    s.lifecycle == Merging,
    s.pending_commit,
    s' = moved(bumped(s, "local_apply"), Stable, "staged_commit_applied").with("pending_commit", false)
  }

  // An ordinary inbound Commit that removes `removed` other members (possibly none).
  //  - Stable: linear advancement, no lifecycle change (group-state.md L101).
  //  - PendingPublish/Merging/Recovering/Unrecoverable: retained, never applied to
  //    canonical state here (L122-130).
  //  - Disbanded: rejected (L118-119). Reinitialized: G_old is read-only.
  action inboundCommit(removed: Set[str]): bool = all {
    s' =
      if (s.lifecycle == Stable)
        present(bumped(s, "inbound_linear"), { commit: s.nextCommit, disband: false, removed: removed, local_removed: false })
          .with("traffic", s.traffic.append({ kind: "inbound", state: s.lifecycle, outcome: "applied" }))
          .with("nextCommit", s.nextCommit + 1)
      else if (isTerminalLifecycle(s.lifecycle))
        s.with("traffic", s.traffic.append({ kind: "inbound", state: s.lifecycle, outcome: "rejected" }))
      else
        s.with("traffic", s.traffic.append({ kind: "inbound", state: s.lifecycle, outcome: "retained" }))
  }

  action enterUnrecoverable: bool = all {
    (s.lifecycle == Stable or s.lifecycle == PendingPublish or s.lifecycle == Merging or s.lifecycle == Recovering),
    s' = moved(s, Unrecoverable, "state_lost")
      .with("pending_commit", false)
      .with("retained", s.retained.union(s.candidates))
      .with("candidates", Set())
  }

  action repairUnrecoverable: bool = all {
    s.lifecycle == Unrecoverable,
    s' = moved(s, Stable, "repaired")
  }

  // The same realized Commit is presented again (restart, replay, redelivery).
  action replayPresentation(commit: int): bool = all {
    s.realized.keys().contains(commit),
    s' = present(s, s.realized.get(commit))
  }

  action step = {
    nondet kind = Set("fork", "disband", "reinit").oneOf()
    nondet removed = Set(Set(), Set("m1"), Set("m1", "m2")).oneOf()
    nondet localRemoved = Set(true, false).oneOf()
    nondet back = Set(1, 2).oneOf()
    any {
      observeCandidate(kind), admitRetained, selectContinue, selectTerminal(kind, removed, localRemoved),
      preparePublish, confirmPublish, failPublish, applyLocal, inboundCommit(removed),
      enterUnrecoverable, repairUnrecoverable, replayPresentation(s.nextCommit - back)
    }
  }
}
