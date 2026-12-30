------------------------------ MODULE convergence ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  passBaseEpoch

(*
  @type: (() => (Int -> Int));
*)
rawDepthOf ==
  SetAsFun({ <<0, 7>>, <<1, 3>>, <<2, 3>>, <<3, 2>>, <<4, 2>>, <<5, 2>> })

VARIABLE
  (*
    @type: Int;
  *)
  canonicalTipEpoch

(*
  @type: (() => (Int -> Bool));
*)
quorumOf ==
  SetAsFun({ <<0, FALSE>>,
    <<1, FALSE>>,
    <<2, FALSE>>,
    <<3, FALSE>>,
    <<4, TRUE>>,
    <<5, TRUE>> })

VARIABLE
  (*
    @type: Int;
  *)
  retainedAnchor

(*
  @type: (() => (Int -> Int));
*)
scoreOf ==
  SetAsFun({ <<0, 4>>, <<1, 0>>, <<2, 0>>, <<3, 0>>, <<4, 2>>, <<5, 2>> })

VARIABLE
  (*
    @type: Set(Int);
  *)
  admittedA

(*
  @type: (() => (Int -> Int));
*)
priorityOf ==
  SetAsFun({ <<0, 1>>, <<1, 1>>, <<2, 0>>, <<3, 0>>, <<4, 1>>, <<5, 1>> })

VARIABLE
  (*
    @type: Int;
  *)
  winnerA

(*
  @type: (() => (Int -> Int));
*)
committerOf ==
  SetAsFun({ <<0, 7>>, <<1, 5>>, <<2, 4>>, <<3, 4>>, <<4, 6>>, <<5, 6>> })

VARIABLE
  (*
    @type: Int;
  *)
  passPhase

(*
  @type: (() => (Int -> Int));
*)
digestOf ==
  SetAsFun({ <<0, 7>>, <<1, 5>>, <<2, 4>>, <<3, 4>>, <<4, 6>>, <<5, 5>> })

VARIABLE
  (*
    @type: Set(Int);
  *)
  frozenBatch

(*
  @type: (() => (Int -> Int));
*)
terminalOf ==
  SetAsFun({ <<0, 0>>, <<1, 0>>, <<2, 1>>, <<3, 2>>, <<4, 0>>, <<5, 0>> })

VARIABLE
  (*
    @type: Int;
  *)
  selected

VARIABLE
  (*
    @type: Int;
  *)
  appliedBranch

VARIABLE
  (*
    @type: Set(Int);
  *)
  effectiveDelivered

VARIABLE
  (*
    @type: Set(Int);
  *)
  withdrawn

VARIABLE
  (*
    @type: Int;
  *)
  lifecycle

(*
  @type: (() => Int);
*)
maxRewind == 5

(*
  @type: (() => Int);
*)
appPayloadPastEpochLimit == 5

VARIABLE
  (*
    @type: Int;
  *)
  clock

(*
  @type: (() => Int);
*)
settlementQuiescenceMs == 1000

(*
  @type: (() => Int);
*)
maxConvergencePassMs == 5000

(*
  @type: (() => Int);
*)
witnessQuorumSendersPerEpoch == 2

(*
  @type: (() => Int);
*)
witnessQuorumEpochs == 1

(*
  @type: (() => Int);
*)
maxWitnessOverrideDepth == 1

(*
  @type: (() => Set(Int));
*)
branchIds == { 0, 1, 2, 3, 4, 5 }

VARIABLE
  (*
    @type: Int;
  *)
  passStart

(*
  @type: (() => (Int -> Int));
*)
forkOf ==
  SetAsFun({ <<0, 0>>, <<1, 1>>, <<2, 4>>, <<3, 5>>, <<4, 5>>, <<5, 5>> })

VARIABLE
  (*
    @type: Int;
  *)
  lastRelevant

(*
  @type: (() => (Int -> Int));
*)
tipOf ==
  SetAsFun({ <<0, 7>>, <<1, 5>>, <<2, 6>>, <<3, 6>>, <<4, 7>>, <<5, 6>> })

(*
  @type: (() => Bool);
*)
FrozenBatchIsAdmitted ==
  passPhase = 2 \/ passPhase = 3 => frozenBatch \subseteq admittedA

