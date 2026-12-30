module authz_properties {
  import types.* from "../protocol/types"
  import authz.* from "../protocol/authz"

  pure def privileged(kind: str): bool =
    kind == "invite" or kind == "remove" or kind == "grant" or kind == "revoke" or
    kind == "enable_disband" or kind == "enable_account_devices" or kind == "disband" or kind == "reinit"

  pure def mk(
    id: int, committer: str, committerLeaf: int, epoch: int, kind: str,
    target: str, targetLeaf: int, sender: str, senderLeaf: int,
    shape: str, enable: bool, lifecycleRequired: bool, resultAdmins: Set[str]): ACommit = {
      id: id, committer: committer, committer_leaf: committerLeaf, source_epoch: epoch,
      kind: kind, target: target, target_leaf: targetLeaf, sender: sender, sender_leaf: senderLeaf,
      shape: shape, companion_by_ref: false, enable_component: enable,
      lifecycle_required: lifecycleRequired, result_admins: resultAdmins,
      parent_members: Set(), parent_admins: Set()
  }

  // Every accepted commit was authorized against its candidate parent state;
  // terminal candidates are deferred until selection and never applied early.
  val P_AUTHZ_AUTH_01 =
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      if (s.dispositions.keys().contains(cid) and s.dispositions.get(cid) == Accepted)
        all {
          c.committer.in(c.parent_members),
          (not(privileged(c.kind)) or c.committer.in(c.parent_admins)),
          (c.kind != "self_remove" or (c.sender == c.target and not(c.sender.in(c.parent_admins)) and c.committer_leaf != c.sender_leaf)),
          (c.kind != "invite" or not(c.target.in(c.parent_members))),
          (c.kind != "grant" or (c.target.in(c.parent_members) and not(c.target.in(c.parent_admins)))),
          (c.kind != "revoke" or (c.target.in(c.parent_admins) and c.parent_admins.size() > 1)),
          (c.kind != "remove" or (c.target.in(c.parent_members) and c.target != c.committer)),
          (c.kind != "same_account_remove" or (c.target == c.committer and c.target_leaf != c.committer_leaf)),
          (c.kind != "enable_disband" or (c.shape != "standalone" and c.enable_component)),
          (c.kind != "disband" or (c.shape == "inline" and c.lifecycle_required and c.result_admins == Set(c.committer))),
          (c.kind != "reinit" or c.shape == "inline"),
          s.applied.contains(cid)
        }
      else true
    })

  // Admin membership is coupled to leaf-derived membership, required-component
  // state is monotonic, and terminal states carry a terminal lifecycle.
  val P_AUTHZ_COUPLE_01 =
    s.admins.subseteq(s.members) and
    s.members == s.leaves.keys().map(l => s.leaves.get(l)) and
    (s.ever_required_disband implies s.required.contains("0x800c")) and
    (s.terminal implies (s.terminal_lifecycle == Disbanded or s.terminal_lifecycle == Reinitialized)) and
    (s.last_effect == "rejected" implies s.rejected_count > 0)

  // Recorded dispositions agree with applied effects.
  val P_AUTHZ_DISP_01 =
    s.commits.keys().forall(cid => {
      if (s.dispositions.keys().contains(cid))
        (s.dispositions.get(cid) == Accepted) iff s.applied.contains(cid)
      else true
    })

  // Terminal lifecycle suppresses further accepted mutations; a pending
  // terminal candidate is not terminal before convergence selection.
  val P_AUTHZ_TERMINAL_01 =
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      if (s.terminal and s.dispositions.keys().contains(cid) and s.dispositions.get(cid) == Accepted)
        c.source_epoch < s.terminal_at_epoch
      else true
    }) and
    (s.terminal implies (s.pending_terminal_id == 0 and s.terminal_at_epoch == s.epoch)) and
    (s.pending_terminal_id != 0 implies (not(s.terminal) and (s.pending_terminal_kind == "disband" or s.pending_terminal_kind == "reinit")))

  run PropertyWitness_P_AUTHZ_AUTH_01 = init
    .then(attempt(mk(8, "a1", 1, 1, "enable_disband", "a1", 1, "a1", 1, "inline", true, false, Set())))
    .then(attempt(mk(1, "a0", 0, 1, "grant", "a1", 0, "a1", 1, "inline", false, false, Set("a0"))))
    .then(attempt(mk(7, "a0", 0, 2, "self_remove", "a1", 1, "a1", 1, "inline", false, false, Set("a0"))))
    .then(attempt(mk(2, "a1", 1, 2, "self_remove", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(3, "a1", 1, 3, "invite", "a3", 4, "a3", 4, "inline", false, false, Set())))
    .then(attempt(mk(4, "a0", 0, 4, "enable_disband", "a0", 0, "a0", 0, "inline", true, false, Set("a0"))))
    .then(attempt(mk(9, "a0", 0, 5, "disband", "a0", 0, "a0", 0, "standalone", false, true, Set("a0"))))
    .then(attempt(mk(5, "a0", 0, 5, "disband", "a0", 0, "a0", 0, "inline", false, true, Set("a0"))))
    .then(selectTerminal)
    .then(attempt(mk(6, "a0", 0, 6, "invite", "a3", 5, "a3", 5, "inline", false, false, Set())))
    .expect(P_AUTHZ_AUTH_01 and
      s.dispositions.get(8) == AuthorizationFailed and
      s.dispositions.get(1) == Accepted and
      s.dispositions.get(7) == AuthorizationFailed and
      s.dispositions.get(2) == Accepted and not(s.leaves.keys().contains(2)) and
      s.dispositions.get(3) == Accepted and
      s.dispositions.get(4) == Accepted and
      s.dispositions.get(9) == AuthorizationFailed and
      s.dispositions.get(5) == Accepted and
      s.terminal and s.terminal_lifecycle == Disbanded and
      s.dispositions.get(6) == AuthorizationFailed)

  run Test_SelfRemoveLeafScoped = init
    .then(attempt(mk(2, "a1", 1, 1, "self_remove", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .expect(P_AUTHZ_COUPLE_01 and s.dispositions.get(2) == Accepted and s.members.contains("a2") and not(s.leaves.keys().contains(2)) and s.leaves.keys().contains(3))

  run PropertyWitness_P_AUTHZ_COUPLE_01 = init
    .then(attempt(mk(1, "a0", 0, 1, "enable_account_devices", "a0", 0, "a0", 0, "inline", false, false, Set("a0"))))
    .then(attempt(mk(2, "a2", 2, 2, "same_account_remove", "a2", 3, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(10, "a0", 0, 3, "grant", "a2", 2, "a2", 2, "inline", false, false, Set("a0"))))
    .then(attempt(mk(11, "a0", 0, 4, "remove", "a2", 2, "a2", 2, "inline", false, false, Set("a0"))))
    .expect(P_AUTHZ_COUPLE_01 and
      s.dispositions.get(2) == Accepted and not(s.members.contains("a2")) and not(s.leaves.keys().contains(3)) and
      s.dispositions.get(10) == Accepted and s.dispositions.get(11) == Accepted and
      s.admins == Set("a0") and not(s.admins.contains("a2")))

  run PropertyWitness_P_AUTHZ_DISP_01 = init
    .then(attempt(mk(1, "a1", 1, 1, "grant", "a1", 1, "a1", 1, "inline", false, false, Set("a0"))))
    .expect(P_AUTHZ_DISP_01 and s.dispositions.get(1) == AuthorizationFailed and not(s.applied.contains(1)) and s.admins == Set("a0"))

  run PropertyWitness_P_AUTHZ_TERMINAL_01 = init
    .then(attempt(mk(1, "a0", 0, 1, "enable_disband", "a0", 0, "a0", 0, "inline", true, false, Set("a0"))))
    .then(attempt(mk(2, "a0", 0, 2, "disband", "a0", 0, "a0", 0, "inline", false, true, Set("a0"))))
    .then(selectTerminal)
    .then(attempt(mk(3, "a0", 0, 3, "invite", "a3", 4, "a3", 4, "inline", false, false, Set())))
    .expect(P_AUTHZ_TERMINAL_01 and
      s.terminal and s.terminal_lifecycle == Disbanded and
      s.dispositions.get(2) == Accepted and s.dispositions.get(3) == AuthorizationFailed)
}
