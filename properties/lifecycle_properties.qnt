// Lifecycle properties over the recorded transition history, traffic log, epoch events
// and presentation rows. The legal-transition relation is written out here as the
// explicit edge table from protocol-core/group-state.md L68-96; the model has no
// transition-relation function of its own to copy.
module lifecycle_properties {
  import types.* from "../protocol/types"
  import lifecycle.* from "../protocol/lifecycle"

  // group-state.md L68-92, one entry per listed edge.
  pure val LegalEdges: Set[(int, int)] = Set(
    (Stable, PendingPublish),
    (PendingPublish, Merging),
    (PendingPublish, Stable),
    (PendingPublish, Unrecoverable),
    (Merging, Stable),
    (Merging, Unrecoverable),
    (Stable, Recovering),
    (Stable, Unrecoverable),
    (Recovering, Stable),
    (Recovering, Disbanded),
    (Recovering, Reinitialized),
    (Recovering, Unrecoverable),
    (Unrecoverable, Stable)
  )

  def hIdx: Set[int] = s.history.indices()
  def edges: Set[(int, int)] = hIdx.map(i => (s.history[i].src, s.history[i].dst))

  // P-LIFE-RECOVER-01. group-state.md L82-89, L100-113. Each conjunct is enforced
  // separately.
  val P_LIFE_RECOVER_01 = and {
    // in Recovering exactly while a pass holds admitted candidates
    (s.lifecycle == Recovering) implies (s.candidates.size() > 0),
    (s.candidates.size() > 0) implies (s.lifecycle == Recovering),
    // Stable -> Recovering only for a fork, a disband/ReInit candidate, or retained input
    hIdx.forall(i => (s.history[i].src == Stable and s.history[i].dst == Recovering) implies
      Set("fork", "disband", "reinit", "retained").contains(s.history[i].cause)),
    // a terminal state is entered only by selecting a candidate of that kind
    hIdx.forall(i => s.history[i].dst == Disbanded implies
      (s.history[i].src == Recovering and s.history[i].candidates.contains("disband"))),
    hIdx.forall(i => s.history[i].dst == Reinitialized implies
      (s.history[i].src == Recovering and s.history[i].candidates.contains("reinit"))),
    // Recovering -> Stable applies a selected active branch
    hIdx.forall(i => (s.history[i].src == Recovering and s.history[i].dst == Stable) implies
      s.history[i].candidates.contains("fork")),
    // canonical state changes only by linear advancement in Stable, by applying the own
    // staged commit in Merging, or by applying a selected branch in Recovering
    s.epoch_events.indices().forall(i => {
      val e = s.epoch_events[i]
      (e.cause == "inbound_linear" and e.state == Stable) or
      (e.cause == "local_apply" and e.state == Merging) or
      (e.cause == "branch_applied" and e.state == Recovering)
    }),
    s.canonical_epoch == 1 + s.epoch_events.length(),
    // Unrecoverable holds no open pass
    s.lifecycle == Unrecoverable implies s.candidates == Set()
  }

  // A pass that held a disband candidate and still selected the active branch.
  val NV_P_LIFE_RECOVER_01 =
    hIdx.exists(i => s.history[i].src == Recovering and s.history[i].dst == Stable and
      s.history[i].candidates.contains("disband")) and
    hIdx.exists(i => s.history[i].cause == "retained")

  // P-LIFE-TERM-01. group-state.md L93-96, L118-125: Disbanded/Reinitialized have no
  // outgoing edge, canonical state is frozen, Disbanded rejects all local and inbound
  // traffic, Reinitialized rejects local commits. Unrecoverable is repairable.
  val P_LIFE_TERM_01 = and {
    hIdx.forall(i => s.history[i].src != Disbanded and s.history[i].src != Reinitialized),
    (s.lifecycle == Disbanded or s.lifecycle == Reinitialized) implies and {
      s.canonical_epoch == s.terminal_epoch,
      s.candidates == Set(),
      not(s.pending_commit)
    },
    s.traffic.indices().forall(i => {
      val t = s.traffic[i]
      and {
        t.state == Disbanded implies t.outcome == "rejected",
        (t.state == Reinitialized and t.kind == "local_commit") implies t.outcome == "rejected",
        (t.state == Reinitialized and t.kind == "inbound") implies t.outcome != "applied"
      }
    }),
    s.terminal_epoch != -1 implies (s.lifecycle == Disbanded or s.lifecycle == Reinitialized)
  }

  val NV_P_LIFE_TERM_01 =
    s.traffic.indices().exists(i => s.traffic[i].state == Disbanded and s.traffic[i].kind == "inbound") and
    s.traffic.indices().exists(i => s.traffic[i].state == Disbanded and s.traffic[i].kind == "local_commit")

  // P-LIFE-TRANS-01. Every recorded transition is one of the listed edges, the history is
  // a connected path from Stable to the current state, and local commits are accepted
  // only in Stable while retained inbound is applied only in Stable (L117-130).
  val P_LIFE_TRANS_01 = and {
    edges.subseteq(LegalEdges),
    s.history.length() > 0 implies (s.history[0].src == Stable and s.history[s.history.length() - 1].dst == s.lifecycle),
    hIdx.forall(i => i + 1 < s.history.length() implies s.history[i].dst == s.history[i + 1].src),
    s.traffic.indices().forall(i => {
      val t = s.traffic[i]
      and {
        (t.kind == "local_commit" and t.state != Stable) implies t.outcome == "rejected",
        (t.kind == "inbound" and t.outcome == "applied") implies t.state == Stable,
        (t.kind == "local_commit" and t.state == Stable) implies t.outcome == "prepared"
      }
    }),
    s.pending_commit iff (s.lifecycle == PendingPublish or s.lifecycle == Merging)
  }

