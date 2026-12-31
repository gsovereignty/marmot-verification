// App-witness and branch-selection properties over the recorded selections. Each
// selection stores, per candidate, the numbers the model computed and the witness ids it
// looked at; the predicates recompute the upstream definitions account-by-account
// (the model works message-by-message) and never call the model's *Rule functions.
// Policy literals are the pinned upstream values (convergence.md L66-75):
// witness_quorum_senders_per_epoch = 2, witness_quorum_epochs = 1,
// max_witness_override_depth = 1, app_payload_past_epoch_limit = 5.
module app_witness_properties {
  import types.* from "../protocol/types"
  import app_witness.* from "../protocol/app_witness"

  def allScores: Set[Score] =
    s.selections.indices().map(i => s.selections[i].candidates.map(c => s.selections[i].scores.get(c))).flatten()

  // valid witness messages the selection saw for this candidate
  def validSeen(sc: Score): Set[int] =
    sc.witness_ids.filter(mid => s.msgs.get(mid).valid_payload and s.msgs.get(mid).branch == sc.branch)

  // convergence.md L257, L287-290: branch epochs inside the window measured from the tip
  pure val CountableEpochOffsets: Set[int] = Set(0, 1, 2, 3, 4, 5)
  pure def countableEpochs(sc: Score): Set[int] =
    CountableEpochOffsets.map(o => sc.tip_epoch - o).filter(ep => ep > sc.fork_epoch)

  // distinct accounts with a valid witness at epoch ep
  def accountsAt(sc: Score, ep: int): Set[str] =
    WAccounts.filter(a => validSeen(sc).exists(mid => s.msgs.get(mid).sender_account == a and s.msgs.get(mid).branch_epoch == ep))

  pure def capped(n: int): int = if (n >= 2) 2 else n

  // P-WIT-QUORUM-01. convergence.md L300-325.
  val P_WIT_QUORUM_01 =
    s.selections.indices().map(i => s.selections[i].candidates.map(c => s.selections[i].scores.get(c))).flatten().forall(sc => and {
      sc.raw_depth == sc.tip_epoch - sc.fork_epoch,
      sc.quorum == countableEpochs(sc).exists(ep => accountsAt(sc, ep).size() >= 2),
      sc.score == countableEpochs(sc).fold(0, (acc, ep) => acc + capped(accountsAt(sc, ep).size())),
      sc.effective_depth == sc.raw_depth + (if (sc.quorum) 1 else 0)
    })

  // quorum met with more than one witnessed epoch contributing to the score
  val NV_P_WIT_QUORUM_01 =
    allScores.exists(sc => sc.quorum and sc.score >= 3)

  // P-WIT-DISTINCT-01. convergence.md L292-296: one account never counts twice in an
  // epoch, however many leaves or messages it uses.
  val P_WIT_DISTINCT_01 =
    allScores.forall(sc => {
      val accountEpochPairs = validSeen(sc).map(mid => (s.msgs.get(mid).sender_account, s.msgs.get(mid).branch_epoch))
      and {
        sc.score <= accountEpochPairs.size(),
        sc.quorum implies validSeen(sc).exists(m1 => validSeen(sc).exists(m2 =>
          s.msgs.get(m1).branch_epoch == s.msgs.get(m2).branch_epoch and
          s.msgs.get(m1).sender_account != s.msgs.get(m2).sender_account))
      }
    })

  // one account, two different leaves, same countable epoch, and no quorum from it
  val NV_P_WIT_DISTINCT_01 =
    allScores.exists(sc => not(sc.quorum) and validSeen(sc).exists(m1 => validSeen(sc).exists(m2 =>
      m1 != m2 and s.msgs.get(m1).branch_epoch == s.msgs.get(m2).branch_epoch and
      countableEpochs(sc).contains(s.msgs.get(m1).branch_epoch) and
      s.msgs.get(m1).sender_account == s.msgs.get(m2).sender_account and
      s.msgs.get(m1).sender_leaf != s.msgs.get(m2).sender_leaf)))

