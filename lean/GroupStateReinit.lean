-- SUPERSEDED: not evidence. P-GS-REINIT-01 is checked by the Apalache inductive invariant IND_P_GS_REINIT_01 of protocol/group_state.qnt (scripts/inductive_checks.py); this file is a hand projection.
-- Lean 4.33.1 unbounded proof module for core reinit closure/PSK safety
-- (P-GS-REINIT-01) over a projection of protocol/group_state.qnt.
-- Tracked state: lifecycle, convergence, canonical/terminal epoch, ReInitInfo,
-- resumption PSK, G_new installation, read-only history, transitions and the
-- four traffic event lists plus reinit_events. Candidate/staging/transport fields
-- are omitted where they do not affect P-GS-REINIT-01; every action's effect on
-- the tracked fields is modelled exactly.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unnecessarySimpa false

structure TransitionEvent where
  src : Nat
  dst : Nat
  cause : String
  deriving DecidableEq, Repr

structure StateEvent where
  state : Nat
  outcome : String
  deriving DecidableEq, Repr

structure ReinitEvent where
  kind : String
  gnewInstalled : Bool
  pskPresent : Bool
  historyReadOnly : Bool
  deriving DecidableEq, Repr

structure GSState where
  lifecycle : Nat
  convergence : Nat
  canonicalEpoch : Int
  terminalEpoch : Int
  reinitInfo : Bool
  pskPresent : Bool
  gnewInstalled : Bool
  historyReadOnly : Bool
  transitions : List TransitionEvent
  inboundEvents : List StateEvent
  commitEvents : List StateEvent
  appEvents : List StateEvent
  deliveryEvents : List StateEvent
  reinitEvents : List ReinitEvent
  deriving DecidableEq, Repr

def gsInit : GSState :=
  { lifecycle := 0, convergence := 2, canonicalEpoch := 1, terminalEpoch := -1,
    reinitInfo := false, pskPresent := false, gnewInstalled := false,
    historyReadOnly := false, transitions := [], inboundEvents := [],
    commitEvents := [], appEvents := [], deliveryEvents := [], reinitEvents := [] }

def moved (s : GSState) (dst : Nat) (cause : String) : GSState :=
  { s with lifecycle := dst,
           transitions := s.transitions ++ [{ src := s.lifecycle, dst := dst, cause := cause }] }

def setStatus (s : GSState) (ns : Nat) : GSState :=
  { s with convergence := ns }

def newCanonical (s : GSState) : GSState :=
  { s with canonicalEpoch := s.canonicalEpoch + 1 }

def mkStateEvent (s : GSState) (outcome : String) : StateEvent :=
  { state := s.lifecycle, outcome := outcome }

def commitPreparable (s : GSState) : Prop :=
  s.lifecycle = 0 ∧ s.convergence = 2

def appPreparable (s : GSState) : Prop :=
  (s.lifecycle = 0 ∧ s.convergence = 2) ∨
  (s.lifecycle = 1 ∧ s.convergence = 2) ∨
  (s.lifecycle = 2 ∧ s.convergence = 2)

instance gsCommitPreparableDecidable (s : GSState) : Decidable (commitPreparable s) := by
  unfold commitPreparable; infer_instance

instance gsAppPreparableDecidable (s : GSState) : Decidable (appPreparable s) := by
  unfold appPreparable; infer_instance

def localCommitOutcome (s : GSState) (mode : String) : String :=
  if commitPreparable s then "prepared"
  else if s.lifecycle = 0 ∧ s.convergence ≠ 2 then
    (if mode = "queue" then "queued" else "rejected")
  else "rejected"

def appOutcome (s : GSState) (mode : String) : String :=
  if appPreparable s then "prepared"
  else if s.lifecycle = 5 ∨ s.lifecycle = 6 ∨ s.lifecycle = 4 then "rejected"
  else if mode = "queue" then "queued" else "rejected"

def emitOutcome (s : GSState) : String :=
  if s.lifecycle = 0 ∧ s.convergence = 2 then "delivered"
  else if s.lifecycle = 5 ∨ s.lifecycle = 6 ∨ s.lifecycle = 4 then "rejected"
  else "held"

def inboundOutcome (s : GSState) : String :=
  if s.lifecycle = 0 ∧ s.convergence = 2 then "applied"
  else if s.lifecycle = 5 ∨ s.lifecycle = 6 then "rejected"
  else "retained"

def actEnterRecovering (s : GSState) : GSState :=
  setStatus (moved s 3 "candidate_admitted") 0

def actStartPass (s : GSState) : GSState := setStatus s 0
def actFreezeBatch (s : GSState) : GSState := setStatus s 1
def actResolvePass (s : GSState) : GSState := setStatus s 2

def actBlockPass (s : GSState) (cause : String) : GSState :=
  if cause = "permanent" then setStatus (moved s 4 "blocked_permanent") 3
  else setStatus s 3

def actResumeBlocked (s : GSState) : GSState := setStatus s 0

def actSelectBranch (s : GSState) (kind : String) : GSState :=
  let applied := newCanonical s
  let base := moved applied 0 "branch_selected"
  if kind = "disband" then
    setStatus { moved applied 5 "branch_selected" with terminalEpoch := applied.canonicalEpoch } 2
  else if kind = "reinit" then
    setStatus { moved applied 6 "branch_selected" with
                  terminalEpoch := applied.canonicalEpoch,
                  reinitInfo := true, pskPresent := true, historyReadOnly := true } 2
  else setStatus base 2

