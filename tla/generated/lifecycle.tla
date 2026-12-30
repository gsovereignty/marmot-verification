------------------------------- MODULE lifecycle -------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Bool;
  *)
  disbanding

VARIABLE
  (*
    @type: Bool;
  *)
  reinitializing

VARIABLE
  (*
    @type: Bool;
  *)
  removed

VARIABLE
  (*
    @type: Int;
  *)
  canonicalEpoch

VARIABLE
  (*
    @type: Bool;
  *)
  everTerminal

VARIABLE
  (*
    @type: Int;
  *)
  lifecycle

VARIABLE
  (*
    @type: Int;
  *)
  recoveryReason

VARIABLE
  (*
    @type: Int;
  *)
  membershipNext

(*
  @type: (() => Int);
*)
maxEpoch == 2

VARIABLE
  (*
    @type: Int;
  *)
  convStatus

VARIABLE
  (*
    @type: Bool;
  *)
  pendingCommit

VARIABLE
  (*
    @type: Bool;
  *)
  leaving

(*
  @type: (() => Bool);
*)
prepareCommit ==
  lifecycle = 0
    /\ convStatus = 2
    /\ ~leaving
    /\ ~disbanding
    /\ ~reinitializing
    /\ ~removed
    /\ lifecycle' := 1
    /\ pendingCommit' := TRUE
    /\ convStatus' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
confirmPublish ==
  lifecycle = 1
    /\ pendingCommit
    /\ lifecycle' := 2
    /\ convStatus' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
failPublish ==
  lifecycle = 1
    /\ pendingCommit
    /\ lifecycle' := 0
    /\ pendingCommit' := FALSE
    /\ convStatus' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
applyLocal ==
  lifecycle = 2
    /\ pendingCommit
    /\ canonicalEpoch < maxEpoch
    /\ lifecycle' := 0
    /\ pendingCommit' := FALSE
    /\ convStatus' := 2
    /\ canonicalEpoch' := canonicalEpoch + 1
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
detectFork ==
  lifecycle = 0
    /\ convStatus = 2
    /\ pendingCommit = FALSE
    /\ lifecycle' := 3
    /\ convStatus' := 0
    /\ recoveryReason' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
admitTerminalCandidate ==
  lifecycle = 0
    /\ convStatus = 2
    /\ pendingCommit = FALSE
    /\ ~removed
    /\ lifecycle' := 3
    /\ convStatus' := 0
    /\ recoveryReason' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
blockRecovering ==
  (lifecycle = 0 \/ lifecycle = 3)
    /\ convStatus /= 3
    /\ convStatus' := 3
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
resumeBlocked ==
  lifecycle = 3
    /\ convStatus = 3
    /\ convStatus' := 0
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
selectContinue ==
  lifecycle = 3
    /\ (convStatus = 0 \/ convStatus = 1)
    /\ canonicalEpoch < maxEpoch
    /\ lifecycle' := 0
    /\ convStatus' := 2
    /\ canonicalEpoch' := canonicalEpoch + 1
    /\ reinitializing' := FALSE
    /\ recoveryReason' := 0
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
selectDisband ==
  lifecycle = 3
    /\ (convStatus = 0 \/ convStatus = 1)
    /\ lifecycle' := 5
    /\ convStatus' := 2
    /\ everTerminal' := TRUE
    /\ reinitializing' := FALSE
    /\ recoveryReason' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ removed' := removed
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
selectReinit ==
  lifecycle = 3
    /\ (convStatus = 0 \/ convStatus = 1)
    /\ lifecycle' := 6
    /\ convStatus' := 2
    /\ everTerminal' := TRUE
    /\ reinitializing' := FALSE
    /\ recoveryReason' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ removed' := removed
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
init ==
  lifecycle = 0
    /\ convStatus = 2
    /\ pendingCommit = FALSE
    /\ leaving = FALSE
    /\ disbanding = FALSE
    /\ reinitializing = FALSE
    /\ removed = FALSE
    /\ canonicalEpoch = 0
    /\ everTerminal = FALSE
    /\ recoveryReason = 0
    /\ membershipNext = 0

