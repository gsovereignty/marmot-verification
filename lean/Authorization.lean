-- Lean 4.33.1 unbounded proof module for authorization and admin-policy properties.
-- Models protocol/authz.qnt with unbounded commit identifiers, account sets as
-- predicates over String, and applied/pending histories as duplicate-free lists.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

-- ---------------------------------------------------------------- constants
def DisbandComponent : String := "0x800c"
def AccountDevicesComponent : String := "0x800d"
def MaxSafeTimestamp : Nat := 9007199254740991
def DisbandedLifecycle : Nat := 5
def ReinitializedLifecycle : Nat := 6

-- ---------------------------------------------------------------- account sets
def setUnion (a b : String -> Prop) : String -> Prop := fun x => a x ∨ b x
def setExclude (a b : String -> Prop) : String -> Prop := fun x => a x ∧ ¬ b x
def setSingleton (x : String) : String -> Prop := fun y => y = x
def setEmpty : String -> Prop := fun _ => False
def setNonempty (a : String -> Prop) : Prop := ∃ x, a x
def setSubset (a b : String -> Prop) : Prop := ∀ x, a x -> b x
def setEq (a b : String -> Prop) : Prop := ∀ x, a x ↔ b x
def setAtLeastTwo (a : String -> Prop) : Prop :=
  ∃ x y, x ≠ y ∧ a x ∧ a y
def leafAccounts (leaves : Nat -> Option String) : String -> Prop :=
  fun a => ∃ l, leaves l = some a
def leavesOf (leaves : Nat -> Option String) (acct : String) : Nat -> Prop :=
  fun l => leaves l = some acct
def withoutLeaves (leaves : Nat -> Option String) (gone : Nat -> Bool) : Nat -> Option String :=
  fun l => if gone l = true then none else leaves l
def putOpt {α : Type} (f : Nat -> Option α) (k : Nat) (v : α) : Nat -> Option α :=
  fun x => if x = k then some v else f x
def emptyMapLeaves : Nat -> Option String := fun _ => none

-- ---------------------------------------------------------------- model types
inductive Disp where
  | accepted
  | deferred
  | stale
  | authFailed
  | outboundBlocked
  deriving DecidableEq, Repr

structure ACommit where
  id : Nat
  committer : String
  committerLeaf : Nat
  sourceEpoch : Nat
  kind : String
  target : String
  targetLeaf : Nat
  sender : String
  senderLeaf : Nat
  shape : String
  enableComponent : Bool
  lifecycleRequired : Bool
  isLocal : Bool
  policyUpdate : Bool
  resultAdmins : String -> Prop
  parentLeaves : Nat -> Option String
  parentMembers : String -> Prop
  parentAdmins : String -> Prop
  parentRequired : String -> Prop
  parentGate : Bool
  postMembers : String -> Prop
  postAdmins : String -> Prop

structure ProduceInput where
  fieldsExact : Bool
  eventIdExact : Bool
  signatureValid : Bool
  extraTags : Bool
  alternateContent : Bool
  stale : Bool
  deriving DecidableEq, Repr

structure ProduceEvent where
  input : ProduceInput
  accepted : Bool
  deriving DecidableEq, Repr

structure ProofEnvelope where
  signerPubkeyValid : Bool
  createdAt : Nat
  signatureValid : Bool
  boundedTimeRule : Bool
  localClock : Nat
  deriving DecidableEq, Repr

structure ValidateEvent where
  envelope : ProofEnvelope
  accepted : Bool
  deriving DecidableEq, Repr

structure AState where
  leaves : Nat -> Option String
  members : String -> Prop
  admins : String -> Prop
  epoch : Nat
  required : String -> Prop
  everRequiredDisband : Bool
  terminal : Bool
  terminalLifecycle : Nat
  terminalAtEpoch : Nat
  pending : List Nat
  disbandingGate : Bool
  dispositions : Nat -> Option Disp
  commits : Nat -> Option ACommit
  applied : List Nat
  produceEvents : List ProduceEvent
  validateEvents : List ValidateEvent

