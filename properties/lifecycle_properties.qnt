module lifecycle_properties {
  import types.* from "../protocol/types"
  import lifecycle.* from "../protocol/lifecycle"

  pure def allowedTransition(src: int, dst: int): bool =
    (src == Stable and (dst == PendingPublish or dst == Recovering or dst == Unrecoverable)) or
    (src == PendingPublish and (dst == Merging or dst == Stable or dst == Unrecoverable)) or
    (src == Merging and (dst == Stable or dst == Unrecoverable)) or
    (src == Recovering and (dst == Stable or dst == Disbanded or dst == Reinitialized or dst == Unrecoverable)) or
    (src == Unrecoverable and dst == Stable) or
    (src == dst and (src == Disbanded or src == Reinitialized))

  pure def terminalLifecycle(l: int): bool = l == Disbanded or l == Reinitialized

  // A admitted fork/disband/ReInit candidate makes Recovering observable until selection.
  val P_LIFE_RECOVER_01 =
    (s.lifecycle == Recovering) iff s.recovering_observable and
    (s.recovering_observed implies s.recovering_observable and s.candidate_kind != "") and
    (s.candidate_kind != "" implies s.lifecycle == Recovering or s.terminal) and
    (s.lifecycle == Unrecoverable implies not(s.recovering_observable) and s.candidate_kind == "")

  // Disbanded and Reinitialized are absorbing terminal states once entered;
  // Unrecoverable is local and repairable back to Stable.
  val P_LIFE_TERM_01 =
    (terminalLifecycle(s.lifecycle) implies s.terminal) and
    (s.lifecycle == Unrecoverable implies not(s.terminal)) and
    (if (s.terminal)
      terminalLifecycle(s.lifecycle) and s.lifecycle == s.terminal_lifecycle and
      s.canonical_epoch == s.terminal_epoch and not(s.recovering_observable) and s.candidate_kind == ""
    else
      s.last_from != s.last_to or s.last_from == -1)

  // Every observed transition is in the legal transition relation.
  val P_LIFE_TRANS_01 =
    s.observed_edges.keys().forall(src =>
      s.observed_edges.get(src).forall(dst => allowedTransition(src, dst))) and
    (if (s.last_from != -1) allowedTransition(s.last_from, s.last_to) else true)

  // Disband presentation emits exactly one group_disbanded row, suppresses
  // member-removal rows from the same Commit, and retains leaf-scoped evidence.
  val P_LIFE_SUPPRESS_01 =
    s.group_disbanded_rows <= 1 and
    s.member_removal_rows == 0 and
    s.presentation_attempts == s.group_disbanded_rows + s.suppressed_duplicates and
    s.leaf_removal_outcomes <= s.group_disbanded_rows and
    (s.last_present_duplicate implies not(s.last_present_added)) and
    (s.group_disbanded_rows == 0 implies s.leaf_removal_outcomes == 0 and s.member_rows_suppressed == 0) and
    (s.group_disbanded_rows == 1 and not(s.last_present_duplicate) implies s.last_present_added)

  run PropertyWitness_P_LIFE_RECOVER_01 = init
    .then(admitCandidate("fork"))
    .then(observeRecovering)
    .expect(P_LIFE_RECOVER_01 and s.lifecycle == Recovering and s.recovering_observed)

  run PropertyWitness_P_LIFE_TERM_01 = init
    .then(admitCandidate("disband"))
    .then(selectTerminal)
    .then(terminalNoop)
    .expect(P_LIFE_TERM_01 and s.lifecycle == Disbanded and s.terminal and s.terminal_epoch == s.canonical_epoch)

  run PropertyWitness_P_LIFE_TRANS_01 = init
    .then(admitCandidate("fork")).then(observeRecovering).then(selectContinue)
    .then(preparePublish).then(confirmPublish).then(applyLocal)
    .then(enterUnrecoverable).then(repairUnrecoverable)
    .then(admitCandidate("reinit")).then(selectTerminal)
    .expect(P_LIFE_TRANS_01 and s.lifecycle == Reinitialized and s.terminal)

  run PropertyWitness_P_LIFE_SUPPRESS_01 = init
    .then(admitCandidate("disband")).then(selectTerminal)
    .then(presentDisband(true, 2)).then(presentDisband(true, 2))
    .expect(P_LIFE_SUPPRESS_01 and s.group_disbanded_rows == 1 and s.member_rows_suppressed == 2 and s.leaf_removal_outcomes == 1 and s.suppressed_duplicates == 1 and s.last_present_duplicate and not(s.last_present_added))
}
