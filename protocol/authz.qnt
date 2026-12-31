// Generative authorization, admin/leaf coupling, SelfRemove, same-account removal and
// lifecycle proposal-shape model.
// Upstream anchors:
//  - app-components/admin-policy-v1.md L60-83 (resulting-epoch admin checks),
//    L85-93 (authorization), L95+ (admin-gated actions);
//  - app-components/group-lifecycle-v1.md L77-93 (disband candidate, Disbanding gate);
//  - app-components/account-devices-v1.md (same-account removal).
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
    enable_component: bool,
    lifecycle_required: bool,
    // true when this client is the author and is about to publish the commit (outbound
    // work); false for a commit received from the group (inbound validation).
    local: bool,
    // true when the commit carries an admin-policy (0x8003) replacement; result_admins
    // is then the replacement list.
    policy_update: bool,
    result_admins: Set[str],
    // Recorded by the model at validation time (candidate parent state).
    parent_leaves: int -> str,
    parent_members: Set[str],
    parent_admins: Set[str],
    parent_required: Set[str],
    parent_gate: bool,
    // Recorded by the model when the commit is applied.
    post_members: Set[str],
    post_admins: Set[str]
  }

  type ProduceInput = {
    fields_exact: bool,
    event_id_exact: bool,
    signature_valid: bool,
    extra_tags: bool,
    alternate_content: bool,
    stale: bool
  }

  type ProduceEvent = {
    input: ProduceInput,
    accepted: bool
  }

  type ProofEnvelope = {
    signer_pubkey_valid: bool,
    created_at: int,
    signature_valid: bool,
    bounded_time_rule: bool,
    local_clock: int
  }

  type ValidateEvent = {
    envelope: ProofEnvelope,
    accepted: bool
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
    // valid candidates retained by the open convergence pass (empty = no pass open)
    pending: Set[int],
    // durable local `Disbanding` gate (group-lifecycle-v1.md L90-93)
    disbanding_gate: bool,
    dispositions: int -> str,
    commits: int -> ACommit,
    applied: Set[int],
    nextId: int,
    produce_events: List[ProduceEvent],
    validate_events: List[ValidateEvent]
  }

  var s: AState

  pure val Accounts = Set("a0", "a1", "a2", "a3")
  pure val DisbandComponent = "0x800c"
  pure val AccountDevicesComponent = "0x800d"
  pure val OutboundBlocked = "outbound_blocked"
  pure val MaxSafeTimestamp = 9007199254740991

  pure val ProduceChoices = List(
    { fields_exact: true, event_id_exact: true, signature_valid: true,
      extra_tags: false, alternate_content: false, stale: false },
    { fields_exact: false, event_id_exact: true, signature_valid: true,
      extra_tags: false, alternate_content: false, stale: false },
    { fields_exact: true, event_id_exact: false, signature_valid: true,
      extra_tags: false, alternate_content: false, stale: false },
    { fields_exact: true, event_id_exact: true, signature_valid: false,
      extra_tags: false, alternate_content: false, stale: false },
    { fields_exact: true, event_id_exact: true, signature_valid: true,
      extra_tags: true, alternate_content: false, stale: false },
    { fields_exact: true, event_id_exact: true, signature_valid: true,
      extra_tags: false, alternate_content: true, stale: false },
    { fields_exact: true, event_id_exact: true, signature_valid: true,
      extra_tags: false, alternate_content: false, stale: true }
  )

  pure val ValidateChoices = List(
    { signer_pubkey_valid: true, created_at: 1700000000, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 1, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: false, created_at: 1700000000, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 0, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 9007199254740991, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 9007199254740992, signature_valid: true,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 1700000000, signature_valid: false,
      bounded_time_rule: false, local_clock: 1700000000 },
    { signer_pubkey_valid: true, created_at: 1, signature_valid: true,
      bounded_time_rule: true, local_clock: 1700000000 }
  )

  pure def isPrivileged(kind: str): bool =
    kind == "invite" or kind == "remove" or kind == "grant" or kind == "revoke" or
    kind == "enable_disband" or kind == "enable_account_devices" or kind == "disband" or kind == "reinit"

  pure def isTerminalKind(kind: str): bool = kind == "disband" or kind == "reinit"

  pure def leavesOf(st: AState, acct: str): Set[int] =
    st.leaves.keys().filter(l => st.leaves.get(l) == acct)

  pure def withoutLeaves(leaves: int -> str, gone: Set[int]): int -> str =
    leaves.keys().exclude(gone).fold(Map(), (acc, l) => acc.put(l, leaves.get(l)))

  // Member leaves of the resulting epoch.
  pure def resultLeaves(st: AState, c: ACommit): int -> str =
    if (c.kind == "invite") st.leaves.put(c.target_leaf, c.target)
    else if (c.kind == "remove") withoutLeaves(st.leaves, leavesOf(st, c.target))
    else if (c.kind == "same_account_remove") withoutLeaves(st.leaves, Set(c.target_leaf))
    else if (c.kind == "self_remove") withoutLeaves(st.leaves, Set(c.sender_leaf))
    // group-lifecycle-v1.md L96-97: only the final committer leaf remains.
    else if (c.kind == "disband") Map(c.committer_leaf -> c.committer)
    else st.leaves

  pure def leafAccounts(leaves: int -> str): Set[str] = leaves.keys().map(l => leaves.get(l))

  // admin-policy-v1.md L79-81: without an admin-policy update the resulting epoch's
  // admin set is the candidate parent's admin set carried forward, unchanged.
  pure def resultAdmins(st: AState, c: ACommit): Set[str] =
    if (c.policy_update or c.kind == "disband") c.result_admins
    else if (c.kind == "grant") st.admins.union(Set(c.target))
    else if (c.kind == "revoke") st.admins.exclude(Set(c.target))
    else st.admins

  // admin-policy-v1.md L65-66 and L81-83: the admin list is not empty and every admin
  // has at least one member leaf in the resulting epoch. A Commit that removes a listed
  // admin's last leaf without also updating the admin policy is invalid.
  pure def resultingAdminPolicyOk(st: AState, c: ACommit): bool =
    resultAdmins(st, c).size() > 0 and
    resultAdmins(st, c).subseteq(leafAccounts(resultLeaves(st, c)))

  pure def validCommit(
    c: ACommit, st: AState): bool = {
    val committerLeafOk = st.leaves.keys().contains(c.committer_leaf) and st.leaves.get(c.committer_leaf) == c.committer
    val senderLeafOk = st.leaves.keys().contains(c.sender_leaf) and st.leaves.get(c.sender_leaf) == c.sender
    val admin = c.committer.in(st.admins)
    all {
      // group-lifecycle-v1.md L104-105: a terminalized group stops convergence.
      not(st.terminal),
      c.source_epoch == st.epoch,
      committerLeafOk,
      c.committer.in(st.members),
      (c.kind == "self_update" or c.kind == "self_remove" or c.kind == "same_account_remove" or isPrivileged(c.kind)),
      // admin-policy-v1.md L89: only an active admin may commit an admin policy update.
      (c.policy_update implies admin),
      resultingAdminPolicyOk(st, c),
      (c.kind == "invite" implies
        admin and not(st.members.contains(c.target)) and not(st.leaves.keys().contains(c.target_leaf))),
      (c.kind == "grant" implies admin and st.members.contains(c.target) and not(st.admins.contains(c.target))),
      (c.kind == "revoke" implies admin and st.admins.contains(c.target)),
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

  // group-lifecycle-v1.md L90-93: while a local disband request is unresolved the
  // `Disbanding` gate blocks NEW OUTBOUND work only. Inbound commits are still validated
  // normally, and the client may regenerate its own disband Commit.
  pure def outboundBlocked(c: ACommit, st: AState): bool =
    c.local and st.disbanding_gate and c.kind != "disband"

  pure def applyCommit(st: AState, c: ACommit): AState = {
    val newLeaves = resultLeaves(st, c)
    st.with("leaves", newLeaves)
      .with("members", leafAccounts(newLeaves))
      .with("admins", resultAdmins(st, c))
      .with("epoch", st.epoch + 1)
      .with("required", if (c.kind == "enable_disband") st.required.union(Set(DisbandComponent)) else if (c.kind == "enable_account_devices") st.required.union(Set(AccountDevicesComponent)) else st.required)
      .with("ever_required_disband", st.ever_required_disband or c.kind == "enable_disband")
  }

  action init = all {
    s' = {
      leaves: Map(0 -> "a0", 1 -> "a1", 2 -> "a2", 3 -> "a2"),
      members: Set("a0", "a1", "a2"),
      admins: Set("a0", "a1"),
      epoch: 1,
      required: Set(),
      ever_required_disband: false,
      terminal: false,
      terminal_lifecycle: 0,
      terminal_at_epoch: -1,
      pending: Set(),
      disbanding_gate: false,
      dispositions: Map(),
      commits: Map(),
      applied: Set(),
      nextId: 1,
      produce_events: List(),
      validate_events: List()
    }
  }

  // Validate one commit against the current (candidate parent) state.
  //  - blocked local outbound work is never created;
  //  - a valid ordinary commit with no pass open advances linearly;
  //  - a valid disband/ReInit commit is never terminalized through linear advancement
  //    (group-lifecycle-v1.md L79-82): it is retained as a candidate and opens a pass;
  //  - while a pass is open every further valid commit is retained as a candidate.
  action attempt(c: ACommit): bool = {
    val blocked = outboundBlocked(c, s)
    val ok = not(blocked) and validCommit(c, s)
    val immediate = ok and not(isTerminalKind(c.kind)) and s.pending.size() == 0
    val appliedState = if (immediate) applyCommit(s, c) else s
    val mc = c.with("parent_leaves", s.leaves).with("parent_members", s.members).with("parent_admins", s.admins)
      .with("parent_required", s.required).with("parent_gate", s.disbanding_gate)
      .with("post_members", if (immediate) appliedState.members else Set())
      .with("post_admins", if (immediate) appliedState.admins else Set())
    all {
      not(s.commits.keys().contains(c.id)),
      s' = appliedState
        .with("commits", s.commits.put(c.id, mc))
        .with("dispositions", s.dispositions.put(c.id,
          if (blocked) OutboundBlocked else if (immediate) Accepted else if (ok) Deferred else AuthorizationFailed))
        .with("applied", if (immediate) s.applied.union(Set(c.id)) else s.applied)
        .with("pending", if (ok and not(immediate)) s.pending.union(Set(c.id)) else s.pending)
        .with("disbanding_gate", s.disbanding_gate or (ok and c.local and c.kind == "disband"))
        .with("nextId", if (c.id >= s.nextId) c.id + 1 else s.nextId)
    }
  }

  // Convergence selects one retained candidate; the others lose (stale). Only a selected
  // disband/ReInit Commit terminalizes (group-lifecycle-v1.md L99-100). The Disbanding
  // gate survives a losing branch and is released when any disband branch is selected
  // (L92-97).
  action resolve(cid: int): bool = {
    val c = s.commits.get(cid)
    val after = applyCommit(s, c)
    val isTerminal = isTerminalKind(c.kind)
    all {
      s.pending.contains(cid),
      not(s.terminal),
      s' = after
        .with("terminal", isTerminal)
        .with("terminal_lifecycle", if (c.kind == "disband") Disbanded else if (c.kind == "reinit") Reinitialized else s.terminal_lifecycle)
        .with("terminal_at_epoch", if (isTerminal) s.epoch + 1 else s.terminal_at_epoch)
        .with("pending", Set())
        .with("disbanding_gate", s.disbanding_gate and c.kind != "disband")
        .with("dispositions", s.pending.fold(s.dispositions, (acc, p) => acc.put(p, if (p == cid) Accepted else Stale)))
        .with("commits", s.commits.put(cid, c.with("post_members", after.members).with("post_admins", after.admins)))
        .with("applied", s.applied.union(Set(cid)))
    }
  }

  action attemptProduce(input: ProduceInput): bool = {
    val accepted = input.fields_exact and input.event_id_exact and
      input.signature_valid and not(input.extra_tags) and
      not(input.alternate_content) and not(input.stale)
    val ev: ProduceEvent = { input: input, accepted: accepted }
    all { s' = s.with("produce_events", s.produce_events.append(ev)) }
  }

  action attemptValidate(env: ProofEnvelope): bool = {
    val accepted = env.signer_pubkey_valid and
      env.created_at >= 1 and env.created_at <= MaxSafeTimestamp and
      env.signature_valid
    val ev: ValidateEvent = { envelope: env, accepted: accepted }
    all { s' = s.with("validate_events", s.validate_events.append(ev)) }
  }

  action randomProduce = {
    nondet idx = ProduceChoices.indices().oneOf()
    attemptProduce(ProduceChoices.nth(idx))
  }

  action randomValidate = {
    nondet idx = ValidateChoices.indices().oneOf()
    attemptValidate(ValidateChoices.nth(idx))
  }

  action randomAttempt = {
    nondet k = 0.to(15).oneOf()
    nondet cl = 0.to(7).oneOf()
    nondet honest = 0.to(4).oneOf()
    nondet other = Accounts.oneOf()
    nondet target = Accounts.oneOf()
    nondet selfTarget = 0.to(3).oneOf()
    nondet targetLeaf = Set(0, 1, 2, 3, 4, 5).oneOf()
    nondet senderLeaf = Set(0, 1, 2, 3).oneOf()
    nondet shapeDraw = 0.to(3).oneOf()
    nondet enableDraw = 0.to(3).oneOf()
    nondet resultDraw = 0.to(3).oneOf()
    nondet local = Set(true, false).oneOf()
    nondet policy = 0.to(2).oneOf()
    val kind =
      if (k == 0) "invite" else if (k <= 2) "remove" else if (k == 3) "grant" else if (k == 4) "revoke"
      else if (k == 5) "self_update" else if (k == 6) "self_remove" else if (k <= 8) "same_account_remove"
      else if (k <= 10) "enable_disband" else if (k <= 12) "enable_account_devices" else if (k <= 14) "disband"
      else "reinit"
    val committerLeaf = if (cl < 3) 0 else if (cl < 5) 2 else if (cl == 5) 3 else if (cl == 6) 1 else 4
    val committer =
      if (honest < 4 and s.leaves.keys().contains(committerLeaf)) s.leaves.get(committerLeaf) else other
    val tgt = if (selfTarget < 2 and kind == "same_account_remove") committer else target
    val c: ACommit = {
      id: s.nextId, committer: committer, committer_leaf: committerLeaf, source_epoch: s.epoch,
      kind: kind, target: tgt, target_leaf: targetLeaf, sender: tgt, sender_leaf: senderLeaf,
      shape: if (shapeDraw < 2) "inline" else if (shapeDraw == 2) "by_reference" else "standalone",
      enable_component: enableDraw < 3, lifecycle_required: true,
      local: local, policy_update: policy == 0 and kind == "remove",
      result_admins: if (kind == "remove") s.admins.exclude(Set(tgt)) else if (resultDraw < 3) Set(committer) else s.admins,
      parent_leaves: Map(), parent_members: Set(), parent_admins: Set(), parent_required: Set(), parent_gate: false,
      post_members: Set(), post_admins: Set()
    }
    all {
      s.nextId < 300,
      attempt(c)
    }
  }

  action step = {
    nondet choice = 0.to(13).oneOf()
    nondet back = Set(1, 2, 3).oneOf()
    any {
      all { choice <= 9, randomAttempt },
      all { choice <= 11, resolve(s.nextId - back) },
      all { choice == 12, randomProduce },
      all { choice == 13, randomValidate }
    }
  }
}