-- ---------------------------------------------------------------- commit rules
def isPrivileged (kind : String) : Prop :=
  kind = "invite" ∨ kind = "remove" ∨ kind = "grant" ∨ kind = "revoke" ∨
    kind = "enable_disband" ∨ kind = "enable_account_devices" ∨
    kind = "disband" ∨ kind = "reinit"

def isTerminalKind (kind : String) : Bool :=
  decide (kind = "disband") || decide (kind = "reinit")

def resultLeaves (leaves : Nat -> Option String) (c : ACommit) : Nat -> Option String :=
  if c.kind = "invite" then putOpt leaves c.targetLeaf c.target
  else if c.kind = "remove" then
    withoutLeaves leaves (fun l => decide (leaves l = some c.target))
  else if c.kind = "same_account_remove" then
    withoutLeaves leaves (fun l => decide (l = c.targetLeaf))
  else if c.kind = "self_remove" then
    withoutLeaves leaves (fun l => decide (l = c.senderLeaf))
  else if c.kind = "disband" then putOpt emptyMapLeaves c.committerLeaf c.committer
  else leaves

def resultAdmins (s : AState) (c : ACommit) : String -> Prop :=
  if c.policyUpdate = true ∨ c.kind = "disband" then c.resultAdmins
  else if c.kind = "grant" then setUnion s.admins (setSingleton c.target)
  else if c.kind = "revoke" then setExclude s.admins (setSingleton c.target)
  else s.admins

def resultingAdminPolicyOk (s : AState) (c : ACommit) : Prop :=
  setNonempty (resultAdmins s c) ∧
    setSubset (resultAdmins s c) (leafAccounts (resultLeaves s.leaves c))

def validCommit (c : ACommit) (s : AState) : Prop :=
  s.terminal = false ∧
  c.sourceEpoch = s.epoch ∧
  s.leaves c.committerLeaf = some c.committer ∧
  s.members c.committer ∧
  (c.kind = "self_update" ∨ c.kind = "self_remove" ∨
    c.kind = "same_account_remove" ∨ isPrivileged c.kind) ∧
  (c.policyUpdate = true -> s.admins c.committer) ∧
  resultingAdminPolicyOk s c ∧
  (c.kind = "invite" ->
    s.admins c.committer ∧ ¬ s.members c.target ∧ s.leaves c.targetLeaf = none) ∧
  (c.kind = "grant" ->
    s.admins c.committer ∧ s.members c.target ∧ ¬ s.admins c.target) ∧
  (c.kind = "revoke" -> s.admins c.committer ∧ s.admins c.target) ∧
  (c.kind = "remove" ->
    s.admins c.committer ∧ s.members c.target ∧ c.target ≠ c.committer) ∧
  (c.kind = "same_account_remove" ->
    s.required AccountDevicesComponent ∧
    s.leaves c.targetLeaf = some c.committer ∧ c.targetLeaf ≠ c.committerLeaf ∧
    c.target = c.committer) ∧
  (c.kind = "self_remove" ->
    s.leaves c.senderLeaf = some c.sender ∧ c.target = c.sender ∧
    ¬ s.admins c.sender ∧ c.committerLeaf ≠ c.senderLeaf) ∧
  (c.kind = "enable_disband" ->
    s.admins c.committer ∧ c.shape ≠ "standalone" ∧ c.enableComponent = true) ∧
  (c.kind = "enable_account_devices" -> s.admins c.committer) ∧
  (c.kind = "disband" ->
    s.admins c.committer ∧ c.shape = "inline" ∧ c.lifecycleRequired = true ∧
    s.required DisbandComponent ∧ setEq c.resultAdmins (setSingleton c.committer)) ∧
  (c.kind = "reinit" -> s.admins c.committer ∧ c.shape = "inline")

def outboundBlocked (c : ACommit) (s : AState) : Prop :=
  c.isLocal = true ∧ s.disbandingGate = true ∧ c.kind ≠ "disband"

def requiredAfter (s : AState) (c : ACommit) : String -> Prop :=
  if c.kind = "enable_disband" then setUnion s.required (setSingleton DisbandComponent)
  else if c.kind = "enable_account_devices" then
    setUnion s.required (setSingleton AccountDevicesComponent)
  else s.required

