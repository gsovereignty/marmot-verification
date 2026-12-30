------------------------------- MODULE identity -------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  proofAccount

VARIABLE
  (*
    @type: Int;
  *)
  proofLeafKey

VARIABLE
  (*
    @type: Bool;
  *)
  leafAccepted

VARIABLE
  (*
    @type: Int;
  *)
  senderAccount

VARIABLE
  (*
    @type: Int;
  *)
  senderLeafKey

VARIABLE
  (*
    @type: Int;
  *)
  leafAccount

VARIABLE
  (*
    @type: Bool;
  *)
  senderAuthenticated

VARIABLE
  (*
    @type: Bool;
  *)
  messageAccepted

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Int;
  *)
  leafKey

VARIABLE
  (*
    @type: Bool;
  *)
  proofPresent

VARIABLE
  (*
    @type: Bool;
  *)
  proofValid

(*
  @type: (() => Bool);
*)
acceptValidLeaf ==
  proofPresent
    /\ proofValid
    /\ proofAccount = leafAccount
    /\ proofLeafKey = leafKey
    /\ ~leafAccepted
    /\ leafAccepted' := TRUE
    /\ outcome' := 1
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated
    /\ messageAccepted' := messageAccepted

(*
  @type: (() => Bool);
*)
rejectMismatchedLeafProof ==
  (((~proofPresent \/ ~proofValid) \/ proofAccount /= leafAccount)
      \/ proofLeafKey /= leafKey)
    /\ ~leafAccepted
    /\ leafAccepted' := leafAccepted
    /\ outcome' := 2
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated
    /\ messageAccepted' := messageAccepted

(*
  @type: (() => Bool);
*)
acceptAuthenticatedMessage ==
  leafAccepted
    /\ ~messageAccepted
    /\ senderAuthenticated
    /\ senderAccount = leafAccount
    /\ senderLeafKey = leafKey
    /\ messageAccepted' := TRUE
    /\ outcome' := 3
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ leafAccepted' := leafAccepted
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated

(*
  @type: (() => Bool);
*)
rejectForgedSender ==
  ~(((leafAccepted /\ senderAuthenticated) /\ senderAccount = leafAccount)
      /\ senderLeafKey = leafKey)
    /\ ~messageAccepted
    /\ messageAccepted' := messageAccepted
    /\ outcome' := 4
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ leafAccepted' := leafAccepted
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated

(*
  @type: (() => Bool);
*)
setBadProof ==
  ~leafAccepted
    /\ proofValid' := FALSE
    /\ leafAccepted' := leafAccepted
    /\ messageAccepted' := messageAccepted
    /\ outcome' := 0
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated

(*
  @type: (() => Bool);
*)
setWrongProofKey ==
  ~leafAccepted
    /\ proofLeafKey' := 11
    /\ leafAccepted' := leafAccepted
    /\ messageAccepted' := messageAccepted
    /\ outcome' := 0
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ senderAccount' := senderAccount
    /\ senderLeafKey' := senderLeafKey
    /\ senderAuthenticated' := senderAuthenticated

(*
  @type: (() => Bool);
*)
setForgedSender ==
  ~messageAccepted
    /\ senderLeafKey' := 12
    /\ leafAccepted' := leafAccepted
    /\ messageAccepted' := messageAccepted
    /\ outcome' := 0
    /\ leafAccount' := leafAccount
    /\ leafKey' := leafKey
    /\ proofPresent' := proofPresent
    /\ proofValid' := proofValid
    /\ proofAccount' := proofAccount
    /\ proofLeafKey' := proofLeafKey
    /\ senderAccount' := senderAccount
    /\ senderAuthenticated' := senderAuthenticated

(*
  @type: (() => Bool);
*)
AcceptedLeafIsBound ==
  leafAccepted
    => ((proofPresent /\ proofValid) /\ proofAccount = leafAccount)
      /\ proofLeafKey = leafKey

(*
  @type: (() => Bool);
*)
AcceptedMessageHasAuthenticatedSender ==
  messageAccepted
    => ((leafAccepted /\ senderAuthenticated) /\ senderAccount = leafAccount)
      /\ senderLeafKey = leafKey

(*
  @type: (() => Bool);
*)
NoMessageWithoutLeaf == messageAccepted => leafAccepted

(*
  @type: (() => Bool);
*)
init ==
  leafAccount = 1
    /\ leafKey = 10
    /\ proofPresent = TRUE
    /\ proofValid = TRUE
    /\ proofAccount = 1
    /\ proofLeafKey = 10
    /\ leafAccepted = FALSE
    /\ senderAccount = 1
    /\ senderLeafKey = 10
    /\ senderAuthenticated = TRUE
    /\ messageAccepted = FALSE
    /\ outcome = 0

(*
  @type: (() => Bool);
*)
step ==
  acceptValidLeaf
    \/ rejectMismatchedLeafProof
    \/ acceptAuthenticatedMessage
    \/ rejectForgedSender
    \/ setBadProof
    \/ setWrongProofKey
    \/ setForgedSender

(*
  @type: (() => Bool);
*)
AllInvariants ==
  AcceptedLeafIsBound
    /\ AcceptedMessageHasAuthenticatedSender
    /\ NoMessageWithoutLeaf

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
