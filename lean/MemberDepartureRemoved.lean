-- SUPERSEDED: not evidence. protocol/member_departure.qnt was rebuilt as a state machine; P-DEP-REMOVED-01 is a bounded Apalache property and this file models the retired RemovedEvent slice.
-- Lean 4.33.1 unbounded proof module for core removed-member safety.
-- Models the removed-group event slice of protocol/member_departure.qnt: the
-- deterministic RemovedEvent constructor and the reachability list invariant.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unnecessarySimpa false

structure RemovedInput where
  copyMarkedRemoved : Bool
  canonicalRecordsLocalRemoval : Bool
  authenticatedLocalRemovalEvidence : Bool
  laterBytesUndecryptable : Bool
  attemptedAction : String
  trigger : String
  deriving DecidableEq, Repr

structure RemovedEvent where
  input : RemovedInput
  removedCondition : Bool
  presentActive : Bool
  presentRemoved : Bool
  condition : String
  actionPermitted : Bool
  actionDenied : Bool
  laterTrafficCategory : String
  laterTrafficConvergenceDisposition : Bool
  runConvergenceAllowed : Bool
  oldEpochSecretsRetained : Bool
  rejoinRequiresDiscardAndFreshWelcome : Bool
  deriving DecidableEq, Repr

def removedEvidencePresent (x : RemovedInput) : Bool :=
  x.copyMarkedRemoved || x.canonicalRecordsLocalRemoval ||
    x.authenticatedLocalRemovalEvidence

def removedCondition (x : RemovedInput) : Bool := removedEvidencePresent x

def removedPresentActive (x : RemovedInput) : Bool :=
  !removedCondition x && !x.laterBytesUndecryptable

def removedPresentRemoved (x : RemovedInput) : Bool := removedEvidencePresent x

def removedConditionLabel (x : RemovedInput) : String :=
  if removedEvidencePresent x then "removed"
  else if x.laterBytesUndecryptable then "missing_history_repair"
  else "active"

def removedForbiddenAction (a : String) : Bool :=
  a == "prepare_commit" || a == "publish_proposal" || a == "publish_commit" ||
  a == "send_application_message" || a == "present_active" ||
  a == "run_convergence" || a == "retain_old_epoch_secret" ||
  a == "rejoin_without_discard"

def removedActionForbidden (x : RemovedInput) : Bool :=
  removedCondition x && removedForbiddenAction x.attemptedAction

def removedLaterCategory (x : RemovedInput) : String :=
  if removedCondition x && x.trigger == "later_traffic" then "unknown_group" else "none"

def removedLaterConvergenceDisposition (x : RemovedInput) : Bool := false

def removedRunConvergenceAllowed (x : RemovedInput) : Bool := !removedCondition x

def removedOldSecretsRetained (x : RemovedInput) : Bool := false

def removedRejoinRequiresFresh (x : RemovedInput) : Bool := true

def mkRemovedEvent (x : RemovedInput) : RemovedEvent :=
  { input := x,
    removedCondition := removedCondition x,
    presentActive := removedPresentActive x,
    presentRemoved := removedPresentRemoved x,
    condition := removedConditionLabel x,
    actionPermitted := !removedActionForbidden x,
    actionDenied := removedActionForbidden x,
    laterTrafficCategory := removedLaterCategory x,
    laterTrafficConvergenceDisposition := removedLaterConvergenceDisposition x,
    runConvergenceAllowed := removedRunConvergenceAllowed x,
    oldEpochSecretsRetained := removedOldSecretsRetained x,
    rejoinRequiresDiscardAndFreshWelcome := removedRejoinRequiresFresh x }

def removedOkB (e : RemovedEvent) : Bool :=
  let x := e.input
  (e.removedCondition == removedCondition x) &&
  (e.condition ==
    (if removedCondition x then "removed"
     else if x.laterBytesUndecryptable then "missing_history_repair" else "active")) &&
  (e.presentRemoved == removedCondition x) &&
  (removedCondition x || !e.presentRemoved) &&
  (!removedCondition x || !e.presentActive) &&
  (!(x.laterBytesUndecryptable && removedCondition x) || !e.presentActive) &&
  (!(!removedCondition x && x.laterBytesUndecryptable) ||
    e.condition == "missing_history_repair") &&
  (!removedCondition x || !e.oldEpochSecretsRetained) &&
  (!removedCondition x || !e.runConvergenceAllowed) &&
  (!removedCondition x || !e.laterTrafficConvergenceDisposition) &&
  (e.actionDenied == (removedCondition x && removedForbiddenAction x.attemptedAction)) &&
  (e.actionPermitted == !e.actionDenied) &&
  (removedCondition x || e.actionPermitted) &&
  (!(removedCondition x && removedForbiddenAction x.attemptedAction) || !e.actionPermitted) &&
  (!(removedCondition x && removedForbiddenAction x.attemptedAction) || e.actionDenied) &&
  (!(removedCondition x && !removedForbiddenAction x.attemptedAction) || e.actionPermitted) &&
  (!(removedCondition x && x.trigger == "later_traffic") ||
    e.laterTrafficCategory == "unknown_group") &&
  (!(removedCondition x && x.trigger != "later_traffic") ||
    e.laterTrafficCategory != "unknown_group") &&
  (removedCondition x || e.laterTrafficCategory == "none") &&
  (removedCondition x || !e.laterTrafficConvergenceDisposition) &&
  (e.rejoinRequiresDiscardAndFreshWelcome == true)

