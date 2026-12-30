-------------------------------- MODULE welcome --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Set(Int);
  *)
  delivered

VARIABLE
  (*
    @type: Seq(Int);
  *)
  deliveryLog

VARIABLE
  (*
    @type: Int;
  *)
  attempts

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
    @type: Int;
  *)
  canonicalCommit

VARIABLE
  (*
    @type: Set(Int);
  *)
  pending

(*
  @type: (() => Bool);
*)
deliver1 ==
  canonicalEpoch >= 1
    /\ 1 \in pending
    /\ ~(1 \in delivered)
    /\ delivered' := delivered \union {1}
    /\ deliveryLog' := Append(deliveryLog, 1)
    /\ outcome' := 1
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pending' := pending
    /\ attempts' := attempts + 1

(*
  @type: (() => Bool);
*)
deliver2 ==
  canonicalEpoch >= 1
    /\ 2 \in pending
    /\ ~(2 \in delivered)
    /\ delivered' := delivered \union {2}
    /\ deliveryLog' := Append(deliveryLog, 2)
    /\ outcome' := 2
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pending' := pending
    /\ attempts' := attempts + 1

(*
  @type: (() => Bool);
*)
failDelivery1 ==
  canonicalEpoch >= 1
    /\ 1 \in pending
    /\ ~(1 \in delivered)
    /\ attempts < 4
    /\ outcome' := 3
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pending' := pending
    /\ delivered' := delivered
    /\ deliveryLog' := deliveryLog
    /\ attempts' := attempts + 1

(*
  @type: (() => Bool);
*)
failDelivery2 ==
  canonicalEpoch >= 1
    /\ 2 \in pending
    /\ ~(2 \in delivered)
    /\ attempts < 4
    /\ outcome' := 4
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pending' := pending
    /\ delivered' := delivered
    /\ deliveryLog' := deliveryLog
    /\ attempts' := attempts + 1

(*
  @type: (() => Bool);
*)
restart ==
  outcome' := 0
    /\ canonicalEpoch' := canonicalEpoch
    /\ canonicalCommit' := canonicalCommit
    /\ pending' := pending
    /\ delivered' := delivered
    /\ deliveryLog' := deliveryLog
    /\ attempts' := attempts

(*
  @type: (() => Bool);
*)
NoDeliveryBeforeCanonical == Cardinality(delivered) > 0 => canonicalEpoch >= 1

(*
  @type: (() => Bool);
*)
PendingAfterCanonical == Cardinality(pending) > 0 => canonicalEpoch >= 1

(*
  @type: (() => Bool);
*)
DeliveredSubsetPending == delivered \subseteq pending

(*
  @type: (() => Bool);
*)
WelcomeDistinct ==
  Cardinality(((LET (*
    @type: ((Set(Int), Int) => Set(Int));
  *)
  __QUINT_LAMBDA0(s_289, x_289) == s_289 \union {x_289}
  IN
  ApaFoldSeqLeft(__QUINT_LAMBDA0, {}, deliveryLog))))
    = Len(deliveryLog)

(*
  @type: (() => Bool);
*)
DeliveryDoesNotMutateCanonical ==
  (canonicalEpoch >= 0 /\ canonicalCommit >= 0)
    /\ (canonicalEpoch = 0 => canonicalCommit = 0)

(*
  @type: (() => Bool);
*)
init ==
  canonicalEpoch = 0
    /\ canonicalCommit = 0
    /\ pending = {}
    /\ delivered = {}
    /\ deliveryLog = <<>>
    /\ attempts = 0
    /\ outcome = 0

(*
  @type: (() => Bool);
*)
epoch1Canonical ==
  canonicalEpoch = 0
    /\ outcome = 0
    /\ canonicalEpoch' := 1
    /\ canonicalCommit' := 1
    /\ pending' := { 1, 2 }
    /\ delivered' := delivered
    /\ deliveryLog' := deliveryLog
    /\ attempts' := attempts
    /\ outcome' := 0

(*
  @type: (() => Bool);
*)
step ==
  epoch1Canonical
    \/ deliver1
    \/ deliver2
    \/ failDelivery1
    \/ failDelivery2
    \/ restart

(*
  @type: (() => Bool);
*)
AllInvariants ==
  NoDeliveryBeforeCanonical
    /\ PendingAfterCanonical
    /\ DeliveredSubsetPending
    /\ WelcomeDistinct
    /\ DeliveryDoesNotMutateCanonical

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
