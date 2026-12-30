-------------------------------- MODULE reinit --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

VARIABLE
  (*
    @type: Bool;
  *)
  isPrimaryCreator

VARIABLE
  (*
    @type: Bool;
  *)
  creatorBound

VARIABLE
  (*
    @type: Bool;
  *)
  reinitializingGate

VARIABLE
  (*
    @type: Bool;
  *)
  oldTerminal

VARIABLE
  (*
    @type: Bool;
  *)
  gnewInstalled

VARIABLE
  (*
    @type: Int;
  *)
  phase

VARIABLE
  (*
    @type: Int;
  *)
  pskState

VARIABLE
  (*
    @type: Int;
  *)
  unusedOffers

VARIABLE
  (*
    @type: Bool;
  *)
  stagedOffersValid

VARIABLE
  (*
    @type: Set(Int);
  *)
  acceptedWelcomes

VARIABLE
  (*
    @type: Int;
  *)
  welcomeInstallCount

VARIABLE
  (*
    @type: Int;
  *)
  outcome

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
  oldSuite

VARIABLE
  (*
    @type: Int;
  *)
  newSuite

VARIABLE
  (*
    @type: Bool;
  *)
  deviceGroup

(*
  @type: (() => Bool);
*)
initiateReinit ==
  phase = 0
    /\ ~deviceGroup
    /\ ~oldTerminal
    /\ isPrimaryCreator
    /\ ((oldSuite = classical \/ newSuite = oldSuite) \/ newSuite >= oldSuite)
    /\ newSuite /= oldSuite
    /\ phase' := 1
    /\ creatorBound' := TRUE
    /\ reinitializingGate' := TRUE
    /\ oldTerminal' := oldTerminal
    /\ gnewInstalled' := gnewInstalled
    /\ pskState' := 1
    /\ unusedOffers' := 2
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 1
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
rejectDeviceGroupReinit ==
  phase = 0
    /\ deviceGroup
    /\ phase' := 0
    /\ creatorBound' := creatorBound
    /\ reinitializingGate' := reinitializingGate
    /\ oldTerminal' := oldTerminal
    /\ gnewInstalled' := gnewInstalled
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 2
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
rejectDowngrade ==
  phase = 0
    /\ ~deviceGroup
    /\ oldSuite = pq
    /\ newSuite = classical
    /\ phase' := 0
    /\ creatorBound' := creatorBound
    /\ reinitializingGate' := reinitializingGate
    /\ oldTerminal' := oldTerminal
    /\ gnewInstalled' := gnewInstalled
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 3
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
selectReinit ==
  phase = 1
    /\ creatorBound
    /\ reinitializingGate
    /\ phase' := 2
    /\ reinitializingGate' := FALSE
    /\ oldTerminal' := TRUE
    /\ gnewInstalled' := FALSE
    /\ pskState' := 1
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 4
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ unusedOffers' := unusedOffers
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
installGnew ==
  phase = 2
    /\ isPrimaryCreator
    /\ stagedOffersValid
    /\ phase' := 3
    /\ gnewInstalled' := TRUE
    /\ oldTerminal' := TRUE
    /\ pskState' := 2
    /\ unusedOffers' := 0
    /\ reinitializingGate' := FALSE
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 5
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
abortLapsedOffer ==
  phase = 2
    /\ isPrimaryCreator
    /\ ~stagedOffersValid
    /\ phase' := 4
    /\ gnewInstalled' := FALSE
    /\ oldTerminal' := TRUE
    /\ pskState' := 2
    /\ unusedOffers' := 0
    /\ reinitializingGate' := FALSE
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ outcome' := 6
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
acceptReinitWelcome1 ==
  phase >= 2
    /\ ~(1 \in acceptedWelcomes)
    /\ acceptedWelcomes' := acceptedWelcomes \union {1}
    /\ welcomeInstallCount' := welcomeInstallCount + 1
    /\ outcome' := 7
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
duplicateReinitWelcome1 ==
  1 \in acceptedWelcomes
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ outcome' := 8
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
configureDeviceGroup ==
  phase = 0
    /\ ~deviceGroup
    /\ deviceGroup' := TRUE
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ outcome' := 0
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
configureDowngrade ==
  phase = 0
    /\ ~deviceGroup
    /\ oldSuite = classical
    /\ oldSuite' := pq
    /\ newSuite' := classical
    /\ deviceGroup' := deviceGroup
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ outcome' := 0
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
lapseStagedOffer ==
  phase = 2
    /\ stagedOffersValid
    /\ stagedOffersValid' := FALSE
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ outcome' := 0
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound

