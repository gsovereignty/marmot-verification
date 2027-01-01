-- SUPERSEDED: not evidence. P-INB-OUTCOME-01 is checked by the Apalache inductive invariant IND_P_INB_OUTCOME_01 of protocol/inbound.qnt (scripts/inductive_checks.py); this file models an older decision-table slice.
-- Lean 4.33.1 unbounded proof module for core inbound outcome safety.
-- Models the event-sourced inbound classification slice of protocol/inbound.qnt:
-- outcome/defer/resource event constructors and the reachability list invariant.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

structure OutcomeInput where
  groupKnown : Bool
  malformed : Bool
  duplicate : Bool
  ownEcho : Bool
  wrongRecipient : Bool
  unsupportedRequiredFeature : Bool
  branchSigOk : Bool
  dispositionChoice : String
  reasonCategory : String
  canonicalChanged : Bool
  payloadAccepted : Bool
  deriving DecidableEq, Repr

structure OutcomeEvent where
  input : OutcomeInput
  category : String
  disposition : String
  preConvergenceRejected : Bool
  stateNotification : Bool
  payloadOutput : Bool
  deriving DecidableEq, Repr

structure DeferInput where
  retained : Bool
  decryptableNow : Bool
  laterContextPossible : Bool
  contextChanged : Bool
  couldChangeResult : Bool
  retryChoice : String
  labelChoice : String
  deriving DecidableEq, Repr

structure DeferEvent where
  input : DeferInput
  labelPermitted : Bool
  category : String
  disposition : String
  recordedDuplicate : Bool
  recordedStale : Bool
  recordedInvalid : Bool
  retryPermitted : Bool
  retried : Bool
  suppressed : Bool
  deriving DecidableEq, Repr

structure ResourceInput where
  boundExceeded : Bool
  choice : String
  anotherDeliveryOpportunity : Bool
  claimSynchronized : Bool
  deriving DecidableEq, Repr

structure ResourceEvent where
  input : ResourceInput
  permitted : Bool
  refused : Bool
  category : String
  disposition : String
  terminalDuplicate : Bool
  rejectedAsInvalid : Bool
  permanentlyUnreadable : Bool
  historySynchronized : Bool
  deriving DecidableEq, Repr

def inbPreCategory (x : OutcomeInput) : String :=
  if x.malformed then "invalid_encoding"
  else if !x.groupKnown then "unknown_group"
  else if x.duplicate then "duplicate"
  else if x.ownEcho then "own_echo"
  else if x.wrongRecipient then "wrong_recipient"
  else if x.unsupportedRequiredFeature then "unsupported_required_feature"
  else if !x.branchSigOk then "invalid_signature"
  else "none"

def inbOutcomeCategory (x : OutcomeInput) : String :=
  let pre := inbPreCategory x
  if pre != "none" then pre
  else if x.dispositionChoice == "stale" || x.dispositionChoice == "deferred" then
    x.reasonCategory
  else "none"

def inbOutcomeDisposition (x : OutcomeInput) : String :=
  if inbPreCategory x == "none" then x.dispositionChoice else "none"

def mkOutcomeEvent (x : OutcomeInput) : OutcomeEvent :=
  let category := inbOutcomeCategory x
  let disposition := inbOutcomeDisposition x
  { input := x,
    category := category,
    disposition := disposition,
    preConvergenceRejected := disposition == "none",
    stateNotification := disposition == "accepted" && x.canonicalChanged,
    payloadOutput := disposition == "accepted" && x.payloadAccepted }

def inbValidDisposition (d : String) : Bool :=
  d == "accepted" || d == "deferred" || d == "stale" || d == "invalidated"

def inbValidCategory (c : String) : Bool :=
  c == "duplicate" || c == "own_echo" || c == "wrong_recipient" ||
  c == "unknown_group" || c == "stale_epoch" || c == "invalid_encoding" ||
  c == "invalid_signature" || c == "unsupported_required_feature" ||
  c == "authorization_failed" || c == "missing_history" ||
  c == "transport_deferred" || c == "resource_refused" || c == "transport_rejected"

