-- Lean 4.33.1 unbounded proof module for core convergence safety properties.
-- Each theorem names the property id it discharges and the assumptions it uses.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

import Confluence
import Selector

-- @property P-CONV-AGREE-01
-- @assumptions six ordered branch-selection criteria and total strict branch order (Selector.lean); same frozen finite candidate set; both passes resolved to an order-maximal admitted candidate
theorem P_CONV_AGREE_01 {xs ys : List Branch} {r s : Branch}
    (hsame : SameElements xs ys) (hr : Resolves xs r) (hres : Resolves ys s) : r = s :=
  resolution_independent_of_order hsame hr hres

-- @property P-CONV-ORDER-01
-- @assumptions six ordered branch-selection criteria and total strict branch order (Selector.lean); resolved candidate set xs is exactly the eligible candidate set; r is the resolved selection
theorem P_CONV_ORDER_01 {xs : List Branch} {r : Branch} (hr : Resolves xs r) :
    r ∈ xs ∧ (∀ y, y ∈ xs → y = r ∨ (better r y = true ∧ better y r = false)) := by
  constructor
  · exact hr.1
  · intro y hy
    rcases hr.2 y hy with h | h
    · left; exact h
    · right; exact ⟨h, better_asymm h⟩

-- Canonical commit path model: commits are tagged (chainId, epoch).  A chain's
-- path is the shared canonical prefix (tag 0) up to forkEpoch followed by its
-- own commits after the fork, matching protocol/convergence.qnt pathCommits.
structure ConvChain where
  id : Nat
  forkEpoch : Nat
  tipEpoch : Nat
  deriving DecidableEq, Repr

def canonChainId : Nat := 0