def actPrepareLocalCommit (s : GSState) : GSState :=
  if commitPreparable s then
    { s with lifecycle := 1,
             transitions := s.transitions ++ [{ src := s.lifecycle, dst := 1, cause := "local_commit_prepared" }],
             commitEvents := s.commitEvents ++ [mkStateEvent s "prepared"] }
  else
    { s with commitEvents := s.commitEvents ++ [mkStateEvent s "rejected"] }

def actRequestLocalCommit (s : GSState) (mode : String) : GSState :=
  let outcome := localCommitOutcome s mode
  let e := mkStateEvent s outcome
  if outcome = "prepared" then
    { s with lifecycle := 1,
             transitions := s.transitions ++ [{ src := s.lifecycle, dst := 1, cause := "local_commit_prepared" }],
             commitEvents := s.commitEvents ++ [e] }
  else
    { s with commitEvents := s.commitEvents ++ [e] }

def actRequestAppPayload (s : GSState) (mode : String) : GSState :=
  { s with appEvents := s.appEvents ++ [mkStateEvent s (appOutcome s mode)] }

def actEmitApp (s : GSState) : GSState :=
  { s with deliveryEvents := s.deliveryEvents ++ [mkStateEvent s (emitOutcome s)] }

def actConfirmPublish (s : GSState) : GSState :=
  moved s 2 "publish_confirmed"

def actFailPublish (s : GSState) : GSState :=
  moved s 0 "publish_failed"

def actApplyPending (s : GSState) : GSState :=
  newCanonical (moved s 0 "staged_commit_applied")

def actReceiveInbound (s : GSState) : GSState :=
  let outcome := inboundOutcome s
  let e := mkStateEvent s outcome
  { s with inboundEvents := s.inboundEvents ++ [e],
           canonicalEpoch := if outcome = "applied" then s.canonicalEpoch + 1 else s.canonicalEpoch }

def actApplyRetainedInbound (s : GSState) : GSState :=
  { s with inboundEvents := s.inboundEvents ++ [mkStateEvent s "applied_retained"],
           canonicalEpoch := s.canonicalEpoch + 1 }

def actEnterUnrecoverable (s : GSState) : GSState :=
  setStatus (moved s 4 "unrecoverable") 3

def actRepairUnrecoverable (s : GSState) : GSState :=
  setStatus (moved s 0 "repair") 2

def mkInstallEvent : ReinitEvent :=
  { kind := "install_gnew", gnewInstalled := true, pskPresent := false,
    historyReadOnly := true }

def actInstallGNew (s : GSState) : GSState :=
  { s with gnewInstalled := true, pskPresent := false,
           reinitEvents := s.reinitEvents ++ [mkInstallEvent] }

inductive GSStep : GSState -> GSState -> Prop where
  | enterRecovering (s : GSState) (kind : String)
      (hk : kind = "fork" ∨ kind = "disband" ∨ kind = "reinit")
      (hl : s.lifecycle = 0) (hf : kind = "fork" → s.convergence = 2) :
      GSStep s (actEnterRecovering s)
  | startPass (s : GSState)
      (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 2) :
      GSStep s (actStartPass s)
  | freezeBatch (s : GSState)
      (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 0) :
      GSStep s (actFreezeBatch s)
  | resolvePass (s : GSState)
      (hl : s.lifecycle = 0) (hc : s.convergence = 1) :
      GSStep s (actResolvePass s)
  | blockPass (s : GSState) (cause : String)
      (hc : cause = "resource" ∨ cause = "permanent")
      (hl : s.lifecycle = 0 ∨ s.lifecycle = 3)
      (hconv : s.convergence = 0 ∨ s.convergence = 1) :
      GSStep s (actBlockPass s cause)
  | resumeBlocked (s : GSState)
      (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 3) :
      GSStep s (actResumeBlocked s)
  | selectBranch (s : GSState) (kind : String)
      (hk : kind = "fork" ∨ kind = "disband" ∨ kind = "reinit")
      (hl : s.lifecycle = 3)
      (hconv : s.convergence = 0 ∨ s.convergence = 1) :
      GSStep s (actSelectBranch s kind)
  | prepareLocalCommit (s : GSState) :
      GSStep s (actPrepareLocalCommit s)
  | requestLocalCommit (s : GSState) (mode : String)
      (hmode : mode = "queue" ∨ mode = "reject") :
      GSStep s (actRequestLocalCommit s mode)
  | requestAppPayload (s : GSState) (mode : String)
      (hmode : mode = "queue" ∨ mode = "reject") :
      GSStep s (actRequestAppPayload s mode)
  | emitApp (s : GSState) :
      GSStep s (actEmitApp s)
  | confirmPublish (s : GSState) (hl : s.lifecycle = 1) :
      GSStep s (actConfirmPublish s)
  | failPublish (s : GSState) (hl : s.lifecycle = 1) :
      GSStep s (actFailPublish s)
  | applyPending (s : GSState) (hl : s.lifecycle = 2) :
      GSStep s (actApplyPending s)
  | receiveInbound (s : GSState) :
      GSStep s (actReceiveInbound s)
  | applyRetainedInbound (s : GSState)
      (hl : s.lifecycle = 0) (hc : s.convergence = 2) :
      GSStep s (actApplyRetainedInbound s)
  | enterUnrecoverable (s : GSState)
      (hl : s.lifecycle = 0 ∨ s.lifecycle = 1 ∨ s.lifecycle = 2 ∨ s.lifecycle = 3) :
      GSStep s (actEnterUnrecoverable s)
  | repairUnrecoverable (s : GSState) (hl : s.lifecycle = 4) :
      GSStep s (actRepairUnrecoverable s)
  | installGNew (s : GSState)
      (hl : s.lifecycle = 6) (hinfo : s.reinitInfo = true)
      (hgnew : s.gnewInstalled = false) :
      GSStep s (actInstallGNew s)
  | noop (s : GSState) : GSStep s s