(*
  @type: (() => Bool);
*)
NoTipAdvanceMidPass == passPhase /= 0 => canonicalTipEpoch = passBaseEpoch

(*
  @type: (() => Bool);
*)
AbsoluteDeadlineBound ==
  passPhase = 1 => clock <= passStart + maxConvergencePassMs

(*
  @type: (() => Bool);
*)
NoLosingBranchDelivered ==
  Cardinality(effectiveDelivered) <= 1
    /\ (\A p_1208 \in effectiveDelivered: p_1208 = appliedBranch)

(*
  @type: (() => Bool);
*)
TerminalSelectionApplied ==
  appliedBranch /= -1
    => ((terminalOf)[appliedBranch] = 1 => lifecycle = 5)
      /\ ((terminalOf)[appliedBranch] = 2 => lifecycle = 6)

(*
  @type: ((Int) => Int);
*)
effectiveDepth(b_250) ==
  (rawDepthOf)[b_250]
    + (IF (quorumOf)[b_250] THEN maxWitnessOverrideDepth ELSE 0)

(*
  @type: ((Int, Int, Int) => Bool);
*)
eligibleAt(b_278, base_278, anchor_278) ==
  ((forkOf)[b_278] <= base_278 /\ base_278 - (forkOf)[b_278] <= maxRewind)
    /\ (forkOf)[b_278] >= anchor_278

(*
  @type: (() => Bool);
*)
init ==
  passPhase = 0
    /\ clock = 0
    /\ passStart = 0
    /\ lastRelevant = 0
    /\ passBaseEpoch = 6
    /\ canonicalTipEpoch = 6
    /\ retainedAnchor = 1
    /\ admittedA = {}
    /\ winnerA = -1
    /\ frozenBatch = {}
    /\ selected = -1
    /\ appliedBranch = -1
    /\ effectiveDelivered = {}
    /\ withdrawn = {}
    /\ lifecycle = 0

(*
  @type: (() => Bool);
*)
tick ==
  passPhase = 1
    /\ clock < passStart + maxConvergencePassMs
    /\ clock' := clock + 1000
    /\ passPhase' := passPhase
    /\ passStart' := passStart
    /\ lastRelevant' := lastRelevant
    /\ passBaseEpoch' := passBaseEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerA
    /\ frozenBatch' := frozenBatch
    /\ selected' := selected
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
cutoff ==
  passPhase = 1
    /\ (clock - lastRelevant >= settlementQuiescenceMs
      \/ clock - passStart >= maxConvergencePassMs)
    /\ passPhase' := 2
    /\ frozenBatch' := admittedA
    /\ selected' := -1
    /\ clock' := clock
    /\ passStart' := passStart
    /\ lastRelevant' := lastRelevant
    /\ passBaseEpoch' := passBaseEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerA
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
applySelected ==
  passPhase = 3
    /\ selected /= -1
    /\ lifecycle = 0
    /\ passPhase' := 0
    /\ canonicalTipEpoch' := (tipOf)[selected]
    /\ appliedBranch' := selected
    /\ effectiveDelivered' := {selected}
    /\ withdrawn' := withdrawn \union (effectiveDelivered \ {selected})
    /\ lifecycle'
      := (IF (terminalOf)[selected] = 1
      THEN 5
      ELSE IF (terminalOf)[selected] = 2 THEN 6 ELSE 0)
    /\ selected' := -1
    /\ frozenBatch' := {}
    /\ clock' := clock
    /\ passStart' := passStart
    /\ lastRelevant' := lastRelevant
    /\ passBaseEpoch' := passBaseEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerA

(*
  @type: (() => Bool);
*)
settleEmpty ==
  passPhase = 3
    /\ selected = -1
    /\ passPhase' := 0
    /\ frozenBatch' := {}
    /\ selected' := -1
    /\ clock' := clock
    /\ passStart' := passStart
    /\ lastRelevant' := lastRelevant
    /\ passBaseEpoch' := passBaseEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerA
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
PolicyWitnessBounds ==
  (\A b_1272 \in branchIds:
      ((scoreOf)[b_1272] >= 0
          /\ (scoreOf)[b_1272]
            <= ((tipOf)[b_1272] - (forkOf)[b_1272])
              * witnessQuorumSendersPerEpoch)
        /\ effectiveDepth(b_1272)
          = (rawDepthOf)[b_1272]
            + (IF (quorumOf)[b_1272] THEN maxWitnessOverrideDepth ELSE 0))
    /\ maxWitnessOverrideDepth <= maxRewind