def everRequiredAfter (s : AState) (c : ACommit) : Bool :=
  if c.kind = "enable_disband" then true else s.everRequiredDisband

def applyState (s : AState) (c : ACommit) : AState :=
  let nl := resultLeaves s.leaves c
  { s with
      leaves := nl
      members := leafAccounts nl
      admins := resultAdmins s c
      epoch := s.epoch + 1
      required := requiredAfter s c
      everRequiredDisband := everRequiredAfter s c }

open Classical in
noncomputable def commitRecord (s : AState) (c : ACommit) (appliedState : AState) (immediate : Prop) : ACommit :=
  { c with
      parentLeaves := s.leaves
      parentMembers := s.members
      parentAdmins := s.admins
      parentRequired := s.required
      parentGate := s.disbandingGate
      postMembers := if immediate then appliedState.members else setEmpty
      postAdmins := if immediate then appliedState.admins else setEmpty }

open Classical in
noncomputable def attemptState (s : AState) (c : ACommit) : AState :=
  let blocked := outboundBlocked c s
  let ok := ¬ blocked ∧ validCommit c s
  let immediate := ok ∧ isTerminalKind c.kind = false ∧ s.pending = []
  let appliedState := if immediate then applyState s c else s
  let mc := commitRecord s c appliedState immediate
  let disp : Disp :=
    if blocked then .outboundBlocked
    else if immediate then .accepted
    else if ok then .deferred
    else .authFailed
  let gateAfter := if ok ∧ c.isLocal = true ∧ c.kind = "disband" then true else s.disbandingGate
  { appliedState with
      commits := putOpt s.commits c.id mc
      dispositions := putOpt s.dispositions c.id disp
      applied := if immediate then s.applied ++ [c.id] else s.applied
      pending := if ok ∧ ¬ immediate then s.pending ++ [c.id] else s.pending
      disbandingGate := gateAfter }

def resolveState (s : AState) (cid : Nat) (c : ACommit) : AState :=
  let after := applyState s c
  let isTerm := isTerminalKind c.kind
  let dispUpdate : Nat -> Option Disp := fun id =>
    if decide (id ∈ s.pending) = true then
      some (if id = cid then .accepted else .stale)
    else s.dispositions id
  { after with
      terminal := isTerm,
      terminalLifecycle :=
        if c.kind = "disband" then DisbandedLifecycle
        else if c.kind = "reinit" then ReinitializedLifecycle else s.terminalLifecycle,
      terminalAtEpoch := if isTerm = true then s.epoch + 1 else s.terminalAtEpoch,
      pending := [],
      disbandingGate := if c.kind = "disband" then false else s.disbandingGate,
      dispositions := dispUpdate,
      commits := putOpt s.commits cid { c with postMembers := after.members, postAdmins := after.admins },
      applied := s.applied ++ [cid] }

-- ---------------------------------------------------------------- property predicates
def AttemptInputOk (c : ACommit) : Prop :=
  c.policyUpdate = true -> c.kind = "remove"

def SnapEq (s : AState) (c : ACommit) : Prop :=
  (∀ l, c.parentLeaves l = s.leaves l) ∧
  (∀ a, c.parentMembers a ↔ s.members a) ∧
  (∀ a, c.parentAdmins a ↔ s.admins a) ∧
  (∀ r, c.parentRequired r ↔ s.required r)

def validated (s : AState) (cid : Nat) : Prop :=
  s.dispositions cid = some .accepted ∨ s.dispositions cid = some .deferred ∨
    s.dispositions cid = some .stale

def owns (leaves : Nat -> Option String) (leaf : Nat) (acct : String) : Prop :=
  leaves leaf = some acct