inductive GSReach : GSState -> Prop where
  | init : GSReach gsInit
  | step {s s'} : GSReach s -> GSStep s s' -> GSReach s'

structure GSInv (s : GSState) : Prop where
  stateReinit : s.lifecycle = 6 →
    (s.reinitInfo = true ∧ s.historyReadOnly = true ∧
     (s.gnewInstalled = true → s.pskPresent = false) ∧
     (s.gnewInstalled = false → s.pskPresent = true) ∧
     s.canonicalEpoch = s.terminalEpoch ∧ s.convergence = 2)
  stateNonReinit : s.lifecycle ≠ 6 →
    (s.reinitInfo = false ∧ s.historyReadOnly = false ∧
     s.gnewInstalled = false ∧ s.pskPresent = false)
  trans : ∀ e ∈ s.transitions, e.src ≠ 6
  inb : ∀ e ∈ s.inboundEvents, e.state = 6 → e.outcome = "rejected"
  commit : ∀ e ∈ s.commitEvents, e.state = 6 → e.outcome = "rejected"
  app : ∀ e ∈ s.appEvents, e.state = 6 → e.outcome = "rejected"
  delivery : ∀ e ∈ s.deliveryEvents, e.state = 6 → e.outcome = "rejected"
  reinitEv : ∀ e ∈ s.reinitEvents, e.kind = "install_gnew" →
    (e.gnewInstalled = true ∧ e.pskPresent = false ∧ e.historyReadOnly = true)

def PGSReinit (s : GSState) : Prop :=
  (s.lifecycle = 6 →
    (s.reinitInfo = true ∧ s.historyReadOnly = true ∧
     (s.gnewInstalled = true → s.pskPresent = false) ∧
     (s.gnewInstalled = false → s.pskPresent = true) ∧
     s.canonicalEpoch = s.terminalEpoch ∧ s.convergence = 2)) ∧
  (∀ e ∈ s.transitions, e.src ≠ 6) ∧
  (∀ e ∈ s.inboundEvents, e.state = 6 → e.outcome = "rejected") ∧
  (∀ e ∈ s.commitEvents, e.state = 6 → e.outcome = "rejected") ∧
  (∀ e ∈ s.appEvents, e.state = 6 → e.outcome = "rejected") ∧
  (∀ e ∈ s.deliveryEvents, e.state = 6 → e.outcome = "rejected") ∧
  (∀ e ∈ s.reinitEvents, e.kind = "install_gnew" →
    (e.gnewInstalled = true ∧ e.pskPresent = false ∧ e.historyReadOnly = true))

theorem gsInit_inv : GSInv gsInit := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    simp [GSInv, gsInit]

theorem gs_mem_append_single {α : Type} {l : List α} {a x : α} :
    x ∈ l ++ [a] -> x ∈ l ∨ x = a := by
  intro h
  rw [List.mem_append] at h
  rcases h with h | h
  · left; exact h
  · right
    simp at h
    exact h

theorem gs_trans_append_preserves (l : List TransitionEvent) (t : TransitionEvent)
    (h : ∀ e ∈ l, e.src ≠ 6) (ht : t.src ≠ 6) :
    ∀ e ∈ l ++ [t], e.src ≠ 6 := by
  intro e he
  rcases gs_mem_append_single he with he' | rfl
  · exact h e he'
  · exact ht

theorem gs_events_append_preserves (l : List StateEvent) (e : StateEvent)
    (h : ∀ x ∈ l, x.state = 6 → x.outcome = "rejected")
    (he : e.state = 6 → e.outcome = "rejected") :
    ∀ x ∈ l ++ [e], x.state = 6 → x.outcome = "rejected" := by
  intro x hx h6
  rcases gs_mem_append_single hx with hx' | rfl
  · exact h x hx' h6
  · exact he h6

theorem gs_reinit_append_preserves (l : List ReinitEvent) (e : ReinitEvent)
    (h : ∀ x ∈ l, x.kind = "install_gnew" →
      (x.gnewInstalled = true ∧ x.pskPresent = false ∧ x.historyReadOnly = true))
    (he : e.kind = "install_gnew" →
      (e.gnewInstalled = true ∧ e.pskPresent = false ∧ e.historyReadOnly = true)) :
    ∀ x ∈ l ++ [e], x.kind = "install_gnew" →
      (x.gnewInstalled = true ∧ x.pskPresent = false ∧ x.historyReadOnly = true) := by
  intro x hx hk
  rcases gs_mem_append_single hx with hx' | rfl
  · exact h x hx' hk
  · exact he hk

theorem gs_ne6_of_0_or_3 {s : GSState}
    (h : s.lifecycle = 0 ∨ s.lifecycle = 3) : s.lifecycle ≠ 6 := by
  rcases h with h | h <;> omega

theorem gs_ne6_of_0123 {s : GSState}
    (h : s.lifecycle = 0 ∨ s.lifecycle = 1 ∨ s.lifecycle = 2 ∨ s.lifecycle = 3) :
    s.lifecycle ≠ 6 := by
  rcases h with h | h | h | h <;> omega

theorem localCommitOutcome_ne_prepared (s : GSState) (mode : String)
    (hp : ¬ commitPreparable s) : localCommitOutcome s mode ≠ "prepared" := by
  unfold localCommitOutcome
  rw [if_neg hp]
  by_cases hc : s.lifecycle = 0 ∧ s.convergence ≠ 2
  · simp [hc]
    split <;> simp
  · simp [hc]

theorem localCommitOutcome_life6 (s : GSState) (mode : String)
    (h : s.lifecycle = 6) : localCommitOutcome s mode = "rejected" := by
  have hp : ¬ commitPreparable s := by
    intro hp
    rcases hp with ⟨h0, _⟩
    omega
  unfold localCommitOutcome
  rw [if_neg hp]
  simp [h]

theorem appOutcome_life6 (s : GSState) (mode : String)
    (h : s.lifecycle = 6) : appOutcome s mode = "rejected" := by
  unfold appOutcome appPreparable
  simp [h]

theorem emitOutcome_life6 (s : GSState)
    (h : s.lifecycle = 6) : emitOutcome s = "rejected" := by
  unfold emitOutcome
  simp [h]

theorem inboundOutcome_life6 (s : GSState)
    (h : s.lifecycle = 6) : inboundOutcome s = "rejected" := by
  unfold inboundOutcome
  simp [h]

-- Per-action preservation lemmas.

theorem gsStep_enterRecovering (s : GSState) (kind : String)
    (hk : kind = "fork" ∨ kind = "disband" ∨ kind = "reinit")
    (hl : s.lifecycle = 0) (hf : kind = "fork" → s.convergence = 2)
    (hinv : GSInv s) : GSInv (actEnterRecovering s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    simp [actEnterRecovering, setStatus, moved] at h6
  · intro _h6
    have : (actEnterRecovering s).reinitInfo = false := by
      simp [actEnterRecovering, setStatus, moved, hnr.1]
    have : (actEnterRecovering s).historyReadOnly = false := by
      simp [actEnterRecovering, setStatus, moved, hnr.2.1]
    have : (actEnterRecovering s).gnewInstalled = false := by
      simp [actEnterRecovering, setStatus, moved, hnr.2.2.1]
    have : (actEnterRecovering s).pskPresent = false := by
      simp [actEnterRecovering, setStatus, moved, hnr.2.2.2]
    simp [actEnterRecovering, setStatus, moved, hnr.1, hnr.2.1, hnr.2.2.1, hnr.2.2.2]
  · intro e he
    simp [actEnterRecovering, setStatus, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hl]
  · simpa [actEnterRecovering, setStatus, moved] using hinv.inb
  · simpa [actEnterRecovering, setStatus, moved] using hinv.commit
  · simpa [actEnterRecovering, setStatus, moved] using hinv.app
  · simpa [actEnterRecovering, setStatus, moved] using hinv.delivery
  · simpa [actEnterRecovering, setStatus, moved] using hinv.reinitEv

theorem gsStep_startPass (s : GSState)
    (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 2)
    (hinv : GSInv s) : GSInv (actStartPass s) := by
  have hne : s.lifecycle ≠ 6 := gs_ne6_of_0_or_3 hl
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact False.elim (hne h6)
  · intro _
    simpa [actStartPass, setStatus] using hnr
  · simpa [actStartPass, setStatus] using hinv.trans
  · simpa [actStartPass, setStatus] using hinv.inb
  · simpa [actStartPass, setStatus] using hinv.commit
  · simpa [actStartPass, setStatus] using hinv.app
  · simpa [actStartPass, setStatus] using hinv.delivery
  · simpa [actStartPass, setStatus] using hinv.reinitEv

theorem gsStep_freezeBatch (s : GSState)
    (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 0)
    (hinv : GSInv s) : GSInv (actFreezeBatch s) := by
  have hne : s.lifecycle ≠ 6 := gs_ne6_of_0_or_3 hl
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact False.elim (hne h6)
  · intro _
    simpa [actFreezeBatch, setStatus] using hnr
  · simpa [actFreezeBatch, setStatus] using hinv.trans
  · simpa [actFreezeBatch, setStatus] using hinv.inb
  · simpa [actFreezeBatch, setStatus] using hinv.commit
  · simpa [actFreezeBatch, setStatus] using hinv.app
  · simpa [actFreezeBatch, setStatus] using hinv.delivery
  · simpa [actFreezeBatch, setStatus] using hinv.reinitEv

theorem gsStep_resolvePass (s : GSState)
    (hl : s.lifecycle = 0) (hc : s.convergence = 1)
    (hinv : GSInv s) : GSInv (actResolvePass s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact False.elim (hne h6)
  · intro _
    simpa [actResolvePass, setStatus] using hnr
  · simpa [actResolvePass, setStatus] using hinv.trans
  · simpa [actResolvePass, setStatus] using hinv.inb
  · simpa [actResolvePass, setStatus] using hinv.commit
  · simpa [actResolvePass, setStatus] using hinv.app
  · simpa [actResolvePass, setStatus] using hinv.delivery
  · simpa [actResolvePass, setStatus] using hinv.reinitEv

theorem gsStep_blockPass (s : GSState) (cause : String)
    (hc : cause = "resource" ∨ cause = "permanent")
    (hl : s.lifecycle = 0 ∨ s.lifecycle = 3)
    (hconv : s.convergence = 0 ∨ s.convergence = 1)
    (hinv : GSInv s) : GSInv (actBlockPass s cause) := by
  have hne : s.lifecycle ≠ 6 := gs_ne6_of_0_or_3 hl
  have hnr := hinv.stateNonReinit hne
  rcases hc with rfl | rfl
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      exact False.elim (hne h6)
    · intro _
      simpa [actBlockPass, setStatus] using hnr
    · simpa [actBlockPass, setStatus] using hinv.trans
    · simpa [actBlockPass, setStatus] using hinv.inb
    · simpa [actBlockPass, setStatus] using hinv.commit
    · simpa [actBlockPass, setStatus] using hinv.app
    · simpa [actBlockPass, setStatus] using hinv.delivery
    · simpa [actBlockPass, setStatus] using hinv.reinitEv
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      simp [actBlockPass, setStatus, moved] at h6
    · intro _
      simpa [actBlockPass, setStatus, moved] using hnr
    · intro e he
      simp [actBlockPass, setStatus, moved] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · simp [hne]
    · simpa [actBlockPass, setStatus, moved] using hinv.inb
    · simpa [actBlockPass, setStatus, moved] using hinv.commit
    · simpa [actBlockPass, setStatus, moved] using hinv.app
    · simpa [actBlockPass, setStatus, moved] using hinv.delivery
    · simpa [actBlockPass, setStatus, moved] using hinv.reinitEv

theorem gsStep_resumeBlocked (s : GSState)
    (hl : s.lifecycle = 0 ∨ s.lifecycle = 3) (hc : s.convergence = 3)
    (hinv : GSInv s) : GSInv (actResumeBlocked s) := by
  have hne : s.lifecycle ≠ 6 := gs_ne6_of_0_or_3 hl
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact False.elim (hne h6)
  · intro _
    simpa [actResumeBlocked, setStatus] using hnr
  · simpa [actResumeBlocked, setStatus] using hinv.trans
  · simpa [actResumeBlocked, setStatus] using hinv.inb
  · simpa [actResumeBlocked, setStatus] using hinv.commit
  · simpa [actResumeBlocked, setStatus] using hinv.app
  · simpa [actResumeBlocked, setStatus] using hinv.delivery
  · simpa [actResumeBlocked, setStatus] using hinv.reinitEv

theorem gsStep_selectBranch (s : GSState) (kind : String)
    (hk : kind = "fork" ∨ kind = "disband" ∨ kind = "reinit")
    (hl : s.lifecycle = 3) (hconv : s.convergence = 0 ∨ s.convergence = 1)
    (hinv : GSInv s) : GSInv (actSelectBranch s kind) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  rcases hk with rfl | rfl | rfl
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      simp [actSelectBranch, setStatus, moved, newCanonical] at h6
    · intro _
      simp [actSelectBranch, setStatus, moved, newCanonical, hnr.1, hnr.2.1, hnr.2.2.1, hnr.2.2.2]
    · intro e he
      simp [actSelectBranch, setStatus, moved, newCanonical] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · simp [hl]
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.inb
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.commit
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.app
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.delivery
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.reinitEv
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      simp [actSelectBranch, setStatus, moved, newCanonical] at h6
    · intro _
      simp [actSelectBranch, setStatus, moved, newCanonical, hnr.1, hnr.2.1, hnr.2.2.1, hnr.2.2.2]
    · intro e he
      simp [actSelectBranch, setStatus, moved, newCanonical] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · simp [hl]
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.inb
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.commit
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.app
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.delivery
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.reinitEv
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro _
      simp [actSelectBranch, setStatus, moved, newCanonical, hnr.2.2.1]
    · intro h6neq
      exact False.elim (h6neq (by simp [actSelectBranch, setStatus, moved, newCanonical]))
    · intro e he
      simp [actSelectBranch, setStatus, moved, newCanonical] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · simp [hl]
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.inb
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.commit
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.app
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.delivery
    · simpa [actSelectBranch, setStatus, moved, newCanonical] using hinv.reinitEv

theorem gsStep_prepareLocalCommit (s : GSState) (hinv : GSInv s) :
    GSInv (actPrepareLocalCommit s) := by
  by_cases hp : commitPreparable s
  · have hlife : s.lifecycle = 0 := hp.1
    have hconv : s.convergence = 2 := hp.2
    have hne : s.lifecycle ≠ 6 := by omega
    have hnr := hinv.stateNonReinit hne
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      simp [actPrepareLocalCommit, hp, commitPreparable, hlife, hconv] at h6
    · intro _
      simp [actPrepareLocalCommit, hp, hnr.1, hnr.2.1, hnr.2.2.1, hnr.2.2.2]
    · intro e he
      simp [actPrepareLocalCommit, hp] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · exact hne
    · simpa [actPrepareLocalCommit, hp] using hinv.inb
    · intro e he
      simp [actPrepareLocalCommit, hp] at he ⊢
      rcases he with he' | rfl
      · exact hinv.commit e he'
      · intro h6eq
        simp [mkStateEvent] at h6eq
        omega
    · simpa [actPrepareLocalCommit, hp] using hinv.app
    · simpa [actPrepareLocalCommit, hp] using hinv.delivery
    · simpa [actPrepareLocalCommit, hp] using hinv.reinitEv
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      have h6' : s.lifecycle = 6 := by simpa [actPrepareLocalCommit, hp] using h6
      simpa [actPrepareLocalCommit, hp] using hinv.stateReinit h6'
    · intro h6
      have h6' : s.lifecycle ≠ 6 := by simpa [actPrepareLocalCommit, hp] using h6
      simpa [actPrepareLocalCommit, hp] using hinv.stateNonReinit h6'
    · simpa [actPrepareLocalCommit, hp] using hinv.trans
    · simpa [actPrepareLocalCommit, hp] using hinv.inb
    · intro e he
      simp [actPrepareLocalCommit, hp] at he ⊢
      rcases he with he' | rfl
      · exact hinv.commit e he'
      · intro h6eq
        simp [mkStateEvent]
    · simpa [actPrepareLocalCommit, hp] using hinv.app
    · simpa [actPrepareLocalCommit, hp] using hinv.delivery
    · simpa [actPrepareLocalCommit, hp] using hinv.reinitEv

theorem gsStep_requestLocalCommit (s : GSState) (mode : String)
    (hmode : mode = "queue" ∨ mode = "reject") (hinv : GSInv s) :
    GSInv (actRequestLocalCommit s mode) := by
  by_cases hp : commitPreparable s
  · have hlife : s.lifecycle = 0 := hp.1
    have hne : s.lifecycle ≠ 6 := by omega
    have hnr := hinv.stateNonReinit hne
    have hout : localCommitOutcome s mode = "prepared" := by
      simp [localCommitOutcome, hp]
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      simp [actRequestLocalCommit, hout, commitPreparable, hlife] at h6
    · intro _
      simp [actRequestLocalCommit, hout, hnr.1, hnr.2.1, hnr.2.2.1, hnr.2.2.2]
    · intro e he
      simp [actRequestLocalCommit, hout] at he ⊢
      rcases he with he' | rfl
      · exact hinv.trans e he'
      · exact hne
    · simpa [actRequestLocalCommit, hout] using hinv.inb
    · intro e he
      simp [actRequestLocalCommit, hout] at he ⊢
      rcases he with he' | rfl
      · exact hinv.commit e he'
      · intro h6eq
        simp [mkStateEvent] at h6eq
        omega
    · simpa [actRequestLocalCommit, hout] using hinv.app
    · simpa [actRequestLocalCommit, hout] using hinv.delivery
    · simpa [actRequestLocalCommit, hout] using hinv.reinitEv
  · have houtne : localCommitOutcome s mode ≠ "prepared" :=
      localCommitOutcome_ne_prepared s mode hp
    have hlife6_out : s.lifecycle = 6 → localCommitOutcome s mode = "rejected" :=
      fun h6 => localCommitOutcome_life6 s mode h6
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6
      have h6' : s.lifecycle = 6 := by simpa [actRequestLocalCommit, houtne] using h6
      simpa [actRequestLocalCommit, houtne] using hinv.stateReinit h6'
    · intro h6
      have h6' : s.lifecycle ≠ 6 := by simpa [actRequestLocalCommit, houtne] using h6
      simpa [actRequestLocalCommit, houtne] using hinv.stateNonReinit h6'
    · simpa [actRequestLocalCommit, houtne] using hinv.trans
    · simpa [actRequestLocalCommit, houtne] using hinv.inb
    · intro e he h6eq
      simp [actRequestLocalCommit, houtne] at he
      rcases he with he' | rfl
      · exact hinv.commit e he' h6eq
      · simp [mkStateEvent] at h6eq
        exact hlife6_out h6eq
    · simpa [actRequestLocalCommit, houtne] using hinv.app
    · simpa [actRequestLocalCommit, houtne] using hinv.delivery
    · simpa [actRequestLocalCommit, houtne] using hinv.reinitEv

theorem gsStep_requestAppPayload (s : GSState) (mode : String)
    (hmode : mode = "queue" ∨ mode = "reject") (hinv : GSInv s) :
    GSInv (actRequestAppPayload s mode) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact hinv.stateReinit h6
  · intro h6
    exact hinv.stateNonReinit h6
  · simpa [actRequestAppPayload] using hinv.trans
  · simpa [actRequestAppPayload] using hinv.inb
  · simpa [actRequestAppPayload] using hinv.commit
  · intro e he h6eq
    simp [actRequestAppPayload] at he
    rcases he with he' | rfl
    · exact hinv.app e he' h6eq
    · simp [mkStateEvent] at h6eq
      exact appOutcome_life6 s mode h6eq
  · simpa [actRequestAppPayload] using hinv.delivery
  · simpa [actRequestAppPayload] using hinv.reinitEv

theorem gsStep_emitApp (s : GSState) (hinv : GSInv s) :
    GSInv (actEmitApp s) := by
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    exact hinv.stateReinit h6
  · intro h6
    exact hinv.stateNonReinit h6
  · simpa [actEmitApp] using hinv.trans
  · simpa [actEmitApp] using hinv.inb
  · simpa [actEmitApp] using hinv.commit
  · simpa [actEmitApp] using hinv.app
  · intro e he h6eq
    simp [actEmitApp] at he
    rcases he with he' | rfl
    · exact hinv.delivery e he' h6eq
    · simp [mkStateEvent] at h6eq
      exact emitOutcome_life6 s h6eq
  · simpa [actEmitApp] using hinv.reinitEv

theorem gsStep_confirmPublish (s : GSState) (hl : s.lifecycle = 1)
    (hinv : GSInv s) : GSInv (actConfirmPublish s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actConfirmPublish, moved] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actConfirmPublish, moved] using hnr
  · intro e he
    simp [actConfirmPublish, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hne]
  · simpa [actConfirmPublish, moved] using hinv.inb
  · simpa [actConfirmPublish, moved] using hinv.commit
  · simpa [actConfirmPublish, moved] using hinv.app
  · simpa [actConfirmPublish, moved] using hinv.delivery
  · simpa [actConfirmPublish, moved] using hinv.reinitEv

theorem gsStep_failPublish (s : GSState) (hl : s.lifecycle = 1)
    (hinv : GSInv s) : GSInv (actFailPublish s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actFailPublish, moved] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actFailPublish, moved] using hnr
  · intro e he
    simp [actFailPublish, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hne]
  · simpa [actFailPublish, moved] using hinv.inb
  · simpa [actFailPublish, moved] using hinv.commit
  · simpa [actFailPublish, moved] using hinv.app
  · simpa [actFailPublish, moved] using hinv.delivery
  · simpa [actFailPublish, moved] using hinv.reinitEv

theorem gsStep_applyPending (s : GSState) (hl : s.lifecycle = 2)
    (hinv : GSInv s) : GSInv (actApplyPending s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actApplyPending, newCanonical, moved] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actApplyPending, newCanonical, moved] using hnr
  · intro e he
    simp [actApplyPending, newCanonical, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hne]
  · simpa [actApplyPending, newCanonical, moved] using hinv.inb
  · simpa [actApplyPending, newCanonical, moved] using hinv.commit
  · simpa [actApplyPending, newCanonical, moved] using hinv.app
  · simpa [actApplyPending, newCanonical, moved] using hinv.delivery
  · simpa [actApplyPending, newCanonical, moved] using hinv.reinitEv

