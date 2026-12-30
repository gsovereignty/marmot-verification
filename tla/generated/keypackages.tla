------------------------------ MODULE keypackages ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Int;
  *)
  slotCiphersuite

VARIABLE
  (*
    @type: Int;
  *)
  slotKind

VARIABLE
  (*
    @type: Bool;
  *)
  proofValid

VARIABLE
  (*
    @type: Bool;
  *)
  capsAdvertised

VARIABLE
  (*
    @type: Bool;
  *)
  componentSupported

VARIABLE
  (*
    @type: Int;
  *)
  owner

VARIABLE
  (*
    @type: Bool;
  *)
  lastResort

VARIABLE
  (*
    @type: Bool;
  *)
  lastResortEntry

VARIABLE
  (*
    @type: Bool;
  *)
  published

VARIABLE
  (*
    @type: Bool;
  *)
  superseded

VARIABLE
  (*
    @type: Bool;
  *)
  consumed

VARIABLE
  (*
    @type: Int;
  *)
  consumeCount

VARIABLE
  (*
    @type: Int;
  *)
  publishCount

VARIABLE
  (*
    @type: Bool;
  *)
  privatePublished

VARIABLE
  (*
    @type: Int;
  *)
  publishedCiphersuite

VARIABLE
  (*
    @type: Int;
  *)
  outcome

VARIABLE
  (*
    @type: Int;
  *)
  device

(*
  @type: (() => Int);
*)
classical == 1

(*
  @type: (() => Int);
*)
pq == 32

VARIABLE
  (*
    @type: Int;
  *)
  slotOwner

VARIABLE
  (*
    @type: Int;
  *)
  ciphersuite

(*
  @type: (() => Bool);
*)
init ==
  owner = 1
    /\ device = 1
    /\ slotOwner = 1
    /\ ciphersuite = classical
    /\ slotCiphersuite = classical
    /\ slotKind = 1
    /\ proofValid = TRUE
    /\ capsAdvertised = TRUE
    /\ componentSupported = TRUE
    /\ lastResort = FALSE
    /\ lastResortEntry = FALSE
    /\ published = FALSE
    /\ superseded = FALSE
    /\ consumed = FALSE
    /\ consumeCount = 0
    /\ publishCount = 0
    /\ privatePublished = FALSE
    /\ publishedCiphersuite = 0
    /\ outcome = 0

(*
  @type: (() => Bool);
*)
publishValid ==
  ~published
    /\ publishCount < 2
    /\ slotOwner = owner
    /\ slotOwner = device
    /\ proofValid
    /\ capsAdvertised
    /\ componentSupported
    /\ lastResort = lastResortEntry
    /\ ~privatePublished
    /\ (((slotKind = 1 /\ slotCiphersuite = classical)
        /\ ciphersuite = classical)
      \/ ((slotKind = 2 /\ ciphersuite /= classical)
        /\ slotCiphersuite = ciphersuite))
    /\ published' := TRUE
    /\ publishedCiphersuite' := ciphersuite
    /\ consumed' := FALSE
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount + 1
    /\ superseded' := FALSE
    /\ outcome' := 1
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
rejectInvalidPublication ==
  ~published
    /\ ~((((((slotOwner = owner /\ proofValid) /\ capsAdvertised)
            /\ componentSupported)
          /\ lastResort = lastResortEntry)
        /\ ~privatePublished)
      /\ (((slotKind = 1 /\ slotCiphersuite = classical)
          /\ ciphersuite = classical)
        \/ ((slotKind = 2 /\ ciphersuite /= classical)
          /\ slotCiphersuite = ciphersuite)))
    /\ published' := published
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ outcome' := 2
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
consume ==
  published
    /\ consumeCount < 2
    /\ ~consumed
    /\ outcome' := 3
    /\ consumed' := TRUE
    /\ consumeCount' := consumeCount + 1
    /\ publishCount' := publishCount
    /\ published' := FALSE
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
rejectReuse ==
  consumed
    /\ outcome' := 4
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ published' := published
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
refreshReplacement ==
  published
    /\ superseded' := TRUE
    /\ published' := TRUE
    /\ publishedCiphersuite' := ciphersuite
    /\ outcome' := 5
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
acceptSuperseded ==
  superseded
    /\ outcome' := 6
    /\ published' := published
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished

(*
  @type: (() => Bool);
*)
setUnsupported ==
  ~published
    /\ componentSupported' := FALSE
    /\ published' := published
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ owner' := owner
    /\ device' := device
    /\ slotOwner' := slotOwner
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished
    /\ outcome' := 0

(*
  @type: (() => Bool);
*)
setWrongOwner ==
  ~published
    /\ slotOwner' := 2
    /\ published' := published
    /\ publishedCiphersuite' := publishedCiphersuite
    /\ owner' := owner
    /\ device' := device
    /\ ciphersuite' := ciphersuite
    /\ slotCiphersuite' := slotCiphersuite
    /\ slotKind' := slotKind
    /\ proofValid' := proofValid
    /\ capsAdvertised' := capsAdvertised
    /\ componentSupported' := componentSupported
    /\ lastResort' := lastResort
    /\ lastResortEntry' := lastResortEntry
    /\ consumed' := consumed
    /\ consumeCount' := consumeCount
    /\ publishCount' := publishCount
    /\ superseded' := superseded
    /\ privatePublished' := privatePublished
    /\ outcome' := 0

(*
  @type: (() => Bool);
*)
PublishedHasValidOwner == published => slotOwner = owner /\ slotOwner = device

(*
  @type: (() => Bool);
*)
PublishedHasProofAndCaps ==
  published => (proofValid /\ capsAdvertised) /\ componentSupported

(*
  @type: (() => Bool);
*)
LastResortMarkerRule == published => lastResort = lastResortEntry

(*
  @type: (() => Bool);
*)
ConsumedAtMostOnce == consumeCount <= publishCount

(*
  @type: (() => Bool);
*)
NoPrivateMaterialPublished == ~privatePublished

(*
  @type: (() => Bool);
*)
SlotSuiteRule == published => publishedCiphersuite = ciphersuite

(*
  @type: (() => Bool);
*)
step ==
  publishValid
    \/ rejectInvalidPublication
    \/ consume
    \/ rejectReuse
    \/ refreshReplacement
    \/ acceptSuperseded
    \/ setUnsupported
    \/ setWrongOwner

(*
  @type: (() => Bool);
*)
AllInvariants ==
  PublishedHasValidOwner
    /\ PublishedHasProofAndCaps
    /\ LastResortMarkerRule
    /\ ConsumedAtMostOnce
    /\ NoPrivateMaterialPublished
    /\ SlotSuiteRule

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
