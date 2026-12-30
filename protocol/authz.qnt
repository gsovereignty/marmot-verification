// Generative authorization, admin/leaf coupling, SelfRemove and lifecycle proposal-shape model.
module authz {
  import types.* from "./types"

  type ACommit = {
    id: int,
    committer: str,
    committer_leaf: int,
    source_epoch: int,
    source_members: Set[str],
    source_admins: Set[str],
    kind: str,
    target: str,
    sender: str,
    sender_leaf: int,
    shape: str,
    companion_by_ref: bool,
    enable_component: bool,
    lifecycle_required: bool,
    result_admins: Set[str]
  }

  type AState = {
    members: Set[str],
    admins: Set[str],
    epoch: int,
    required: Set[str],
    ever_required_disband: bool,
    terminal: bool,
    terminal_lifecycle: int,
    terminal_at_epoch: int,
    dispositions: int -> str,
    commits: int -> ACommit,
    applied: Set[int],
    last_from_epoch: int,
    last_effect: str,
    rejected_count: int,
    nextId: int
  }

  var s: AState

  pure val Accounts = Set("a0", "a1", "a2", "a3")
  pure val DisbandComponent = "0x800c"

  pure def isPrivileged(kind: str): bool =
    kind == "invite" or kind == "remove" or kind == "grant" or kind == "revoke" or
    kind == "enable_disband" or kind == "disband" or kind == "reinit"

  pure def validCommit(
    c: ACommit, members: Set[str], admins: Set[str], epoch: int,
    required: Set[str], terminal: bool): bool = {
    val selfRemoveOnly = c.kind == "self_remove"
    all {
      not(terminal),
      c.source_epoch == epoch,
      c.committer.in(c.source_members),
      (not(isPrivileged(c.kind)) or c.committer.in(c.source_admins)),
      (c.kind == "self_update" or c.kind == "self_remove" or isPrivileged(c.kind)),
      (c.kind == "invite" implies not(c.target.in(c.source_members))),
      (c.kind == "grant" implies c.target.in(c.source_members) and not(c.target.in(c.source_admins))),
      (c.kind == "revoke" implies c.target.in(c.source_admins) and c.source_admins.size() > 1),
      (c.kind == "remove" implies c.target.in(c.source_members) and c.target != c.committer),
      (selfRemoveOnly implies
        (c.sender == c.target and
         not(c.sender.in(c.source_admins)) and
         c.committer_leaf != c.sender_leaf and
         c.committer != c.sender)),
      (c.kind == "enable_disband" implies c.shape != "standalone" and c.enable_component),
      (c.kind == "disband" implies
        (c.shape == "inline" and
         c.lifecycle_required and
         required.contains(DisbandComponent) and
         c.result_admins == Set(c.committer))),
      (c.kind == "reinit" implies c.shape == "inline" or c.shape == "by_reference")
    }
  }

  pure def validCommitRule(c: ACommit, st: AState): bool =
    validCommit(c, st.members, st.admins, st.epoch, st.required, st.terminal)

  pure def acceptedCommit(c: ACommit, st: AState): bool = validCommitRule(c, st)

  pure def effectKind(c: ACommit): str =
    if (c.kind == "invite") "members+"
    else if (c.kind == "remove") "members-"
    else if (c.kind == "grant") "admins+"
    else if (c.kind == "revoke") "admins-"
    else if (c.kind == "self_remove") "self_remove"
    else if (c.kind == "enable_disband") "enable_disband"
    else if (c.kind == "disband") "disband"
    else if (c.kind == "reinit") "reinit"
    else "self_update"

  action init = all {
    s' = {
      members: Set("a0", "a1", "a2"), admins: Set("a0"), epoch: 1,
      required: Set(), ever_required_disband: false, terminal: false, terminal_lifecycle: 0, terminal_at_epoch: -1,
      dispositions: Map(), commits: Map(), applied: Set(), last_from_epoch: 1,
      last_effect: "", rejected_count: 0, nextId: 1
    }
  }

  action attempt(c: ACommit): bool = {
    val ok = validCommitRule(c, s)
    val newMembers =
      if (not(ok)) s.members
      else if (c.kind == "invite") s.members.union(Set(c.target))
      else if (c.kind == "remove") s.members.exclude(Set(c.target))
      else if (c.kind == "self_remove") s.members.exclude(Set(c.sender))
      else if (c.kind == "disband") Set(c.committer)
      else s.members
    val newAdmins =
      if (not(ok)) s.admins
      else if (c.kind == "grant") s.admins.union(Set(c.target))
      else if (c.kind == "remove") s.admins.exclude(Set(c.target))
      else if (c.kind == "revoke") s.admins.exclude(Set(c.target))
      else if (c.kind == "self_remove") s.admins.exclude(Set(c.sender))
      else if (c.kind == "disband") Set(c.committer)
      else s.admins
    val becomesTerminal = ok and (c.kind == "disband" or c.kind == "reinit")
    val termLifecycle = if (c.kind == "disband") Disbanded else Reinitialized
    all {
      not(s.commits.keys().contains(c.id)),
      s' = s.with("commits", s.commits.put(c.id, c))
        .with("dispositions", s.dispositions.put(c.id, if (ok) Accepted else AuthorizationFailed))
        .with("applied", if (ok) s.applied.union(Set(c.id)) else s.applied)
        .with("members", newMembers)
        .with("admins", newAdmins)
        .with("epoch", if (ok) s.epoch + 1 else s.epoch)
        .with("required", if (ok and c.kind == "enable_disband") s.required.union(Set(DisbandComponent)) else s.required)
        .with("ever_required_disband", s.ever_required_disband or (ok and c.kind == "enable_disband"))
        .with("terminal", s.terminal or becomesTerminal)
        .with("terminal_lifecycle", if (becomesTerminal) termLifecycle else s.terminal_lifecycle)
        .with("terminal_at_epoch", if (becomesTerminal) s.epoch + 1 else s.terminal_at_epoch)
        .with("last_from_epoch", s.epoch)
        .with("last_effect", if (ok) effectKind(c) else "rejected")
        .with("rejected_count", if (ok) s.rejected_count else s.rejected_count + 1)
        .with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
    }
  }

  action randomAttempt = {
    nondet kind = Set("invite", "remove", "grant", "revoke", "self_update", "self_remove", "enable_disband", "disband", "reinit").oneOf()
    nondet committer = Accounts.oneOf()
    nondet target = Accounts.oneOf()
    nondet leaf = Set(0, 1).oneOf()
    nondet sLeaf = Set(0, 1).oneOf()
    nondet shape = Set("inline", "by_reference", "standalone").oneOf()
    nondet enableComp = Set(true, false).oneOf()
    nondet resultSame = Set(true, false).oneOf()
    val c: ACommit = {
      id: s.nextId, committer: committer, committer_leaf: leaf, source_epoch: s.epoch,
      source_members: s.members, source_admins: s.admins, kind: kind, target: target,
      sender: target, sender_leaf: sLeaf, shape: shape, companion_by_ref: false,
      enable_component: enableComp, lifecycle_required: true,
      result_admins: if (resultSame) Set(committer) else s.admins
    }
    all {
      s.nextId < 300,
      attempt(c)
    }
  }

  action step = any { randomAttempt }
}