def removedOk (e : RemovedEvent) : Prop := removedOkB e = true

theorem removedOkB_mk (x : RemovedInput) : removedOkB (mkRemovedEvent x) = true := by
  unfold removedOkB mkRemovedEvent removedCondition removedPresentActive
    removedPresentRemoved removedConditionLabel removedActionForbidden
    removedLaterCategory removedRunConvergenceAllowed removedOldSecretsRetained
    removedLaterConvergenceDisposition removedRejoinRequiresFresh removedEvidencePresent
  cases hrem : (x.copyMarkedRemoved || x.canonicalRecordsLocalRemoval ||
    x.authenticatedLocalRemovalEvidence)
  · have hremc : removedCondition x = false := hrem
    cases hu : x.laterBytesUndecryptable
    · by_cases htrig : x.trigger = "later_traffic" <;>
        simp [hrem, hremc, hu, htrig, removedActionForbidden, removedForbiddenAction]
    · by_cases htrig : x.trigger = "later_traffic" <;>
        simp [hrem, hremc, hu, htrig, removedActionForbidden, removedForbiddenAction]
  · have hremc : removedCondition x = true := hrem
    cases hu : x.laterBytesUndecryptable
    · by_cases htrig : x.trigger = "later_traffic" <;>
        cases hfor : removedForbiddenAction x.attemptedAction <;>
        simp [hrem, hremc, hu, htrig, hfor, removedActionForbidden]
    · by_cases htrig : x.trigger = "later_traffic" <;>
        cases hfor : removedForbiddenAction x.attemptedAction <;>
        simp [hrem, hremc, hu, htrig, hfor, removedActionForbidden]

structure MDState where
  removedEvents : List RemovedEvent
  deriving DecidableEq, Repr

def MDState.init : MDState := { removedEvents := [] }

inductive MDStep : MDState -> MDState -> Prop where
  | removed (s : MDState) (x : RemovedInput) :
      MDStep s { s with removedEvents := s.removedEvents ++ [mkRemovedEvent x] }
  | other (s : MDState) : MDStep s s

inductive MDReach : MDState -> Prop where
  | init : MDReach MDState.init
  | step {s s'} : MDReach s -> MDStep s s' -> MDReach s'

def PRemoved (s : MDState) : Prop :=
  ∀ e ∈ s.removedEvents, removedOk e

theorem removed_mem_append_single {α : Type} {l : List α} {a x : α} :
    x ∈ l ++ [a] -> x ∈ l ∨ x = a := by
  intro h
  rw [List.mem_append] at h
  rcases h with h | h
  · left; exact h
  · right
    simp at h
    exact h

theorem mdStep_preserves (s s' : MDState) (hstep : MDStep s s')
    (hinv : ∀ e ∈ s.removedEvents, removedOk e) : ∀ e ∈ s'.removedEvents, removedOk e := by
  cases hstep with
  | removed x =>
    intro e he
    rcases removed_mem_append_single he with he' | rfl
    · exact hinv e he'
    · exact removedOkB_mk x
  | other => exact hinv

theorem mdReach_inv (s : MDState) (h : MDReach s) : PRemoved s := by
  induction h with
  | init => intro e he; simp [MDState.init] at he
  | step hreach hstep ih => exact mdStep_preserves _ _ hstep ih

-- @property P-DEP-REMOVED-01
-- @assumptions Reached states of the projected member-departure transition relation; removed_events receives only events built by the deterministic RemovedEvent constructor from protocol/member_departure.qnt (protocol-core/member-departure.md L219-L234, L253-L260); all other actions leave removed_events unchanged.
theorem P_DEP_REMOVED_01 (s : MDState) (h : MDReach s) : PRemoved s :=
  mdReach_inv s h