theorem gsStep_receiveInbound (s : GSState) (hinv : GSInv s) :
    GSInv (actReceiveInbound s) := by
  by_cases h6 : s.lifecycle = 6
  · have hout : inboundOutcome s = "rejected" := by
      simp [inboundOutcome, h6]
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro _
      simpa [actReceiveInbound, hout] using hinv.stateReinit h6
    · intro hneq
      exact False.elim (hneq (by simpa [actReceiveInbound, hout] using h6))
    · simpa [actReceiveInbound, hout] using hinv.trans
    · intro e he h6eq
      simp [actReceiveInbound, hout] at he
      rcases he with he' | rfl
      · exact hinv.inb e he' h6eq
      · simp [mkStateEvent] at h6eq
        simp [mkStateEvent, hout]
    · simpa [actReceiveInbound, hout] using hinv.commit
    · simpa [actReceiveInbound, hout] using hinv.app
    · simpa [actReceiveInbound, hout] using hinv.delivery
    · simpa [actReceiveInbound, hout] using hinv.reinitEv
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
    · intro h6'
      have h6s : s.lifecycle = 6 := by simpa [actReceiveInbound] using h6'
      exact False.elim (h6 h6s)
    · intro h6'
      have h6s : s.lifecycle ≠ 6 := by simpa [actReceiveInbound] using h6'
      simpa [actReceiveInbound] using hinv.stateNonReinit h6s
    · simpa [actReceiveInbound] using hinv.trans
    · intro e he h6eq
      simp [actReceiveInbound] at he
      rcases he with he' | rfl
      · exact hinv.inb e he' h6eq
      · simp [mkStateEvent] at h6eq
        exact False.elim (h6 h6eq)
    · simpa [actReceiveInbound] using hinv.commit
    · simpa [actReceiveInbound] using hinv.app
    · simpa [actReceiveInbound] using hinv.delivery
    · simpa [actReceiveInbound] using hinv.reinitEv

