// Generative authorization, admin/leaf coupling, SelfRemove, same-account removal and lifecycle proposal-shape model.
module authz {
  import types.* from "./types"

  type ACommit = {
    id: int,
    committer: str,
    committer_leaf: int,
    source_epoch: int,
    kind: str,
    target: str,
    target_leaf: int,
    sender: str,
    sender_leaf: int,
    shape: str,
    companion_by_ref: bool,
    enable_component: bool,
    lifecycle_required: bool,
    result_admins: Set[str],
    parent_members: Set[str],
    parent_admins: Set[str]
  }

  type AState = {
    leaves: int -> str,
    members: Set[str],
    admins: Set[str],
    epoch: int,
    required: Set[str],
    ever_required_disband: bool,
    terminal: bool,
    terminal_lifecycle: int,
    terminal_at_epoch: int,
    pending_terminal_id: int,
    pending_terminal_kind: str,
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
  pure val AccountDevicesComponent = "0x800d"

  pure def isPrivileged(kind: str): bool =
    kind == "invite" or kind == "remove" or kind == "grant" or kind == "revoke" or
    kind == "enable_disband" or kind == "enable_account_devices" or kind == "disband" or kind == "reinit"

  pure def leavesOf(st: AState, acct: str): Set[int] =
    st.leaves.keys().filter(l => st.leaves.get(l) == acct)

  pure def validCommit(
    c: ACommit, st: AState): bool = {
    val committerLeafOk = st.leaves.keys().contains(c.committer_leaf) and st.leaves.get(c.committer_leaf) == c.committer
    val senderLeafOk = st.leaves.keys().contains(c.sender_leaf) and st.leaves.get(c.sender_leaf) == c.sender
    val admin = c.committer.in(st.admins)
    all {
      not(st.terminal),
      st.pending_terminal_id == 0,
      c.source_epoch == st.epoch,
      committerLeafOk,
      c.committer.in(st.members),
      (c.kind == "self_update" or c.kind == "self_remove" or c.kind == "same_account_remove" or isPrivileged(c.kind)),
      (c.kind == "invite" implies
        admin and not(st.members.contains(c.target)) and not(st.leaves.keys().contains(c.target_leaf))),
      (c.kind == "grant" implies admin and st.members.contains(c.target) and not(st.admins.contains(c.target))),
      (c.kind == "revoke" implies admin and st.admins.contains(c.target) and st.admins.size() > 1),
      (c.kind == "remove" implies
        admin and st.members.contains(c.target) and c.target != c.committer),
      (c.kind == "same_account_remove" implies
        st.required.contains(AccountDevicesComponent) and
        st.leaves.keys().contains(c.target_leaf) and
        st.leaves.get(c.target_leaf) == c.committer and
        c.target_leaf != c.committer_leaf and
        c.target == c.committer),
      (c.kind == "self_remove" implies
        senderLeafOk and
        c.target == c.sender and
        not(c.sender.in(st.admins)) and
        c.committer_leaf != c.sender_leaf),
      (c.kind == "enable_disband" implies admin and c.shape != "standalone" and c.enable_component),
      (c.kind == "enable_account_devices" implies admin),
      (c.kind == "disband" implies
        admin and
        c.shape == "inline" and
        c.lifecycle_required and
        st.required.contains(DisbandComponent) and
        c.result_admins == Set(c.committer)),
      // Active normative ReInit commits are inline sole ReInit Commits;
      // by-reference shapes are not accepted as active ReInit authority.
      (c.kind == "reinit" implies admin and c.shape == "inline")
    }
  }

  pure def validCommitRule(c: ACommit, st: AState): bool = validCommit(c, st)

  pure def acceptedCommit(c: ACommit, st: AState): bool = validCommitRule(c, st)

  pure def effectKind(c: ACommit): str =
    if (c.kind == "invite") "members+"
    else if (c.kind == "remove") "members-"
    else if (c.kind == "same_account_remove") "leave_leaf"
    else if (c.kind == "grant") "admins+"
    else if (c.kind == "revoke") "admins-"
    else if (c.kind == "self_remove") "self_remove_leaf"
    else if (c.kind == "enable_disband") "enable_disband"
    else if (c.kind == "enable_account_devices") "enable_account_devices"
    else if (c.kind == "disband") "disband"
    else if (c.kind == "reinit") "reinit"
    else "self_update"

  pure def applyNonTerminal(st: AState, c: ACommit): AState = {
    val newLeaves =
      if (c.kind == "invite") st.leaves.put(c.target_leaf, c.target)
      else if (c.kind == "remove") st.leaves.keys().filter(l => st.leaves.get(l) != c.target).fold(Map(), (acc, l) => acc.put(l, st.leaves.get(l)))
      else if (c.kind == "same_account_remove") st.leaves.keys().filter(l => l != c.target_leaf).fold(Map(), (acc, l) => acc.put(l, st.leaves.get(l)))
      else if (c.kind == "self_remove") st.leaves.keys().filter(l => l != c.sender_leaf).fold(Map(), (acc, l) => acc.put(l, st.leaves.get(l)))
      else st.leaves
    val newMembers = newLeaves.keys().map(l => newLeaves.get(l))
    val baseAdmins = st.admins.filter(a => newMembers.contains(a))
    val newAdmins =
      if (c.kind == "grant") baseAdmins.union(Set(c.target))
      else if (c.kind == "revoke") baseAdmins.exclude(Set(c.target))
      else baseAdmins
    st.with("leaves", newLeaves)
      .with("members", newMembers)
      .with("admins", newAdmins)
      .with("epoch", st.epoch + 1)
      .with("required", if (c.kind == "enable_disband") st.required.union(Set(DisbandComponent)) else if (c.kind == "enable_account_devices") st.required.union(Set(AccountDevicesComponent)) else st.required)
      .with("ever_required_disband", st.ever_required_disband or c.kind == "enable_disband")
      .with("last_from_epoch", st.epoch)
      .with("last_effect", effectKind(c))
  }

  action init = all {
    s' = {
      leaves: Map(0 -> "a0", 1 -> "a1", 2 -> "a2", 3 -> "a2"),
      members: Set("a0", "a1", "a2"),
      admins: Set("a0"),
      epoch: 1,
      required: Set(),
      ever_required_disband: false,
      terminal: false,
      terminal_lifecycle: 0,
      terminal_at_epoch: -1,
      pending_terminal_id: 0,
      pending_terminal_kind: "",
      dispositions: Map(),
      commits: Map(),
      applied: Set(),
      last_from_epoch: 1,
      last_effect: "",
      rejected_count: 0,
      nextId: 1
    }
  }

