-- Lean 4.33.1 unbounded proof module for retained-history event-template properties.
-- Models the five event-template inputs/records of protocol/retained_history.qnt
-- (retained-history.md L14-L98). Standard Lean kernel only; no Mathlib, no sorry/admit.
import RetainedSafety

-- ---------------------------------------------------------------- store events
structure StoreInput where
  canonicalTip : Nat
  forkEpoch : Nat
  retainedAnchor : Nat
  needsReplayInsideHorizon : Bool
  stateRetainedChoice : Bool
  deriving DecidableEq, Repr

structure StoreEvent where
  input : StoreInput
  withinHorizon : Bool
  needed : Bool
  retainedEnough : Bool
  replayable : Bool
  deriving DecidableEq, Repr

def storeWithinHorizon (x : StoreInput) : Bool :=
  decide (x.canonicalTip - x.forkEpoch <= maxRewind) &&
    decide (x.forkEpoch >= x.retainedAnchor)

def storeNeedsRetention (x : StoreInput) : Bool :=
  x.needsReplayInsideHorizon && storeWithinHorizon x

def storeRetainedEnough (x : StoreInput) : Bool :=
  if storeNeedsRetention x = true then true else x.stateRetainedChoice

def mkStoreEvent (x : StoreInput) : StoreEvent :=
  { input := x, withinHorizon := storeWithinHorizon x,
    needed := storeNeedsRetention x,
    retainedEnough := storeRetainedEnough x,
    replayable := storeRetainedEnough x }

def PStoreEvent (e : StoreEvent) : Prop :=
  let x := e.input
  let within := storeWithinHorizon x
  let needed := storeNeedsRetention x
  e.withinHorizon = within ∧
  e.needed = needed ∧
  (e.needed = true -> e.retainedEnough = true) ∧
  (e.needed = true -> e.replayable = true) ∧
  e.retainedEnough = (if needed = true then true else x.stateRetainedChoice) ∧
  e.replayable = e.retainedEnough

inductive StoreHistReach : List StoreEvent -> Prop
  | nil : StoreHistReach []
  | snoc {l x} : StoreHistReach l -> StoreHistReach (l ++ [mkStoreEvent x])

theorem storeEvent_ok (x : StoreInput) : PStoreEvent (mkStoreEvent x) := by
  unfold PStoreEvent mkStoreEvent storeRetainedEnough
  simp_all

-- @property P-RET-STORE-01
-- @assumptions Reached event histories of the StoreEvent constructor slice of protocol/retained_history.qnt (retained-history.md L14, L91-L92; convergence.md L212-L226); pinned max_rewind_commits = 5; unbounded event list; no storage implementation or cryptographic-erasure claim.
theorem P_RET_STORE_01 (l : List StoreEvent) (h : StoreHistReach l) :
    ∀ e, e ∈ l -> PStoreEvent e := by
  induction h with
  | nil => intro e he; cases he
  | snoc hl ih =>
      intro e he
      rw [List.mem_append] at he
      rcases he with he | he
      · exact ih e he
      · simp at he
        subst he
        exact storeEvent_ok _

-- ------------------------------------------------------------- material events
structure MaterialInput where
  materialKind : String
  functionRemaining : Bool
  owningUseInWindow : Bool
  derivedFromMlsStateAvailable : Bool
  neededNow : Bool
  snapshotContainsMaterial : Bool
  availableChoice : Bool
  deriving DecidableEq, Repr

structure MaterialEvent where
  input : MaterialInput
  retentionPermitted : Bool
  availableToProcessing : Bool
  releaseRequired : Bool
  deriving DecidableEq, Repr

def materialUsable (x : MaterialInput) : Bool :=
  if x.materialKind = "exporter_stored" then x.owningUseInWindow
  else if x.materialKind = "exporter_derived_on_demand" then
    x.derivedFromMlsStateAvailable && x.neededNow
  else x.functionRemaining

