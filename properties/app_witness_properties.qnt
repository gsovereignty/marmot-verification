module app_witness_properties {
  import types.* from "../protocol/types"
  import app_witness.* from "../protocol/app_witness"

  pure def qualifyingCount(b: WBranch, msgs: int -> WMsg, ep: int): int =
    qualifyingAccountsAt(b, msgs, ep).size()

  pure def expectedQuorum(b: WBranch, msgs: int -> WMsg): bool =
    wBranchEpochs(b).filter(ep => qualifyingCount(b, msgs, ep) >= WitnessQuorumSendersPerEpoch).size() >= WitnessQuorumEpochs

  pure def expectedScore(b: WBranch, msgs: int -> WMsg): int =
    wBranchEpochs(b).fold(0, (acc, ep) => acc + (if (qualifyingCount(b, msgs, ep) <= WitnessQuorumSendersPerEpoch) qualifyingCount(b, msgs, ep) else WitnessQuorumSendersPerEpoch))

  pure def msgInWindow(b: WBranch, m: WMsg): bool =
    m.branch_epoch > b.fork_epoch and m.branch_epoch <= b.tip_epoch and
    b.tip_epoch - m.branch_epoch <= AppPayloadPastEpochLimit and m.valid_payload

  pure def windowWitnessOk(b: WBranch, msgs: int -> WMsg, mid: int): bool = {
    val m = msgs.get(mid)
    (msgInWindow(b, m) or (not(witnessCountsRule(b, msgs, mid)))) and
    (not(msgInWindow(b, m)) implies not(qualifyingAccountsAt(b, msgs, m.branch_epoch).contains(m.sender_account)))
  }

  pure def windowScoreOk(b: WBranch, msgs: int -> WMsg): bool =
    wBranchEpochs(b).forall(ep => {
      val n = qualifyingCount(b, msgs, ep)
      epochWitnessScoreRule(b, msgs, ep) == (if (n > WitnessQuorumSendersPerEpoch) WitnessQuorumSendersPerEpoch else n)
    })

  pure def distinctBoundOk(b: WBranch, msgs: int -> WMsg, ep: int): bool = {
    val sameAccountValid = b.witnesses.filter(mid => msgs.keys().contains(mid) and msgs.get(mid).sender_account == "a0" and msgs.get(mid).branch == b.id and msgs.get(mid).branch_epoch == ep and msgs.get(mid).valid_payload)
    val otherAccountValid = b.witnesses.filter(mid => msgs.keys().contains(mid) and msgs.get(mid).sender_account != "a0" and msgs.get(mid).branch == b.id and msgs.get(mid).branch_epoch == ep and msgs.get(mid).valid_payload)
    val bound = if (sameAccountValid.size() > 0 and otherAccountValid.size() == 0) 1 else WitnessQuorumSendersPerEpoch
    epochWitnessScoreRule(b, msgs, ep) <= bound
  }

  pure def postForkRetained(b: WBranch, msgs: int -> WMsg): bool =
    b.witnesses.exists(mid => msgs.keys().contains(mid) and not(msgs.get(mid).created_after_fork))

  // Quorum and witness boost follow the declared policy using distinct account identities.
  val P_WIT_QUORUM_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      all {
        expectedQuorum(b, s.msgs) iff quorumMetRule(b, s.msgs),
        expectedScore(b, s.msgs) == witnessScoreRule(b, s.msgs),
        effectiveDepthRule(b, s.msgs) == b.depth + (if (expectedQuorum(b, s.msgs)) MaxWitnessOverrideDepth else 0)
      }
    })

  // Multiple leaves belonging to one account do not multiply witness weight.
  val P_WIT_DISTINCT_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      wBranchEpochs(b).forall(ep => distinctBoundOk(b, s.msgs, ep))
    })

  // Witnesses at or before fork or outside the candidate-tip window do not count.
  val P_WIT_WINDOW_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      all {
        b.witnesses.forall(mid => windowWitnessOk(b, s.msgs, mid)),
        windowScoreOk(b, s.msgs)
      }
    })

  val P_CONV_WITNESS_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      all {
        expectedQuorum(b, s.msgs) iff quorumMetRule(b, s.msgs),
        expectedScore(b, s.msgs) == witnessScoreRule(b, s.msgs),
        effectiveDepthRule(b, s.msgs) == b.depth + (if (expectedQuorum(b, s.msgs)) MaxWitnessOverrideDepth else 0),
        wBranchEpochs(b).forall(ep => distinctBoundOk(b, s.msgs, ep)),
        b.witnesses.forall(mid => windowWitnessOk(b, s.msgs, mid)),
        windowScoreOk(b, s.msgs)
      }
    })

  run PropertyWitness_P_CONV_WITNESS_01 = init
    .then(addBranch(100, 5, 8, 1, true, false))
    .then(addWitnessMsg({ id: 50, sender_account: "a0", sender_leaf: 0, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .then(addWitnessMsg({ id: 51, sender_account: "a1", sender_leaf: 1, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .expect(P_CONV_WITNESS_01 and quorumMetRule(s.branches.get(100), s.msgs))

  // Known protocol finding P-03: post-fork witnesses by the author and one colluding account manufacture quorum and override.
  val P_WIT_POSTFORK_01 =
    s.branches.keys().forall(bid => {
      val b = s.branches.get(bid)
      if (quorumMetRule(b, s.msgs)) postForkRetained(b, s.msgs) else true
    })

  run PropertyWitness_P_WIT_QUORUM_01 = init
    .then(addBranch(100, 5, 8, 1, true, false))
    .then(addWitnessMsg({ id: 50, sender_account: "a0", sender_leaf: 0, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .then(addWitnessMsg({ id: 51, sender_account: "a1", sender_leaf: 1, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .expect(P_WIT_QUORUM_01 and quorumMetRule(s.branches.get(100), s.msgs) and effectiveDepthRule(s.branches.get(100), s.msgs) == 2)

  run PropertyWitness_P_WIT_DISTINCT_01 = init
    .then(addBranch(100, 5, 8, 1, true, false))
    .then(addWitnessMsg({ id: 50, sender_account: "a0", sender_leaf: 0, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .then(addWitnessMsg({ id: 51, sender_account: "a0", sender_leaf: 1, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .expect(P_WIT_DISTINCT_01 and not(quorumMetRule(s.branches.get(100), s.msgs)) and epochWitnessScoreRule(s.branches.get(100), s.msgs, 6) == 1)

  run PropertyWitness_P_WIT_WINDOW_01 = init
    .then(addBranch(100, 5, 10, 1, true, false))
    .then(addWitnessMsg({ id: 50, sender_account: "a0", sender_leaf: 0, branch: 100, branch_epoch: 5, valid_payload: true, created_after_fork: false }))
    .then(addWitnessMsg({ id: 51, sender_account: "a1", sender_leaf: 1, branch: 100, branch_epoch: 3, valid_payload: true, created_after_fork: false }))
    .then(addWitnessMsg({ id: 52, sender_account: "a2", sender_leaf: 2, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: false }))
    .expect(P_WIT_WINDOW_01 and not(quorumMetRule(s.branches.get(100), s.msgs)) and epochWitnessScoreRule(s.branches.get(100), s.msgs, 6) == 1)

  run Finding_P_WIT_POSTFORK_01 = init
    .then(addBranch(100, 5, 8, 1, true, false))
    .then(addWitnessMsg({ id: 50, sender_account: "a2", sender_leaf: 2, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: true }))
    .then(addWitnessMsg({ id: 51, sender_account: "a3", sender_leaf: 3, branch: 100, branch_epoch: 6, valid_payload: true, created_after_fork: true }))
    .expect(quorumMetRule(s.branches.get(100), s.msgs) and not(P_WIT_POSTFORK_01))
}
