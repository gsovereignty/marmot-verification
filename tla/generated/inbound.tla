-------------------------------- MODULE inbound --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Set(Int);
  *)
  deferred

VARIABLE
  (*
    @type: Set(Int);
  *)
  stale

VARIABLE
  (*
    @type: Set(Int);
  *)
  rejected

VARIABLE
  (*
    @type: Int;
  *)
  appliedCount

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Int;
  *)
  canonicalEpoch

VARIABLE
  (*
    @type: Bool;
  *)
  gateClosed

VARIABLE
  (*
    @type: Int;
  *)
  gateEpoch

VARIABLE
  (*
    @type: Int;
  *)
  gateAppliedCount

VARIABLE
  (*
    @type: Bool;
  *)
  parentAvailable

VARIABLE
  (*
    @type: Set(Int);
  *)
  seen

VARIABLE
  (*
    @type: Set(Int);
  *)
  applied

(*
  @type: (() => Bool);
*)
acceptMessage1 ==
  ~(1 \in seen)
    /\ ~gateClosed
    /\ outcome' := 1
    /\ seen' := seen \union {1}
    /\ applied' := applied \union {1}
    /\ appliedCount' := appliedCount + 1
    /\ canonicalEpoch' := canonicalEpoch + 1
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
acceptMessage2 ==
  ~(2 \in seen)
    /\ ~gateClosed
    /\ outcome' := 1
    /\ seen' := seen \union {2}
    /\ applied' := applied \union {2}
    /\ appliedCount' := appliedCount + 1
    /\ canonicalEpoch' := canonicalEpoch + 1
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
dedupSeen1 ==
  1 \in seen
    /\ outcome' := 8
    /\ seen' := seen
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
dedupSeen2 ==
  2 \in seen
    /\ outcome' := 8
    /\ seen' := seen
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
deferMissingParent3 ==
  ~(3 \in seen)
    /\ ~parentAvailable
    /\ outcome' := 2
    /\ seen' := seen \union {3}
    /\ deferred' := deferred \union {3}
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
resolveDeferred3 ==
  3 \in deferred
    /\ parentAvailable
    /\ ~gateClosed
    /\ outcome' := 1
    /\ deferred' := deferred \ {3}
    /\ applied' := applied \union {3}
    /\ appliedCount' := appliedCount + 1
    /\ canonicalEpoch' := canonicalEpoch + 1
    /\ seen' := seen
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
staleBeyondAnchor4 ==
  ~(4 \in seen)
    /\ outcome' := 3
    /\ seen' := seen \union {4}
    /\ stale' := stale \union {4}
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
malformed5 ==
  ~(5 \in seen)
    /\ outcome' := 4
    /\ seen' := seen \union {5}
    /\ rejected' := rejected \union {5}
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
unknownGroup6 ==
  ~(6 \in seen)
    /\ outcome' := 5
    /\ seen' := seen \union {6}
    /\ rejected' := rejected \union {6}
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
transportDeferred7 ==
  ~(7 \in seen)
    /\ outcome' := 6
    /\ seen' := seen
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
resourceRefused8 ==
  ~(8 \in seen)
    /\ outcome' := 7
    /\ seen' := seen
    /\ applied' := applied
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
closeGate ==
  ~gateClosed
    /\ outcome' := 0
    /\ gateClosed' := TRUE
    /\ gateEpoch' := canonicalEpoch
    /\ gateAppliedCount' := appliedCount
    /\ seen' := seen
    /\ applied' := applied
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
openGate ==
  gateClosed
    /\ outcome' := 0
    /\ gateClosed' := FALSE
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount
    /\ seen' := seen
    /\ applied' := applied
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ parentAvailable' := parentAvailable

(*
  @type: (() => Bool);
*)
init ==
  outcome = 0
    /\ seen = {}
    /\ applied = {}
    /\ deferred = {}
    /\ stale = {}
    /\ rejected = {}
    /\ appliedCount = 0
    /\ canonicalEpoch = 0
    /\ gateClosed = FALSE
    /\ gateEpoch = 0
    /\ gateAppliedCount = 0
    /\ parentAvailable = FALSE

(*
  @type: (() => Bool);
*)
makeParentAvailable ==
  ~parentAvailable
    /\ outcome' := 0
    /\ parentAvailable' := TRUE
    /\ seen' := seen
    /\ applied' := applied
    /\ deferred' := deferred
    /\ stale' := stale
    /\ rejected' := rejected
    /\ appliedCount' := appliedCount
    /\ canonicalEpoch' := canonicalEpoch
    /\ gateClosed' := gateClosed
    /\ gateEpoch' := gateEpoch
    /\ gateAppliedCount' := gateAppliedCount

(*
  @type: (() => Bool);
*)
DedupBeforeApply == applied \subseteq seen

(*
  @type: (() => Bool);
*)
CanonicalMatchesApplied ==
  canonicalEpoch = Cardinality(applied) /\ appliedCount = Cardinality(applied)

(*
  @type: (() => Bool);
*)
NoDuplicateApplication == appliedCount = Cardinality(applied)

(*
  @type: (() => Bool);
*)
DeferredNotApplied == \A v_750 \in deferred: ~(v_750 \in applied)

(*
  @type: (() => Bool);
*)
StaleNotApplied == \A v_759 \in stale: ~(v_759 \in applied)

(*
  @type: (() => Bool);
*)
RejectedNotApplied == \A v_768 \in rejected: ~(v_768 \in applied)

(*
  @type: (() => Bool);
*)
GateBlocksApplication ==
  gateClosed => canonicalEpoch = gateEpoch /\ appliedCount = gateAppliedCount

(*
  @type: (() => Bool);
*)
NoTransportDeferredTerminalMarker ==
  7 \in seen => (7 \in rejected \/ 7 \in applied) \/ 7 \in deferred

(*
  @type: (() => Bool);
*)
step ==
  acceptMessage1
    \/ acceptMessage2
    \/ dedupSeen1
    \/ dedupSeen2
    \/ deferMissingParent3
    \/ resolveDeferred3
    \/ staleBeyondAnchor4
    \/ malformed5
    \/ unknownGroup6
    \/ transportDeferred7
    \/ resourceRefused8
    \/ closeGate
    \/ openGate
    \/ makeParentAvailable

(*
  @type: (() => Bool);
*)
AllInvariants ==
  DedupBeforeApply
    /\ CanonicalMatchesApplied
    /\ NoDuplicateApplication
    /\ DeferredNotApplied
    /\ StaleNotApplied
    /\ RejectedNotApplied
    /\ GateBlocksApplication

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