def materialAvailable (x : MaterialInput) : Bool :=
  x.availableChoice && materialUsable x

def mkMaterialEvent (x : MaterialInput) : MaterialEvent :=
  { input := x,
    retentionPermitted := materialUsable x,
    availableToProcessing := materialAvailable x,
    releaseRequired := !materialUsable x }

def PMaterialEvent (e : MaterialEvent) : Prop :=
  let x := e.input
  let usable := materialUsable x
  e.retentionPermitted = usable ∧
  (e.availableToProcessing = true -> e.retentionPermitted = true) ∧
  e.availableToProcessing = (x.availableChoice && usable) ∧
  e.releaseRequired = !usable ∧
  (x.snapshotContainsMaterial = true ∧ usable = false -> e.availableToProcessing = false) ∧
  (usable = false -> e.releaseRequired = true)

inductive MaterialHistReach : List MaterialEvent -> Prop
  | nil : MaterialHistReach []
  | snoc {l x} : MaterialHistReach l -> MaterialHistReach (l ++ [mkMaterialEvent x])

theorem materialEvent_ok (x : MaterialInput) : PMaterialEvent (mkMaterialEvent x) := by
  unfold PMaterialEvent mkMaterialEvent materialAvailable
  simp_all

-- @property P-RET-MATERIAL-01
-- @assumptions Reached event histories of the MaterialEvent constructor slice of protocol/retained_history.qnt (retained-history.md L37, L43-L44); material availability and function-remaining rules of the retained cryptographic-material table; unbounded event list; no cryptographic-erasure claim.
theorem P_RET_MATERIAL_01 (l : List MaterialEvent) (h : MaterialHistReach l) :
    ∀ e, e ∈ l -> PMaterialEvent e := by
  induction h with
  | nil => intro e he; cases he
  | snoc hl ih =>
      intro e he
      rw [List.mem_append] at he
      rcases he with he | he
      · exact ih e he
      · simp at he
        subst he
        exact materialEvent_ok _

-- ---------------------------------------------------------- late replay events
structure LateReplayInput where
  sourceEpoch : Nat
  retainedAnchor : Nat
  replayChoice : Bool
  deriving DecidableEq, Repr

structure LateReplayEvent where
  input : LateReplayInput
  sourceAtOrAfterAnchor : Bool
  replayPermitted : Bool
  deriving DecidableEq, Repr

def lateReplayEligible (x : LateReplayInput) : Bool :=
  decide (x.sourceEpoch >= x.retainedAnchor)

def lateReplayPermitted (x : LateReplayInput) : Bool :=
  x.replayChoice && lateReplayEligible x

def mkLateReplayEvent (x : LateReplayInput) : LateReplayEvent :=
  { input := x, sourceAtOrAfterAnchor := lateReplayEligible x,
    replayPermitted := lateReplayPermitted x }

def PLateReplayEvent (e : LateReplayEvent) : Prop :=
  let x := e.input
  let eligible := lateReplayEligible x
  e.sourceAtOrAfterAnchor = eligible ∧
  (e.replayPermitted = true -> e.sourceAtOrAfterAnchor = true) ∧
  (e.replayPermitted = true -> x.replayChoice = true) ∧
  (eligible = false -> e.replayPermitted = false) ∧
  (eligible = true ∧ x.replayChoice = true -> e.replayPermitted = true)

inductive LateReplayHistReach : List LateReplayEvent -> Prop
  | nil : LateReplayHistReach []
  | snoc {l x} : LateReplayHistReach l -> LateReplayHistReach (l ++ [mkLateReplayEvent x])

theorem lateReplayEvent_ok (x : LateReplayInput) : PLateReplayEvent (mkLateReplayEvent x) := by
  unfold PLateReplayEvent mkLateReplayEvent lateReplayPermitted
  simp_all