  val NV_P_LIFE_TRANS_01 =
    edges.contains((Merging, Unrecoverable)) and edges.contains((Unrecoverable, Stable)) and
    s.traffic.indices().exists(i => s.traffic[i].kind == "local_commit" and s.traffic[i].state == Recovering)

  def rowsFor(commit: int, kind: str): int =
    s.rows.select(r => r.commit == commit and r.kind == kind).length()

  // P-LIFE-SUPPRESS-01. group-lifecycle-v1.md L101-102, member-departure.md L237-243.
  val P_LIFE_SUPPRESS_01 = and {
    s.realized.keys().forall(c => {
      val r = s.realized.get(c)
      and {
        // the single group_disbanded row is the only presentation row for a disband Commit
        r.disband implies (rowsFor(c, "group_disbanded") == 1 and s.rows.select(x => x.commit == c).length() == 1),
        // suppressing the row must not discard the membership outcome, evidence, notification
        r.local_removed implies and {
          s.membership_outcomes.contains(c), s.evidence.contains(c),
          s.notifications.select(n => n.commit == c and n.kind == "self-removed").length() == 1
        },
        // an ordinary removal Commit presents each removed member exactly once
        not(r.disband) implies and {
          rowsFor(c, "group_disbanded") == 0,
          r.removed.forall(m => s.rows.select(x => x.commit == c and x.kind == "member_removed" and x.subject == m).length() == 1),
          s.rows.select(x => x.commit == c).length() == r.removed.size()
        }
      }
    }),
    s.rows.select(x => x.kind == "group_disbanded").length() == (if (s.lifecycle == Disbanded) 1 else 0),
    s.rows.indices().forall(i => s.realized.keys().contains(s.rows[i].commit)),
    not(s.rows.indices().exists(i => s.rows[i].subject == LocalAccount))
  }

  // A disband Commit that removed the local leaf and other members, presented more than
  // once, in a group that also presented an ordinary member removal.
  val NV_P_LIFE_SUPPRESS_01 =
    s.realized.keys().exists(c => s.realized.get(c).disband and s.realized.get(c).local_removed and
      s.realized.get(c).removed.size() == 2) and
    s.presentation_runs > s.realized.keys().size() and
    s.rows.indices().exists(i => s.rows[i].kind == "member_removed")

  // Fork while Merging is only retained; the merge completes; the retained input is then
  // admitted; a disband candidate joins the open pass; the active branch wins.
  run PropertyWitness_P_LIFE_RECOVER_01 = init
    .then(preparePublish).then(confirmPublish)
    .then(observeCandidate("fork"))
    .then(all { assert(s.lifecycle == Merging and s.retained == Set("fork") and s.candidates == Set()), s' = s })
    .then(applyLocal)
    .then(admitRetained)
    .then(observeCandidate("disband"))
    .then(all { assert(s.lifecycle == Recovering and s.candidates == Set("fork", "disband") and s.history.length() == 4), s' = s })
    .then(selectContinue)
    .then(inboundCommit(Set()))
    .expect(P_LIFE_RECOVER_01 and NV_P_LIFE_RECOVER_01 and s.lifecycle == Stable and s.candidates == Set() and
      s.canonical_epoch == 4 and s.history[3].dst == Recovering and s.history[4].dst == Stable)

  run PropertyWitness_P_LIFE_TERM_01 = init
    .then(observeCandidate("disband"))
    .then(selectTerminal("disband", Set("m1"), false))
    .then(inboundCommit(Set("m2")))
    .then(preparePublish)
    .then(observeCandidate("fork"))
    .expect(P_LIFE_TERM_01 and NV_P_LIFE_TERM_01 and s.lifecycle == Disbanded and
      s.terminal_epoch == 2 and s.canonical_epoch == 2 and s.history.length() == 2 and
      s.traffic.length() == 3 and s.traffic[0].outcome == "rejected" and s.traffic[1].outcome == "rejected" and
      s.candidates == Set() and s.rows.length() == 1)

  run PropertyWitness_P_LIFE_TRANS_01 = init
    .then(observeCandidate("fork"))
    .then(preparePublish)
    .then(all { assert(s.lifecycle == Recovering and s.traffic[0].outcome == "rejected"), s' = s })
    .then(selectContinue)
    .then(preparePublish).then(confirmPublish)
    .then(inboundCommit(Set("m1")))
    .then(all { assert(s.traffic[2].outcome == "retained" and s.canonical_epoch == 2), s' = s })
    .then(enterUnrecoverable).then(repairUnrecoverable)
    .then(observeCandidate("reinit")).then(selectTerminal("reinit", Set(), false))
    .expect(P_LIFE_TRANS_01 and NV_P_LIFE_TRANS_01 and s.lifecycle == Reinitialized and
      edges == Set((Stable, Recovering), (Recovering, Stable), (Stable, PendingPublish), (PendingPublish, Merging),
        (Merging, Unrecoverable), (Unrecoverable, Stable), (Recovering, Reinitialized)))

  run PropertyWitness_P_LIFE_SUPPRESS_01 = init
    .then(inboundCommit(Set("m1")))
    .then(observeCandidate("disband"))
    .then(selectTerminal("disband", Set("m1", "m2"), true))
    .then(replayPresentation(2)).then(replayPresentation(1))
    .expect(P_LIFE_SUPPRESS_01 and NV_P_LIFE_SUPPRESS_01 and
      s.rows == List({ kind: "member_removed", commit: 1, subject: "m1" }, { kind: "group_disbanded", commit: 2, subject: "" }) and
      s.notifications == List({ kind: "self-removed", commit: 2 }) and
      s.membership_outcomes == Set(2) and s.evidence == Set(2) and s.presentation_runs == 4)
}