theorem gsStep_applyRetainedInbound (s : GSState)
    (hl : s.lifecycle = 0) (hc : s.convergence = 2)
    (hinv : GSInv s) : GSInv (actApplyRetainedInbound s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actApplyRetainedInbound] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actApplyRetainedInbound] using hnr
  · simpa [actApplyRetainedInbound] using hinv.trans
  · intro e he h6eq
    simp [actApplyRetainedInbound] at he
    rcases he with he' | rfl
    · exact hinv.inb e he' h6eq
    · simp [mkStateEvent] at h6eq
      omega
  · simpa [actApplyRetainedInbound] using hinv.commit
  · simpa [actApplyRetainedInbound] using hinv.app
  · simpa [actApplyRetainedInbound] using hinv.delivery
  · simpa [actApplyRetainedInbound] using hinv.reinitEv

theorem gsStep_enterUnrecoverable (s : GSState)
    (hl : s.lifecycle = 0 ∨ s.lifecycle = 1 ∨ s.lifecycle = 2 ∨ s.lifecycle = 3)
    (hinv : GSInv s) : GSInv (actEnterUnrecoverable s) := by
  have hne : s.lifecycle ≠ 6 := gs_ne6_of_0123 hl
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actEnterUnrecoverable, setStatus, moved] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actEnterUnrecoverable, setStatus, moved] using hnr
  · intro e he
    simp [actEnterUnrecoverable, setStatus, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hne]
  · simpa [actEnterUnrecoverable, setStatus, moved] using hinv.inb
  · simpa [actEnterUnrecoverable, setStatus, moved] using hinv.commit
  · simpa [actEnterUnrecoverable, setStatus, moved] using hinv.app
  · simpa [actEnterUnrecoverable, setStatus, moved] using hinv.delivery
  · simpa [actEnterUnrecoverable, setStatus, moved] using hinv.reinitEv