-- @property P-RET-LATE-01
-- @assumptions Reached event histories of the LateReplayEvent constructor slice of protocol/retained_history.qnt (retained-history.md L52, L55-L56); pinned max_rewind_commits = 5; unbounded source epochs; no transport replay claim.
theorem P_RET_LATE_01 (l : List LateReplayEvent) (h : LateReplayHistReach l) :
    ∀ e, e ∈ l -> PLateReplayEvent e := by
  induction h with
  | nil => intro e he; cases he
  | snoc hl ih =>
      intro e he
      rw [List.mem_append] at he
      rcases he with he | he
      · exact ih e he
      · simp at he
        subst he
        exact lateReplayEvent_ok _

-- --------------------------------------------------------------- future events
structure FutureInput where
  messageEpoch : Nat
  canonicalTip : Nat
  selectedBranchDecrypts : Bool
  expired : Bool
  deliverChoice : Bool
  deriving DecidableEq, Repr

structure FutureEvent where
  input : FutureInput
  isFutureEpoch : Bool
  deferred : Bool
  delivered : Bool
  expired : Bool
  deriving DecidableEq, Repr

def futureIsFuture (x : FutureInput) : Bool :=
  decide (x.messageEpoch > x.canonicalTip)

def futureDeferred (x : FutureInput) : Bool :=
  futureIsFuture x && !x.selectedBranchDecrypts && !x.expired

def futureDelivered (x : FutureInput) : Bool :=
  x.deliverChoice && !x.expired &&
    (!futureIsFuture x || x.selectedBranchDecrypts)

def mkFutureEvent (x : FutureInput) : FutureEvent :=
  { input := x, isFutureEpoch := futureIsFuture x,
    deferred := futureDeferred x, delivered := futureDelivered x,
    expired := x.expired }

def PFutureEvent (e : FutureEvent) : Prop :=
  let x := e.input
  let future := futureIsFuture x
  let deferred := futureDeferred x
  e.isFutureEpoch = future ∧
  e.deferred = deferred ∧
  (e.deferred = true -> e.isFutureEpoch = true) ∧
  (e.deferred = true -> e.delivered = false) ∧
  (e.delivered = true -> x.expired = false) ∧
  (e.delivered = true -> (e.isFutureEpoch = false ∨ x.selectedBranchDecrypts = true)) ∧
  (e.isFutureEpoch = true ∧ x.selectedBranchDecrypts = false ∧ x.expired = false ->
    e.delivered = false) ∧
  e.expired = x.expired

inductive FutureHistReach : List FutureEvent -> Prop
  | nil : FutureHistReach []
  | snoc {l x} : FutureHistReach l -> FutureHistReach (l ++ [mkFutureEvent x])

theorem futureEvent_ok (x : FutureInput) : PFutureEvent (mkFutureEvent x) := by
  unfold PFutureEvent mkFutureEvent futureDeferred futureDelivered
  simp_all

-- @property P-RET-FUTURE-01
-- @assumptions Reached event histories of the FutureEvent constructor slice of protocol/retained_history.qnt (retained-history.md L79, L81-L82); pinned app_payload_past_epoch_limit = 5; unbounded message epochs; no transport-delay claim.
theorem P_RET_FUTURE_01 (l : List FutureEvent) (h : FutureHistReach l) :
    ∀ e, e ∈ l -> PFutureEvent e := by
  induction h with
  | nil => intro e he; cases he
  | snoc hl ih =>
      intro e he
      rw [List.mem_append] at he
      rcases he with he | he
      · exact ih e he
      · simp at he
        subst he
        exact futureEvent_ok _

-- ---------------------------------------------------------------- prune events
structure PruneInput where
  settledSelectedBranch : Bool
  stateOlderThanHorizon : Bool
  neededForActiveState : Bool
  activeLifecycle : Nat
  pruneChoice : Bool
  cryptoReleaseChoice : Bool
  releaseConditionReached : Bool
  deriving DecidableEq, Repr