  // P-WIT-WINDOW-01. convergence.md L287-290: a message at fork_epoch or earlier, after
  // the tip, or outside the window measured from the candidate tip is not a witness.
  val P_WIT_WINDOW_01 =
    allScores.forall(sc => {
      val counted = validSeen(sc).filter(mid => {
        val e = s.msgs.get(mid).branch_epoch
        e > sc.fork_epoch and e <= sc.tip_epoch and e >= sc.tip_epoch - 5
      })
      and {
        sc.score <= counted.map(mid => (s.msgs.get(mid).sender_account, s.msgs.get(mid).branch_epoch)).size(),
        counted == Set() implies (sc.score == 0 and not(sc.quorum)),
        sc.quorum implies counted.exists(m1 => counted.exists(m2 =>
          s.msgs.get(m1).branch_epoch == s.msgs.get(m2).branch_epoch and
          s.msgs.get(m1).sender_account != s.msgs.get(m2).sender_account))
      }
    })

  // two distinct accounts with valid payloads at a non-countable epoch, and nothing counted
  val NV_P_WIT_WINDOW_01 =
    allScores.exists(sc => sc.score == 0 and validSeen(sc).exists(m1 => validSeen(sc).exists(m2 =>
      s.msgs.get(m1).branch_epoch == s.msgs.get(m2).branch_epoch and
      s.msgs.get(m1).sender_account != s.msgs.get(m2).sender_account))) and
    allScores.exists(sc => sc.tip_epoch - sc.fork_epoch > 5 and validSeen(sc).exists(mid =>
      s.msgs.get(mid).branch_epoch > sc.fork_epoch and sc.tip_epoch - s.msgs.get(mid).branch_epoch > 5))

  // P-CONV-WITNESS-01. convergence.md L332-339: the selected branch is the survivor of
  // six successive filters over the eligible candidates, and (L327-328) witness traffic
  // never beats a branch that is more than max_witness_override_depth commits longer.
  val P_CONV_WITNESS_01 =
    s.selections.indices().forall(i => {
      val sel = s.selections[i]
      val all0 = sel.candidates.map(c => sel.scores.get(c))
      val maxDepth = all0.fold(0, (acc, x) => if (x.effective_depth > acc) x.effective_depth else acc)
      val f1 = all0.filter(x => x.effective_depth == maxDepth)
      val f2 = if (f1.exists(x => x.quorum)) f1.filter(x => x.quorum) else f1
      val maxScore = f2.fold(0, (acc, x) => if (x.score > acc) x.score else acc)
      val f3 = f2.filter(x => x.score == maxScore)
      val f4 = if (f3.exists(x => x.tip_priority == Privileged)) f3.filter(x => x.tip_priority == Privileged) else f3
      val minCommitter = f4.fold(1000000, (acc, x) => if (x.tip_committer < acc) x.tip_committer else acc)
      val f5 = f4.filter(x => x.tip_committer == minCommitter)
      val minDigest = f5.fold(1000000, (acc, x) => if (x.tip_digest < acc) x.tip_digest else acc)
      val f6 = f5.filter(x => x.tip_digest == minDigest)
      and {
        sel.candidates.contains(sel.winner),
        sel.candidates.forall(c => s.branches.get(c).eligible),
        f6 == Set(sel.scores.get(sel.winner)),
        all0.forall(x => sel.scores.get(sel.winner).raw_depth >= x.raw_depth - 1)
      }
    }) and
    (s.selected != 0 implies s.selected == s.selections[s.selections.length() - 1].winner)

  // criterion 3 decides: effective depth and quorum tie, the winner has the higher score
  val NV_P_CONV_WITNESS_01 =
    s.selections.indices().exists(i => {
      val sel = s.selections[i]
      val w = sel.scores.get(sel.winner)
      sel.candidates.exists(c => {
        val o = sel.scores.get(c)
        c != sel.winner and o.effective_depth == w.effective_depth and o.quorum == w.quorum and w.score > o.score and
          (o.tip_priority < w.tip_priority or (o.tip_priority == w.tip_priority and o.tip_committer < w.tip_committer))
      })
    })

  pure def wm(id: int, acct: str, leaf: int, branch: int, ep: int): WMsg =
    { id: id, sender_account: acct, sender_leaf: leaf, branch: branch, branch_epoch: ep, valid_payload: true }

