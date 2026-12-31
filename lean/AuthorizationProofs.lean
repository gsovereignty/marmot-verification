-- Lean 4.33.1 unbounded proof module for core authorization safety properties.
-- Imports the authorization transition model (lean/Authorization.lean, abstracting
-- protocol/authz.qnt) and proves the four reachability invariants by induction over
-- the unbounded commit-id/epoch state space.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

import Authorization

set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unnecessarySimpa false

open Classical

-- ---- from proof stage: authz_lemmas
theorem test_omega (a b : Nat) (h : a < b) (h2 : b ≤ a) : False := by omega

theorem isTerminalKind_true_iff (k : String) : isTerminalKind k = true ↔ k = "disband" ∨ k = "reinit" := by
  unfold isTerminalKind
  by_cases h1 : k = "disband" <;> by_cases h2 : k = "reinit" <;> simp [h1, h2]

theorem isTerminalKind_false_iff (k : String) : isTerminalKind k = false ↔ ¬ (k = "disband" ∨ k = "reinit") := by
  unfold isTerminalKind
  by_cases h1 : k = "disband" <;> by_cases h2 : k = "reinit" <;> simp [h1, h2]

theorem putOpt_self {α : Type} (f : Nat -> Option α) (k : Nat) (v : α) : putOpt f k v k = some v := by
  simp [putOpt]

theorem putOpt_ne {α : Type} (f : Nat -> Option α) (k x : Nat) (v : α) (h : x ≠ k) : putOpt f k v x = f x := by
  simp [putOpt, h]

theorem withoutLeaves_true (leaves : Nat -> Option String) (gone : Nat -> Bool) (l : Nat)
    (h : gone l = true) : withoutLeaves leaves gone l = none := by
  simp [withoutLeaves, h]

theorem withoutLeaves_false (leaves : Nat -> Option String) (gone : Nat -> Bool) (l : Nat)
    (h : gone l = false) : withoutLeaves leaves gone l = leaves l := by
  simp [withoutLeaves, h]

theorem validCommit_AuthClause (s : AState) (c : ACommit) (a : AState) (i : Prop)
    (hv : validCommit c s) (hin : AttemptInputOk c) :
    AuthClause (commitRecord s c a i) := by
  classical
  unfold validCommit at hv
  rcases hv with ⟨hterm, hsrc, howner, hmem, hkind, hpol, hreqok, hinvite, hgrant, hrevoke,
    hremove, hsam, hself, henab, henaa, hdisb, hrein⟩
  unfold AuthClause
  simp only [commitRecord]
  refine ⟨?ow, ?priv, ?pol, ?selfr, ?inv, ?gra, ?rev, ?rem, ?samr, ?enab, ?disb, ?rein⟩
  · exact howner
  · intro hp
    simp only [isPrivileged] at hp
    rcases hp with h1 | h2 | h3 | h4 | h5 | h6 | h7 | h8
    · exact (hinvite h1).1
    · exact (hremove h2).1
    · exact (hgrant h3).1
    · exact (hrevoke h4).1
    · exact (henab h5).1
    · exact (henaa h6)
    · exact (hdisb h7).1
    · exact (hrein h8).1
  · intro hp; exact hpol hp
  · intro hsr
    obtain ⟨hsender, htgt, hnonadm, hne⟩ := hself hsr
    exact ⟨hsender, htgt.symm, hnonadm, hne⟩
  · intro hi
    obtain ⟨hadm, hnm, hnl⟩ := hinvite hi
    exact ⟨hnm, hnl⟩
  · intro hg
    obtain ⟨hadm, hm, hna⟩ := hgrant hg
    exact ⟨hm, hna⟩
  · intro hrv
    obtain ⟨hadm, htgtAdm⟩ := hrevoke hrv
    have hpolFalse : c.policyUpdate = false := by
      cases h : c.policyUpdate
      · rfl
      · exfalso; have hk := hin h; rw [hrv] at hk; simp at hk
    have hnon : setNonempty (resultAdmins s c) := hreqok.1
    have hres : resultAdmins s c = setExclude s.admins (setSingleton c.target) := by
      simp [resultAdmins, hpolFalse, hrv]
    rw [hres] at hnon
    rcases hnon with ⟨x, hxadm, hxt⟩
    have hxne : x ≠ c.target := hxt
    refine ⟨htgtAdm, ?_⟩
    refine ⟨x, c.target, ?_⟩
    exact ⟨hxne, hxadm, htgtAdm⟩
  · intro hrm
    obtain ⟨hadm, hm, hne⟩ := hremove hrm
    exact ⟨hm, hne⟩
  · intro hsamk
    obtain ⟨hreq, hown, hne, _⟩ := hsam hsamk
    exact ⟨hreq, hown, hne⟩
  · intro hed
    obtain ⟨hadm, hshape, hen⟩ := henab hed
    exact ⟨hshape, hen⟩
  · intro hdi
    obtain ⟨hadm, hshape, hlc, hreq, hset⟩ := hdisb hdi
    exact ⟨hreq, hshape, hlc, hset⟩
  · intro hri
    exact (hrein hri).2

theorem AuthClause_post (c : ACommit) (s : AState) (h : AuthClause c) :
    AuthClause { c with postMembers := s.members, postAdmins := s.admins } := by
  unfold AuthClause at h ⊢
  exact h


-- ---- from proof stage: authz_helpers2
open Classical

theorem attemptState_blocked (s : AState) (c : ACommit) (hb : outboundBlocked c s) :
    attemptState s c =
      { s with
        commits := putOpt s.commits c.id (commitRecord s c s False)
        dispositions := putOpt s.dispositions c.id .outboundBlocked
        applied := s.applied
        pending := s.pending
        disbandingGate := s.disbandingGate } := by
  simp [attemptState, commitRecord, hb]

theorem attemptState_invalid (s : AState) (c : ACommit) (hb : ¬ outboundBlocked c s)
    (hv : ¬ validCommit c s) :
    attemptState s c =
      { s with
        commits := putOpt s.commits c.id (commitRecord s c s False)
        dispositions := putOpt s.dispositions c.id .authFailed
        applied := s.applied
        pending := s.pending
        disbandingGate := s.disbandingGate } := by
  simp [attemptState, commitRecord, hb, hv]

theorem attemptState_deferred (s : AState) (c : ACommit) (hb : ¬ outboundBlocked c s)
    (hv : validCommit c s) (himm : ¬ (isTerminalKind c.kind = false ∧ s.pending = [])) :
    attemptState s c =
      { s with
        commits := putOpt s.commits c.id (commitRecord s c s False)
        dispositions := putOpt s.dispositions c.id .deferred
        applied := s.applied
        pending := s.pending ++ [c.id]
        disbandingGate := if c.isLocal = true ∧ c.kind = "disband" then true else s.disbandingGate } := by
  simp [attemptState, commitRecord, hb, hv, himm]

theorem attemptState_accepted (s : AState) (c : ACommit) (hb : ¬ outboundBlocked c s)
    (hv : validCommit c s) (ht : isTerminalKind c.kind = false) (hp : s.pending = []) :
    attemptState s c =
      { applyState s c with
        commits := putOpt s.commits c.id (commitRecord s c (applyState s c) True)
        dispositions := putOpt s.dispositions c.id .accepted
        applied := s.applied ++ [c.id]
        pending := s.pending
        disbandingGate := s.disbandingGate } := by
  have hnd : c.kind ≠ "disband" := by
    intro hk; rw [hk] at ht; simp [isTerminalKind] at ht
  simp [attemptState, commitRecord, hb, hv, ht, hp, hnd]

-- resolve location lemmas
theorem resolveState_leaves (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).leaves = (applyState s c).leaves := by simp [resolveState]
theorem resolveState_members (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).members = (applyState s c).members := by simp [resolveState]
theorem resolveState_admins (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).admins = (applyState s c).admins := by simp [resolveState]
theorem resolveState_epoch (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).epoch = s.epoch + 1 := by simp [resolveState, applyState]
theorem resolveState_required (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).required = (applyState s c).required := by simp [resolveState]
theorem resolveState_everRequired (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).everRequiredDisband = (applyState s c).everRequiredDisband := by simp [resolveState]
theorem resolveState_pending (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).pending = [] := by simp [resolveState]
theorem resolveState_applied (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).applied = s.applied ++ [cid] := by simp [resolveState]
theorem resolveState_commits (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).commits = putOpt s.commits cid
      { c with postMembers := (applyState s c).members, postAdmins := (applyState s c).admins } := by
  simp [resolveState]
theorem resolveState_dispositions (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).dispositions = fun id =>
      if decide (id ∈ s.pending) = true then
        some (if id = cid then .accepted else .stale)
      else s.dispositions id := by
  simp [resolveState]

theorem resolveState_terminal (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).terminal = isTerminalKind c.kind := by simp [resolveState]
theorem resolveState_terminalLifecycle (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).terminalLifecycle =
      if c.kind = "disband" then DisbandedLifecycle
      else if c.kind = "reinit" then ReinitializedLifecycle else s.terminalLifecycle := by
  simp [resolveState]
theorem resolveState_terminalAtEpoch (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).terminalAtEpoch =
      if isTerminalKind c.kind = true then s.epoch + 1 else s.terminalAtEpoch := by
  simp [resolveState]
theorem resolveState_gate (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).disbandingGate =
      if c.kind = "disband" then false else s.disbandingGate := by
  simp [resolveState]
theorem resolveState_produceEvents (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).produceEvents = s.produceEvents := by simp [resolveState, applyState]
theorem resolveState_validateEvents (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).validateEvents = s.validateEvents := by simp [resolveState, applyState]

-- applyState fields
theorem applyState_leaves (s : AState) (c : ACommit) :
    (applyState s c).leaves = resultLeaves s.leaves c := by simp [applyState]
theorem applyState_members (s : AState) (c : ACommit) :
    (applyState s c).members = leafAccounts (resultLeaves s.leaves c) := by simp [applyState]
theorem applyState_admins (s : AState) (c : ACommit) :
    (applyState s c).admins = resultAdmins s c := by simp [applyState]
theorem applyState_epoch (s : AState) (c : ACommit) :
    (applyState s c).epoch = s.epoch + 1 := by simp [applyState]
theorem applyState_required (s : AState) (c : ACommit) :
    (applyState s c).required = requiredAfter s c := by simp [applyState]
theorem applyState_everRequired (s : AState) (c : ACommit) :
    (applyState s c).everRequiredDisband = everRequiredAfter s c := by simp [applyState]
theorem applyState_terminal (s : AState) (c : ACommit) :
    (applyState s c).terminal = s.terminal := by simp [applyState]
theorem applyState_terminalLifecycle (s : AState) (c : ACommit) :
    (applyState s c).terminalLifecycle = s.terminalLifecycle := by simp [applyState]
theorem applyState_terminalAtEpoch (s : AState) (c : ACommit) :
    (applyState s c).terminalAtEpoch = s.terminalAtEpoch := by simp [applyState]
theorem applyState_pending (s : AState) (c : ACommit) :
    (applyState s c).pending = s.pending := by simp [applyState]
theorem applyState_gate (s : AState) (c : ACommit) :
    (applyState s c).disbandingGate = s.disbandingGate := by simp [applyState]
theorem applyState_dispositions (s : AState) (c : ACommit) :
    (applyState s c).dispositions = s.dispositions := by simp [applyState]
theorem applyState_commits (s : AState) (c : ACommit) :
    (applyState s c).commits = s.commits := by simp [applyState]
theorem applyState_applied (s : AState) (c : ACommit) :
    (applyState s c).applied = s.applied := by simp [applyState]

theorem validCommit_clauses (c : ACommit) (s : AState) (h : validCommit c s) :
    s.terminal = false ∧ c.sourceEpoch = s.epoch ∧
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
    (c.kind = "reinit" -> s.admins c.committer ∧ c.shape = "inline") := by
  unfold validCommit at h
  exact h

-- list/set helpers
theorem nodup_append_single {α : Type} [DecidableEq α] {l : List α} {x : α}
    (h : l.Nodup) (hx : x ∉ l) : (l ++ [x]).Nodup := by
  rw [List.nodup_append]
  refine ⟨h, by simp, ?_⟩
  intro a ha b hb hne
  have hbx : b = x := by simpa using hb
  apply hx
  rw [← hbx, ← hne]
  exact ha

theorem not_leafAccounts_removeLeaves (leaves : Nat -> Option String) (target : String) :
    ¬ leafAccounts (withoutLeaves leaves (fun l => decide (leaves l = some target))) target := by
  intro h
  rcases h with ⟨l, hl⟩
  unfold withoutLeaves at hl
  by_cases hh : leaves l = some target
  · simp [hh] at hl
  · simp [hh] at hl

theorem leafAccounts_disband (leaf : Nat) (acct a : String) :
    leafAccounts (putOpt emptyMapLeaves leaf acct) a ↔ a = acct := by
  unfold leafAccounts putOpt emptyMapLeaves
  constructor
  · intro h
    rcases h with ⟨l, hl⟩
    by_cases hlk : l = leaf
    · simp [hlk] at hl; exact hl.symm
    · simp [hlk] at hl
  · intro h
    subst h
    exact ⟨leaf, by simp⟩