structure PruneEvent where
  input : PruneInput
  eligibleForPruning : Bool
  blockedByActiveState : Bool
  pruned : Bool
  cryptoReleased : Bool
  deriving DecidableEq, Repr

def pruneActiveLifecycle (x : PruneInput) : Bool :=
  decide (x.activeLifecycle = 1) || decide (x.activeLifecycle = 2) ||
    decide (x.activeLifecycle = 3) || decide (x.activeLifecycle = 4)

def pruneBlocked (x : PruneInput) : Bool :=
  x.neededForActiveState || pruneActiveLifecycle x

def pruneEligible (x : PruneInput) : Bool :=
  x.settledSelectedBranch && x.stateOlderThanHorizon && !pruneBlocked x

def pruneApplied (x : PruneInput) : Bool :=
  x.pruneChoice && pruneEligible x

def pruneCryptoReleased (x : PruneInput) : Bool :=
  if pruneApplied x = true && x.releaseConditionReached = true then true
  else x.cryptoReleaseChoice

def mkPruneEvent (x : PruneInput) : PruneEvent :=
  { input := x, eligibleForPruning := pruneEligible x,
    blockedByActiveState := pruneBlocked x,
    pruned := pruneApplied x,
    cryptoReleased := pruneCryptoReleased x }

def PPruneEvent (e : PruneEvent) : Prop :=
  let x := e.input
  let active := pruneActiveLifecycle x
  let blocked := x.neededForActiveState || active
  let eligible := x.settledSelectedBranch && x.stateOlderThanHorizon && !blocked
  e.eligibleForPruning = eligible ∧
  e.blockedByActiveState = blocked ∧
  e.pruned = (x.pruneChoice && eligible) ∧
  (e.pruned = true -> x.settledSelectedBranch = true) ∧
  (e.pruned = true -> x.stateOlderThanHorizon = true) ∧
  (e.pruned = true -> e.blockedByActiveState = false) ∧
  (e.blockedByActiveState = true ∧ x.pruneChoice = true -> e.pruned = false) ∧
  (e.pruned = true ∧ x.releaseConditionReached = true -> e.cryptoReleased = true) ∧
  (e.pruned = false -> e.cryptoReleased = x.cryptoReleaseChoice) ∧
  (e.pruned = true ∧ x.releaseConditionReached = false ->
    e.cryptoReleased = x.cryptoReleaseChoice)

inductive PruneHistReach : List PruneEvent -> Prop
  | nil : PruneHistReach []
  | snoc {l x} : PruneHistReach l -> PruneHistReach (l ++ [mkPruneEvent x])

theorem pruneEvent_ok (x : PruneInput) : PPruneEvent (mkPruneEvent x) := by
  cases x with
  | mk settled older needed alc choice cryptoChoice reached =>
    simp only [PPruneEvent, mkPruneEvent, pruneEligible, pruneBlocked, pruneApplied,
      pruneCryptoReleased, pruneActiveLifecycle]
    by_cases h1 : alc = 1 <;> by_cases h2 : alc = 2 <;>
      by_cases h3 : alc = 3 <;> by_cases h4 : alc = 4 <;>
      cases settled <;> cases older <;> cases needed <;> cases choice <;>
      cases reached <;> cases cryptoChoice <;> simp_all

-- @property P-RET-PRUNE-01
-- @assumptions Reached event histories of the PruneEvent constructor slice of protocol/retained_history.qnt (retained-history.md L91-L92, L94-L95, L97-L98); pinned max_rewind_commits = 5; active-lifecycle codes 1-4; unbounded event list; no storage or cryptographic-erasure claim.
theorem P_RET_PRUNE_01 (l : List PruneEvent) (h : PruneHistReach l) :
    ∀ e, e ∈ l -> PPruneEvent e := by
  induction h with
  | nil => intro e he; cases he
  | snoc hl ih =>
      intro e he
      rw [List.mem_append] at he
      rcases he with he | he
      · exact ih e he
      · simp at he
        subst he
        exact pruneEvent_ok _