def outcomeOkB (e : OutcomeEvent) : Bool :=
  let x := e.input
  let preCat := inbPreCategory x
  (e.category == inbOutcomeCategory x) &&
  (e.disposition == (if preCat == "none" then x.dispositionChoice else "none")) &&
  (e.preConvergenceRejected == (e.disposition == "none")) &&
  (e.stateNotification == (e.disposition == "accepted" && x.canonicalChanged)) &&
  (e.payloadOutput == (e.disposition == "accepted" && x.payloadAccepted)) &&
  ((e.category == "none") || inbValidCategory e.category) &&
  ((!e.preConvergenceRejected) || (e.category != "none" && inbValidCategory e.category && !e.stateNotification && !e.payloadOutput)) &&
  (e.preConvergenceRejected || inbValidDisposition e.disposition) &&
  (((e.disposition != "stale") && (e.disposition != "deferred")) || (e.category != "none" && inbValidCategory e.category)) &&
  ((!x.malformed) || (e.preConvergenceRejected && e.category == "invalid_encoding")) &&
  (x.groupKnown || (e.preConvergenceRejected && e.category == "unknown_group")) &&
  ((!x.duplicate) || (e.preConvergenceRejected && e.category == "duplicate")) &&
  ((!x.ownEcho) || (e.preConvergenceRejected && e.category == "own_echo")) &&
  ((!x.wrongRecipient) || (e.preConvergenceRejected && e.category == "wrong_recipient")) &&
  ((!x.unsupportedRequiredFeature) || (e.preConvergenceRejected && e.category == "unsupported_required_feature")) &&
  (x.branchSigOk || (e.preConvergenceRejected && e.category == "invalid_signature")) &&
  ((e.disposition == "accepted") || !e.payloadOutput) &&
  ((e.disposition != "accepted") ||
    (e.category == "none" && !e.preConvergenceRejected &&
      ((!x.canonicalChanged) || e.stateNotification) &&
      ((!x.payloadAccepted) || e.payloadOutput)))

def outcomeOk (e : OutcomeEvent) : Prop := outcomeOkB e = true

def deferLabelAllowed (x : DeferInput) : Bool :=
  x.labelChoice == "transport_deferred"

def deferRetryAllowed (x : DeferInput) : Bool :=
  if x.retained && x.contextChanged && x.couldChangeResult then
    x.retryChoice == "retry"
  else true

def mkDeferEvent (x : DeferInput) : DeferEvent :=
  let labelOk := deferLabelAllowed x
  let retryOk := deferRetryAllowed x
  { input := x,
    labelPermitted := labelOk,
    category := if labelOk then "transport_deferred" else "none",
    disposition := "none",
    recordedDuplicate := labelOk && x.labelChoice == "duplicate",
    recordedStale := labelOk && x.labelChoice == "stale_epoch",
    recordedInvalid := labelOk && x.labelChoice == "invalid_encoding",
    retryPermitted := retryOk,
    retried := retryOk && x.retryChoice == "retry",
    suppressed := retryOk && x.retryChoice == "suppress" }

def deferCategoryOk (e : DeferEvent) : Prop :=
  e.category = "none" ∨ inbValidCategory e.category = true

def resourceActionAllowed (x : ResourceInput) : Bool :=
  x.choice == "retain" || (x.choice == "refuse" && x.boundExceeded)

def resourceSynchronized (x : ResourceInput) : Bool :=
  x.claimSynchronized && x.anotherDeliveryOpportunity

def mkResourceEvent (x : ResourceInput) : ResourceEvent :=
  let allowed := resourceActionAllowed x
  let refused := allowed && x.choice == "refuse"
  { input := x,
    permitted := allowed,
    refused := refused,
    category := if refused then "resource_refused" else "none",
    disposition := "none",
    terminalDuplicate := allowed && x.choice == "refuse_as_duplicate",
    rejectedAsInvalid := allowed && x.choice == "refuse_as_invalid",
    permanentlyUnreadable := allowed && x.choice == "refuse_permanently_unreadable",
    historySynchronized := refused && resourceSynchronized x }

def resourceCategoryOk (e : ResourceEvent) : Prop :=
  e.category = "none" ∨ inbValidCategory e.category = true

def outcomeChoices : List OutcomeInput := [
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := true, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := true },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "deferred", reasonCategory := "duplicate", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "stale", reasonCategory := "stale_epoch", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "invalidated", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := true, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := true, payloadAccepted := true },
  { groupKnown := false, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := true, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := true, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := false, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := true, ownEcho := false, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := true, wrongRecipient := false, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false },
  { groupKnown := true, malformed := false, duplicate := false, ownEcho := false, wrongRecipient := true, unsupportedRequiredFeature := false, branchSigOk := true, dispositionChoice := "accepted", reasonCategory := "none", canonicalChanged := false, payloadAccepted := false }
]

-- The list above mirrors OutcomeChoices in protocol/inbound.qnt exactly.
def outcomeChoicesOk : Bool :=
  outcomeChoices.all (fun x => outcomeOkB (mkOutcomeEvent x))

theorem outcomeChoicesOk_true : outcomeChoicesOk = true := by decide

theorem all_true_of_mem {α : Type} (p : α -> Bool) :
    (l : List α) -> l.all p = true -> ∀ x ∈ l, p x = true := by
  intro l
  induction l with
  | nil => intro _ x hx; cases hx
  | cons a t ih =>
    intro hall x hx
    simp only [List.all_cons, Bool.and_eq_true] at hall
    simp only [List.mem_cons] at hx
    rcases hx with rfl | hxt
    · exact hall.1
    · exact ih hall.2 x hxt