theorem resultLeaves_disband (leaves : Nat -> Option String) (c : ACommit)
    (h : c.kind = "disband") :
    resultLeaves leaves c = putOpt emptyMapLeaves c.committerLeaf c.committer := by
  simp [resultLeaves, h]


-- ---- from proof stage: authz_extra
open Classical

theorem ne_of_commit_fresh {s : AState} {cid id : Nat} {c : ACommit}
    (hc : s.commits cid = some c) (hf : s.commits id = none) : cid ≠ id := by
  intro h
  rw [h, hf] at hc
  simp at hc

theorem validCommit_same_core {s t : AState} {c : ACommit} (h : validCommit c s)
    (hl : t.leaves = s.leaves) (hm : t.members = s.members) (ha : t.admins = s.admins)
    (he : t.epoch = s.epoch) (hr : t.required = s.required) (ht : t.terminal = s.terminal) :
    validCommit c t := by
  unfold validCommit at h ⊢
  simpa [hl, hm, ha, he, hr, ht, resultingAdminPolicyOk, resultAdmins, resultLeaves] using h

theorem validCommit_commitRecord (s : AState) (c : ACommit) (a : AState) (i : Prop)
    (h : validCommit c s) : validCommit (commitRecord s c a i) s := by
  unfold validCommit at h ⊢
  simp [commitRecord, resultingAdminPolicyOk, resultAdmins, resultLeaves] at h ⊢
  exact h

theorem resultAdmins_unchanged (s : AState) (c : ACommit) (h : ¬ changesPolicy c) :
    resultAdmins s c = s.admins := by
  unfold changesPolicy at h
  have hp : c.policyUpdate = false :=
    Bool.eq_false_iff.mpr (fun ht => h (Or.inl ht))
  have hk1 : c.kind ≠ "disband" := fun hk => h (Or.inr (Or.inr (Or.inr hk)))
  have hk2 : c.kind ≠ "grant" := fun hk => h (Or.inr (Or.inl hk))
  have hk3 : c.kind ≠ "revoke" := fun hk => h (Or.inr (Or.inr (Or.inl hk)))
  simp [resultAdmins, hp, hk1, hk2, hk3]

theorem resultAdmins_policy (s : AState) (c : ACommit) (h : c.policyUpdate = true) :
    resultAdmins s c = c.resultAdmins := by
  simp [resultAdmins, h]

theorem applyState_everRequired_coupled (s : AState) (c : ACommit)
    (h : s.everRequiredDisband = true -> s.required DisbandComponent) :
    (applyState s c).everRequiredDisband = true -> (applyState s c).required DisbandComponent := by
  by_cases hk1 : c.kind = "enable_disband"
  · intro _
    simp [applyState, hk1, requiredAfter, setUnion, setSingleton]
  · by_cases hk2 : c.kind = "enable_account_devices"
    · intro he
      simp [applyState, everRequiredAfter, hk1, hk2] at he
      have hr : s.required DisbandComponent := h he
      simp [applyState, hk2, requiredAfter, setUnion, setSingleton, hr]
    · intro he
      simp [applyState, everRequiredAfter, hk1, hk2] at he
      have hr : s.required DisbandComponent := h he
      simp [applyState, requiredAfter, hk1, hk2, hr]

theorem validCommit_remove_admin_impossible (s : AState) (c : ACommit) (hv : validCommit c s)
    (hcouple : setSubset s.admins s.members ∧
      (∀ a, s.members a ↔ ∃ l, s.leaves l = some a))
    (hkind : c.kind = "remove") (hadmin : s.admins c.target)
    (hpol : c.policyUpdate = false) : False := by
  obtain ⟨_, _, _, _, _, _, hok, _⟩ := validCommit_clauses c s hv
  have hmemsub : s.members c.target := hcouple.1 c.target hadmin
  have hleaf : ∃ l, s.leaves l = some c.target := (hcouple.2 c.target).mp hmemsub
  have hres : resultAdmins s c = s.admins := by
    simp [resultAdmins, hpol, hkind]
  have htarget : leafAccounts (resultLeaves s.leaves c) c.target :=
    hok.2 c.target (by rw [hres]; exact hadmin)
  have hRL : resultLeaves s.leaves c =
      withoutLeaves s.leaves (fun l => decide (s.leaves l = some c.target)) := by
    simp [resultLeaves, hkind]
  rw [hRL] at htarget
  exact not_leafAccounts_removeLeaves s.leaves c.target htarget


-- ---- from proof stage: authz_proof
open Classical

theorem initLeaves_member_iff (a : String) :
    (a = "a0" ∨ a = "a1" ∨ a = "a2") ↔ ∃ l, initLeaves l = some a := by
  constructor
  · intro h
    rcases h with h | h | h
    · exact ⟨0, by simp [initLeaves, h]⟩
    · exact ⟨1, by simp [initLeaves, h]⟩
    · exact ⟨2, by simp [initLeaves, h]⟩
  · intro h
    rcases h with ⟨l, hl⟩
    unfold initLeaves at hl
    by_cases h0 : l = 0
    · simp [h0] at hl; exact Or.inl hl.symm
    · by_cases h1 : l = 1
      · simp [h0, h1] at hl; exact Or.inr (Or.inl hl.symm)
      · by_cases h2 : l = 2
        · simp [h0, h1, h2] at hl; exact Or.inr (Or.inr hl.symm)
        · by_cases h3 : l = 3
          · simp [h0, h1, h2, h3] at hl; exact Or.inr (Or.inr hl.symm)
          · simp [h0, h1, h2, h3] at hl

theorem initAuthInv : AuthInv initState := by
  refine ⟨?auth, ?couple, ?disp, ?terminal, ?epochPos, ?appliedNodup, ?pendingNodup,
    ?appliedExist, ?pendingExist, ?pendingValid, ?pendingNotApplied, ?pendingSnap, ?sourceClass⟩
  · refine ⟨?_, ?_⟩
    · intro cid c hc hv
      simp [initState] at hc
    · intro a b ca cb ha hb hca hcb hsrc
      simp [initState] at ha
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
    · exact ⟨"a0", Or.inl rfl⟩
    · intro x hx
      rcases hx with rfl | rfl <;> simp [initState]
    · intro a
      exact initLeaves_member_iff a
    · intro h
      simp [initState] at h
    · intro cid c hcid hmem
      simp [initState] at hcid
    · intro cid c hcid
      simp [initState] at hcid
  · refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · intro cid c hc
      simp [initState] at hc
    · intro cid c hc
      simp [initState] at hc
    · simp [initState]
    · intro cid c hcid hmem
      simp [initState] at hcid
    · intro cid
      constructor
      · intro h; rcases h with ⟨c, hc⟩; simp [initState] at hc
      · intro h; rcases h with ⟨d, hd⟩; simp [initState] at hd
  · refine ⟨?_, ?_, ?_, ?_⟩
    · intro ht
      simp [initState] at ht
    · constructor
      · intro h; rcases h with ⟨cid, happ, c, hc, _⟩; simp [initState] at happ
      · intro h; simp [initState] at h
    · intro h
      simp [initState] at h
    · intro cid c hc
      simp [initState] at hc
  · simp [initState]
  · simp [initState]
  · simp [initState]
  · intro cid h; simp [initState] at h
  · intro cid h; simp [initState] at h
  · intro cid h c hc; simp [initState] at h
  · intro cid h; simp [initState] at h
  · intro cid h; simp [initState] at h
  · intro cid c hc hv; simp [initState] at hc


-- ---- from proof stage: authz_pres1
open Classical

noncomputable def noEffectState (s : AState) (c : ACommit) (d : Disp) : AState :=
  { s with
      commits := putOpt s.commits c.id (commitRecord s c s False)
      dispositions := putOpt s.dispositions c.id d }

theorem noEffectState_commits_new (s : AState) (c : ACommit) (d : Disp) :
    (noEffectState s c d).commits c.id = some (commitRecord s c s False) := by
  simp [noEffectState, putOpt]

theorem noEffectState_disp_new (s : AState) (c : ACommit) (d : Disp) :
    (noEffectState s c d).dispositions c.id = some d := by
  simp [noEffectState, putOpt]

theorem noEffectState_commits_other (s : AState) (c : ACommit) (d : Disp)
    (cid : Nat) (c0 : ACommit) (hne : cid ≠ c.id) (hc : s.commits cid = some c0) :
    (noEffectState s c d).commits cid = some c0 := by
  simp [noEffectState, putOpt, hne, hc]

theorem noEffectState_disp_other (s : AState) (c : ACommit) (d : Disp)
    (cid : Nat) (hne : cid ≠ c.id) :
    (noEffectState s c d).dispositions cid = s.dispositions cid := by
  simp [noEffectState, putOpt, hne]

