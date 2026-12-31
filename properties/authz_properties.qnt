// Authorization properties. Every predicate is a relational postcondition over the
// recorded commit history (candidate-parent snapshot, disposition, post-state snapshot);
// none of them calls the model's validCommit/resultAdmins/outboundBlocked.
module authz_properties {
  import types.* from "../protocol/types"
  import authz.* from "../protocol/authz"

  pure val AdminGatedKinds = Set("invite", "remove", "grant", "revoke", "enable_disband",
    "enable_account_devices", "disband", "reinit")

  def disp(cid: int): str = if (s.dispositions.keys().contains(cid)) s.dispositions.get(cid) else "none"

  // A commit that passed validation (applied, retained as candidate, or lost selection).
  def validated(cid: int): bool = disp(cid) == Accepted or disp(cid) == Deferred or disp(cid) == Stale

  pure def owns(leaves: int -> str, leaf: int, acct: str): bool =
    leaves.keys().contains(leaf) and leaves.get(leaf) == acct

  // P-AUTHZ-AUTH-01. Every validated commit was authorized against its candidate parent
  // state: committer leaf ownership, admin gating (admin-policy-v1.md L85-110), SelfRemove
  // shape, the 0x800d gate for same-account removal and the 0x800c gate for disband.
  val P_AUTHZ_AUTH_01 =
    s.commits.keys().filter(cid => validated(cid)).forall(cid => {
      val c = s.commits.get(cid)
      and {
        owns(c.parent_leaves, c.committer_leaf, c.committer),
        AdminGatedKinds.contains(c.kind) implies c.committer.in(c.parent_admins),
        c.policy_update implies c.committer.in(c.parent_admins),
        c.kind == "self_remove" implies and {
          owns(c.parent_leaves, c.sender_leaf, c.sender), c.sender == c.target,
          not(c.sender.in(c.parent_admins)), c.committer_leaf != c.sender_leaf
        },
        c.kind == "invite" implies
          (not(c.target.in(c.parent_members)) and not(c.parent_leaves.keys().contains(c.target_leaf))),
        c.kind == "grant" implies (c.target.in(c.parent_members) and not(c.target.in(c.parent_admins))),
        c.kind == "revoke" implies (c.target.in(c.parent_admins) and c.parent_admins.size() > 1),
        c.kind == "remove" implies (c.target.in(c.parent_members) and c.target != c.committer),
        c.kind == "same_account_remove" implies and {
          c.parent_required.contains("0x800d"),
          owns(c.parent_leaves, c.target_leaf, c.committer),
          c.target_leaf != c.committer_leaf
        },
        c.kind == "enable_disband" implies (c.shape != "standalone" and c.enable_component),
        c.kind == "disband" implies and {
          c.parent_required.contains("0x800c"), c.shape == "inline", c.lifecycle_required,
          c.result_admins == Set(c.committer)
        },
        c.kind == "reinit" implies c.shape == "inline"
      }
    }) and
    // linear history: at most one commit is applied per source epoch
    s.applied.forall(a => s.applied.forall(b =>
      s.commits.get(a).source_epoch == s.commits.get(b).source_epoch implies a == b))

  val NV_P_AUTHZ_AUTH_01 =
    s.applied.exists(cid => s.commits.get(cid).kind == "same_account_remove")

