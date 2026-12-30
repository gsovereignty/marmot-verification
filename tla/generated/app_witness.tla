------------------------------ MODULE app_witness ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Set(Int);
  *)
  senders

VARIABLE
  (*
    @type: Bool;
  *)
  quorumMet

VARIABLE
  (*
    @type: Int;
  *)
  scoreBoost

VARIABLE
  (*
    @type: Bool;
  *)
  applied

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Int;
  *)
  branchTip

VARIABLE
  (*
    @type: Int;
  *)
  deliveredBranch

VARIABLE
  (*
    @type: Set(Int);
  *)
  staleEpochs

VARIABLE
  (*
    @type: Set(Int);
  *)
  deferredEpochs

(*
  @type: (() => Int);
*)
maxRewind == 5

(*
  @type: (() => Int);
*)
appWindow == 5

(*
  @type: (() => Int);
*)
quorumSenders == 2

(*
  @type: (() => Int);
*)
maxOverride == 1

VARIABLE
  (*
    @type: Int;
  *)
  forkEpoch

VARIABLE
  (*
    @type: Int;
  *)
  selectedBranch

VARIABLE
  (*
    @type: Int;
  *)
  witnessEpoch

(*
  @type: (() => Bool);
*)
addSender1 ==
  ~(1 \in senders)
    /\ branchTip - witnessEpoch <= appWindow
    /\ witnessEpoch <= branchTip
    /\ senders' := senders \union {1}
    /\ quorumMet' := quorumMet
    /\ scoreBoost' := scoreBoost
    /\ applied' := applied
    /\ outcome' := 0
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
addSender2 ==
  ~(2 \in senders)
    /\ branchTip - witnessEpoch <= appWindow
    /\ witnessEpoch <= branchTip
    /\ senders' := senders \union {2}
    /\ quorumMet' := (Cardinality((senders \union {2})) >= quorumSenders)
    /\ scoreBoost'
      := (IF Cardinality((senders \union {2})) >= quorumSenders
      THEN maxOverride
      ELSE scoreBoost)
    /\ applied' := applied
    /\ outcome' := 0
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
applyWitness ==
  quorumMet
    /\ scoreBoost <= maxOverride
    /\ applied' := TRUE
    /\ outcome' := 1
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ senders' := senders
    /\ quorumMet' := quorumMet
    /\ scoreBoost' := scoreBoost
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
deliverSelectedPayload ==
  selectedBranch = 1
    /\ ~(witnessEpoch \in staleEpochs)
    /\ branchTip - witnessEpoch <= appWindow
    /\ witnessEpoch <= branchTip
    /\ deliveredBranch' := 1
    /\ outcome' := 2
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ senders' := senders
    /\ quorumMet' := quorumMet
    /\ scoreBoost' := scoreBoost
    /\ applied' := applied
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
expireWitness ==
  branchTip - witnessEpoch > appWindow
    /\ staleEpochs' := staleEpochs \union {witnessEpoch}
    /\ outcome' := 3
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ senders' := {}
    /\ quorumMet' := FALSE
    /\ scoreBoost' := 0
    /\ applied' := applied
    /\ deliveredBranch' := deliveredBranch
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
deferWitness ==
  witnessEpoch > branchTip
    /\ deferredEpochs' := deferredEpochs \union {witnessEpoch}
    /\ outcome' := 4
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ senders' := senders
    /\ quorumMet' := quorumMet
    /\ scoreBoost' := scoreBoost
    /\ applied' := applied
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs

(*
  @type: (() => Bool);
*)
advanceBranchTip ==
  branchTip < 7
    /\ branchTip' := branchTip + 1
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ witnessEpoch' := witnessEpoch
    /\ senders'
      := (IF (branchTip + 1) - witnessEpoch > appWindow THEN {} ELSE senders)
    /\ quorumMet'
      := (IF (branchTip + 1) - witnessEpoch > appWindow
      THEN FALSE
      ELSE quorumMet)
    /\ scoreBoost'
      := (IF (branchTip + 1) - witnessEpoch > appWindow THEN 0 ELSE scoreBoost)
    /\ applied' := applied
    /\ outcome' := 0
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
scheduleFutureWitness ==
  witnessEpoch <= branchTip
    /\ witnessEpoch' := branchTip + 1
    /\ branchTip' := branchTip
    /\ forkEpoch' := forkEpoch
    /\ selectedBranch' := selectedBranch
    /\ senders' := {}
    /\ quorumMet' := FALSE
    /\ scoreBoost' := 0
    /\ applied' := applied
    /\ outcome' := 0
    /\ deliveredBranch' := deliveredBranch
    /\ staleEpochs' := staleEpochs
    /\ deferredEpochs' := deferredEpochs

(*
  @type: (() => Bool);
*)
QuorumRequiresTwoDistinctSenders ==
  quorumMet => Cardinality(senders) >= quorumSenders

(*
  @type: (() => Bool);
*)
BoostBounded == scoreBoost >= 0 /\ scoreBoost <= maxOverride

(*
  @type: (() => Bool);
*)
EpochInsideWindow ==
  quorumMet
    => witnessEpoch <= branchTip /\ branchTip - witnessEpoch <= appWindow

(*
  @type: (() => Bool);
*)
NoLosingBranchDelivery ==
  deliveredBranch = 0 \/ deliveredBranch = selectedBranch

(*
  @type: (() => Bool);
*)
StaleOutsideWindow == \A e_545 \in staleEpochs: branchTip - e_545 > appWindow

(*
  @type: (() => Bool);
*)
DeferredNotStale == \A v_554 \in staleEpochs: ~(v_554 \in deferredEpochs)

(*
  @type: (() => Bool);
*)
init ==
  branchTip = 3
    /\ forkEpoch = 0
    /\ selectedBranch = 1
    /\ witnessEpoch = 0
    /\ senders = {}
    /\ quorumMet = FALSE
    /\ scoreBoost = 0
    /\ applied = FALSE
    /\ outcome = 0
    /\ deliveredBranch = 0
    /\ staleEpochs = {}
    /\ deferredEpochs = {}

(*
  @type: (() => Bool);
*)
step ==
  addSender1
    \/ addSender2
    \/ applyWitness
    \/ deliverSelectedPayload
    \/ expireWitness
    \/ deferWitness
    \/ advanceBranchTip
    \/ scheduleFutureWitness

(*
  @type: (() => Bool);
*)
AllInvariants ==
  QuorumRequiresTwoDistinctSenders
    /\ BoostBounded
    /\ EpochInsideWindow
    /\ NoLosingBranchDelivery
    /\ StaleOutsideWindow
    /\ DeferredNotStale

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