def AuthClause (c : ACommit) : Prop :=
  owns c.parentLeaves c.committerLeaf c.committer ∧
  (isPrivileged c.kind -> c.parentAdmins c.committer) ∧
  (c.policyUpdate = true -> c.parentAdmins c.committer) ∧
  (c.kind = "self_remove" ->
    owns c.parentLeaves c.senderLeaf c.sender ∧ c.sender = c.target ∧
      ¬ c.parentAdmins c.sender ∧ c.committerLeaf ≠ c.senderLeaf) ∧
  (c.kind = "invite" ->
    ¬ c.parentMembers c.target ∧ c.parentLeaves c.targetLeaf = none) ∧
  (c.kind = "grant" -> c.parentMembers c.target ∧ ¬ c.parentAdmins c.target) ∧
  (c.kind = "revoke" ->
    c.parentAdmins c.target ∧ setAtLeastTwo c.parentAdmins) ∧
  (c.kind = "remove" -> c.parentMembers c.target ∧ c.target ≠ c.committer) ∧
  (c.kind = "same_account_remove" ->
    c.parentRequired AccountDevicesComponent ∧
      owns c.parentLeaves c.targetLeaf c.committer ∧ c.targetLeaf ≠ c.committerLeaf) ∧
  (c.kind = "enable_disband" ->
    c.shape ≠ "standalone" ∧ c.enableComponent = true) ∧
  (c.kind = "disband" ->
    c.parentRequired DisbandComponent ∧ c.shape = "inline" ∧
      c.lifecycleRequired = true ∧ setEq c.resultAdmins (setSingleton c.committer)) ∧
  (c.kind = "reinit" -> c.shape = "inline")

def AuthzAuthProp (s : AState) : Prop :=
  (∀ cid c, s.commits cid = some c -> validated s cid -> AuthClause c) ∧
  (∀ a b ca cb, a ∈ s.applied -> b ∈ s.applied ->
    s.commits a = some ca -> s.commits b = some cb ->
    ca.sourceEpoch = cb.sourceEpoch -> a = b)

def changesPolicy (c : ACommit) : Prop :=
  c.policyUpdate = true ∨ c.kind = "grant" ∨ c.kind = "revoke" ∨ c.kind = "disband"

def AuthzCoupleProp (s : AState) : Prop :=
  setNonempty s.admins ∧
  setSubset s.admins s.members ∧
  (∀ a, s.members a ↔ ∃ l, s.leaves l = some a) ∧
  (s.everRequiredDisband = true -> s.required DisbandComponent) ∧
  (∀ cid c, cid ∈ s.applied -> s.commits cid = some c ->
    setNonempty c.postAdmins ∧ setSubset c.postAdmins c.postMembers ∧
    (¬ changesPolicy c -> setEq c.postAdmins c.parentAdmins) ∧
    (c.policyUpdate = true -> setEq c.postAdmins c.resultAdmins)) ∧
  (∀ cid c, s.commits cid = some c ->
    (c.kind = "remove" ∧ c.parentAdmins c.target ∧ c.policyUpdate = false) ->
      s.dispositions cid = some .authFailed ∨ s.dispositions cid = some .outboundBlocked)

def AuthzDispProp (s : AState) : Prop :=
  (∀ cid c, s.commits cid = some c ->
    (s.dispositions cid = some .accepted ↔ cid ∈ s.applied)) ∧
  (∀ cid c, s.commits cid = some c ->
    (s.dispositions cid = some .deferred ↔ cid ∈ s.pending)) ∧
  s.applied.length = s.epoch - 1 ∧
  (∀ cid c, cid ∈ s.applied -> s.commits cid = some c -> c.sourceEpoch < s.epoch) ∧
  (∀ cid, (∃ c, s.commits cid = some c) ↔ (∃ d, s.dispositions cid = some d))

def AuthzTerminalProp (s : AState) : Prop :=
  (s.terminal = true ->
    s.pending = [] ∧ s.terminalAtEpoch = s.epoch ∧
    (s.terminalLifecycle = DisbandedLifecycle ∨ s.terminalLifecycle = ReinitializedLifecycle) ∧
    (∀ cid c, s.commits cid = some c -> validated s cid ->
      c.sourceEpoch < s.terminalAtEpoch)) ∧
  ((∃ cid, cid ∈ s.applied ∧ ∃ c, s.commits cid = some c ∧
      (c.kind = "disband" ∨ c.kind = "reinit")) ↔ s.terminal = true) ∧
  ((s.terminal = true ∧ s.terminalLifecycle = DisbandedLifecycle) ->
    ∃ cid, cid ∈ s.applied ∧ ∃ c, s.commits cid = some c ∧ c.kind = "disband" ∧
      c.sourceEpoch = s.epoch - 1 ∧
      (∀ a, s.members a ↔ a = c.committer) ∧
      (∀ l, s.leaves l = if l = c.committerLeaf then some c.committer else none)) ∧
  (∀ cid c, s.commits cid = some c ->
    ((c.isLocal = true ∧ c.parentGate = true ∧ c.kind ≠ "disband") ↔
      s.dispositions cid = some .outboundBlocked))

