------------------------------ MODULE publication ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  pendingEpoch

VARIABLE
  (*
    @type: Int;
  *)
  pendingKind

VARIABLE
  (*
    @type: Bool;
  *)
  pendingAcked

VARIABLE
  (*
    @type: Bool;
  *)
  attemptPossible

VARIABLE
  (*
    @type: Set(Int);
  *)
  attemptedCommits

VARIABLE
  (*
    @type: Int;
  *)
  lifecycle

VARIABLE
  (*
    @type: Set(Int);
  *)
  confirmedCommits

VARIABLE
  (*
    @type: Set(Int);
  *)
  appliedCommits

VARIABLE
  (*
    @type: Int;
  *)
  exposedEpoch

VARIABLE
  (*
    @type: Int;
  *)
  exposedCommit

VARIABLE
  (*
    @type: Int;
  *)
  effectPending

VARIABLE
  (*
    @type: Seq(Int);
  *)
  effectLog

VARIABLE
  (*
    @type: Set(Int);
  *)
  welcomePending

VARIABLE
  (*
    @type: Int;
  *)
  canonicalEpoch

VARIABLE
  (*
    @type: Set(Int);
  *)
  welcomeDelivered

VARIABLE
  (*
    @type: Seq(Int);
  *)
  welcomeLog

(*
  @type: (() => Int);
*)
maxEpoch == 3

(*
  @type: (() => Set(a));
*)
emptyInts == {}

VARIABLE
  (*
    @type: Int;
  *)
  canonicalCommit

VARIABLE
  (*
    @type: Int;
  *)
  pendingCommit

(*
  @type: (() => Bool);
*)
PendingNotCanonical ==
  lifecycle = 1
    => (pendingCommit /= -1 /\ ~(pendingCommit \in appliedCommits))
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
MergeStateShape ==
  lifecycle = 2
    => ((pendingCommit /= -1 /\ pendingAcked)
        /\ pendingCommit \in confirmedCommits)
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
AttemptedObligationsResolved ==
  \A c_1034 \in attemptedCommits:
    c_1034 \in appliedCommits \/ c_1034 = pendingCommit

(*
  @type: (() => Bool);
*)
init ==
  lifecycle = 0
    /\ canonicalEpoch = 0
    /\ canonicalCommit = 0
    /\ pendingCommit = -1
    /\ pendingEpoch = -1
    /\ pendingKind = 0
    /\ pendingAcked = FALSE
    /\ attemptPossible = FALSE
    /\ attemptedCommits = {}
    /\ confirmedCommits = {}
    /\ appliedCommits = {}
    /\ exposedEpoch = 0
    /\ exposedCommit = 0
    /\ effectPending = 0
    /\ effectLog = <<>>
    /\ welcomePending = {}
    /\ welcomeDelivered = {}
    /\ welcomeLog = <<>>

(*
  @type: (() => Bool);
*)
UncertainObligationPreserved ==
  lifecycle = 1 /\ attemptPossible
    => (pendingCommit /= -1 /\ pendingCommit \in attemptedCommits)
      /\ pendingEpoch > canonicalEpoch

(*
  @type: (() => Bool);
*)
AppliedEffectsAccounted ==
  \A c_1074 \in appliedCommits:
    effectPending = c_1074
      \/ c_1074
        \in (LET (*
          @type: ((Set(Int), Int) => Set(Int));
        *)
        __QUINT_LAMBDA0(s_1070, x_1070) == s_1070 \union {x_1070}
        IN
        ApaFoldSeqLeft(__QUINT_LAMBDA0, {}, effectLog))

(*
  @type: (() => Bool);
*)
DistinctEffectIdentities ==
  Cardinality(((LET (*
    @type: ((Set(Int), Int) => Set(Int));
  *)
  __QUINT_LAMBDA1(s_1085, x_1085) == s_1085 \union {x_1085}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA1, {}, effectLog))))
    = Len(effectLog)

(*
  @type: (() => Bool);
*)
ObserverConsistent ==
  exposedEpoch = canonicalEpoch
    => exposedCommit = canonicalCommit
      /\ (exposedCommit = 0 \/ exposedCommit \in appliedCommits)

(*
  @type: (() => Bool);
*)
ExposedOnlyApplied == exposedCommit = 0 \/ exposedCommit \in appliedCommits

(*
  @type: (() => Bool);
*)
WelcomeAfterEpoch1 ==
  Cardinality((welcomePending \union welcomeDelivered)) > 0
    => canonicalEpoch >= 1

(*
  @type: (() => Bool);
*)
WelcomeDistinct ==
  Cardinality(((LET (*
    @type: ((Set(Int), Int) => Set(Int));
  *)
  __QUINT_LAMBDA2(s_1135, x_1135) == s_1135 \union {x_1135}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA2, {}, welcomeLog))))
    = Len(welcomeLog)

(*
  @type: (() => Bool);
*)
WelcomeDeliveriesTracked == welcomeDelivered \subseteq welcomePending

(*
  @type: (() => Bool);
*)
foundingAdd ==
  canonicalEpoch = 0
    /\ canonicalCommit = 0
    /\ lifecycle = 0
    /\ pendingCommit = -1
    /\ effectPending = 0
    /\ canonicalEpoch' := 1
    /\ canonicalCommit' := 1
    /\ appliedCommits' := appliedCommits \union {1}
    /\ confirmedCommits' := confirmedCommits \union {1}
    /\ effectPending' := 1
    /\ welcomePending' := { 1, 2 }
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectLog' := effectLog
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
prepare2 ==
  lifecycle = 0
    /\ effectPending = 0
    /\ canonicalEpoch < maxEpoch
    /\ pendingCommit = -1
    /\ ~(2 \in appliedCommits)
    /\ ~(2 \in attemptedCommits)
    /\ pendingCommit' := 2
    /\ pendingEpoch' := canonicalEpoch + 1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ lifecycle' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
