------------------------------ MODULE components ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Set(Int);
  *)
  entries

VARIABLE
  (*
    @type: Int;
  *)
  unknownAttempted

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Set(Int);
  *)
  updatedIds

VARIABLE
  (*
    @type: Int;
  *)
  lastUpdateValue

(*
  @type: (() => Set(Int));
*)
registered == { 1, 2, 3 }

VARIABLE
  (*
    @type: Set(Int);
  *)
  support1

VARIABLE
  (*
    @type: Set(Int);
  *)
  support2

VARIABLE
  (*
    @type: Set(Int);
  *)
  required

(*
  @type: (() => Bool);
*)
activateEligible2 ==
  ~(2 \in required)
    /\ 2 \in support1
    /\ 2 \in support2
    /\ outcome' := 1
    /\ required' := required \union {2}
    /\ entries' := entries \union {2}
    /\ updatedIds' := updatedIds
    /\ lastUpdateValue' := lastUpdateValue
    /\ support1' := support1
    /\ support2' := support2
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
rejectUnsupportedActivation3 ==
  ~(3 \in required)
    /\ ~(3 \in support2)
    /\ outcome' := 2
    /\ required' := required
    /\ entries' := entries
    /\ updatedIds' := updatedIds
    /\ lastUpdateValue' := lastUpdateValue
    /\ support1' := support1
    /\ support2' := support2
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
rejectUnknown99 ==
  unknownAttempted < 2
    /\ ~(99 \in required)
    /\ ~(99 \in entries)
    /\ outcome' := 3
    /\ unknownAttempted' := unknownAttempted + 1
    /\ required' := required
    /\ entries' := entries
    /\ updatedIds' := updatedIds
    /\ lastUpdateValue' := lastUpdateValue
    /\ support1' := support1
    /\ support2' := support2

(*
  @type: (() => Bool);
*)
updateExisting1 ==
  1 \in required
    /\ outcome' := 4
    /\ updatedIds' := updatedIds \union {1}
    /\ lastUpdateValue' := 10
    /\ entries' := entries
    /\ required' := required
    /\ support1' := support1
    /\ support2' := support2
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
updateExisting2 ==
  2 \in required
    /\ outcome' := 4
    /\ updatedIds' := updatedIds \union {2}
    /\ lastUpdateValue' := 20
    /\ entries' := entries
    /\ required' := required
    /\ support1' := support1
    /\ support2' := support2
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
duplicateUpdate ==
  1 \in updatedIds
    /\ outcome' := 5
    /\ updatedIds' := updatedIds
    /\ lastUpdateValue' := lastUpdateValue
    /\ entries' := entries
    /\ required' := required
    /\ support1' := support1
    /\ support2' := support2
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
dropUnusedSupportFromMember ==
  ~(2 \in required)
    /\ support2' := support2 \ {2}
    /\ outcome' := 0
    /\ support1' := support1
    /\ required' := required
    /\ entries' := entries
    /\ updatedIds' := updatedIds
    /\ lastUpdateValue' := lastUpdateValue
    /\ unknownAttempted' := unknownAttempted

(*
  @type: (() => Bool);
*)
RequiredSupportedByAll ==
  required \subseteq support1 /\ required \subseteq support2

(*
  @type: (() => Bool);
*)
DataEntriesOnlyRequired == entries \subseteq required

(*
  @type: (() => Bool);
*)
RegisteredOnly == required \subseteq registered /\ entries \subseteq registered

(*
  @type: (() => Bool);
*)
UnknownNeverActivated == ~(99 \in required) /\ ~(99 \in entries)

(*
  @type: (() => Bool);
*)
ActivationDoesNotBorrowSupport ==
  required \subseteq support1 /\ required \subseteq support2

(*
  @type: (() => Bool);
*)
init ==
  support1 = { 1, 2 }
    /\ support2 = { 1, 2 }
    /\ required = {1}
    /\ entries = {1}
    /\ unknownAttempted = 0
    /\ outcome = 0
    /\ updatedIds = {}
    /\ lastUpdateValue = 0

(*
  @type: (() => Bool);
*)
step ==
  activateEligible2
    \/ rejectUnsupportedActivation3
    \/ rejectUnknown99
    \/ updateExisting1
    \/ updateExisting2
    \/ duplicateUpdate
    \/ dropUnusedSupportFromMember

(*
  @type: (() => Bool);
*)
AllInvariants ==
  RequiredSupportedByAll
    /\ DataEntriesOnlyRequired
    /\ RegisteredOnly
    /\ UnknownNeverActivated
    /\ ActivationDoesNotBorrowSupport

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
