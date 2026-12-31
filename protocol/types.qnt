// Shared protocol types and convergence policy constants.
// All executable models import these definitions.
module types {
  pure val MaxRewind = 5
  pure val AppPayloadPastEpochLimit = 5
  pure val SettlementQuiescenceMs = 1000
  pure val MaxConvergencePassMs = 5000
  pure val WitnessQuorumSendersPerEpoch = 2
  pure val WitnessQuorumEpochs = 1
  pure val MaxWitnessOverrideDepth = 1

  pure val Stable = 0
  pure val PendingPublish = 1
  pure val Merging = 2
  pure val Recovering = 3
  pure val Unrecoverable = 4
  pure val Disbanded = 5
  pure val Reinitialized = 6

  pure val Accepted = "accepted"
  pure val Deferred = "deferred"
  pure val Stale = "stale"
  pure val Invalidated = "invalidated"
  pure val BeyondAnchor = "BeyondAnchor"
  pure val AuthorizationFailed = "authorization_failed"
  pure val InvalidSignature = "invalid_signature"
  pure val InvalidEncoding = "invalid_encoding"
  pure val MissingParent = "missing_parent_deferred"
  pure val MissingRetainedAnchor = "MissingRetainedAnchor"

  pure val Privileged = 0
  pure val Ordinary = 1

  type Commit = {
    id: int,
    author: str,
    leaf: int,
    parent: int,
    parent_present: bool,
    source_epoch: int,
    fork_epoch: int,
    kind: str,
    target: str,
    priority: int,
    digest: int
  }

  type State = {
    id: int,
    epoch: int,
    path: List[int],
    members: Set[str],
    admins: Set[str],
    lifecycle: int
  }

  type Witness = {
    message_id: int,
    sender_account: str,
    branch_epoch: int,
    valid_payload: bool
  }

  // A chain of commits. Chain 1 is the original canonical chain; every other
  // chain diverges from it at `fork_epoch` and owns the commits after that epoch.
  type Branch = {
    id: int,
    commits: Set[int],
    fork_epoch: int,
    tip_epoch: int,
    tip_priority: int,
    tip_committer: str,
    tip_digest: int,
    witnesses: Set[Witness],
    all_self_update: bool,
    result_members: Set[str],
    result_admins: Set[str],
    result_lifecycle: int
  }

  type AppMessage = {
    id: int,
    mls_epoch: int,
    sender: str,
    leaf: int,
    payload_ok: bool,
    decryptable_states: Set[int]
  }

  type Client = {
    id: str,
    canonical: int,
    tip_epoch: int,
    retained_anchor: int,
    known: Set[int],
    admitted: Set[int],
    pass_base: int,
    phase: int,
    frozen: Set[int],
    frozen_branches: int -> Branch,
    frozen_canonical: int,
    frozen_forks: int -> int,
    selected: int,
    view_ids: Set[int],
    commit_disp: int -> str,
    msg_disp: int -> str,
    commit_rejections: int -> str,
    msg_rejections: int -> str,
    delivered: Set[int],
    withdrawn: Set[int],
    settled: bool,
    full_pass: bool,
    passes: int,
    lifecycle: int,
    members: Set[str],
    admins: Set[str]
  }

  pure def branchEpochs(b: Branch): Set[int] = (b.fork_epoch + 1).to(b.tip_epoch)

  pure def eligibleBranch(b: Branch, base: int, anchor: int): bool =
    b.fork_epoch >= anchor and b.fork_epoch <= base and base - b.fork_epoch <= MaxRewind

  pure def withinAppWindow(refTip: int, msgEpoch: int): bool =
    refTip - msgEpoch <= AppPayloadPastEpochLimit
}