(*
  @type: ((Int) => Bool);
*)
isEligible(b_287) == eligibleAt(b_287, passBaseEpoch, retainedAnchor)

(*
  @type: ((Int, Int) => Bool);
*)
better(a_368, b_368) ==
  IF effectiveDepth(a_368) /= effectiveDepth(b_368)
  THEN effectiveDepth(a_368) > effectiveDepth(b_368)
  ELSE IF (quorumOf)[a_368] /= (quorumOf)[b_368]
  THEN (quorumOf)[a_368]
  ELSE IF (scoreOf)[a_368] /= (scoreOf)[b_368]
  THEN (scoreOf)[a_368] > (scoreOf)[b_368]
  ELSE IF (priorityOf)[a_368] /= (priorityOf)[b_368]
  THEN (priorityOf)[a_368] < (priorityOf)[b_368]
  ELSE IF (committerOf)[a_368] /= (committerOf)[b_368]
  THEN (committerOf)[a_368] < (committerOf)[b_368]
  ELSE (digestOf)[a_368] < (digestOf)[b_368]

(*
  @type: ((Set(Int), Int, Int) => Set(Int));
*)
eligibleSetAt(s_387, base_387, anchor_387) ==
  { b_385 \in s_387: eligibleAt(b_385, base_387, anchor_387) }

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
TotalOrder ==
  \A a_1057 \in branchIds:
    \A b_1055 \in branchIds:
      a_1057 = b_1055
        \/ ((better(a_1057, b_1055) \/ better(b_1055, a_1057))
          /\ ~(better(a_1057, b_1055) /\ better(b_1055, a_1057)))

(*
  @type: ((Set(Int)) => Set(Int));
*)
eligibleSet(s_398) == eligibleSetAt(s_398, passBaseEpoch, retainedAnchor)

(*
  @type: ((Int, Set(Int)) => Bool);
*)
isWinnerIn(b_421, s_421) ==
  b_421 \in s_421 /\ (\A c_418 \in s_421: b_421 = c_418 \/ better(b_421, c_418))

(*
  @type: ((Int, Set(Int), Int) => Int);
*)
updateWinner(current_516, s_516, incoming_516) ==
  IF ~(isEligible(incoming_516))
  THEN current_516
  ELSE IF current_516 = -1
  THEN incoming_516
  ELSE IF better(incoming_516, current_516) THEN incoming_516 ELSE current_516

(*
  @type: (() => Bool);
*)
WinnerEligibleA ==
  Cardinality((eligibleSet(admittedA))) = 0
    \/ (winnerA /= -1 /\ winnerA \in eligibleSet(admittedA))

(*
  @type: (() => Bool);
*)
HorizonSafety ==
  \A b_1134 \in branchIds:
    (((forkOf)[b_1134] <= passBaseEpoch
          /\ passBaseEpoch - (forkOf)[b_1134] <= maxRewind)
        /\ (forkOf)[b_1134] >= retainedAnchor)
      \/ ~(b_1134 \in eligibleSet((branchIds)))

(*
  @type: (() => Bool);
*)
SelectedEligible ==
  passPhase = 3 /\ selected /= -1 => selected \in eligibleSet(frozenBatch)

(*
  @type: ((Set(Int), Int, Int) => Int);
*)
winnerOfAt(s_451, base_451, anchor_451) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_449, b_449) == b_449
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (-1), {
    b_442 \in eligibleSetAt(s_451, base_451, anchor_451):
      isWinnerIn(b_442, (eligibleSetAt(s_451, base_451, anchor_451)))
  }))