(*
  @type: (() => Bool);
*)
enterUnrecoverable ==
  (((lifecycle = 0 \/ lifecycle = 1) \/ lifecycle = 2) \/ lifecycle = 3)
    /\ lifecycle' := 4
    /\ convStatus' := 3
    /\ pendingCommit' := FALSE
    /\ recoveryReason' := 3
    /\ canonicalEpoch' := canonicalEpoch
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
repairVerified ==
  lifecycle = 4
    /\ lifecycle' := 0
    /\ convStatus' := 2
    /\ pendingCommit' := FALSE
    /\ recoveryReason' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ everTerminal' := everTerminal
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
enterLeaving ==
  ~pendingCommit
    /\ (lifecycle = 0 \/ lifecycle = 3)
    /\ ~leaving
    /\ ~removed
    /\ leaving' := TRUE
    /\ lifecycle' := lifecycle
    /\ convStatus' := convStatus
    /\ pendingCommit' := pendingCommit
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ canonicalEpoch' := canonicalEpoch
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
enterDisbanding ==
  ~pendingCommit
    /\ ~everTerminal
    /\ ~disbanding
    /\ disbanding' := TRUE
    /\ lifecycle' := lifecycle
    /\ convStatus' := convStatus
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ reinitializing' := reinitializing
    /\ removed' := removed
    /\ canonicalEpoch' := canonicalEpoch
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
enterReinitializing ==
  ~pendingCommit
    /\ ~everTerminal
    /\ ~reinitializing
    /\ ~removed
    /\ reinitializing' := TRUE
    /\ lifecycle' := lifecycle
    /\ convStatus' := convStatus
    /\ pendingCommit' := pendingCommit
    /\ leaving' := leaving
    /\ disbanding' := disbanding
    /\ removed' := removed
    /\ canonicalEpoch' := canonicalEpoch
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
markRemoved ==
  lifecycle /= 5
    /\ ~pendingCommit
    /\ ~removed
    /\ removed' := TRUE
    /\ leaving' := FALSE
    /\ lifecycle' := lifecycle
    /\ convStatus' := convStatus
    /\ pendingCommit' := pendingCommit
    /\ disbanding' := disbanding
    /\ reinitializing' := reinitializing
    /\ canonicalEpoch' := canonicalEpoch
    /\ everTerminal' := everTerminal
    /\ recoveryReason' := recoveryReason
    /\ membershipNext' := membershipNext

(*
  @type: (() => Bool);
*)
LegalConvergenceStatus ==
  (lifecycle = 0 \/ lifecycle = 3 => convStatus \in { 0, 1, 2, 3 })
    /\ (lifecycle = 1 \/ lifecycle = 2 => convStatus = 2)
    /\ (lifecycle = 4 => convStatus = 3)
    /\ (lifecycle = 5 \/ lifecycle = 6 => convStatus = 2)

(*
  @type: (() => Bool);
*)
PendingShape == pendingCommit => lifecycle = 1 \/ lifecycle = 2

(*
  @type: (() => Bool);
*)
PendingStatesHaveObligation == lifecycle = 1 \/ lifecycle = 2 => pendingCommit

(*
  @type: (() => Bool);
*)
OutboundBlockedByGates ==
  (((leaving \/ disbanding) \/ reinitializing) \/ removed) \/ convStatus /= 2
    => ~pendingCommit

(*
  @type: (() => Bool);
*)
TerminalAbsorbing == everTerminal => lifecycle = 5 \/ lifecycle = 6

(*
  @type: (() => Bool);
*)
TerminalIsSettled ==
  lifecycle = 5 \/ lifecycle = 6 => convStatus = 2 /\ ~pendingCommit

(*
  @type: (() => Bool);
*)
UnrecoverableShape == lifecycle = 4 => convStatus = 3 /\ ~pendingCommit

(*
  @type: (() => Bool);
*)
RemovedIsInactive == removed => ~pendingCommit /\ ~leaving

(*
  @type: (() => Bool);
*)
step ==
  prepareCommit
    \/ confirmPublish
    \/ failPublish
    \/ applyLocal
    \/ detectFork
    \/ admitTerminalCandidate
    \/ blockRecovering
    \/ resumeBlocked
    \/ selectContinue
    \/ selectDisband
    \/ selectReinit
    \/ enterUnrecoverable
    \/ repairVerified
    \/ enterLeaving
    \/ enterDisbanding
    \/ enterReinitializing
    \/ markRemoved

(*
  @type: (() => Bool);
*)
AllInvariants ==
  LegalConvergenceStatus
    /\ PendingShape
    /\ PendingStatesHaveObligation
    /\ OutboundBlockedByGates
    /\ TerminalAbsorbing
    /\ TerminalIsSettled
    /\ UnrecoverableShape
    /\ RemovedIsInactive

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
