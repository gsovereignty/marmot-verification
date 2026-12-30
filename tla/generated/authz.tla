--------------------------------- MODULE authz ---------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Set(Int);
  *)
  admins

VARIABLE
  (*
    @type: Bool;
  *)
  terminal

VARIABLE
  (*
    @type: Int;
  *)
  terminalEpoch

VARIABLE
  (*
    @type: Int;
  *)
  lastActor

VARIABLE
  (*
    @type: Bool;
  *)
  lastActorWasAdminAtParent

VARIABLE
  (*
    @type: Int;
  *)
  epoch

VARIABLE
  (*
    @type: Int;
  *)
  lastAction

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Int;
  *)
  parentEpoch

VARIABLE
  (*
    @type: Set(Int);
  *)
  members

(*
  @type: (() => Bool);
*)
adminAdd ==
  ~terminal
    /\ epoch < 4
    /\ 1 \in admins
    /\ ~(2 \in members)
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members \union {2}
    /\ admins' := admins
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 1
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
nonAdminAddRejected ==
  ~terminal
    /\ ~(2 \in members)
    /\ ~(2 \in admins)
    /\ epoch' := epoch
    /\ parentEpoch' := parentEpoch
    /\ members' := members
    /\ admins' := admins
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 2
    /\ lastActorWasAdminAtParent' := FALSE
    /\ lastAction' := 7
    /\ outcome' := 2

(*
  @type: (() => Bool);
*)
adminGrant ==
  ~terminal
    /\ epoch < 4
    /\ 1 \in admins
    /\ 2 \in members
    /\ ~(2 \in admins)
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members
    /\ admins' := admins \union {2}
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 3
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
nonAdminGrantRejected ==
  ~terminal
    /\ 2 \in members
    /\ ~(2 \in admins)
    /\ epoch' := epoch
    /\ parentEpoch' := parentEpoch
    /\ members' := members
    /\ admins' := admins
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 2
    /\ lastActorWasAdminAtParent' := FALSE
    /\ lastAction' := 7
    /\ outcome' := 2

(*
  @type: (() => Bool);
*)
adminRemove ==
  ~terminal
    /\ epoch < 4
    /\ 1 \in admins
    /\ 2 \in members
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members \ {2}
    /\ admins' := admins \ {2}
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 2
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
memberSelfRemove ==
  ~terminal
    /\ epoch < 4
    /\ 2 \in members
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members \ {2}
    /\ admins' := admins \ {2}
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 2
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 5
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
adminDisband ==
  ~terminal
    /\ epoch < 4
    /\ 1 \in admins
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members
    /\ admins' := admins
    /\ terminal' := TRUE
    /\ terminalEpoch' := epoch + 1
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 6
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
terminalActionRejected ==
  terminal
    /\ epoch' := epoch
    /\ parentEpoch' := parentEpoch
    /\ members' := members
    /\ admins' := admins
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := FALSE
    /\ lastAction' := 7
    /\ outcome' := 2

(*
  @type: (() => Bool);
*)
adminRevoke ==
  ~terminal
    /\ epoch < 4
    /\ 1 \in admins
    /\ 2 \in admins
    /\ epoch' := epoch + 1
    /\ parentEpoch' := epoch
    /\ members' := members
    /\ admins' := admins \ {2}
    /\ terminal' := terminal
    /\ terminalEpoch' := terminalEpoch
    /\ lastActor' := 1
    /\ lastActorWasAdminAtParent' := TRUE
    /\ lastAction' := 4
    /\ outcome' := 1

(*
  @type: (() => Bool);
*)
AdminsSubsetMembers == admins \subseteq members

(*
  @type: (() => Bool);
*)
EpochMonotonic == epoch >= parentEpoch /\ parentEpoch >= 0

(*
  @type: (() => Bool);
*)
AuthorizedMutation ==
  lastAction /= 0 /\ lastAction /= 7 => lastActorWasAdminAtParent

(*
  @type: (() => Bool);
*)
NoTerminalMutation == terminal => epoch = terminalEpoch

(*
  @type: (() => Bool);
*)
NoNonAdminMembershipMutation == lastAction = 7 => outcome = 2

(*
  @type: (() => Bool);
*)
init ==
  epoch = 0
    /\ parentEpoch = 0
    /\ members = {1}
    /\ admins = {1}
    /\ terminal = FALSE
    /\ terminalEpoch = -1
    /\ lastActor = 0
    /\ lastActorWasAdminAtParent = FALSE
    /\ lastAction = 0
    /\ outcome = 0

(*
  @type: (() => Bool);
*)
step ==
  adminAdd
    \/ nonAdminAddRejected
    \/ adminGrant
    \/ nonAdminGrantRejected
    \/ adminRemove
    \/ memberSelfRemove
    \/ adminDisband
    \/ terminalActionRejected
    \/ adminRevoke

(*
  @type: (() => Bool);
*)
AllInvariants ==
  AdminsSubsetMembers
    /\ EpochMonotonic
    /\ AuthorizedMutation
    /\ NoTerminalMutation
    /\ NoNonAdminMembershipMutation

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