def pathCommits (c : ConvChain) : List (Nat × Nat) :=
  if c.id = canonChainId then
    (List.range c.tipEpoch).map (fun e => (canonChainId, e))
  else
    (List.range c.forkEpoch).map (fun e => (canonChainId, e)) ++
    (List.range' c.forkEpoch (c.tipEpoch - c.forkEpoch)).map (fun e => (c.id, e))

def ownCommits (c : ConvChain) : List (Nat × Nat) :=
  if c.id = canonChainId then pathCommits c
  else (List.range' c.forkEpoch (c.tipEpoch - c.forkEpoch)).map (fun e => (c.id, e))

def sharedPathLen (a b : ConvChain) : Nat :=
  ((pathCommits a).filter (fun p => decide (p ∈ pathCommits b))).length

def divergenceEpoch (a b : ConvChain) : Nat :=
  if a.id = b.id then a.tipEpoch
  else if a.id = canonChainId then b.forkEpoch
  else if b.id = canonChainId then a.forkEpoch
  else if a.forkEpoch < b.forkEpoch then a.forkEpoch else b.forkEpoch

theorem filter_range_lt (n m : Nat) :
    (List.range n).filter (fun x => decide (x < m)) = List.range (min n m) := by
  induction n with
  | zero => simp
  | succ k ih =>
    rw [List.range_succ]
    simp only [List.filter_append]
    rw [ih]
    by_cases h : k < m
    · have h1 : min (k + 1) m = k + 1 := by omega
      have h2 : min k m = k := by omega
      rw [h1, h2]
      simp [h, List.range_succ]
    · have h1 : min (k + 1) m = min k m := by omega
      rw [h1]
      simp [h]

theorem pathCommits_canon (c : ConvChain) (h : c.id = canonChainId) :
    pathCommits c = (List.range c.tipEpoch).map (fun e => (canonChainId, e)) := by
  simp [pathCommits, h]

theorem pathCommits_other (c : ConvChain) (h : c.id ≠ canonChainId) :
    pathCommits c =
      (List.range c.forkEpoch).map (fun e => (canonChainId, e)) ++
      (List.range' c.forkEpoch (c.tipEpoch - c.forkEpoch)).map (fun e => (c.id, e)) := by
  simp [pathCommits, h]

theorem mem_canon_path {c : ConvChain} (hc : c.id = canonChainId) {e : Nat} :
    ((canonChainId, e) ∈ pathCommits c) ↔ e < c.tipEpoch := by
  rw [pathCommits_canon c hc]
  simp [List.mem_map, List.mem_range]

theorem mem_other_path_prefix {c : ConvChain} (hc : c.id ≠ canonChainId) {e : Nat} :
    ((canonChainId, e) ∈ pathCommits c) ↔ e < c.forkEpoch := by
  rw [pathCommits_other c hc, List.mem_append]
  constructor
  · intro h
    rcases h with hp | ho
    · rw [List.mem_map] at hp
      rcases hp with ⟨e0, he0, heq⟩
      rw [List.mem_range] at he0
      injection heq with _ he
      subst he
      exact he0
    · rw [List.mem_map] at ho
      rcases ho with ⟨e0, he0, heq⟩
      injection heq with htag _
      exact absurd htag hc
  · intro he
    left
    rw [List.mem_map]
    exact ⟨e, by rw [List.mem_range]; exact he, rfl⟩

theorem mem_other_path_own {c : ConvChain} (hc : c.id ≠ canonChainId) {e : Nat} :
    ((c.id, e) ∈ pathCommits c) ↔ c.forkEpoch ≤ e ∧ e < c.tipEpoch := by
  rw [pathCommits_other c hc, List.mem_append]
  constructor
  · intro h
    rcases h with hp | ho
    · rw [List.mem_map] at hp
      rcases hp with ⟨e0, he0, heq⟩
      injection heq with htag _
      exact absurd htag.symm hc
    · rw [List.mem_map] at ho
      rcases ho with ⟨e0, he0, heq⟩
      rw [List.mem_range'] at he0
      rcases he0 with ⟨i, hi, heq0⟩
      subst e0
      injection heq with _ he
      subst he
      omega
  · intro h
    right
    rw [List.mem_map]
    refine ⟨e, ?_, rfl⟩
    rw [List.mem_range']
    exact ⟨e - c.forkEpoch, by omega, by omega⟩

theorem pathCommits_length (c : ConvChain) (_hft : c.forkEpoch ≤ c.tipEpoch) :
    (pathCommits c).length = c.tipEpoch := by
  by_cases hc : c.id = canonChainId
  · rw [pathCommits_canon c hc]
    simp
  · rw [pathCommits_other c hc]
    simp only [List.length_append, List.length_map, List.length_range, List.length_range']
    omega

theorem ownCommits_length (c : ConvChain) (hcanon : c.id = canonChainId → c.forkEpoch = 0)
    (_hft : c.forkEpoch ≤ c.tipEpoch) :
    (ownCommits c).length = c.tipEpoch - c.forkEpoch := by
  unfold ownCommits
  by_cases hc : c.id = canonChainId
  · rw [if_pos hc, pathCommits_canon c hc]
    simp [hcanon hc]
  · rw [if_neg hc]
    simp

theorem sharedLen_self (c : ConvChain) (_hcanon : c.id = canonChainId → c.forkEpoch = 0)
    (_hft : c.forkEpoch ≤ c.tipEpoch) : sharedPathLen c c = c.tipEpoch := by
  unfold sharedPathLen
  have hfilt : (pathCommits c).filter (fun p => decide (p ∈ pathCommits c)) = pathCommits c := by
    rw [List.filter_eq_self]
    intro p hp
    simp [hp]
  rw [hfilt, pathCommits_length c _hft]

theorem sharedLen_canon_left (a b : ConvChain)
    (ha : a.id = canonChainId) (hb : b.id ≠ canonChainId)
    (hfork : b.forkEpoch ≤ a.tipEpoch) :
    sharedPathLen a b = b.forkEpoch := by
  unfold sharedPathLen
  rw [pathCommits_canon a ha, List.filter_map]
  have hpred : (fun e => decide ((canonChainId, e) ∈ pathCommits b)) =
      (fun e => decide (e < b.forkEpoch)) := by
    funext e
    by_cases h : e < b.forkEpoch
    · have hm : (canonChainId, e) ∈ pathCommits b := (mem_other_path_prefix hb).mpr h
      simp [hm, h]
    · have hm : (canonChainId, e) ∉ pathCommits b := by
        intro hmem; exact h ((mem_other_path_prefix hb).mp hmem)
      simp [hm, h]
  have hpred' : ((fun p => decide (p ∈ pathCommits b)) ∘ fun e => (canonChainId, e)) =
      (fun e => decide (e < b.forkEpoch)) := by
    funext e
    exact congrFun hpred e
  rw [hpred']
  simp only [List.length_map]
  rw [filter_range_lt]
  simp
  omega

theorem sharedLen_canon_right (a b : ConvChain)
    (ha : a.id ≠ canonChainId) (hb : b.id = canonChainId)
    (hfork : a.forkEpoch ≤ b.tipEpoch) :
    sharedPathLen a b = a.forkEpoch := by
  unfold sharedPathLen
  rw [pathCommits_other a ha, List.filter_append]
  have hprefix :
      ((List.range a.forkEpoch).map (fun e => (canonChainId, e))).filter
        (fun p => decide (p ∈ pathCommits b)) =
      (List.range a.forkEpoch).map (fun e => (canonChainId, e)) := by
    rw [List.filter_eq_self]
    intro p hp
    rw [List.mem_map] at hp
    rcases hp with ⟨e0, he0, heq⟩
    subst p
    have hlt : e0 < b.tipEpoch := by
      have h0 : e0 < a.forkEpoch := by simpa [List.mem_range] using he0
      omega
    have hm : (canonChainId, e0) ∈ pathCommits b := (mem_canon_path hb).mpr hlt
    simp [hm]
  have hown :
      ((List.range' a.forkEpoch (a.tipEpoch - a.forkEpoch)).map (fun e => (a.id, e))).filter
        (fun p => decide (p ∈ pathCommits b)) = [] := by
    rw [List.filter_eq_nil_iff]
    intro p hp
    rw [List.mem_map] at hp
    rcases hp with ⟨e0, he0, rfl⟩
    have hnot : (a.id, e0) ∉ pathCommits b := by
      intro hmem
      rw [pathCommits_canon b hb, List.mem_map] at hmem
      rcases hmem with ⟨e1, _, heq⟩
      injection heq with htag _
      exact ha htag.symm
    simp [hnot]
  rw [hprefix, hown]
  simp

theorem sharedLen_two_other (a b : ConvChain)
    (ha : a.id ≠ canonChainId) (hb : b.id ≠ canonChainId) (hab : a.id ≠ b.id) :
    sharedPathLen a b = min a.forkEpoch b.forkEpoch := by
  unfold sharedPathLen
  rw [pathCommits_other a ha, List.filter_append]
  have hprefix :
      ((List.range a.forkEpoch).map (fun e => (canonChainId, e))).filter
        (fun p => decide (p ∈ pathCommits b)) =
      (List.range (min a.forkEpoch b.forkEpoch)).map (fun e => (canonChainId, e)) := by
    rw [List.filter_map]
    have hpred : (fun e => decide ((canonChainId, e) ∈ pathCommits b)) =
        (fun e => decide (e < b.forkEpoch)) := by
      funext e
      by_cases h : e < b.forkEpoch
      · have hm : (canonChainId, e) ∈ pathCommits b := (mem_other_path_prefix hb).mpr h
        simp [hm, h]
      · have hm : (canonChainId, e) ∉ pathCommits b := by
          intro hmem; exact h ((mem_other_path_prefix hb).mp hmem)
        simp [hm, h]
    have hpred' : ((fun p => decide (p ∈ pathCommits b)) ∘ fun e => (canonChainId, e)) =
        (fun e => decide (e < b.forkEpoch)) := by
      funext e
      exact congrFun hpred e
    rw [hpred', filter_range_lt]
  have hown :
      ((List.range' a.forkEpoch (a.tipEpoch - a.forkEpoch)).map (fun e => (a.id, e))).filter
        (fun p => decide (p ∈ pathCommits b)) = [] := by
    rw [List.filter_eq_nil_iff]
    intro p hp
    rw [List.mem_map] at hp
    rcases hp with ⟨e0, he0, rfl⟩
    have hnot : (a.id, e0) ∉ pathCommits b := by
      intro hmem
      rw [pathCommits_other b hb, List.mem_append] at hmem
      rcases hmem with hp | ho
      · rw [List.mem_map] at hp
        rcases hp with ⟨e1, _, heq⟩
        injection heq with htag _
        exact ha htag.symm
      · rw [List.mem_map] at ho
        rcases ho with ⟨e1, _, heq⟩
        injection heq with htag _
        exact hab htag.symm
    simp [hnot]
  rw [hprefix, hown]
  simp

theorem sharedLen_eq_divergence (a b : ConvChain)
    (hcanon : ∀ c : ConvChain, c.id = canonChainId → c.forkEpoch = 0)
    (hft : ∀ c : ConvChain, c.forkEpoch ≤ c.tipEpoch)
    (hcross : ∀ c d : ConvChain, c.id = canonChainId → d.id ≠ canonChainId → d.forkEpoch ≤ c.tipEpoch)
    (hcoh : ∀ c d : ConvChain, c.id = d.id → c.forkEpoch = d.forkEpoch ∧ c.tipEpoch = d.tipEpoch) :
    sharedPathLen a b = divergenceEpoch a b := by
  unfold divergenceEpoch
  by_cases hsame : a.id = b.id
  · rw [if_pos hsame]
    have hab : a = b := by
      have h := hcoh a b hsame
      cases a; cases b
      simp only [ConvChain.mk.injEq]
      exact ⟨hsame, h.1, h.2⟩
    subst hab
    exact sharedLen_self a (hcanon a) (hft a)
  · rw [if_neg hsame]
    by_cases ha : a.id = canonChainId
    · rw [if_pos ha, sharedLen_canon_left a b ha (by intro hb; exact hsame (ha.trans hb.symm)) (hcross a b ha (by intro hb; exact hsame (ha.trans hb.symm)))]
    · rw [if_neg ha]
      by_cases hb : b.id = canonChainId
      · rw [if_pos hb, sharedLen_canon_right a b ha hb (hcross b a hb ha)]
      · rw [if_neg hb]
        rw [sharedLen_two_other a b ha hb (by intro h; exact hsame h)]
        by_cases hlt : a.forkEpoch < b.forkEpoch
        · rw [if_pos hlt, Nat.min_eq_left (Nat.le_of_lt hlt)]
        · rw [if_neg hlt, Nat.min_eq_right (by omega)]

-- @property P-CONV-FORK-01
-- @assumptions each chain path is a shared canonical prefix to forkEpoch plus tagged own commits after forkEpoch; tipEpoch >= forkEpoch; canonical chain forkEpoch = 0; cross-canonical candidate forkEpoch <= canonical tip; distinct chains have distinct tags; same chain id implies coherent forkEpoch and tipEpoch
theorem P_CONV_FORK_01 (a b : ConvChain)
    (hcanon : ∀ c : ConvChain, c.id = canonChainId → c.forkEpoch = 0)
    (hft : ∀ c : ConvChain, c.forkEpoch ≤ c.tipEpoch)
    (hcross : ∀ c d : ConvChain, c.id = canonChainId → d.id ≠ canonChainId → d.forkEpoch ≤ c.tipEpoch)
    (hcoh : ∀ c d : ConvChain, c.id = d.id → c.forkEpoch = d.forkEpoch ∧ c.tipEpoch = d.tipEpoch) :
    (ownCommits b).length = b.tipEpoch - b.forkEpoch ∧
      sharedPathLen a b = divergenceEpoch a b := by
  constructor
  · exact ownCommits_length b (hcanon b) (hft b)
  · exact sharedLen_eq_divergence a b hcanon hft hcross hcoh

-- @property P-CONV-PARENT-01
-- @assumptions missing candidate parent commits are classified from authenticated source epoch and live tip with pinned max_rewind_commits = 5; no rejection category is assigned for a merely absent parent
inductive ParentDisp where
  | accepted
  | deferred
  | stale
  | rejected
  deriving DecidableEq, Repr

def maxRewindConv : Nat := 5

def missingParentDisposition (tip source : Nat) : ParentDisp :=
  if tip - source > maxRewindConv then ParentDisp.stale else ParentDisp.deferred

theorem P_CONV_PARENT_01 (tip source : Nat) :
    missingParentDisposition tip source = ParentDisp.deferred ∨
      missingParentDisposition tip source = ParentDisp.stale := by
  unfold missingParentDisposition
  split <;> simp

theorem P_CONV_PARENT_01_not_rejected (tip source : Nat) :
    missingParentDisposition tip source ≠ ParentDisp.rejected := by
  unfold missingParentDisposition
  split <;> decide

-- @property P-CONV-SOURCE-EPOCH-01
-- @assumptions authenticated source_epoch >= retained anchor; pinned max_rewind_commits = 5; missing-parent expiry compares canonical tip epoch minus source_epoch
theorem P_CONV_SOURCE_EPOCH_01 (tip source : Nat) :
    missingParentDisposition tip source = ParentDisp.stale ↔ tip - source > maxRewindConv := by
  unfold missingParentDisposition
  by_cases h : tip - source > maxRewindConv
  · simp [h]
  · simp [h]