  action attempt(c: ACommit): bool = {
    val mc = c.with("parent_members", s.members).with("parent_admins", s.admins)
    val ok = validCommit(c, s)
    val terminalCandidate = ok and (c.kind == "disband" or c.kind == "reinit")
    val appliedState = if (ok and not(terminalCandidate)) applyNonTerminal(s, mc) else s
    all {
      not(s.commits.keys().contains(c.id)),
      s' = appliedState
        .with("commits", s.commits.put(c.id, mc))
        .with("dispositions", s.dispositions.put(c.id, if (ok and not(terminalCandidate)) Accepted else if (ok) Deferred else AuthorizationFailed))
        .with("applied", if (ok and not(terminalCandidate)) s.applied.union(Set(c.id)) else s.applied)
        .with("pending_terminal_id", if (terminalCandidate) c.id else s.pending_terminal_id)
        .with("pending_terminal_kind", if (terminalCandidate) c.kind else s.pending_terminal_kind)
        .with("last_from_epoch", if (ok and not(terminalCandidate)) s.epoch else s.last_from_epoch)
        .with("last_effect", if (not(ok)) "rejected" else if (ok and not(terminalCandidate)) effectKind(c) else s.last_effect)
        .with("rejected_count", if (ok) s.rejected_count else s.rejected_count + 1)
        .with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
    }
  }

  // A disband/ReInit candidate is terminalized only when convergence selects it.
  action selectTerminal: bool = {
    val cid = s.pending_terminal_id
    val c = s.commits.get(cid)
    val isDisband = s.pending_terminal_kind == "disband"
    val newState =
      if (isDisband)
        s.with("leaves", Map(c.committer_leaf -> c.committer))
          .with("members", Set(c.committer))
          .with("admins", Set(c.committer))
      else s
    all {
      cid != 0,
      s.commits.keys().contains(cid),
      not(s.terminal),
      s' = newState
        .with("epoch", s.epoch + 1)
        .with("terminal", true)
        .with("terminal_lifecycle", if (isDisband) Disbanded else Reinitialized)
        .with("terminal_at_epoch", s.epoch + 1)
        .with("pending_terminal_id", 0)
        .with("pending_terminal_kind", "")
        .with("dispositions", s.dispositions.put(cid, Accepted))
        .with("applied", s.applied.union(Set(cid)))
        .with("last_from_epoch", s.epoch)
        .with("last_effect", if (isDisband) "disband" else "reinit")
    }
  }

  action dropPending: bool = all {
    s.pending_terminal_id != 0,
    not(s.terminal),
    s' = s
      .with("dispositions", s.dispositions.put(s.pending_terminal_id, Stale))
      .with("pending_terminal_id", 0)
      .with("pending_terminal_kind", "")
  }

  action randomAttempt = {
    nondet kind = Set("invite", "remove", "grant", "revoke", "self_update", "self_remove", "same_account_remove", "enable_disband", "enable_account_devices", "disband", "reinit").oneOf()
    nondet committer = Accounts.oneOf()
    nondet committerLeaf = Set(0, 1, 2, 3).oneOf()
    nondet target = Accounts.oneOf()
    nondet targetLeaf = Set(4, 5).oneOf()
    nondet senderLeaf = Set(0, 1, 2, 3).oneOf()
    nondet shape = Set("inline", "by_reference", "standalone").oneOf()
    nondet enableComp = Set(true, false).oneOf()
    nondet resultSame = Set(true, false).oneOf()
    val c: ACommit = {
      id: s.nextId, committer: committer, committer_leaf: committerLeaf, source_epoch: s.epoch,
      kind: kind, target: target, target_leaf: targetLeaf, sender: target, sender_leaf: senderLeaf,
      shape: shape, companion_by_ref: false, enable_component: enableComp, lifecycle_required: true,
      result_admins: if (resultSame) Set(committer) else s.admins,
      parent_members: Set(), parent_admins: Set()
    }
    all {
      s.nextId < 300,
      attempt(c)
    }
  }

  action step = any { randomAttempt, selectTerminal, dropPending }
}