  // Branches 100 and 101 both fork at 5 with tip 7 (raw depth 2) and no quorum.
  // 101 has one counted witness (score 1), 100 has none, so criterion 3 selects 101 even
  // though 100 is privileged with the lower committer. Branch 102 (depth 3) then wins on
  // depth alone; branch 103 is ineligible and never a candidate.
  run PropertyWitness_P_CONV_WITNESS_01 = init
    .then(addBranch(100, 5, 7, true, Privileged, 1))
    .then(addBranch(101, 5, 7, true, Ordinary, 2))
    .then(addBranch(103, 5, 9, false, Privileged, 1))
    .then(addWitnessMsg(wm(50, "a0", 0, 101, 6)))
    .then(selectBest)
    .then(all { assert(s.selected == 101 and s.selections[0].candidates == Set(100, 101) and
      s.selections[0].scores.get(101).score == 1 and s.selections[0].scores.get(100).score == 0), s' = s })
    .then(addBranch(102, 5, 8, true, Ordinary, 2))
    .then(selectBest)
    .expect(P_CONV_WITNESS_01 and NV_P_CONV_WITNESS_01 and s.selected == 102 and
      beats(scoreOf(s.branches.get(101), s.msgs), scoreOf(s.branches.get(100), s.msgs)))

  // fork 5, tip 8: raw depth 3 (derived from the epochs). Two accounts at epoch 6 and two
  // at epoch 7: quorum, score 4, effective depth 4.
  run PropertyWitness_P_WIT_QUORUM_01 = init
    .then(addBranch(100, 5, 8, true, Ordinary, 1))
    .then(addWitnessMsg(wm(50, "a0", 0, 100, 6)))
    .then(addWitnessMsg(wm(51, "a1", 1, 100, 6)))
    .then(addWitnessMsg(wm(52, "a2", 2, 100, 7)))
    .then(addWitnessMsg(wm(53, "a3", 3, 100, 7)))
    .then(addWitnessMsg(wm(54, "a0", 0, 100, 7)))
    .then(selectBest)
    .expect(P_WIT_QUORUM_01 and NV_P_WIT_QUORUM_01 and
      s.selections[0].scores.get(100).raw_depth == 3 and s.selections[0].scores.get(100).quorum and
      s.selections[0].scores.get(100).score == 4 and s.selections[0].scores.get(100).effective_depth == 4 and
      quorumMetRule(s.branches.get(100), s.msgs) and effectiveDepthRule(s.branches.get(100), s.msgs) == 4)

  run PropertyWitness_P_WIT_DISTINCT_01 = init
    .then(addBranch(100, 5, 8, true, Ordinary, 1))
    .then(addWitnessMsg(wm(50, "a0", 0, 100, 6)))
    .then(addWitnessMsg(wm(51, "a0", 1, 100, 6)))
    .then(selectBest)
    .expect(P_WIT_DISTINCT_01 and NV_P_WIT_DISTINCT_01 and
      not(s.selections[0].scores.get(100).quorum) and s.selections[0].scores.get(100).score == 1 and
      s.selections[0].scores.get(100).effective_depth == 3 and
      epochWitnessScoreRule(s.branches.get(100), s.msgs, 6) == 1)

  // Branch 100, fork 5, tip 12: epochs 5 (= fork), 6 (12 - 6 > 5) and 13 (> tip) do not
  // count. Branch 101, fork 5, tip 8: two accounts at the fork epoch, which is inside the
  // window but is not a branch epoch, do not count either.
  run PropertyWitness_P_WIT_WINDOW_01 = init
    .then(addBranch(100, 5, 12, true, Ordinary, 1))
    .then(addWitnessMsg(wm(50, "a0", 0, 100, 5)))
    .then(addWitnessMsg(wm(51, "a1", 1, 100, 5)))
    .then(addWitnessMsg(wm(52, "a2", 2, 100, 6)))
    .then(addWitnessMsg(wm(53, "a3", 3, 100, 6)))
    .then(addWitnessMsg(wm(54, "a0", 0, 100, 13)))
    .then(addWitnessMsg(wm(55, "a1", 1, 100, 13)))
    .then(addBranch(101, 5, 8, true, Ordinary, 1))
    .then(addWitnessMsg(wm(56, "a0", 0, 101, 5)))
    .then(addWitnessMsg(wm(57, "a1", 1, 101, 5)))
    .then(selectBest)
    .expect(P_WIT_WINDOW_01 and NV_P_WIT_WINDOW_01 and
      not(s.selections[0].scores.get(101).quorum) and s.selections[0].scores.get(101).score == 0 and
      s.selections[0].scores.get(101).effective_depth == 3 and
      not(s.selections[0].scores.get(100).quorum) and s.selections[0].scores.get(100).score == 0 and
      s.selections[0].scores.get(100).effective_depth == 7 and
      qualifyingAccountsAt(s.branches.get(100), s.msgs, 5) == Set() and
      qualifyingAccountsAt(s.branches.get(100), s.msgs, 6) == Set())
}