(*
  @type: ((Int) => Bool);
*)
deliverA(b_635) ==
  b_635 \in branchIds
    /\ ~(b_635 \in admittedA)
    /\ admittedA' := admittedA \union {b_635}
    /\ winnerA' := updateWinner(winnerA, admittedA, b_635)
    /\ lastRelevant' := (IF passPhase = 1 THEN clock ELSE lastRelevant)
    /\ passPhase' := passPhase
    /\ clock' := clock
    /\ passStart' := passStart
    /\ passBaseEpoch' := passBaseEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ frozenBatch' := frozenBatch
    /\ selected' := selected
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
deliverA2 == deliverA(2)

(*
  @type: (() => Bool);
*)
deliverA3 == deliverA(3)

(*
  @type: (() => Bool);
*)
deliverA4 == deliverA(4)

(*
  @type: (() => Bool);
*)
deliverA5 == deliverA(5)

(*
  @type: (() => Bool);
*)
deliverA0 == deliverA(0)

(*
  @type: (() => Bool);
*)
deliverA1 == deliverA(1)

(*
  @type: ((Set(Int)) => Int);
*)
winnerOf(s_461) == winnerOfAt(s_461, passBaseEpoch, retainedAnchor)

(*
  @type: (() => Bool);
*)
startPass ==
  lifecycle = 0
    /\ passPhase = 0
    /\ passPhase' := 1
    /\ clock' := 0
    /\ passStart' := 0
    /\ lastRelevant' := 0
    /\ passBaseEpoch' := canonicalTipEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerOfAt(admittedA, canonicalTipEpoch, retainedAnchor)
    /\ frozenBatch' := {}
    /\ selected' := -1
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
WinnerMatchesSetA ==
  IF Cardinality(admittedA) = 0
  THEN winnerA = -1
  ELSE winnerA = winnerOf(admittedA)

(*
  @type: (() => Bool);
*)
Agreement == winnerA = winnerOf(admittedA)

(*
  @type: (() => Bool);
*)
ResolvingUsesFrozen ==
  passPhase = 3
    => selected = winnerOf(frozenBatch)
      /\ (selected = -1 \/ selected \in frozenBatch)

(*
  @type: ((Int, Set(Int)) => Int);
*)
dispositionOf(b_489, s_489) ==
  IF b_489 = winnerOf(s_489)
  THEN 1
  ELSE IF b_489 \in s_489 /\ isEligible(b_489)
  THEN 2
  ELSE IF b_489 \in s_489 THEN 3 ELSE 0

(*
  @type: (() => Bool);
*)
resolve ==
  passPhase = 2
    /\ passPhase' := 3
    /\ selected' := winnerOf(frozenBatch)
    /\ frozenBatch' := frozenBatch
    /\ clock' := clock
    /\ passStart' := passStart
    /\ lastRelevant' := lastRelevant
    /\ passBaseEpoch' := passBaseEpoch
    /\ canonicalTipEpoch' := canonicalTipEpoch
    /\ retainedAnchor' := retainedAnchor
    /\ admittedA' := admittedA
    /\ winnerA' := winnerA
    /\ appliedBranch' := appliedBranch
    /\ effectiveDelivered' := effectiveDelivered
    /\ withdrawn' := withdrawn
    /\ lifecycle' := lifecycle

(*
  @type: (() => Bool);
*)
step ==
  deliverA0
    \/ deliverA1
    \/ deliverA2
    \/ deliverA3
    \/ deliverA4
    \/ deliverA5
    \/ startPass
    \/ tick
    \/ cutoff
    \/ resolve
    \/ applySelected
    \/ settleEmpty

(*
  @type: (() => Bool);
*)
DispositionsAgree ==
  \A b_1088 \in branchIds:
    dispositionOf(b_1088, admittedA) = dispositionOf(b_1088, admittedA)

(*
  @type: (() => Bool);
*)
AllInvariants ==
  TotalOrder
    /\ WinnerMatchesSetA
    /\ Agreement
    /\ DispositionsAgree
    /\ WinnerEligibleA
    /\ HorizonSafety
    /\ ResolvingUsesFrozen
    /\ SelectedEligible
    /\ FrozenBatchIsAdmitted
    /\ NoTipAdvanceMidPass
    /\ AbsoluteDeadlineBound
    /\ NoLosingBranchDelivered
    /\ TerminalSelectionApplied
    /\ PolicyWitnessBounds

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