  // P-AUTHZ-COUPLE-01. admin-policy-v1.md L65-66, L79-83: the admin list is never empty,
  // every admin keeps a member leaf, a Commit without an admin-policy update carries the
  // parent admin set forward unchanged, and a Commit that removes an admin account's last
  // leaf without updating the policy is invalid.
  val P_AUTHZ_COUPLE_01 = and {
    s.admins.size() > 0,
    s.admins.subseteq(s.members),
    s.members == s.leaves.keys().map(l => s.leaves.get(l)),
    s.ever_required_disband implies s.required.contains("0x800c"),
    s.applied.forall(cid => {
      val c = s.commits.get(cid)
      val changesPolicy = c.policy_update or c.kind == "grant" or c.kind == "revoke" or c.kind == "disband"
      and {
        c.post_admins.size() > 0,
        c.post_admins.subseteq(c.post_members),
        not(changesPolicy) implies c.post_admins == c.parent_admins,
        c.policy_update implies c.post_admins == c.result_admins
      }
    }),
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      (c.kind == "remove" and c.target.in(c.parent_admins) and not(c.policy_update)) implies
        (disp(cid) == AuthorizationFailed or disp(cid) == OutboundBlocked)
    })
  }

  val NV_P_AUTHZ_COUPLE_01 =
    s.applied.exists(cid => {
      val c = s.commits.get(cid)
      c.kind == "remove" and c.target.in(c.parent_admins) and c.policy_update
    })

  // P-AUTHZ-DISP-01. Dispositions agree with effects: exactly the accepted commits are
  // applied, each applied commit advances the epoch by one, retained candidates are
  // exactly the deferred ones, and nothing else has an effect.
  val P_AUTHZ_DISP_01 = and {
    s.commits.keys().forall(cid => (disp(cid) == Accepted) iff s.applied.contains(cid)),
    s.commits.keys().forall(cid => (disp(cid) == Deferred) iff s.pending.contains(cid)),
    s.applied.size() == s.epoch - 1,
    s.applied.forall(cid => s.commits.get(cid).source_epoch < s.epoch),
    s.commits.keys() == s.dispositions.keys()
  }

  val NV_P_AUTHZ_DISP_01 =
    s.commits.keys().exists(cid => disp(cid) == Stale) and
    s.commits.keys().exists(cid => disp(cid) == AuthorizationFailed)

  // P-AUTHZ-TERMINAL-01. group-lifecycle-v1.md L77-105: a disband/ReInit Commit is never
  // applied by linear advancement, only a selected one terminalizes, nothing validates
  // after terminalization, and the local Disbanding gate blocks new local outbound work
  // only (never inbound commits, never the regenerated disband Commit).
  val P_AUTHZ_TERMINAL_01 = and {
    s.terminal implies and {
      s.pending == Set(),
      s.terminal_at_epoch == s.epoch,
      s.terminal_lifecycle == Disbanded or s.terminal_lifecycle == Reinitialized,
      s.commits.keys().forall(cid => validated(cid) implies s.commits.get(cid).source_epoch < s.terminal_at_epoch)
    },
    s.applied.exists(cid => s.commits.get(cid).kind == "disband" or s.commits.get(cid).kind == "reinit") iff s.terminal,
    (s.terminal and s.terminal_lifecycle == Disbanded) implies
      s.applied.exists(cid => {
        val c = s.commits.get(cid)
        c.kind == "disband" and c.source_epoch == s.epoch - 1 and s.members == Set(c.committer) and
          s.leaves == Map(c.committer_leaf -> c.committer)
      }),
    s.commits.keys().forall(cid => {
      val c = s.commits.get(cid)
      and {
        (c.local and c.parent_gate and c.kind != "disband") implies disp(cid) == OutboundBlocked,
        disp(cid) == OutboundBlocked implies (c.local and c.parent_gate and c.kind != "disband")
      }
    })
  }

  // Inbound work accepted while the local Disbanding gate is held.
  val NV_P_AUTHZ_TERMINAL_01 =
    s.applied.exists(cid => not(s.commits.get(cid).local) and s.commits.get(cid).parent_gate)

  pure def mk(
    id: int, committer: str, committerLeaf: int, epoch: int, kind: str,
    target: str, targetLeaf: int, sender: str, senderLeaf: int,
    shape: str, enable: bool, lifecycleRequired: bool, resultAdmins: Set[str]): ACommit = {
      id: id, committer: committer, committer_leaf: committerLeaf, source_epoch: epoch,
      kind: kind, target: target, target_leaf: targetLeaf, sender: sender, sender_leaf: senderLeaf,
      shape: shape, enable_component: enable,
      lifecycle_required: lifecycleRequired, local: false, policy_update: false, result_admins: resultAdmins,
      parent_leaves: Map(), parent_members: Set(), parent_admins: Set(), parent_required: Set(), parent_gate: false,
      post_members: Set(), post_admins: Set()
  }

  pure def localOf(c: ACommit): ACommit = c.with("local", true)
  pure def withPolicy(c: ACommit): ACommit = c.with("policy_update", true)

  // 1 non-admin grant; 2 same-account removal before 0x800d is required; 3 admin enables
  // 0x800d; 4 same-account removal accepted; 5 committer does not own the leaf; 6 disband
  // before 0x800c is required; 8 SelfRemove committed from the departing leaf itself;
  // 7 SelfRemove committed by another member; 9 stale source epoch.
  run PropertyWitness_P_AUTHZ_AUTH_01 = init
    .then(attempt(mk(1, "a2", 2, 1, "grant", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(2, "a2", 2, 1, "same_account_remove", "a2", 3, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(3, "a0", 0, 1, "enable_account_devices", "a0", 0, "a0", 0, "inline", false, false, Set())))
    .then(attempt(mk(4, "a2", 2, 2, "same_account_remove", "a2", 3, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(5, "a0", 1, 3, "self_update", "a0", 1, "a0", 1, "inline", false, false, Set())))
    .then(attempt(mk(6, "a0", 0, 3, "disband", "a0", 0, "a0", 0, "inline", false, true, Set("a0"))))
    .then(attempt(mk(8, "a2", 2, 3, "self_remove", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(7, "a0", 0, 3, "self_remove", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(9, "a0", 0, 1, "self_update", "a0", 0, "a0", 0, "inline", false, false, Set())))
    .expect(P_AUTHZ_AUTH_01 and NV_P_AUTHZ_AUTH_01 and
      s.dispositions.get(8) == AuthorizationFailed and
      s.dispositions.get(9) == AuthorizationFailed and
      s.dispositions.get(1) == AuthorizationFailed and
      s.dispositions.get(2) == AuthorizationFailed and
      s.dispositions.get(3) == Accepted and
      s.dispositions.get(4) == Accepted and
      s.dispositions.get(5) == AuthorizationFailed and
      s.dispositions.get(6) == AuthorizationFailed and
      s.dispositions.get(7) == Accepted and
      s.leaves == Map(0 -> "a0", 1 -> "a1") and s.epoch == 4)

  run Test_SelfRemoveLeafScoped = init
    .then(attempt(mk(2, "a1", 1, 1, "self_remove", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .expect(P_AUTHZ_COUPLE_01 and s.dispositions.get(2) == Accepted and s.members.contains("a2") and not(s.leaves.keys().contains(2)) and s.leaves.keys().contains(3))

  // admin-policy-v1.md L81-83: removing admin a1's last leaf is invalid without a policy
  // update and valid with one.
  run PropertyWitness_P_AUTHZ_COUPLE_01 = init
    .then(attempt(mk(1, "a0", 0, 1, "remove", "a1", 1, "a1", 1, "inline", false, false, Set())))
    .then(all { assert(s.admins == Set("a0", "a1") and s.members.contains("a1") and s.epoch == 1), s' = s })
    .then(attempt(withPolicy(mk(2, "a0", 0, 1, "remove", "a1", 1, "a1", 1, "inline", false, false, Set("a0")))))
    .then(attempt(mk(3, "a0", 0, 2, "grant", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(withPolicy(mk(4, "a2", 2, 3, "remove", "a0", 0, "a0", 0, "inline", false, false, Set("a0", "a2")))))
    .then(attempt(withPolicy(mk(5, "a0", 0, 3, "self_update", "a0", 0, "a0", 0, "inline", false, false, Set()))))
    .expect(P_AUTHZ_COUPLE_01 and NV_P_AUTHZ_COUPLE_01 and
      s.dispositions.get(1) == AuthorizationFailed and
      s.dispositions.get(2) == Accepted and
      s.dispositions.get(3) == Accepted and
      s.dispositions.get(4) == AuthorizationFailed and
      s.dispositions.get(5) == AuthorizationFailed and
      s.admins == Set("a0", "a2") and s.members == Set("a0", "a2"))

  run PropertyWitness_P_AUTHZ_DISP_01 = init
    .then(attempt(mk(1, "a2", 2, 1, "grant", "a2", 2, "a2", 2, "inline", false, false, Set())))
    .then(attempt(mk(2, "a0", 0, 1, "self_update", "a0", 0, "a0", 0, "inline", false, false, Set())))
    .then(attempt(mk(3, "a0", 0, 2, "reinit", "a0", 0, "a0", 0, "inline", false, false, Set())))
    .then(attempt(mk(4, "a1", 1, 2, "self_update", "a1", 1, "a1", 1, "inline", false, false, Set())))
    .then(all { assert(s.dispositions.get(3) == Deferred and s.dispositions.get(4) == Deferred and s.epoch == 2), s' = s })
    .then(resolve(4))
    .expect(P_AUTHZ_DISP_01 and NV_P_AUTHZ_DISP_01 and
      s.dispositions.get(1) == AuthorizationFailed and s.dispositions.get(2) == Accepted and
      s.dispositions.get(3) == Stale and s.dispositions.get(4) == Accepted and
      s.applied == Set(2, 4) and s.epoch == 3 and not(s.terminal) and s.admins == Set("a0", "a1"))

  run PropertyWitness_P_AUTHZ_TERMINAL_01 = init
    .then(attempt(mk(1, "a0", 0, 1, "enable_disband", "a0", 0, "a0", 0, "inline", true, false, Set())))
    .then(attempt(localOf(mk(2, "a0", 0, 2, "disband", "a0", 0, "a0", 0, "inline", false, true, Set("a0")))))
    .then(attempt(localOf(mk(3, "a0", 0, 2, "self_update", "a0", 0, "a0", 0, "inline", false, false, Set()))))
    .then(attempt(mk(4, "a1", 1, 2, "self_update", "a1", 1, "a1", 1, "inline", false, false, Set())))
    .then(resolve(4))
    .then(attempt(mk(5, "a1", 1, 3, "self_update", "a1", 1, "a1", 1, "inline", false, false, Set())))
    .then(all { assert(NV_P_AUTHZ_TERMINAL_01 and s.disbanding_gate and not(s.terminal) and s.epoch == 4), s' = s })
    .then(attempt(localOf(mk(6, "a0", 0, 4, "invite", "a3", 4, "a3", 4, "inline", false, false, Set()))))
    .then(attempt(localOf(mk(7, "a0", 0, 4, "disband", "a0", 0, "a0", 0, "inline", false, true, Set("a0")))))
    .then(resolve(7))
    .then(attempt(mk(8, "a0", 0, 5, "invite", "a3", 5, "a3", 5, "inline", false, false, Set())))
    .expect(P_AUTHZ_TERMINAL_01 and NV_P_AUTHZ_TERMINAL_01 and
      s.dispositions.get(2) == Stale and s.dispositions.get(3) == OutboundBlocked and
      s.dispositions.get(4) == Accepted and s.dispositions.get(5) == Accepted and
      s.dispositions.get(6) == OutboundBlocked and s.dispositions.get(7) == Accepted and
      s.terminal and s.terminal_lifecycle == Disbanded and s.members == Set("a0") and
      not(s.disbanding_gate) and s.dispositions.get(8) == AuthorizationFailed)
}