-- ---------------------------------------------------------------- event constructors
def ProduceAccepted (i : ProduceInput) : Bool :=
  i.fieldsExact && i.eventIdExact && i.signatureValid && !i.extraTags &&
    !i.alternateContent && !i.stale

def mkProduceEvent (i : ProduceInput) : ProduceEvent :=
  { input := i, accepted := ProduceAccepted i }

def ValidateAccepted (e : ProofEnvelope) : Bool :=
  e.signerPubkeyValid && decide (1 ≤ e.createdAt) &&
    decide (e.createdAt ≤ MaxSafeTimestamp) && e.signatureValid

def mkValidateEvent (e : ProofEnvelope) : ValidateEvent :=
  { envelope := e, accepted := ValidateAccepted e }

-- ---------------------------------------------------------------- initial state
def initLeaves : Nat -> Option String := fun l =>
  if l = 0 then some "a0"
  else if l = 1 then some "a1"
  else if l = 2 then some "a2"
  else if l = 3 then some "a2"
  else none

def initState : AState :=
  { leaves := initLeaves
    members := fun a => a = "a0" ∨ a = "a1" ∨ a = "a2"
    admins := fun a => a = "a0" ∨ a = "a1"
    epoch := 1
    required := setEmpty
    everRequiredDisband := false
    terminal := false
    terminalLifecycle := 0
    terminalAtEpoch := 0
    pending := []
    disbandingGate := false
    dispositions := fun _ => none
    commits := fun _ => none
    applied := []
    produceEvents := []
    validateEvents := [] }

-- ---------------------------------------------------------------- invariant
structure AuthInv (s : AState) : Prop where
  auth : AuthzAuthProp s
  couple : AuthzCoupleProp s
  disp : AuthzDispProp s
  terminal : AuthzTerminalProp s
  epochPos : 1 ≤ s.epoch
  appliedNodup : s.applied.Nodup
  pendingNodup : s.pending.Nodup
  appliedExist : ∀ cid, cid ∈ s.applied -> ∃ c, s.commits cid = some c
  pendingExist : ∀ cid, cid ∈ s.pending -> ∃ c, s.commits cid = some c
  pendingValid : ∀ cid, cid ∈ s.pending -> ∀ c, s.commits cid = some c -> validCommit c s
  pendingNotApplied : ∀ cid, cid ∈ s.pending -> cid ∉ s.applied
  pendingSnap : ∀ cid, cid ∈ s.pending -> ∀ c, s.commits cid = some c -> SnapEq s c
  sourceClass : ∀ cid c, s.commits cid = some c -> validated s cid ->
    (s.dispositions cid = some .deferred -> c.sourceEpoch = s.epoch) ∧
    ((s.dispositions cid = some .accepted ∨ s.dispositions cid = some .stale) ->
      c.sourceEpoch < s.epoch)

-- ---------------------------------------------------------------- transition relation
inductive AuthStep : AState -> AState -> Prop where
  | attempt (s : AState) (c : ACommit) :
      AttemptInputOk c -> s.commits c.id = none -> AuthStep s (attemptState s c)
  | resolve (s : AState) (cid : Nat) (c : ACommit) :
      cid ∈ s.pending -> s.terminal = false -> s.commits cid = some c ->
        AuthStep s (resolveState s cid c)
  | produce (s : AState) (i : ProduceInput) :
      AuthStep s { s with produceEvents := s.produceEvents ++ [mkProduceEvent i] }
  | validate (s : AState) (e : ProofEnvelope) :
      AuthStep s { s with validateEvents := s.validateEvents ++ [mkValidateEvent e] }

inductive AuthReach : AState -> Prop where
  | init : AuthReach initState
  | step {s s'} : AuthReach s -> AuthStep s s' -> AuthReach s'
