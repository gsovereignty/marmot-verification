module authz_properties {
  import types.* from "../protocol/types"
  import authz.* from "../protocol/authz"

  pure def privileged(kind: str): bool =
    kind == "invite" or kind == "remove" or kind == "grant" or kind == "revoke" or
    kind == "enable_disband" or kind == "disband" or kind == "reinit"

  // Every accepted commit satisfies parent-relative authorization and source-epoch admin rules.
  val P_AUTHZ_AUTH_01 =
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      if (s.dispositions.keys().contains(cid) and s.dispositions.get(cid) == Accepted)
        all {
          c.committer.in(c.source_members),
          (not(privileged(c.kind)) or c.committer.in(c.source_admins)),
          (c.kind != "self_remove" or (c.sender == c.target and not(c.sender.in(c.source_admins)) and c.committer_leaf != c.sender_leaf and c.committer != c.sender)),
          (c.kind != "invite" or not(c.target.in(c.source_members))),
          (c.kind != "grant" or (c.target.in(c.source_members) and not(c.target.in(c.source_admins)))),
          (c.kind != "revoke" or (c.target.in(c.source_admins) and c.source_admins.size() > 1)),
          (c.kind != "remove" or (c.target.in(c.source_members) and c.target != c.committer)),
          (c.kind != "enable_disband" or (c.shape != "standalone" and c.enable_component)),
          (c.kind != "disband" or (c.shape == "inline" and c.lifecycle_required and c.result_admins == Set(c.committer))),
          (c.kind != "reinit" or (c.shape == "inline" or c.shape == "by_reference")),
          s.applied.contains(cid)
        }
      else true
    })

  // Admin membership is coupled to current membership and terminal states do not mutate membership.
  val P_AUTHZ_COUPLE_01 =
    s.admins.subseteq(s.members) and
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

  // Terminal lifecycle suppresses further accepted mutations.
  val P_AUTHZ_TERMINAL_01 =
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      if (s.terminal and s.dispositions.keys().contains(cid) and s.dispositions.get(cid) == Accepted)
        c.source_epoch < s.terminal_at_epoch
      else true
    })

  run PropertyWitness_P_AUTHZ_AUTH_01 = init
    .then(attempt({
      id: 1, committer: "a0", committer_leaf: 0, source_epoch: 1,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "grant", target: "a1", sender: "a1", sender_leaf: 1, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 2, committer: "a1", committer_leaf: 1, source_epoch: 2,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0","a1"),
      kind: "self_remove", target: "a0", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 3, committer: "a1", committer_leaf: 1, source_epoch: 2,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "invite", target: "a3", sender: "a1", sender_leaf: 1, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 4, committer: "a0", committer_leaf: 0, source_epoch: 2,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0","a1"),
      kind: "enable_disband", target: "a0", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: false, enable_component: true, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 5, committer: "a0", committer_leaf: 0, source_epoch: 3,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0","a1"),
      kind: "disband", target: "a0", sender: "a0", sender_leaf: 0, shape: "standalone",
      companion_by_ref: false, enable_component: false, lifecycle_required: true,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 6, committer: "a0", committer_leaf: 0, source_epoch: 3,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0","a1"),
      kind: "disband", target: "a0", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: true, enable_component: false, lifecycle_required: true,
      result_admins: Set("a0")
    }))
    .expect(P_AUTHZ_AUTH_01 and
      s.dispositions.get(1) == Accepted and
      s.dispositions.get(2) == AuthorizationFailed and
      s.dispositions.get(3) == AuthorizationFailed and
      s.dispositions.get(4) == Accepted and
      s.dispositions.get(5) == AuthorizationFailed and
      s.dispositions.get(6) == Accepted and
      s.terminal and s.terminal_lifecycle == Disbanded)

  run PropertyWitness_P_AUTHZ_COUPLE_01 = init
    .then(attempt({
      id: 1, committer: "a0", committer_leaf: 0, source_epoch: 1,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "grant", target: "a1", sender: "a1", sender_leaf: 1, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .then(attempt({
      id: 2, committer: "a0", committer_leaf: 0, source_epoch: 2,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0","a1"),
      kind: "remove", target: "a1", sender: "a1", sender_leaf: 1, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .expect(P_AUTHZ_COUPLE_01 and s.admins == Set("a0") and not(s.members.contains("a1")))

  run PropertyWitness_P_AUTHZ_DISP_01 = init
    .then(attempt({
      id: 1, committer: "a1", committer_leaf: 1, source_epoch: 1,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "grant", target: "a1", sender: "a1", sender_leaf: 1, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false,
      result_admins: Set("a0")
    }))
    .expect(P_AUTHZ_DISP_01 and s.dispositions.get(1) == AuthorizationFailed and not(s.applied.contains(1)) and s.admins == Set("a0"))

  run PropertyWitness_P_AUTHZ_TERMINAL_01 = init
    .then(attempt({
      id: 1, committer: "a0", committer_leaf: 0, source_epoch: 1,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "enable_disband", target: "a0", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: false, enable_component: true, lifecycle_required: false, result_admins: Set("a0")
    }))
    .then(attempt({
      id: 2, committer: "a0", committer_leaf: 0, source_epoch: 2,
      source_members: Set("a0","a1","a2"), source_admins: Set("a0"),
      kind: "disband", target: "a0", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: true, enable_component: false, lifecycle_required: true, result_admins: Set("a0")
    }))
    .then(attempt({
      id: 3, committer: "a0", committer_leaf: 0, source_epoch: 3,
      source_members: Set("a0"), source_admins: Set("a0"),
      kind: "invite", target: "a1", sender: "a0", sender_leaf: 0, shape: "inline",
      companion_by_ref: false, enable_component: false, lifecycle_required: false, result_admins: Set("a0")
    }))
    .expect(P_AUTHZ_TERMINAL_01 and s.terminal and s.terminal_lifecycle == Disbanded and s.dispositions.get(3) == AuthorizationFailed)
}