theorem outcomeChoice_event_ok (x : OutcomeInput) (hx : x ∈ outcomeChoices) :
    outcomeOk (mkOutcomeEvent x) :=
  all_true_of_mem (fun x => outcomeOkB (mkOutcomeEvent x)) outcomeChoices
    outcomeChoicesOk_true x hx

theorem deferCategoryOk_mk (x : DeferInput) : deferCategoryOk (mkDeferEvent x) := by
  unfold deferCategoryOk mkDeferEvent deferLabelAllowed
  by_cases h : x.labelChoice = "transport_deferred"
  · right
    simp [h, inbValidCategory]
  · left
    simp [h]

theorem resourceCategoryOk_mk (x : ResourceInput) : resourceCategoryOk (mkResourceEvent x) := by
  unfold resourceCategoryOk mkResourceEvent inbValidCategory
  by_cases hchoice : x.choice = "refuse"
  · by_cases hb : x.boundExceeded = true
    · right
      simp [resourceActionAllowed, hchoice, hb]
    · left
      simp [resourceActionAllowed, hchoice, hb]
  · left
    simp [resourceActionAllowed, hchoice]

structure InbState where
  outcomeEvents : List OutcomeEvent
  deferEvents : List DeferEvent
  resourceEvents : List ResourceEvent
  deriving DecidableEq, Repr

def InbState.init : InbState := { outcomeEvents := [], deferEvents := [], resourceEvents := [] }

inductive InbStep : InbState -> InbState -> Prop where
  | outcome (s : InbState) (x : OutcomeInput) (hx : x ∈ outcomeChoices) :
      InbStep s { s with outcomeEvents := s.outcomeEvents ++ [mkOutcomeEvent x] }
  | defer (s : InbState) (x : DeferInput) :
      InbStep s { s with deferEvents := s.deferEvents ++ [mkDeferEvent x] }
  | resource (s : InbState) (x : ResourceInput) :
      InbStep s { s with resourceEvents := s.resourceEvents ++ [mkResourceEvent x] }
  | other (s : InbState) : InbStep s s

inductive InbReach : InbState -> Prop where
  | init : InbReach InbState.init
  | step {s s'} : InbReach s -> InbStep s s' -> InbReach s'

def PInbOutcome (s : InbState) : Prop :=
  (∀ e ∈ s.outcomeEvents, outcomeOk e) ∧
  (∀ e ∈ s.deferEvents, deferCategoryOk e) ∧
  (∀ e ∈ s.resourceEvents, resourceCategoryOk e)

structure InbInv (s : InbState) : Prop where
  outcomes : ∀ e ∈ s.outcomeEvents, outcomeOk e
  defers : ∀ e ∈ s.deferEvents, deferCategoryOk e
  resources : ∀ e ∈ s.resourceEvents, resourceCategoryOk e

theorem inbInv_init : InbInv InbState.init := by
  constructor <;> simp [InbState.init]

theorem mem_append_single {α : Type} {l : List α} {a x : α} :
    x ∈ l ++ [a] -> x ∈ l ∨ x = a := by
  intro h
  rw [List.mem_append] at h
  rcases h with h | h
  · left; exact h
  · right
    simp at h
    exact h

theorem inbStep_preserves (s s' : InbState) (hstep : InbStep s s') (hinv : InbInv s) :
    InbInv s' := by
  cases hstep with
  | outcome x hx =>
    refine ⟨?_, hinv.defers, hinv.resources⟩
    intro e he
    rcases mem_append_single he with he' | rfl
    · exact hinv.outcomes e he'
    · exact outcomeChoice_event_ok x hx
  | defer x =>
    refine ⟨hinv.outcomes, ?_, hinv.resources⟩
    intro e he
    rcases mem_append_single he with he' | rfl
    · exact hinv.defers e he'
    · exact deferCategoryOk_mk x
  | resource x =>
    refine ⟨hinv.outcomes, hinv.defers, ?_⟩
    intro e he
    rcases mem_append_single he with he' | rfl
    · exact hinv.resources e he'
    · exact resourceCategoryOk_mk x
  | other => exact hinv

theorem inbReach_inv (s : InbState) (h : InbReach s) : InbInv s := by
  induction h with
  | init => exact inbInv_init
  | step hreach hstep ih => exact inbStep_preserves _ _ hstep ih

-- @property P-INB-OUTCOME-01
-- @assumptions Reached states of the event-sourced inbound transition relation; outcome inputs are drawn from the twelve OutcomeChoices of protocol/inbound.qnt (protocol-core/inbound-processing.md L13-L21; foundation/errors.md L11, L46-L50, L85-L86); defer and resource event constructors are deterministic per attempt.
theorem P_INB_OUTCOME_01 (s : InbState) (h : InbReach s) : PInbOutcome s := by
  have hi := inbReach_inv s h
  exact ⟨hi.outcomes, hi.defers, hi.resources⟩