theorem noEffectState_preserves (s : AState) (c : ACommit) (hinv : AuthInv s)
    (hfresh : s.commits c.id = none) (d : Disp) (hacc : d ≠ .accepted)
    (hdef : d ≠ .deferred) (hstale : d ≠ .stale)
    (hmatch : d = .outboundBlocked ↔ outboundBlocked c s) :
    AuthInv (noEffectState s c d) := by
  have hne_fresh : ∀ cid c0, s.commits cid = some c0 -> cid ≠ c.id :=
    fun cid c0 hc => ne_of_commit_fresh hc hfresh
  have hdisp_old : ∀ cid, cid ≠ c.id ->
      (noEffectState s c d).dispositions cid = s.dispositions cid :=
    fun cid hne => noEffectState_disp_other s c d cid hne
  have hnew_not_validated : ¬ validated (noEffectState s c d) c.id := by
    unfold validated
    rw [noEffectState_disp_new]
    intro h
    rcases h with h | h | h
    · exact hacc (Option.some.inj h)
    · exact hdef (Option.some.inj h)
    · exact hstale (Option.some.inj h)
  have hd_cases : d = .authFailed ∨ d = .outboundBlocked := by
    cases d with
    | accepted => exact False.elim (hacc rfl)
    | deferred => exact False.elim (hdef rfl)
    | stale => exact False.elim (hstale rfl)
    | authFailed => exact Or.inl rfl
    | outboundBlocked => exact Or.inr rfl
  have hs_l : (noEffectState s c d).leaves = s.leaves := by simp [noEffectState]
  have hs_m : (noEffectState s c d).members = s.members := by simp [noEffectState]
  have hs_a : (noEffectState s c d).admins = s.admins := by simp [noEffectState]
  have hs_e : (noEffectState s c d).epoch = s.epoch := by simp [noEffectState]
  have hs_r : (noEffectState s c d).required = s.required := by simp [noEffectState]
  have hs_t : (noEffectState s c d).terminal = s.terminal := by simp [noEffectState]
  have hs_tl : (noEffectState s c d).terminalLifecycle = s.terminalLifecycle := by
    simp [noEffectState]
  have hs_te : (noEffectState s c d).terminalAtEpoch = s.terminalAtEpoch := by
    simp [noEffectState]
  have hs_app : (noEffectState s c d).applied = s.applied := by simp [noEffectState]
  have hs_pend : (noEffectState s c d).pending = s.pending := by simp [noEffectState]
  have hnot_applied_fresh : c.id ∉ s.applied := by
    intro hmem
    rcases hinv.appliedExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx
    simp at hx
  have hnot_pending_fresh : c.id ∉ s.pending := by
    intro hmem
    rcases hinv.pendingExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx
    simp at hx
  refine ⟨?auth, ?couple, ?disp, ?terminal, ?epochPos, ?applNodup, ?pendNodup,
    ?applExist, ?pendExist, ?pendValid, ?pendNotApplied, ?pendSnap, ?sourceClass⟩
  · refine ⟨?_, ?_⟩
    · intro cid c0 hc' hv'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c s False := by
          rw [noEffectState_commits_new] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        exact False.elim (hnew_not_validated hv')
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'
          simp [noEffectState, putOpt, hcid] at htmp
          exact htmp
        have hv_old : validated s cid := by
          unfold validated at hv' ⊢
          rwa [hdisp_old cid hcid] at hv'
        exact hinv.auth.1 cid c0 hc_old hv_old
    · intro a b ca cb ha hb hca hcb hsrc
      have ha_old : a ∈ s.applied := by simpa [hs_app] using ha
      have hb_old : b ∈ s.applied := by simpa [hs_app] using hb
      have hne_a : a ≠ c.id := by
        intro h; subst a
        rcases hinv.appliedExist c.id ha_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hne_b : b ≠ c.id := by
        intro h; subst b
        rcases hinv.appliedExist c.id hb_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hca_old : s.commits a = some ca := by
        have htmp := hca; simp [noEffectState, putOpt, hne_a] at htmp; exact htmp
      have hcb_old : s.commits b = some cb := by
        have htmp := hcb; simp [noEffectState, putOpt, hne_b] at htmp; exact htmp
      exact hinv.auth.2 a b ca cb ha_old hb_old hca_old hcb_old hsrc
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
    · simpa [hs_a] using hinv.couple.1
    · intro x hx
      have hmem : s.admins x := by simpa [hs_a] using hx
      exact hinv.couple.2.1 x hmem
    · intro a
      have hmem : s.members a ↔ (∃ l, s.leaves l = some a) := hinv.couple.2.2.1 a
      simpa [hs_l, hs_m] using hmem
    · intro he
      have he' : s.everRequiredDisband = true := by simpa [noEffectState] using he
      have hr : s.required DisbandComponent := hinv.couple.2.2.2.1 he'
      simpa [hs_r] using hr
    · intro cid c0 hmem hc'
      have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
      have hne : cid ≠ c.id :=
        fun h => by
          subst cid
          rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
          rw [hfresh] at hx; simp at hx
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [noEffectState, putOpt, hne] at htmp; exact htmp
      exact hinv.couple.2.2.2.2.1 cid c0 hmem_old hc_old
    · intro cid c0 hc' hcond
      by_cases hcid : cid = c.id
      · subst cid
        have hdispnew : (noEffectState s c d).dispositions c.id = some d :=
          noEffectState_disp_new s c d
        rcases hd_cases with hd | hd
        · exact Or.inl (by rw [hdispnew, hd])
        · exact Or.inr (by rw [hdispnew, hd])
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.couple.2.2.2.2.2 cid c0 hc_old hcond
        rcases hold with h | h
        · exact Or.inl (by rw [hdisp_old cid hcid, h])
        · exact Or.inr (by rw [hdisp_old cid hcid, h])
  · refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro h
          rw [noEffectState_disp_new] at h
          exact False.elim (hacc (Option.some.inj h))
        · intro h
          rw [hs_app] at h
          exact False.elim (hnot_applied_fresh h)
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
        rw [hdisp_old cid hcid]
        have hhold := hinv.disp.1 cid c0 hc_old
        rw [hs_app]
        exact hhold
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro h
          rw [noEffectState_disp_new] at h
          exact False.elim (hdef (Option.some.inj h))
        · intro h
          rw [hs_pend] at h
          exact False.elim (hnot_pending_fresh h)
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
        rw [hdisp_old cid hcid]
        have hhold := hinv.disp.2.1 cid c0 hc_old
        rw [hs_pend]
        exact hhold
    · have hlen : (noEffectState s c d).applied.length = s.applied.length := by
        simp [noEffectState]
      rw [hlen, hs_e]
      exact hinv.disp.2.2.1
    · intro cid c0 hmem hc'
      have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
      have hne : cid ≠ c.id := fun h => by
        subst cid
        rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [noEffectState, putOpt, hne] at htmp; exact htmp
      have hhold := hinv.disp.2.2.2.1 cid c0 hmem_old hc_old
      simpa [hs_e] using hhold
    · intro cid
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro _; exact ⟨d, noEffectState_disp_new s c d⟩
        · intro _; exact ⟨commitRecord s c s False, noEffectState_commits_new s c d⟩
      · have hciff : (∃ x, (noEffectState s c d).commits cid = some x) ↔
            (∃ x, s.commits cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            have htmp := hx; simp [noEffectState, putOpt, hcid] at htmp
            exact ⟨x, htmp⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, noEffectState_commits_other s c d cid x hcid hx⟩
        have hdiff : (∃ x, (noEffectState s c d).dispositions cid = some x) ↔
            (∃ x, s.dispositions cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            rw [hdisp_old cid hcid] at hx
            exact ⟨x, hx⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, by rw [hdisp_old cid hcid]; exact hx⟩
        exact hciff.trans ((hinv.disp.2.2.2.2 cid).trans hdiff.symm)
  · refine ⟨?_, ?_, ?_, ?_⟩
    · intro hterm
      have hterm_old : s.terminal = true := by simpa [hs_t] using hterm
      rcases hinv.terminal.1 hterm_old with ⟨hp0, hteq, hlc, hsrc⟩
      refine ⟨?_, ?_, ?_, ?_⟩
      · rw [hs_pend]; exact hp0
      · rw [hs_te, hs_e]; exact hteq
      · rw [hs_tl]; exact hlc
      · intro cid c0 hc' hv'
        by_cases hcid : cid = c.id
        · subst cid
          have hc_eq : c0 = commitRecord s c s False := by
            rw [noEffectState_commits_new] at hc'
            exact (Option.some.inj hc').symm
          subst c0
          exact False.elim (hnew_not_validated hv')
        · have hc_old : s.commits cid = some c0 := by
            have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
          have hv_old : validated s cid := by
            unfold validated at hv' ⊢
            rwa [hdisp_old cid hcid] at hv'
          have hold := hsrc cid c0 hc_old hv_old
          simpa [hs_te] using hold
    · constructor
      · rintro ⟨cid, hmem, c0, hc', hkind⟩
        have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
        have hne : cid ≠ c.id := fun h => by
          subst cid
          rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
          rw [hfresh] at hx; simp at hx
        have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [noEffectState, putOpt, hne] at htmp; exact htmp
        have hold : ∃ cid, cid ∈ s.applied ∧ ∃ c0, s.commits cid = some c0 ∧
            (c0.kind = "disband" ∨ c0.kind = "reinit") :=
          ⟨cid, hmem_old, c0, hc_old, hkind⟩
        have hterm_old : s.terminal = true := (hinv.terminal.2.1).mp hold
        simpa [hs_t] using hterm_old
      · intro ht
        have ht_old : s.terminal = true := by simpa [hs_t] using ht
        rcases (hinv.terminal.2.1).mpr ht_old with ⟨cid, hmem_old, c0, hc_old, hkind⟩
        have hne : cid ≠ c.id := fun h => by
          subst cid
          rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
          rw [hfresh] at hx; simp at hx
        refine ⟨cid, by simpa [hs_app] using hmem_old, c0, ?_, hkind⟩
        exact noEffectState_commits_other s c d cid c0 hne hc_old
    · intro h
      have hterm_old : s.terminal = true := by simpa [hs_t] using h.1
      have hlc_old : s.terminalLifecycle = DisbandedLifecycle := by simpa [hs_tl] using h.2
      rcases hinv.terminal.2.2.1 ⟨hterm_old, hlc_old⟩ with
        ⟨cid, hmem_old, c0, hc_old, hkind, hsrc, hmem, hleaves⟩
      have hne : cid ≠ c.id := fun hh => by
        subst cid
        rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      refine ⟨cid, ?_, c0, ?_, hkind, hsrc, ?_, ?_⟩
      · simpa [hs_app] using hmem_old
      · exact noEffectState_commits_other s c d cid c0 hne hc_old
      · intro a; simpa [hs_m] using hmem a
      · intro l; simpa [hs_l] using hleaves l
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c s False := by
          rw [noEffectState_commits_new] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        have hdispnew : (noEffectState s c d).dispositions c.id = some d :=
          noEffectState_disp_new s c d
        rw [hdispnew]
        constructor
        · intro hlhs
          have hbm : outboundBlocked c s := by
            simpa [outboundBlocked, commitRecord] using hlhs
          have hd : d = .outboundBlocked := hmatch.mpr hbm
          rw [hd]
        · intro h
          have hd : d = .outboundBlocked := Option.some.inj h
          have hbm : outboundBlocked c s := hmatch.mp hd
          simpa [outboundBlocked, commitRecord] using hbm
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.terminal.2.2.2 cid c0 hc_old
        rw [hdisp_old cid hcid]
        exact hold
  · rw [hs_e]; exact hinv.epochPos
  · rw [hs_app]; exact hinv.appliedNodup
  · rw [hs_pend]; exact hinv.pendingNodup
  · intro cid hmem
    have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
    rcases hinv.appliedExist cid hmem_old with ⟨x, hx⟩
    have hne := hne_fresh cid x hx
    exact ⟨x, noEffectState_commits_other s c d cid x hne hx⟩
  · intro cid hmem
    have hmem_old : cid ∈ s.pending := by simpa [hs_pend] using hmem
    rcases hinv.pendingExist cid hmem_old with ⟨x, hx⟩
    have hne := hne_fresh cid x hx
    exact ⟨x, noEffectState_commits_other s c d cid x hne hx⟩
  · intro cid hmem c0 hc'
    have hmem_old : cid ∈ s.pending := by simpa [hs_pend] using hmem
    have hne : cid ≠ c.id := by
      intro h; subst cid
      rcases hinv.pendingExist c.id hmem_old with ⟨x, hx⟩
      rw [hfresh] at hx; simp at hx
    have hc_old : s.commits cid = some c0 := by
      have htmp := hc'; simp [noEffectState, putOpt, hne] at htmp; exact htmp
    exact validCommit_same_core (hinv.pendingValid cid hmem_old c0 hc_old)
      (by simp [noEffectState]) (by simp [noEffectState]) (by simp [noEffectState])
      (by simp [noEffectState]) (by simp [noEffectState]) (by simp [noEffectState])
  · intro cid hmem
    have hmem_old : cid ∈ s.pending := by simpa [hs_pend] using hmem
    have hnot_old : cid ∉ s.applied := hinv.pendingNotApplied cid hmem_old
    simpa [hs_app] using hnot_old
  · intro cid hmem c0 hc'
    have hmem_old : cid ∈ s.pending := by simpa [hs_pend] using hmem
    have hne : cid ≠ c.id := by
      intro h; subst cid
      rcases hinv.pendingExist c.id hmem_old with ⟨x, hx⟩
      rw [hfresh] at hx; simp at hx
    have hc_old : s.commits cid = some c0 := by
      have htmp := hc'; simp [noEffectState, putOpt, hne] at htmp; exact htmp
    rcases hinv.pendingSnap cid hmem_old c0 hc_old with ⟨hl, hm, ha, hr⟩
    refine ⟨?_, ?_, ?_, ?_⟩
    · intro l; rw [hs_l]; exact hl l
    · intro a; rw [hs_m]; exact hm a
    · intro a; rw [hs_a]; exact ha a
    · intro r; rw [hs_r]; exact hr r
  · intro cid c0 hc' hv'
    by_cases hcid : cid = c.id
    · subst cid
      have hc_eq : c0 = commitRecord s c s False := by
        rw [noEffectState_commits_new] at hc'
        exact (Option.some.inj hc').symm
      subst c0
      exact False.elim (hnew_not_validated hv')
    · have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [noEffectState, putOpt, hcid] at htmp; exact htmp
      have hv_old : validated s cid := by
        unfold validated at hv' ⊢
        rwa [hdisp_old cid hcid] at hv'
      rcases hinv.sourceClass cid c0 hc_old hv_old with ⟨himp1, himp2⟩
      constructor
      · intro hd
        have hd_old : s.dispositions cid = some .deferred := by
          rw [hdisp_old cid hcid] at hd; exact hd
        rw [hs_e]
        exact himp1 hd_old
      · intro ho
        have ho_old : s.dispositions cid = some .accepted ∨
            s.dispositions cid = some .stale := by
          rw [hdisp_old cid hcid] at ho; exact ho
        rw [hs_e]
        exact himp2 ho_old


-- ---- from proof stage: authz_pres2
open Classical

noncomputable def deferredState (s : AState) (c : ACommit) : AState :=
  { s with
      commits := putOpt s.commits c.id (commitRecord s c s False)
      dispositions := putOpt s.dispositions c.id .deferred
      applied := s.applied
      pending := s.pending ++ [c.id]
      disbandingGate := if c.isLocal = true ∧ c.kind = "disband" then true else s.disbandingGate }

theorem attemptState_deferred_eq (s : AState) (c : ACommit) (hb : ¬ outboundBlocked c s)
    (hv : validCommit c s) (himm : ¬ (isTerminalKind c.kind = false ∧ s.pending = [])) :
    attemptState s c = deferredState s c := by
  simpa [deferredState] using attemptState_deferred s c hb hv himm

theorem deferredState_preserves (s : AState) (c : ACommit) (hinv : AuthInv s)
    (hin : AttemptInputOk c) (hfresh : s.commits c.id = none)
    (hb : ¬ outboundBlocked c s) (hv : validCommit c s)
    (himm : ¬ (isTerminalKind c.kind = false ∧ s.pending = [])) :
    AuthInv (deferredState s c) := by
  have hv_src : c.sourceEpoch = s.epoch := (validCommit_clauses c s hv).2.1
  have hnew_mc : (deferredState s c).commits c.id = some (commitRecord s c s False) := by
    simp [deferredState, putOpt]
  have hnew_disp : (deferredState s c).dispositions c.id = some .deferred := by
    simp [deferredState, putOpt]
  have hne_fresh : ∀ cid c0, s.commits cid = some c0 -> cid ≠ c.id :=
    fun cid c0 hc => ne_of_commit_fresh hc hfresh
  have hdisp_old : ∀ cid, cid ≠ c.id ->
      (deferredState s c).dispositions cid = s.dispositions cid :=
    fun cid hne => by simp [deferredState, putOpt, hne]
  have hcomm_old : ∀ cid c0, cid ≠ c.id -> s.commits cid = some c0 ->
      (deferredState s c).commits cid = some c0 :=
    fun cid c0 hne hc => by simp [deferredState, putOpt, hne, hc]
  have hs_l : (deferredState s c).leaves = s.leaves := by simp [deferredState]
  have hs_m : (deferredState s c).members = s.members := by simp [deferredState]
  have hs_a : (deferredState s c).admins = s.admins := by simp [deferredState]
  have hs_e : (deferredState s c).epoch = s.epoch := by simp [deferredState]
  have hs_r : (deferredState s c).required = s.required := by simp [deferredState]
  have hs_t : (deferredState s c).terminal = s.terminal := by simp [deferredState]
  have hs_tl : (deferredState s c).terminalLifecycle = s.terminalLifecycle := by
    simp [deferredState]
  have hs_te : (deferredState s c).terminalAtEpoch = s.terminalAtEpoch := by
    simp [deferredState]
  have hs_app : (deferredState s c).applied = s.applied := by simp [deferredState]
  have hs_pend : (deferredState s c).pending = s.pending ++ [c.id] := by
    simp [deferredState]
  have hnot_applied_fresh : c.id ∉ s.applied := by
    intro hmem
    rcases hinv.appliedExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx; simp at hx
  have hnot_pending_fresh : c.id ∉ s.pending := by
    intro hmem
    rcases hinv.pendingExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx; simp at hx
  have hnew_clause : AuthClause (commitRecord s c s False) :=
    validCommit_AuthClause s c s False hv hin
  have hnew_valid : validCommit (commitRecord s c s False) (deferredState s c) := by
    have h1 : validCommit (commitRecord s c s False) s := validCommit_commitRecord s c s False hv
    exact validCommit_same_core h1 (by simp [deferredState]) (by simp [deferredState])
      (by simp [deferredState]) (by simp [deferredState]) (by simp [deferredState])
      (by simp [deferredState])
  have hnew_snap : SnapEq (deferredState s c) (commitRecord s c s False) := by
    refine ⟨?_, ?_, ?_, ?_⟩
    · intro l; simp [deferredState, commitRecord]
    · intro a; simp [deferredState, commitRecord]
    · intro a; simp [deferredState, commitRecord]
    · intro r; simp [deferredState, commitRecord]
  have hnew_kind_ne : True := trivial
  refine ⟨?auth, ?couple, ?disp, ?terminal, ?epochPos, ?applNodup, ?pendNodup,
    ?applExist, ?pendExist, ?pendValid, ?pendNotApplied, ?pendSnap, ?sourceClass⟩
  · refine ⟨?_, ?_⟩
    · intro cid c0 hc' hv'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c s False := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        exact hnew_clause
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
        have hv_old : validated s cid := by
          unfold validated at hv' ⊢
          rwa [hdisp_old cid hcid] at hv'
        exact hinv.auth.1 cid c0 hc_old hv_old
    · intro a b ca cb ha hb' hca hcb hsrc
      have ha_old : a ∈ s.applied := by simpa [hs_app] using ha
      have hb_old : b ∈ s.applied := by simpa [hs_app] using hb'
      have hne_a : a ≠ c.id := fun h => by
        subst a
        rcases hinv.appliedExist c.id ha_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hne_b : b ≠ c.id := fun h => by
        subst b
        rcases hinv.appliedExist c.id hb_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hca_old : s.commits a = some ca := by
        have htmp := hca; simp [deferredState, putOpt, hne_a] at htmp; exact htmp
      have hcb_old : s.commits b = some cb := by
        have htmp := hcb; simp [deferredState, putOpt, hne_b] at htmp; exact htmp
      exact hinv.auth.2 a b ca cb ha_old hb_old hca_old hcb_old hsrc
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
    · simpa [hs_a] using hinv.couple.1
    · intro x hx
      have hadm : s.admins x := by simpa [hs_a] using hx
      exact hinv.couple.2.1 x hadm
    · intro a
      have hmem : s.members a ↔ (∃ l, s.leaves l = some a) := hinv.couple.2.2.1 a
      simpa [hs_l, hs_m] using hmem
    · intro he
      have he' : s.everRequiredDisband = true := by simpa [deferredState] using he
      have hr : s.required DisbandComponent := hinv.couple.2.2.2.1 he'
      simpa [hs_r] using hr
    · intro cid c0 hmem hc'
      have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
      have hne : cid ≠ c.id := fun h => by
        subst cid
        rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [deferredState, putOpt, hne] at htmp; exact htmp
      exact hinv.couple.2.2.2.2.1 cid c0 hmem_old hc_old
    · intro cid c0 hc' hcond
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c s False := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        have hcond_c : c.kind = "remove" ∧ s.admins c.target ∧ c.policyUpdate = false := by
          simpa [commitRecord] using hcond
        exact False.elim (validCommit_remove_admin_impossible s c hv
          ⟨hinv.couple.2.1, hinv.couple.2.2.1⟩ hcond_c.1 hcond_c.2.1 hcond_c.2.2)
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.couple.2.2.2.2.2 cid c0 hc_old hcond
        rcases hold with h | h
        · exact Or.inl (by rw [hdisp_old cid hcid, h])
        · exact Or.inr (by rw [hdisp_old cid hcid, h])
  · refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro h
          rw [hnew_disp] at h
          exact False.elim (by simp at h)
        · intro h
          rw [hs_app] at h
          exact False.elim (hnot_applied_fresh h)
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
        rw [hdisp_old cid hcid, hs_app]
        exact hinv.disp.1 cid c0 hc_old
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro _; simp [hs_pend, List.mem_append]
        · intro _; exact hnew_disp
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
        have hmem_iff : cid ∈ s.pending ↔ cid ∈ s.pending ++ [c.id] := by
          constructor
          · intro h; exact List.mem_append_left _ h
          · intro h
            rcases List.mem_append.mp h with h' | h'
            · exact h'
            · simp at h'; exact False.elim (hcid h')
        rw [hdisp_old cid hcid, hs_pend, ← hmem_iff]
        exact hinv.disp.2.1 cid c0 hc_old
    · have hlen : (deferredState s c).applied.length = s.applied.length := by
        simp [deferredState]
      rw [hlen, hs_e]
      exact hinv.disp.2.2.1
    · intro cid c0 hmem hc'
      have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
      have hne : cid ≠ c.id := fun h => by
        subst cid
        rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
        rw [hfresh] at hx; simp at hx
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [deferredState, putOpt, hne] at htmp; exact htmp
      have hhold := hinv.disp.2.2.2.1 cid c0 hmem_old hc_old
      simpa [hs_e] using hhold
    · intro cid
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro _; exact ⟨.deferred, hnew_disp⟩
        · intro _; exact ⟨commitRecord s c s False, hnew_mc⟩
      · have hciff : (∃ x, (deferredState s c).commits cid = some x) ↔
            (∃ x, s.commits cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            have htmp := hx; simp [deferredState, putOpt, hcid] at htmp
            exact ⟨x, htmp⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, hcomm_old cid x hcid hx⟩
        have hdiff : (∃ x, (deferredState s c).dispositions cid = some x) ↔
            (∃ x, s.dispositions cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            rw [hdisp_old cid hcid] at hx
            exact ⟨x, hx⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, by rw [hdisp_old cid hcid]; exact hx⟩
        exact hciff.trans ((hinv.disp.2.2.2.2 cid).trans hdiff.symm)
  · refine ⟨?_, ?_, ?_, ?_⟩
    · intro hterm
      have htermm : (deferredState s c).terminal = true := hterm
      have htermm' : s.terminal = true := by simpa [hs_t] using htermm
      have hfalse : s.terminal = false := (validCommit_clauses c s hv).1
      rw [hfalse] at htermm'; simp at htermm'
    · constructor
      · rintro ⟨cid, hmem, c0, hc', hkind⟩
        have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
        have hne : cid ≠ c.id := fun h => by
          subst cid
          rcases hinv.appliedExist c.id hmem_old with ⟨x, hx⟩
          rw [hfresh] at hx; simp at hx
        have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hne] at htmp; exact htmp
        have hold : ∃ cid, cid ∈ s.applied ∧ ∃ c0, s.commits cid = some c0 ∧
            (c0.kind = "disband" ∨ c0.kind = "reinit") :=
          ⟨cid, hmem_old, c0, hc_old, hkind⟩
        have hterm_old : s.terminal = true := (hinv.terminal.2.1).mp hold
        have hfalse : s.terminal = false := (validCommit_clauses c s hv).1
        rw [hfalse] at hterm_old; simp at hterm_old
      · intro ht
        have ht' : (deferredState s c).terminal = true := ht
        have ht_old : s.terminal = true := by simpa [hs_t] using ht'
        have hfalse : s.terminal = false := (validCommit_clauses c s hv).1
        rw [hfalse] at ht_old; simp at ht_old
    · intro h
      have hterm' : (deferredState s c).terminal = true := h.1
      have ht_old : s.terminal = true := by simpa [hs_t] using hterm'
      have hfalse : s.terminal = false := (validCommit_clauses c s hv).1
      rw [hfalse] at ht_old; simp at ht_old
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c s False := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        rw [hnew_disp]
        constructor
        · intro hlhs
          have hbm : outboundBlocked c s := by
            simpa [outboundBlocked, commitRecord] using hlhs
          exact False.elim (hb hbm)
        · intro h
          simp at h
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.terminal.2.2.2 cid c0 hc_old
        rw [hdisp_old cid hcid]
        exact hold
  · rw [hs_e]; exact hinv.epochPos
  · rw [hs_app]; exact hinv.appliedNodup
  · rw [hs_pend]
    exact nodup_append_single hinv.pendingNodup hnot_pending_fresh
  · intro cid hmem
    have hmem_old : cid ∈ s.applied := by simpa [hs_app] using hmem
    rcases hinv.appliedExist cid hmem_old with ⟨x, hx⟩
    have hne := hne_fresh cid x hx
    exact ⟨x, hcomm_old cid x hne hx⟩
  · intro cid hmem
    rw [hs_pend] at hmem
    rcases List.mem_append.mp hmem with hmem_old | hmem_eq
    · have hne : cid ≠ c.id := by
        intro h; subst cid; exact hnot_pending_fresh hmem_old
      rcases hinv.pendingExist cid hmem_old with ⟨x, hx⟩
      exact ⟨x, hcomm_old cid x hne hx⟩
    · simp at hmem_eq
      subst hmem_eq
      exact ⟨commitRecord s c s False, hnew_mc⟩
  · intro cid hmem c0 hc'
    rw [hs_pend] at hmem
    rcases List.mem_append.mp hmem with hmem_old | hmem_eq
    · have hne : cid ≠ c.id := by
        intro h; subst cid; exact hnot_pending_fresh hmem_old
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [deferredState, putOpt, hne] at htmp; exact htmp
      exact validCommit_same_core (hinv.pendingValid cid hmem_old c0 hc_old)
        (by simp [deferredState]) (by simp [deferredState]) (by simp [deferredState])
        (by simp [deferredState]) (by simp [deferredState]) (by simp [deferredState])
    · have hcid : cid = c.id := by simpa using hmem_eq
      subst cid
      have hc_eq : c0 = commitRecord s c s False := by
        rw [hnew_mc] at hc'
        exact (Option.some.inj hc').symm
      subst c0
      exact hnew_valid
  · intro cid hmem
    rw [hs_pend] at hmem
    rcases List.mem_append.mp hmem with hmem_old | hmem_eq
    · have hnot := hinv.pendingNotApplied cid hmem_old
      simpa [hs_app] using hnot
    · have hcid : cid = c.id := by simpa using hmem_eq
      subst cid
      simpa [hs_app] using hnot_applied_fresh
  · intro cid hmem c0 hc'
    rw [hs_pend] at hmem
    rcases List.mem_append.mp hmem with hmem_old | hmem_eq
    · have hne : cid ≠ c.id := by
        intro h; subst cid; exact hnot_pending_fresh hmem_old
      have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [deferredState, putOpt, hne] at htmp; exact htmp
      rcases hinv.pendingSnap cid hmem_old c0 hc_old with ⟨hl, hm, ha, hr⟩
      refine ⟨?_, ?_, ?_, ?_⟩
      · intro l; rw [hs_l]; exact hl l
      · intro a; rw [hs_m]; exact hm a
      · intro a; rw [hs_a]; exact ha a
      · intro r; rw [hs_r]; exact hr r
    · have hcid : cid = c.id := by simpa using hmem_eq
      subst cid
      have hc_eq : c0 = commitRecord s c s False := by
        rw [hnew_mc] at hc'
        exact (Option.some.inj hc').symm
      subst c0
      exact hnew_snap
  · intro cid c0 hc' hv'
    by_cases hcid : cid = c.id
    · subst cid
      have hc_eq : c0 = commitRecord s c s False := by
        rw [hnew_mc] at hc'
        exact (Option.some.inj hc').symm
      subst c0
      constructor
      · intro _
        rw [hs_e]
        simpa [deferredState, commitRecord] using hv_src
      · intro ho
        rcases ho with ho | ho
        · rw [hnew_disp] at ho; simp at ho
        · rw [hnew_disp] at ho; simp at ho
    · have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [deferredState, putOpt, hcid] at htmp; exact htmp
      have hv_old : validated s cid := by
        unfold validated at hv' ⊢
        rwa [hdisp_old cid hcid] at hv'
      rcases hinv.sourceClass cid c0 hc_old hv_old with ⟨himp1, himp2⟩
      constructor
      · intro hd
        have hd_old : s.dispositions cid = some .deferred := by
          rw [hdisp_old cid hcid] at hd; exact hd
        rw [hs_e]; exact himp1 hd_old
      · intro ho
        have ho_old : s.dispositions cid = some .accepted ∨
            s.dispositions cid = some .stale := by
          rw [hdisp_old cid hcid] at ho; exact ho
        rw [hs_e]; exact himp2 ho_old


-- ---- from proof stage: authz_pres3
open Classical

noncomputable def acceptedState (s : AState) (c : ACommit) : AState :=
  { applyState s c with
      commits := putOpt s.commits c.id (commitRecord s c (applyState s c) True)
      dispositions := putOpt s.dispositions c.id .accepted
      applied := s.applied ++ [c.id]
      pending := s.pending
      disbandingGate := s.disbandingGate }

theorem attemptState_accepted_eq (s : AState) (c : ACommit) (hb : ¬ outboundBlocked c s)
    (hv : validCommit c s) (ht : isTerminalKind c.kind = false) (hp : s.pending = []) :
    attemptState s c = acceptedState s c := by
  apply Eq.trans (attemptState_accepted s c hb hv ht hp)
  rfl

theorem acceptedState_preserves (s : AState) (c : ACommit) (hinv : AuthInv s)
    (hin : AttemptInputOk c) (hfresh : s.commits c.id = none)
    (hb : ¬ outboundBlocked c s) (hv : validCommit c s)
    (ht : isTerminalKind c.kind = false) (hp : s.pending = []) :
    AuthInv (acceptedState s c) := by
  have hclauses := validCommit_clauses c s hv
  obtain ⟨hterm0, hsrc0, howner, hmem0, hkind0, hpol0, hok0, hinvite0, hgrant0,
    hrevoke0, hremove0, hsam0, hself0, henab0, henaa0, hdisb0, hrein0⟩ := hclauses
  have hnew_mc : (acceptedState s c).commits c.id =
      some (commitRecord s c (applyState s c) True) := by
    simp [acceptedState, putOpt]
  have hnew_disp : (acceptedState s c).dispositions c.id = some .accepted := by
    simp [acceptedState, putOpt]
  have hne_fresh : ∀ cid c0, s.commits cid = some c0 -> cid ≠ c.id :=
    fun cid c0 hc => ne_of_commit_fresh hc hfresh
  have hdisp_old : ∀ cid, cid ≠ c.id ->
      (acceptedState s c).dispositions cid = s.dispositions cid :=
    fun cid hne => by simp [acceptedState, putOpt, hne]
  have hcomm_old : ∀ cid c0, cid ≠ c.id -> s.commits cid = some c0 ->
      (acceptedState s c).commits cid = some c0 :=
    fun cid c0 hne hc => by simp [acceptedState, putOpt, hne, hc]
  have hs_l : (acceptedState s c).leaves = resultLeaves s.leaves c := by
    simp [acceptedState, applyState]
  have hs_m : (acceptedState s c).members = leafAccounts (resultLeaves s.leaves c) := by
    simp [acceptedState, applyState]
  have hs_a : (acceptedState s c).admins = resultAdmins s c := by
    simp [acceptedState, applyState]
  have hs_e : (acceptedState s c).epoch = s.epoch + 1 := by
    simp [acceptedState, applyState]
  have hs_r : (acceptedState s c).required = requiredAfter s c := by
    simp [acceptedState, applyState]
  have hs_ev : (acceptedState s c).everRequiredDisband = everRequiredAfter s c := by
    simp [acceptedState, applyState]
  have hs_t : (acceptedState s c).terminal = s.terminal := by
    simp [acceptedState, applyState]
  have hs_tl : (acceptedState s c).terminalLifecycle = s.terminalLifecycle := by
    simp [acceptedState, applyState]
  have hs_te : (acceptedState s c).terminalAtEpoch = s.terminalAtEpoch := by
    simp [acceptedState, applyState]
  have hs_app : (acceptedState s c).applied = s.applied ++ [c.id] := by
    simp [acceptedState]
  have hs_pend : (acceptedState s c).pending = [] := by
    simp [acceptedState, hp]
  have hnot_applied_fresh : c.id ∉ s.applied := by
    intro hmem
    rcases hinv.appliedExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx; simp at hx
  have hnot_pending_fresh : c.id ∉ s.pending := by
    intro hmem
    rcases hinv.pendingExist c.id hmem with ⟨x, hx⟩
    rw [hfresh] at hx; simp at hx
  have hnew_clause : AuthClause (commitRecord s c (applyState s c) True) :=
    validCommit_AuthClause s c (applyState s c) True hv hin
  have hnew_not_terminal_kind : isTerminalKind c.kind = false := ht
  have hkind_not_terminal : ¬ (c.kind = "disband" ∨ c.kind = "reinit") :=
    isTerminalKind_false_iff c.kind |>.mp ht
  have hnew_src : (commitRecord s c (applyState s c) True).sourceEpoch = s.epoch := by
    simpa [commitRecord] using hsrc0
  have hnew_result_ok : resultingAdminPolicyOk s c := hok0
  refine ⟨?auth, ?couple, ?disp, ?terminal, ?epochPos, ?applNodup, ?pendNodup,
    ?applExist, ?pendExist, ?pendValid, ?pendNotApplied, ?pendSnap, ?sourceClass⟩
  · refine ⟨?_, ?_⟩
    · intro cid c0 hc' hv'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        exact hnew_clause
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
        have hv_old : validated s cid := by
          unfold validated at hv' ⊢
          rwa [hdisp_old cid hcid] at hv'
        exact hinv.auth.1 cid c0 hc_old hv_old
    · intro a b ca cb ha hb' hca hcb hsrc
      have ha_mem : a ∈ s.applied ∨ a = c.id := by
        have h := ha
        simp [acceptedState, List.mem_append] at h
        exact h
      have hb_mem : b ∈ s.applied ∨ b = c.id := by
        have h := hb'
        simp [acceptedState, List.mem_append] at h
        exact h
      rcases ha_mem with ha_old | ha_new
      · rcases hb_mem with hb_old | hb_new
        · have hne_a : a ≠ c.id :=
            fun h => by subst a; exact hnot_applied_fresh ha_old
          have hne_b : b ≠ c.id :=
            fun h => by subst b; exact hnot_applied_fresh hb_old
          have hca_old : s.commits a = some ca := by
            have htmp := hca; simp [acceptedState, putOpt, hne_a] at htmp; exact htmp
          have hcb_old : s.commits b = some cb := by
            have htmp := hcb; simp [acceptedState, putOpt, hne_b] at htmp; exact htmp
          exact hinv.auth.2 a b ca cb ha_old hb_old hca_old hcb_old hsrc
        · subst b
          have hcb_eq : cb = commitRecord s c (applyState s c) True := by
            rw [hnew_mc] at hcb
            exact (Option.some.inj hcb).symm
          subst cb
          have hne_a : a ≠ c.id :=
            fun h => by subst a; exact hnot_applied_fresh ha_old
          have hca_old : s.commits a = some ca := by
            have htmp := hca; simp [acceptedState, putOpt, hne_a] at htmp; exact htmp
          have hlt := hinv.disp.2.2.2.1 a ca ha_old hca_old
          have : ca.sourceEpoch = s.epoch := by
            rw [hsrc, hnew_src]
          omega
      · subst a
        have hca_eq : ca = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hca
          exact (Option.some.inj hca).symm
        subst ca
        rcases hb_mem with hb_old | hb_new
        · have hne_b : b ≠ c.id :=
            fun h => by subst b; exact hnot_applied_fresh hb_old
          have hcb_old : s.commits b = some cb := by
            have htmp := hcb; simp [acceptedState, putOpt, hne_b] at htmp; exact htmp
          have hlt := hinv.disp.2.2.2.1 b cb hb_old hcb_old
          have : cb.sourceEpoch = s.epoch := by
            rw [← hsrc, hnew_src]
          omega
        · subst b
          rfl
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
    · rw [hs_a]
      exact hnew_result_ok.1
    · intro x hx
      rw [hs_a] at hx
      rw [hs_m]
      exact hnew_result_ok.2 x hx
    · intro a
      rw [hs_m, hs_l]
      rfl
    · intro he
      rw [hs_ev] at he
      have hr := applyState_everRequired_coupled s c
        (fun h => hinv.couple.2.2.2.1 h) he
      rw [hs_r]
      exact hr
    · intro cid c0 hmem hc'
      have hmem_cases : cid ∈ s.applied ∨ cid = c.id := by
        have h := hmem
        simp [acceptedState, List.mem_append] at h
        exact h
      rcases hmem_cases with hmem_old | hmem_new
      · have hne : cid ≠ c.id :=
          fun h => by subst cid; exact hnot_applied_fresh hmem_old
        have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hne] at htmp; exact htmp
        exact hinv.couple.2.2.2.2.1 cid c0 hmem_old hc_old
      · subst cid
        have hc_eq : c0 = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        refine ⟨?_, ?_, ?_, ?_⟩
        · have : (commitRecord s c (applyState s c) True).postAdmins = resultAdmins s c := by
            simp [commitRecord, applyState]
          rw [this]
          exact hnew_result_ok.1
        · have hpa : (commitRecord s c (applyState s c) True).postAdmins =
              resultAdmins s c := by simp [commitRecord, applyState]
          have hpm : (commitRecord s c (applyState s c) True).postMembers =
              leafAccounts (resultLeaves s.leaves c) := by simp [commitRecord, applyState]
          rw [hpa, hpm]
          exact hnew_result_ok.2
        · intro hunchanged
          have hpol : ¬ changesPolicy c := by
            unfold changesPolicy at hunchanged ⊢
            simpa [commitRecord] using hunchanged
          have hpa : (commitRecord s c (applyState s c) True).postAdmins =
              resultAdmins s c := by simp [commitRecord, applyState]
          have hpar : (commitRecord s c (applyState s c) True).parentAdmins = s.admins := by
            simp [commitRecord]
          rw [hpa, hpar, resultAdmins_unchanged s c hpol]
          intro x; exact Iff.rfl
        · intro hpul
          have hpol : c.policyUpdate = true := by simpa [commitRecord] using hpul
          have hpa : (commitRecord s c (applyState s c) True).postAdmins =
              resultAdmins s c := by simp [commitRecord, applyState]
          have hra : (commitRecord s c (applyState s c) True).resultAdmins =
              c.resultAdmins := by simp [commitRecord]
          rw [hpa, hra, resultAdmins_policy s c hpol]
          intro x; exact Iff.rfl
    · intro cid c0 hc' hcond
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        have hcond_c : c.kind = "remove" ∧ s.admins c.target ∧ c.policyUpdate = false := by
          simpa [commitRecord] using hcond
        exact False.elim (validCommit_remove_admin_impossible s c hv
          ⟨hinv.couple.2.1, hinv.couple.2.2.1⟩ hcond_c.1 hcond_c.2.1 hcond_c.2.2)
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.couple.2.2.2.2.2 cid c0 hc_old hcond
        rcases hold with h | h
        · exact Or.inl (by rw [hdisp_old cid hcid, h])
        · exact Or.inr (by rw [hdisp_old cid hcid, h])
  · refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro _
          have hmem : c.id ∈ (acceptedState s c).applied := by
            simp [acceptedState]
          simpa [hs_app] using hmem
        · intro _; exact hnew_disp
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
        rw [hdisp_old cid hcid]
        have hhold := hinv.disp.1 cid c0 hc_old
        have hmem_iff : cid ∈ (acceptedState s c).applied ↔ cid ∈ s.applied := by
          simp [acceptedState, List.mem_append, hcid]
        rw [hmem_iff]
        exact hhold
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro h
          rw [hnew_disp] at h
          simp at h
        · intro h
          rw [hs_pend] at h
          simp at h
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
        rw [hdisp_old cid hcid, hs_pend]
        constructor
        · intro hd
          have hmem := (hinv.disp.2.1 cid c0 hc_old).mp hd
          rw [hp] at hmem
          simp at hmem
        · intro hmem
          simp at hmem
    · have hlen : (acceptedState s c).applied.length = s.applied.length + 1 := by
        simp [acceptedState]
      rw [hlen, hs_e]
      have hep := hinv.epochPos
      have hlen_old := hinv.disp.2.2.1
      omega
    · intro cid c0 hmem hc'
      have hmem_cases : cid ∈ s.applied ∨ cid = c.id := by
        have h := hmem
        simp [acceptedState, List.mem_append] at h
        exact h
      rcases hmem_cases with hmem_old | hmem_new
      · have hne : cid ≠ c.id :=
          fun h => by subst cid; exact hnot_applied_fresh hmem_old
        have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hne] at htmp; exact htmp
        have hhold := hinv.disp.2.2.2.1 cid c0 hmem_old hc_old
        rw [hs_e]; omega
      · subst cid
        have hc_eq : c0 = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        rw [hs_e, hnew_src]
        omega
    · intro cid
      by_cases hcid : cid = c.id
      · subst cid
        constructor
        · intro _
          exact ⟨.accepted, hnew_disp⟩
        · intro _
          exact ⟨commitRecord s c (applyState s c) True, hnew_mc⟩
      · have hciff : (∃ x, (acceptedState s c).commits cid = some x) ↔
            (∃ x, s.commits cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            have htmp := hx; simp [acceptedState, putOpt, hcid] at htmp
            exact ⟨x, htmp⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, hcomm_old cid x hcid hx⟩
        have hdiff : (∃ x, (acceptedState s c).dispositions cid = some x) ↔
            (∃ x, s.dispositions cid = some x) := by
          constructor
          · rintro ⟨x, hx⟩
            rw [hdisp_old cid hcid] at hx
            exact ⟨x, hx⟩
          · rintro ⟨x, hx⟩
            exact ⟨x, by rw [hdisp_old cid hcid]; exact hx⟩
        exact hciff.trans ((hinv.disp.2.2.2.2 cid).trans hdiff.symm)
  · refine ⟨?_, ?_, ?_, ?_⟩
    · intro hterm
      have ht' : (acceptedState s c).terminal = true := hterm
      rw [hs_t] at ht'
      rw [hterm0] at ht'; simp at ht'
    · constructor
      · rintro ⟨cid, hmem, c0, hc', hkind⟩
        have hmem_cases : cid ∈ s.applied ∨ cid = c.id := by
          have h := hmem
          simp [acceptedState, List.mem_append] at h
          exact h
        rcases hmem_cases with hmem_old | hmem_new
        · have hne : cid ≠ c.id :=
            fun h => by subst cid; exact hnot_applied_fresh hmem_old
          have hc_old : s.commits cid = some c0 := by
            have htmp := hc'; simp [acceptedState, putOpt, hne] at htmp; exact htmp
          have hold : ∃ cid, cid ∈ s.applied ∧ ∃ c0, s.commits cid = some c0 ∧
              (c0.kind = "disband" ∨ c0.kind = "reinit") :=
            ⟨cid, hmem_old, c0, hc_old, hkind⟩
          have hterm_old : s.terminal = true := (hinv.terminal.2.1).mp hold
          rw [hterm0] at hterm_old; simp at hterm_old
        · subst cid
          have hc_eq : c0 = commitRecord s c (applyState s c) True := by
            rw [hnew_mc] at hc'
            exact (Option.some.inj hc').symm
          subst c0
          have hkindc : c.kind = "disband" ∨ c.kind = "reinit" := by
            simpa [commitRecord] using hkind
          exact False.elim (hkind_not_terminal hkindc)
      · intro htru
        have ht' : (acceptedState s c).terminal = true := htru
        rw [hs_t] at ht'
        rw [hterm0] at ht'; simp at ht'
    · intro h
      have ht' : (acceptedState s c).terminal = true := h.1
      rw [hs_t] at ht'
      rw [hterm0] at ht'; simp at ht'
    · intro cid c0 hc'
      by_cases hcid : cid = c.id
      · subst cid
        have hc_eq : c0 = commitRecord s c (applyState s c) True := by
          rw [hnew_mc] at hc'
          exact (Option.some.inj hc').symm
        subst c0
        rw [hnew_disp]
        constructor
        · intro hlhs
          have hbm : outboundBlocked c s := by
            simpa [outboundBlocked, commitRecord] using hlhs
          exact False.elim (hb hbm)
        · intro h; simp at h
      · have hc_old : s.commits cid = some c0 := by
          have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
        have hold := hinv.terminal.2.2.2 cid c0 hc_old
        rw [hdisp_old cid hcid]
        exact hold
  · rw [hs_e]; have := hinv.epochPos; omega
  · rw [hs_app]
    exact nodup_append_single hinv.appliedNodup hnot_applied_fresh
  · rw [hs_pend]; simp
  · intro cid hmem
    have hmem_cases : cid ∈ s.applied ∨ cid = c.id := by
      have h := hmem
      simp [acceptedState, List.mem_append] at h
      exact h
    rcases hmem_cases with hmem_old | hmem_new
    · rcases hinv.appliedExist cid hmem_old with ⟨x, hx⟩
      exact ⟨x, hcomm_old cid x (hne_fresh cid x hx) hx⟩
    · subst cid
      exact ⟨commitRecord s c (applyState s c) True, hnew_mc⟩
  · intro cid hmem
    rw [hs_pend] at hmem
    simp at hmem
  · intro cid hmem c0 hc'
    rw [hs_pend] at hmem
    simp at hmem
  · intro cid hmem
    rw [hs_pend] at hmem
    simp at hmem
  · intro cid hmem c0 hc'
    rw [hs_pend] at hmem
    simp at hmem
  · intro cid c0 hc' hv'
    by_cases hcid : cid = c.id
    · subst cid
      have hc_eq : c0 = commitRecord s c (applyState s c) True := by
        rw [hnew_mc] at hc'
        exact (Option.some.inj hc').symm
      subst c0
      constructor
      · intro hd
        rw [hnew_disp] at hd; simp at hd
      · intro ho
        rcases ho with ho | ho
        · rw [hnew_src, hs_e]; omega
        · rw [hnew_disp] at ho; simp at ho
    · have hc_old : s.commits cid = some c0 := by
        have htmp := hc'; simp [acceptedState, putOpt, hcid] at htmp; exact htmp
      have hv_old : validated s cid := by
        unfold validated at hv' ⊢
        rwa [hdisp_old cid hcid] at hv'
      rcases hinv.sourceClass cid c0 hc_old hv_old with ⟨himp1, himp2⟩
      constructor
      · intro hd
        have hd_old : s.dispositions cid = some .deferred := by
          rw [hdisp_old cid hcid] at hd; exact hd
        have hmem_pend := (hinv.disp.2.1 cid c0 hc_old).mp hd_old
        rw [hp] at hmem_pend
        simp at hmem_pend
      · intro ho
        have ho_old : s.dispositions cid = some .accepted ∨
            s.dispositions cid = some .stale := by
          rw [hdisp_old cid hcid] at ho; exact ho
        have hlt := himp2 ho_old
        rw [hs_e]; omega


-- ---- from proof stage: authz_resolve_helpers
open Classical

def updatedCommit (s : AState) (c : ACommit) : ACommit :=
  { c with postMembers := (applyState s c).members, postAdmins := (applyState s c).admins }

theorem resolveState_commits_self (s : AState) (cid : Nat) (c : ACommit) :
    (resolveState s cid c).commits cid = some (updatedCommit s c) := by
  rw [resolveState_commits]
  exact putOpt_self s.commits cid (updatedCommit s c)

theorem resolveState_commits_other (s : AState) (cid : Nat) (c : ACommit)
    (x : Nat) (c0 : ACommit) (hne : x ≠ cid) (hx : s.commits x = some c0) :
    (resolveState s cid c).commits x = some c0 := by
  rw [resolveState_commits]
  exact putOpt_ne s.commits cid x (updatedCommit s c) hne |>.trans hx

theorem resolveState_disp_pending (s : AState) (cid : Nat) (c : ACommit) (x : Nat)
    (hmem : x ∈ s.pending) :
    (resolveState s cid c).dispositions x =
      some (if x = cid then .accepted else .stale) := by
  rw [resolveState_dispositions]
  have hdec : decide (x ∈ s.pending) = true := decide_eq_true hmem
  simp [hdec]

theorem resolveState_disp_nonpending (s : AState) (cid : Nat) (c : ACommit) (x : Nat)
    (hnot : x ∉ s.pending) :
    (resolveState s cid c).dispositions x = s.dispositions x := by
  rw [resolveState_dispositions]
  have hdec : decide (x ∈ s.pending) = false := decide_eq_false hnot
  simp [hdec]


-- ---- from proof stage: authz_pres4
open Classical

theorem resolveState_preserves (s : AState) (cid : Nat) (c : ACommit)
    (hinv : AuthInv s) (hmem : cid ∈ s.pending) (htermFalse : s.terminal = false)
    (hc : s.commits cid = some c) : AuthInv (resolveState s cid c) := by
  have hv : validCommit c s := hinv.pendingValid cid hmem c hc
  obtain ⟨hterm0, hsrc0, howner, hmem0, hkind0, hpol0, hok0, hinvite0, hgrant0,
    hrevoke0, hremove0, hsam0, hself0, henab0, henaa0, hdisb0, hrein0⟩ :=
    validCommit_clauses c s hv
  have hsnap := hinv.pendingSnap cid hmem c hc
  obtain ⟨hsnap_l, hsnap_m, hsnap_a, hsnap_r⟩ := hsnap
  have hdisp_old_def : s.dispositions cid = some .deferred :=
    (hinv.disp.2.1 cid c hc).mpr hmem
  have hvalidated_old : validated s cid := by
    unfold validated
    rw [hdisp_old_def]
    exact Or.inr (Or.inl rfl)
  have hclause : AuthClause c := hinv.auth.1 cid c hc hvalidated_old
  have hclause_upd : AuthClause (updatedCommit s c) :=
    AuthClause_post c (applyState s c) hclause
  have hnot_applied : cid ∉ s.applied := hinv.pendingNotApplied cid hmem
  have hsrc_eq : c.sourceEpoch = s.epoch := hsrc0
  have hr_l : (resolveState s cid c).leaves = resultLeaves s.leaves c := by
    simp [resolveState, applyState]
  have hr_m : (resolveState s cid c).members = leafAccounts (resultLeaves s.leaves c) := by
    simp [resolveState, applyState]
  have hr_a : (resolveState s cid c).admins = resultAdmins s c := by
    simp [resolveState, applyState]
  have hr_e : (resolveState s cid c).epoch = s.epoch + 1 := by
    simp [resolveState, applyState]
  have hr_req : (resolveState s cid c).required = requiredAfter s c := by
    simp [resolveState, applyState]
  have hr_ever : (resolveState s cid c).everRequiredDisband = everRequiredAfter s c := by
    simp [resolveState, applyState]
  have hr_t : (resolveState s cid c).terminal = isTerminalKind c.kind := by
    simp [resolveState]
  have hr_tl : (resolveState s cid c).terminalLifecycle =
      if c.kind = "disband" then DisbandedLifecycle
      else if c.kind = "reinit" then ReinitializedLifecycle else s.terminalLifecycle := by
    simp [resolveState]
  have hr_te : (resolveState s cid c).terminalAtEpoch =
      if isTerminalKind c.kind = true then s.epoch + 1 else s.terminalAtEpoch := by
    simp [resolveState]
  have hr_pend : (resolveState s cid c).pending = [] := by simp [resolveState]
  have hr_app : (resolveState s cid c).applied = s.applied ++ [cid] := by
    simp [resolveState]
  have hr_comm_self : (resolveState s cid c).commits cid = some (updatedCommit s c) :=
    resolveState_commits_self s cid c
  have hr_disp_self : (resolveState s cid c).dispositions cid = some .accepted := by
    rw [resolveState_disp_pending s cid c cid hmem]
    simp
  have hvalid_iff : ∀ x c0, x ≠ cid -> s.commits x = some c0 ->
      (validated (resolveState s cid c) x ↔ validated s x) := by
    intro x c0 hxne hxc
    by_cases hxp : x ∈ s.pending
    · unfold validated
      rw [resolveState_disp_pending s cid c x hxp]
      have hneif : (if x = cid then Disp.accepted else Disp.stale) = Disp.stale := by
        simp [hxne]
      rw [hneif]
      have hold_disp : s.dispositions x = some .deferred :=
        (hinv.disp.2.1 x c0 hxc).mpr hxp
      rw [hold_disp]
      simp
    · unfold validated
      rw [resolveState_disp_nonpending s cid c x hxp]
  have hno_def : ∀ x c0, (resolveState s cid c).commits x = some c0 ->
      (resolveState s cid c).dispositions x ≠ some .deferred := by
    intro x c0 hx hd
    by_cases hxeq : x = cid
    · subst x
      rw [hr_disp_self] at hd
      simp at hd
    · have hc_old : s.commits x = some c0 := by
        by_cases hpose : x = cid
        · exact False.elim (hxeq hpose)
        · have h := hx
          rw [resolveState_commits] at h
          simpa [putOpt, hxeq] using h
      by_cases hxp : x ∈ s.pending
      · rw [resolveState_disp_pending s cid c x hxp] at hd
        have hneif : (if x = cid then Disp.accepted else Disp.stale) = Disp.stale := by
          simp [hxeq]
        rw [hneif] at hd
        simp at hd
      · rw [resolveState_disp_nonpending s cid c x hxp] at hd
        have hmem_pend := (hinv.disp.2.1 x c0 hc_old).mp hd
        exact hxp hmem_pend
  refine ⟨?auth, ?couple, ?disp, ?terminal, ?epochPos, ?applNodup, ?pendNodup,
    ?applExist, ?pendExist, ?pendValid, ?pendNotApplied, ?pendSnap, ?sourceClass⟩
  · refine ⟨?_, ?_⟩
    · intro x c0 hx hvx
      by_cases hxeq : x = cid
      · subst x
        have hc_eq : c0 = updatedCommit s c := by
          rw [hr_comm_self] at hx
          exact (Option.some.inj hx).symm
        subst c0
        exact hclause_upd
      · have hc_old : s.commits x = some c0 := by
          have h := hx
          rw [resolveState_commits] at h
          simpa [putOpt, hxeq] using h
        have hv_old : validated s x := (hvalid_iff x c0 hxeq hc_old).mp hvx
        exact hinv.auth.1 x c0 hc_old hv_old
    · intro a b ca cb ha hb ha_c hb_c hsrc
      have ha_cases : a ∈ s.applied ∨ a = cid := by
        have h := ha; rw [hr_app] at h
        simpa [List.mem_append] using h
      have hb_cases : b ∈ s.applied ∨ b = cid := by
        have h := hb; rw [hr_app] at h
        simpa [List.mem_append] using h
      rcases ha_cases with ha_old | ha_new
      · rcases hb_cases with hb_old | hb_new
        · have hne_a : a ≠ cid := fun h => by subst a; exact hnot_applied ha_old
          have hne_b : b ≠ cid := fun h => by subst b; exact hnot_applied hb_old
          have hca_old : s.commits a = some ca := by
            have h := ha_c; rw [resolveState_commits] at h
            simpa [putOpt, hne_a] using h
          have hcb_old : s.commits b = some cb := by
            have h := hb_c; rw [resolveState_commits] at h
            simpa [putOpt, hne_b] using h
          exact hinv.auth.2 a b ca cb ha_old hb_old hca_old hcb_old hsrc
        · subst b
          have hcb_eq : cb = updatedCommit s c := by
            rw [hr_comm_self] at hb_c
            exact (Option.some.inj hb_c).symm
          subst cb
          have hne_a : a ≠ cid := fun h => by subst a; exact hnot_applied ha_old
          have hca_old : s.commits a = some ca := by
            have h := ha_c; rw [resolveState_commits] at h
            simpa [putOpt, hne_a] using h
          have hlt := hinv.disp.2.2.2.1 a ca ha_old hca_old
          have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
            simpa [updatedCommit] using hsrc0
          have : ca.sourceEpoch = s.epoch := by rw [hsrc, hupd_src]
          omega
      · subst a
        have hca_eq : ca = updatedCommit s c := by
          rw [hr_comm_self] at ha_c
          exact (Option.some.inj ha_c).symm
        subst ca
        rcases hb_cases with hb_old | hb_new
        · have hne_b : b ≠ cid := fun h => by subst b; exact hnot_applied hb_old
          have hcb_old : s.commits b = some cb := by
            have h := hb_c; rw [resolveState_commits] at h
            simpa [putOpt, hne_b] using h
          have hlt := hinv.disp.2.2.2.1 b cb hb_old hcb_old
          have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
            simpa [updatedCommit] using hsrc0
          have : cb.sourceEpoch = s.epoch := by rw [← hsrc, hupd_src]
          omega
        · subst b
          rfl
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩
    · rw [hr_a]; exact hok0.1
    · intro x hx
      rw [hr_a] at hx
      rw [hr_m]
      exact hok0.2 x hx
    · intro a
      rw [hr_m, hr_l]
      rfl
    · intro he
      rw [hr_ever] at he
      have hreq := applyState_everRequired_coupled s c
        (fun h => hinv.couple.2.2.2.1 h) he
      rw [hr_req]
      exact hreq
    · intro x c0 hx hcomm
      have hx_cases : x ∈ s.applied ∨ x = cid := by
        have h := hx; rw [hr_app] at h
        simpa [List.mem_append] using h
      rcases hx_cases with hx_old | hx_new
      · have hne : x ≠ cid := fun h => by subst x; exact hnot_applied hx_old
        have hc_old : s.commits x = some c0 := by
          have h := hcomm; rw [resolveState_commits] at h
          simpa [putOpt, hne] using h
        exact hinv.couple.2.2.2.2.1 x c0 hx_old hc_old
      · subst x
        have hc_eq : c0 = updatedCommit s c := by
          rw [hr_comm_self] at hcomm
          exact (Option.some.inj hcomm).symm
        subst c0
        refine ⟨?_, ?_, ?_, ?_⟩
        · have hpa : (updatedCommit s c).postAdmins = resultAdmins s c := by
            simp [updatedCommit, applyState]
          rw [hpa]; exact hok0.1
        · have hpa : (updatedCommit s c).postAdmins = resultAdmins s c := by
            simp [updatedCommit, applyState]
          have hpm : (updatedCommit s c).postMembers =
              leafAccounts (resultLeaves s.leaves c) := by
            simp [updatedCommit, applyState]
          rw [hpa, hpm]; exact hok0.2
        · intro hunchanged
          have hpol : ¬ changesPolicy c := by
            unfold changesPolicy at hunchanged ⊢
            simpa [updatedCommit] using hunchanged
          have hpa : (updatedCommit s c).postAdmins = resultAdmins s c := by
            simp [updatedCommit, applyState]
          have hpar : (updatedCommit s c).parentAdmins = c.parentAdmins := by
            simp [updatedCommit]
          rw [hpa, hpar, resultAdmins_unchanged s c hpol]
          intro x
          exact (hsnap_a x).symm
        · intro hpul
          have hpol : c.policyUpdate = true := by simpa [updatedCommit] using hpul
          have hpa : (updatedCommit s c).postAdmins = resultAdmins s c := by
            simp [updatedCommit, applyState]
          have hra : (updatedCommit s c).resultAdmins = c.resultAdmins := by
            simp [updatedCommit]
          rw [hpa, hra, resultAdmins_policy s c hpol]
          intro x; exact Iff.rfl
    · intro x c0 hcomm hcond
      by_cases hxeq : x = cid
      · subst x
        have hc_eq : c0 = updatedCommit s c := by
          rw [hr_comm_self] at hcomm
          exact (Option.some.inj hcomm).symm
        subst c0
        have hcond_c : c.kind = "remove" ∧ s.admins c.target ∧ c.policyUpdate = false := by
          have h1 := hcond
          simp [updatedCommit] at h1
          refine ⟨h1.1, ?_, h1.2.2⟩
          exact (hsnap_a c.target).mp h1.2.1
        exact False.elim (validCommit_remove_admin_impossible s c hv
          ⟨hinv.couple.2.1, hinv.couple.2.2.1⟩ hcond_c.1 hcond_c.2.1 hcond_c.2.2)
      · have hc_old : s.commits x = some c0 := by
          have h := hcomm; rw [resolveState_commits] at h
          simpa [putOpt, hxeq] using h
        by_cases hxp : x ∈ s.pending
        · exfalso
          have hold := hinv.couple.2.2.2.2.2 x c0 hc_old hcond
          have hold_disp : s.dispositions x = some .deferred :=
            (hinv.disp.2.1 x c0 hc_old).mpr hxp
          rcases hold with h | h
          · rw [hold_disp] at h; simp at h
          · rw [hold_disp] at h; simp at h
        · rw [resolveState_disp_nonpending s cid c x hxp]
          exact hinv.couple.2.2.2.2.2 x c0 hc_old hcond
  · refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · intro x c0 hx
      by_cases hxeq : x = cid
      · subst x
        constructor
        · intro _
          rw [hr_app]; simp
        · intro _
          exact hr_disp_self
      · have hc_old : s.commits x = some c0 := by
          have h := hx; rw [resolveState_commits] at h
          simpa [putOpt, hxeq] using h
        have happ_iff : x ∈ (resolveState s cid c).applied ↔ x ∈ s.applied := by
          rw [hr_app]; simp [List.mem_append, hxeq]
        by_cases hxp : x ∈ s.pending
        · have hold_disp : s.dispositions x = some .deferred :=
            (hinv.disp.2.1 x c0 hc_old).mpr hxp
          have hnotapp : x ∉ s.applied := by
            intro ha
            have hacc := (hinv.disp.1 x c0 hc_old).mpr ha
            rw [hold_disp] at hacc
            simp at hacc
          rw [resolveState_disp_pending s cid c x hxp]
          have hneif : (if x = cid then Disp.accepted else Disp.stale) = Disp.stale := by
            simp [hxeq]
          rw [hneif, happ_iff]
          constructor
          · intro h; simp at h
          · intro h; exact False.elim (hnotapp h)
        · rw [resolveState_disp_nonpending s cid c x hxp, happ_iff]
          exact hinv.disp.1 x c0 hc_old
    · intro x c0 hx
      have hno := hno_def x c0 hx
      constructor
      · intro hd; exact False.elim (hno hd)
      · intro hmem
        rw [hr_pend] at hmem
        exact False.elim (by simpa using hmem)
    · have hlen : (resolveState s cid c).applied.length = s.applied.length + 1 := by
        rw [hr_app]; simp
      rw [hlen, hr_e]
      have hep := hinv.epochPos
      have hlen_old := hinv.disp.2.2.1
      omega
    · intro x c0 hx hcomm
      have hx_cases : x ∈ s.applied ∨ x = cid := by
        have h := hx; rw [hr_app] at h
        simpa [List.mem_append] using h
      rcases hx_cases with hx_old | hx_new
      · have hne : x ≠ cid := fun h => by subst x; exact hnot_applied hx_old
        have hc_old : s.commits x = some c0 := by
          have h := hcomm; rw [resolveState_commits] at h
          simpa [putOpt, hne] using h
        have hlt := hinv.disp.2.2.2.1 x c0 hx_old hc_old
        rw [hr_e]; omega
      · subst x
        have hc_eq : c0 = updatedCommit s c := by
          rw [hr_comm_self] at hcomm
          exact (Option.some.inj hcomm).symm
        subst c0
        have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
          simpa [updatedCommit] using hsrc0
        rw [hr_e, hupd_src]; omega
    · intro x
      by_cases hxeq : x = cid
      · subst x
        constructor
        · intro _; exact ⟨.accepted, hr_disp_self⟩
        · intro _; exact ⟨updatedCommit s c, hr_comm_self⟩
      · by_cases hxp : x ∈ s.pending
        · have hds : (resolveState s cid c).dispositions x = some .stale := by
            rw [resolveState_disp_pending s cid c x hxp]
            have hneif : (if x = cid then Disp.accepted else Disp.stale) = Disp.stale := by
              simp [hxeq]
            rw [hneif]
          constructor
          · intro _; exact ⟨.stale, hds⟩
          · intro _
            rcases hinv.pendingExist x hxp with ⟨y, hy⟩
            exact ⟨y, resolveState_commits_other s cid c x y hxeq hy⟩
        · have hcomm_iff : (∃ c0, (resolveState s cid c).commits x = some c0) ↔
              (∃ c0, s.commits x = some c0) := by
            constructor
            · rintro ⟨c0, hc0⟩
              have h := hc0; rw [resolveState_commits] at h
              exact ⟨c0, by simpa [putOpt, hxeq] using h⟩
            · rintro ⟨c0, hc0⟩
              exact ⟨c0, resolveState_commits_other s cid c x c0 hxeq hc0⟩
          have hdisp_iff : (∃ d, (resolveState s cid c).dispositions x = some d) ↔
              (∃ d, s.dispositions x = some d) := by
            rw [resolveState_disp_nonpending s cid c x hxp]
          exact hcomm_iff.trans ((hinv.disp.2.2.2.2 x).trans hdisp_iff.symm)
  · refine ⟨?_, ?_, ?_, ?_⟩
    · intro hterm
      have htk : isTerminalKind c.kind = true := by simpa [hr_t] using hterm
      refine ⟨?_, ?_, ?_, ?_⟩
      · rw [hr_pend]
      · rw [hr_te, hr_e]; simp [htk]
      · rw [hr_tl]
        rcases (isTerminalKind_true_iff c.kind).mp htk with hk | hk
        · simp [hk]
        · simp [hk]
      · intro x c0 hx hvx
        by_cases hxeq : x = cid
        · subst x
          have hc_eq : c0 = updatedCommit s c := by
            rw [hr_comm_self] at hx
            exact (Option.some.inj hx).symm
          subst c0
          have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
            simpa [updatedCommit] using hsrc0
          rw [hr_te]; simp [htk]; rw [hupd_src]; omega
        · have hc_old : s.commits x = some c0 := by
            have h := hx; rw [resolveState_commits] at h
            simpa [putOpt, hxeq] using h
          have hv_old : validated s x := (hvalid_iff x c0 hxeq hc_old).mp hvx
          rcases hinv.sourceClass x c0 hc_old hv_old with ⟨hdef, hoth⟩
          have hle : c0.sourceEpoch ≤ s.epoch := by
            by_cases hd : s.dispositions x = some .deferred
            · have heq := hdef hd; omega
            · have hor : s.dispositions x = some .accepted ∨
                  s.dispositions x = some .stale := by
                unfold validated at hv_old
                rcases hv_old with h | h | h
                · exact Or.inl h
                · exact False.elim (hd h)
                · exact Or.inr h
              have hlt := hoth hor; omega
          rw [hr_te]; simp [htk]; omega
    · constructor
      · rintro ⟨x, hxmem, c0, hxc, hkind⟩
        have hx_cases : x ∈ s.applied ∨ x = cid := by
          have h := hxmem; rw [hr_app] at h
          simpa [List.mem_append] using h
        rcases hx_cases with hx_old | hx_new
        · have hne : x ≠ cid := fun h => by subst x; exact hnot_applied hx_old
          have hc_old : s.commits x = some c0 := by
            have h := hxc; rw [resolveState_commits] at h
            simpa [putOpt, hne] using h
          have hold : ∃ x, x ∈ s.applied ∧ ∃ c0, s.commits x = some c0 ∧
              (c0.kind = "disband" ∨ c0.kind = "reinit") :=
            ⟨x, hx_old, c0, hc_old, hkind⟩
          have hsterm : s.terminal = true := (hinv.terminal.2.1).mp hold
          rw [htermFalse] at hsterm; simp at hsterm
        · subst x
          have hc_eq : c0 = updatedCommit s c := by
            rw [hr_comm_self] at hxc
            exact (Option.some.inj hxc).symm
          subst c0
          have hkindc : c.kind = "disband" ∨ c.kind = "reinit" := by
            simpa [updatedCommit] using hkind
          rw [hr_t]
          exact (isTerminalKind_true_iff c.kind).mpr hkindc
      · intro hrt
        have htk : isTerminalKind c.kind = true := by simpa [hr_t] using hrt
        have hkindc := (isTerminalKind_true_iff c.kind).mp htk
        refine ⟨cid, ?_, updatedCommit s c, hr_comm_self, ?_⟩
        · rw [hr_app]; simp
        · simpa [updatedCommit] using hkindc
    · intro h
      have hterm_r : (resolveState s cid c).terminal = true := h.1
      have hlc_r : (resolveState s cid c).terminalLifecycle = DisbandedLifecycle := h.2
      have htk : isTerminalKind c.kind = true := by simpa [hr_t] using hterm_r
      have hkindc := (isTerminalKind_true_iff c.kind).mp htk
      have hkdisb : c.kind = "disband" := by
        rcases hkindc with hk | hk
        · exact hk
        · exfalso
          rw [hr_tl] at hlc_r
          simp [hk, ReinitializedLifecycle, DisbandedLifecycle] at hlc_r
      refine Exists.intro cid (And.intro ?_ (Exists.intro (updatedCommit s c)
        (And.intro ?_ (And.intro ?_ (And.intro ?_ (And.intro ?_ ?_))))))
      · rw [hr_app]; simp
      · exact hr_comm_self
      · simpa [updatedCommit] using hkdisb
      · have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
          simpa [updatedCommit] using hsrc0
        rw [hr_e, hupd_src]
        omega
      · intro a
        rw [hr_m, resultLeaves_disband s.leaves c hkdisb]
        simpa [updatedCommit] using leafAccounts_disband c.committerLeaf c.committer a
      · intro l
        rw [hr_l, resultLeaves_disband s.leaves c hkdisb]
        simp only [putOpt, emptyMapLeaves, updatedCommit]
        rfl
    · intro x c0 hx
      by_cases hxeq : x = cid
      · subst x
        have hc_eq : c0 = updatedCommit s c := by
          rw [hr_comm_self] at hx
          exact (Option.some.inj hx).symm
        subst c0
        have hold := hinv.terminal.2.2.2 cid c hc
        have hrhs_false : ¬ (s.dispositions cid = some .outboundBlocked) := by
          rw [hdisp_old_def]; simp
        have hlhs_false : ¬ (c.isLocal = true ∧ c.parentGate = true ∧ c.kind ≠ "disband") :=
          fun hl => hrhs_false (hold.mp hl)
        rw [hr_disp_self]
        constructor
        · intro hl
          have hl' : c.isLocal = true ∧ c.parentGate = true ∧ c.kind ≠ "disband" := by
            simpa [updatedCommit] using hl
          exact False.elim (hlhs_false hl')
        · intro h; simp at h
      · have hc_old : s.commits x = some c0 := by
          have h := hx; rw [resolveState_commits] at h
          simpa [putOpt, hxeq] using h
        have hold := hinv.terminal.2.2.2 x c0 hc_old
        by_cases hxp : x ∈ s.pending
        · have hdisp_old_x : s.dispositions x = some .deferred :=
            (hinv.disp.2.1 x c0 hc_old).mpr hxp
          have hrhs_false : ¬ (s.dispositions x = some .outboundBlocked) := by
            rw [hdisp_old_x]; simp
          have hlhs_false : ¬ (c0.isLocal = true ∧ c0.parentGate = true ∧ c0.kind ≠ "disband") :=
            fun hl => hrhs_false (hold.mp hl)
          rw [resolveState_disp_pending s cid c x hxp]
          have hneif : (if x = cid then Disp.accepted else Disp.stale) = Disp.stale := by
            simp [hxeq]
          rw [hneif]
          constructor
          · intro hl; exact False.elim (hlhs_false hl)
          · intro h; simp at h
        · rw [resolveState_disp_nonpending s cid c x hxp]
          exact hold
  · rw [hr_e]; have := hinv.epochPos; omega
  · rw [hr_app]; exact nodup_append_single hinv.appliedNodup hnot_applied
  · rw [hr_pend]; simp
  · intro x hx
    have hx_cases : x ∈ s.applied ∨ x = cid := by
      have h := hx; rw [hr_app] at h
      simpa [List.mem_append] using h
    rcases hx_cases with hx_old | hx_new
    · have hne : x ≠ cid := fun h => by subst x; exact hnot_applied hx_old
      rcases hinv.appliedExist x hx_old with ⟨y, hy⟩
      exact ⟨y, resolveState_commits_other s cid c x y hne hy⟩
    · subst x; exact ⟨updatedCommit s c, hr_comm_self⟩
  · intro x hx; rw [hr_pend] at hx; simp at hx
  · intro x hx c0 hc0; rw [hr_pend] at hx; simp at hx
  · intro x hx; rw [hr_pend] at hx; simp at hx
  · intro x hx c0 hc0; rw [hr_pend] at hx; simp at hx
  · intro x c0 hx hvx
    by_cases hxeq : x = cid
    · subst x
      have hc_eq : c0 = updatedCommit s c := by
        rw [hr_comm_self] at hx
        exact (Option.some.inj hx).symm
      subst c0
      constructor
      · intro hd; exact False.elim (hno_def cid (updatedCommit s c) hr_comm_self hd)
      · intro ho
        rw [hr_e]
        have hupd_src : (updatedCommit s c).sourceEpoch = s.epoch := by
          simpa [updatedCommit] using hsrc0
        rw [hupd_src]; omega
    · have hc_old : s.commits x = some c0 := by
        have h := hx; rw [resolveState_commits] at h
        simpa [putOpt, hxeq] using h
      have hv_old : validated s x := (hvalid_iff x c0 hxeq hc_old).mp hvx
      constructor
      · intro hd; exact False.elim (hno_def x c0 hx hd)
      · intro ho
        by_cases hxp : x ∈ s.pending
        · have hold_disp : s.dispositions x = some .deferred :=
            (hinv.disp.2.1 x c0 hc_old).mpr hxp
          have heq : c0.sourceEpoch = s.epoch :=
            (hinv.sourceClass x c0 hc_old hv_old).1 hold_disp
          rw [hr_e, heq]; omega
        · rw [resolveState_disp_nonpending s cid c x hxp] at ho
          have hlt := (hinv.sourceClass x c0 hc_old hv_old).2 ho
          rw [hr_e]; omega


-- ---- from proof stage: authz_pres5
open Classical

theorem AuthInv_produce_update (s : AState) (i : ProduceInput) (h : AuthInv s) :
    AuthInv { s with produceEvents := s.produceEvents ++ [mkProduceEvent i] } :=
  { auth := h.auth, couple := h.couple, disp := h.disp, terminal := h.terminal,
    epochPos := h.epochPos, appliedNodup := h.appliedNodup, pendingNodup := h.pendingNodup,
    appliedExist := h.appliedExist, pendingExist := h.pendingExist, pendingValid := h.pendingValid,
    pendingNotApplied := h.pendingNotApplied, pendingSnap := h.pendingSnap, sourceClass := h.sourceClass }

theorem AuthInv_validate_update (s : AState) (e : ProofEnvelope) (h : AuthInv s) :
    AuthInv { s with validateEvents := s.validateEvents ++ [mkValidateEvent e] } :=
  { auth := h.auth, couple := h.couple, disp := h.disp, terminal := h.terminal,
    epochPos := h.epochPos, appliedNodup := h.appliedNodup, pendingNodup := h.pendingNodup,
    appliedExist := h.appliedExist, pendingExist := h.pendingExist, pendingValid := h.pendingValid,
    pendingNotApplied := h.pendingNotApplied, pendingSnap := h.pendingSnap, sourceClass := h.sourceClass }

theorem AuthStep_preserves (s s' : AState) (hinv : AuthInv s) (hstep : AuthStep s s') :
    AuthInv s' := by
  cases hstep with
  | attempt c hin hfresh =>
    by_cases hb : outboundBlocked c s
    · rw [attemptState_blocked s c hb]
      refine noEffectState_preserves s c hinv hfresh .outboundBlocked (by simp) (by simp) (by simp) ?_
      constructor
      · intro _; exact hb
      · intro _; rfl
    · by_cases hv : validCommit c s
      · by_cases himm : isTerminalKind c.kind = false ∧ s.pending = []
        · rw [attemptState_accepted_eq s c hb hv himm.1 himm.2]
          exact acceptedState_preserves s c hinv hin hfresh hb hv himm.1 himm.2
        · rw [attemptState_deferred_eq s c hb hv himm]
          exact deferredState_preserves s c hinv hin hfresh hb hv himm
      · rw [attemptState_invalid s c hb hv]
        refine noEffectState_preserves s c hinv hfresh .authFailed (by simp) (by simp) (by simp) ?_
        constructor
        · intro h; simp at h
        · intro hbm; exact False.elim (hb hbm)
  | resolve cid c hmem hterm hc =>
    exact resolveState_preserves s cid c hinv hmem hterm hc
  | produce i =>
    exact AuthInv_produce_update s i hinv
  | validate e =>
    exact AuthInv_validate_update s e hinv

theorem AuthReach_inv (s : AState) (h : AuthReach s) : AuthInv s := by
  induction h with
  | init => exact initAuthInv
  | step _ hstep ih => exact AuthStep_preserves _ _ ih hstep

-- @property P-AUTHZ-AUTH-01
-- @assumptions Reached states of AuthStep: fresh commit identifiers, randomAttempt policy update restricted to remove, input snapshots and pending validity; commit and disposition maps are total partial functions; accounts are predicates over String.
theorem P_AUTHZ_AUTH_01 (s : AState) (h : AuthReach s) : AuthzAuthProp s :=
  (AuthReach_inv s h).auth

-- @property P-AUTHZ-COUPLE-01
-- @assumptions Reached states of AuthStep with initial admin set {a0,a1}, member leaves and admin policy transition rules of protocol/authz.qnt.
theorem P_AUTHZ_COUPLE_01 (s : AState) (h : AuthReach s) : AuthzCoupleProp s :=
  (AuthReach_inv s h).couple

-- @property P-AUTHZ-DISP-01
-- @assumptions Reached states of AuthStep; applied and pending are duplicate-free lists implementing finite sets; epoch starts at 1 and increments on each applied commit.
theorem P_AUTHZ_DISP_01 (s : AState) (h : AuthReach s) : AuthzDispProp s :=
  (AuthReach_inv s h).disp

-- @property P-AUTHZ-TERMINAL-01
-- @assumptions Reached states of AuthStep; terminalization only through resolve of disband/reinit; outbound gate recorded per commit parentGate.
theorem P_AUTHZ_TERMINAL_01 (s : AState) (h : AuthReach s) : AuthzTerminalProp s :=
  (AuthReach_inv s h).terminal