prepareAdd ==
  lifecycle = 0
    /\ effectPending = 0
    /\ canonicalEpoch < maxEpoch
    /\ pendingCommit = -1
    /\ ~(3 \in appliedCommits)
    /\ ~(3 \in attemptedCommits)
    /\ pendingCommit' := 3
    /\ pendingEpoch' := canonicalEpoch + 1
    /\ pendingKind' := 1
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ lifecycle' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
attemptPublish ==
  lifecycle = 1
    /\ pendingCommit /= -1
    /\ attemptPossible' := TRUE
    /\ attemptedCommits' := attemptedCommits \union {pendingCommit}
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
ackSuccess ==
  lifecycle = 1
    /\ pendingCommit /= -1
    /\ pendingCommit \in attemptedCommits
    /\ pendingAcked' := TRUE
    /\ confirmedCommits' := confirmedCommits \union {pendingCommit}
    /\ lifecycle' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
ackFailNoAttempt ==
  lifecycle = 1
    /\ pendingCommit /= -1
    /\ ~attemptPossible
    /\ pendingCommit' := -1
    /\ pendingEpoch' := -1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ lifecycle' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ attemptPossible' := FALSE
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
applyConfirmed ==
  lifecycle = 2
    /\ pendingCommit /= -1
    /\ pendingAcked
    /\ pendingCommit \in confirmedCommits
    /\ canonicalEpoch' := pendingEpoch
    /\ canonicalCommit' := pendingCommit
    /\ appliedCommits' := appliedCommits \union {pendingCommit}
    /\ lifecycle' := 0
    /\ pendingCommit' := -1
    /\ pendingEpoch' := -1
    /\ pendingKind' := 0
    /\ pendingAcked' := FALSE
    /\ attemptPossible' := FALSE
    /\ effectPending' := pendingCommit
    /\ welcomePending'
      := (IF pendingKind = 1
      THEN welcomePending \union { 1, 2 }
      ELSE welcomePending)
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectLog' := effectLog
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
observeEffect ==
  lifecycle = 0
    /\ effectPending /= 0
    /\ effectPending \in appliedCommits
    /\ exposedEpoch' := canonicalEpoch
    /\ exposedCommit' := canonicalCommit
    /\ effectLog' := Append(effectLog, effectPending)
    /\ effectPending' := 0
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
restart ==
  canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ lifecycle' := lifecycle
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
deliverWelcome1 ==
  canonicalEpoch >= 1
    /\ 1 \in welcomePending
    /\ ~(1 \in welcomeDelivered)
    /\ welcomeDelivered' := welcomeDelivered \union {1}
    /\ welcomeLog' := Append(welcomeLog, 1)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending

(*
  @type: (() => Bool);
*)
deliverWelcome2 ==
  canonicalEpoch >= 1
    /\ 2 \in welcomePending
    /\ ~(2 \in welcomeDelivered)
    /\ welcomeDelivered' := welcomeDelivered \union {2}
    /\ welcomeLog' := Append(welcomeLog, 2)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending

(*
  @type: (() => Bool);
*)
failWelcome1 ==
  canonicalEpoch >= 1
    /\ 1 \in welcomePending
    /\ ~(1 \in welcomeDelivered)
    /\ lifecycle' := lifecycle
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pendingCommit' := pendingCommit
    /\ pendingEpoch' := pendingEpoch
    /\ pendingKind' := pendingKind
    /\ pendingAcked' := pendingAcked
    /\ attemptPossible' := attemptPossible
    /\ attemptedCommits' := attemptedCommits
    /\ confirmedCommits' := confirmedCommits
    /\ appliedCommits' := appliedCommits
    /\ exposedEpoch' := exposedEpoch
    /\ exposedCommit' := exposedCommit
    /\ effectPending' := effectPending
    /\ effectLog' := effectLog
    /\ welcomePending' := welcomePending
    /\ welcomeDelivered' := welcomeDelivered
    /\ welcomeLog' := welcomeLog

(*
  @type: (() => Bool);
*)
PublishBeforeApply == appliedCommits \subseteq confirmedCommits

(*
  @type: (() => Bool);
*)
NoUnconfirmedCanonical ==
  canonicalEpoch = 0
    \/ (canonicalCommit \in appliedCommits
      /\ canonicalCommit \in confirmedCommits)

(*
  @type: (() => Bool);
*)
AllInvariants ==
  PublishBeforeApply
    /\ NoUnconfirmedCanonical
    /\ PendingNotCanonical
    /\ MergeStateShape
    /\ AttemptedObligationsResolved
    /\ UncertainObligationPreserved
    /\ AppliedEffectsAccounted
    /\ DistinctEffectIdentities
    /\ ObserverConsistent
    /\ ExposedOnlyApplied
    /\ WelcomeAfterEpoch1
    /\ WelcomeDistinct
    /\ WelcomeDeliveriesTracked

(*
  @type: (() => Bool);
*)
step ==
  foundingAdd
    \/ prepare2
    \/ prepareAdd
    \/ attemptPublish
    \/ ackSuccess
    \/ ackFailNoAttempt
    \/ applyConfirmed
    \/ observeEffect
    \/ restart
    \/ deliverWelcome1
    \/ deliverWelcome2
    \/ failWelcome1

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