(*
  @type: (() => Bool);
*)
restart ==
  outcome' := 0
    /\ phase' := phase
    /\ gnewInstalled' := gnewInstalled
    /\ oldTerminal' := oldTerminal
    /\ pskState' := pskState
    /\ unusedOffers' := unusedOffers
    /\ reinitializingGate' := reinitializingGate
    /\ acceptedWelcomes' := acceptedWelcomes
    /\ welcomeInstallCount' := welcomeInstallCount
    /\ oldSuite' := oldSuite
    /\ newSuite' := newSuite
    /\ deviceGroup' := deviceGroup
    /\ isPrimaryCreator' := isPrimaryCreator
    /\ creatorBound' := creatorBound
    /\ stagedOffersValid' := stagedOffersValid

(*
  @type: (() => Bool);
*)
NoReinitForDeviceGroup == deviceGroup => phase = 0

(*
  @type: (() => Bool);
*)
NoDowngradeAccepted ==
  phase >= 2 => oldSuite = classical \/ newSuite >= oldSuite

(*
  @type: (() => Bool);
*)
CreatorBoundForReinit == phase >= 2 => creatorBound

(*
  @type: (() => Bool);
*)
OldTerminalAfterSelection == phase >= 2 => oldTerminal

(*
  @type: (() => Bool);
*)
GnewImpliesPskErased ==
  gnewInstalled => (pskState = 2 /\ phase = 3) /\ unusedOffers = 0

(*
  @type: (() => Bool);
*)
AbortHasNoPartialGnew == phase = 4 => ~gnewInstalled /\ pskState = 2

(*
  @type: (() => Bool);
*)
AcceptedWelcomeDedup == welcomeInstallCount = Cardinality(acceptedWelcomes)

(*
  @type: (() => Bool);
*)
GateOnlyBeforeSelection == reinitializingGate => phase = 1

(*
  @type: (() => Bool);
*)
init ==
  phase = 0
    /\ oldSuite = classical
    /\ newSuite = pq
    /\ deviceGroup = FALSE
    /\ isPrimaryCreator = TRUE
    /\ creatorBound = FALSE
    /\ reinitializingGate = FALSE
    /\ oldTerminal = FALSE
    /\ gnewInstalled = FALSE
    /\ pskState = 0
    /\ unusedOffers = 0
    /\ stagedOffersValid = TRUE
    /\ acceptedWelcomes = {}
    /\ welcomeInstallCount = 0
    /\ outcome = 0

(*
  @type: (() => Bool);
*)
step ==
  initiateReinit
    \/ rejectDeviceGroupReinit
    \/ rejectDowngrade
    \/ selectReinit
    \/ installGnew
    \/ abortLapsedOffer
    \/ acceptReinitWelcome1
    \/ duplicateReinitWelcome1
    \/ restart
    \/ configureDeviceGroup
    \/ configureDowngrade
    \/ lapseStagedOffer

(*
  @type: (() => Bool);
*)
AllInvariants ==
  NoReinitForDeviceGroup
    /\ NoDowngradeAccepted
    /\ CreatorBoundForReinit
    /\ OldTerminalAfterSelection
    /\ GnewImpliesPskErased
    /\ AbortHasNoPartialGnew
    /\ AcceptedWelcomeDedup
    /\ GateOnlyBeforeSelection

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