theorem gsStep_repairUnrecoverable (s : GSState) (hl : s.lifecycle = 4)
    (hinv : GSInv s) : GSInv (actRepairUnrecoverable s) := by
  have hne : s.lifecycle ≠ 6 := by omega
  have hnr := hinv.stateNonReinit hne
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro h6
    have h6' : s.lifecycle = 6 := by simpa [actRepairUnrecoverable, setStatus, moved] using h6
    exact False.elim (hne h6')
  · intro _
    simpa [actRepairUnrecoverable, setStatus, moved] using hnr
  · intro e he
    simp [actRepairUnrecoverable, setStatus, moved] at he ⊢
    rcases he with he' | rfl
    · exact hinv.trans e he'
    · simp [hne]
  · simpa [actRepairUnrecoverable, setStatus, moved] using hinv.inb
  · simpa [actRepairUnrecoverable, setStatus, moved] using hinv.commit
  · simpa [actRepairUnrecoverable, setStatus, moved] using hinv.app
  · simpa [actRepairUnrecoverable, setStatus, moved] using hinv.delivery
  · simpa [actRepairUnrecoverable, setStatus, moved] using hinv.reinitEv

theorem gsStep_installGNew (s : GSState)
    (hl : s.lifecycle = 6) (hinfo : s.reinitInfo = true)
    (hgnew : s.gnewInstalled = false) (hinv : GSInv s) :
    GSInv (actInstallGNew s) := by
  have hst := hinv.stateReinit hl
  rcases hst with ⟨_hri, hhist, hgpsk, hngpsk, hcanon, hconv⟩
  have hpsk : s.pskPresent = true := hngpsk hgnew
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · intro _
    simp [actInstallGNew, hinfo, hhist, hcanon, hconv]
  · intro hneq
    exact False.elim (hneq (by simp [actInstallGNew, hl]))
  · simpa [actInstallGNew] using hinv.trans
  · simpa [actInstallGNew] using hinv.inb
  · simpa [actInstallGNew] using hinv.commit
  · simpa [actInstallGNew] using hinv.app
  · simpa [actInstallGNew] using hinv.delivery
  · intro e he hk
    simp [actInstallGNew] at he
    rcases he with he' | rfl
    · exact hinv.reinitEv e he' hk
    · simp [mkInstallEvent]

theorem gsStep_preserves (s s' : GSState) (hstep : GSStep s s') (hinv : GSInv s) :
    GSInv s' := by
  cases hstep with
  | enterRecovering kind hk hl hf =>
    exact gsStep_enterRecovering _ _ hk hl hf hinv
  | startPass hl hc => exact gsStep_startPass _ hl hc hinv
  | freezeBatch hl hc => exact gsStep_freezeBatch _ hl hc hinv
  | resolvePass hl hc => exact gsStep_resolvePass _ hl hc hinv
  | blockPass cause hc hl hconv => exact gsStep_blockPass _ _ hc hl hconv hinv
  | resumeBlocked hl hc => exact gsStep_resumeBlocked _ hl hc hinv
  | selectBranch kind hk hl hconv => exact gsStep_selectBranch _ _ hk hl hconv hinv
  | prepareLocalCommit => exact gsStep_prepareLocalCommit _ hinv
  | requestLocalCommit mode hmode => exact gsStep_requestLocalCommit _ _ hmode hinv
  | requestAppPayload mode hmode => exact gsStep_requestAppPayload _ _ hmode hinv
  | emitApp => exact gsStep_emitApp _ hinv
  | confirmPublish hl => exact gsStep_confirmPublish _ hl hinv
  | failPublish hl => exact gsStep_failPublish _ hl hinv
  | applyPending hl => exact gsStep_applyPending _ hl hinv
  | receiveInbound => exact gsStep_receiveInbound _ hinv
  | applyRetainedInbound hl hc => exact gsStep_applyRetainedInbound _ hl hc hinv
  | enterUnrecoverable hl => exact gsStep_enterUnrecoverable _ hl hinv
  | repairUnrecoverable hl => exact gsStep_repairUnrecoverable _ hl hinv
  | installGNew hl hinfo hgnew => exact gsStep_installGNew _ hl hinfo hgnew hinv
  | noop => exact hinv

theorem gsReach_inv (s : GSState) (h : GSReach s) : GSInv s := by
  induction h with
  | init => exact gsInit_inv
  | step hreach hstep ih => exact gsStep_preserves _ _ hstep ih

-- @property P-GS-REINIT-01
-- @assumptions Reached states of the projected group-state transition relation of protocol/group_state.qnt (protocol-core/group-state.md L122-L126); tracked fields lifecycle, convergence, canonical/terminal epoch, ReInitInfo, PSK, G_new installation, read-only history, transitions and traffic/reinit event lists; actions update tracked fields exactly while candidate/staging/transport fields not affecting the property are projected away.
theorem P_GS_REINIT_01 (s : GSState) (h : GSReach s) : PGSReinit s := by
  have hi := gsReach_inv s h
  exact ⟨hi.stateReinit, hi.trans, hi.inb, hi.commit, hi.app, hi.delivery, hi.reinitEv⟩
