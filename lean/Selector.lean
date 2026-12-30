-- Lean 4.33.1 self-contained proof target for C-LEAN-01 (selector total order).
-- Assumptions: symbolic branch fields follow exactly the six upstream comparison
-- criteria (effective depth, quorum, witness score, priority, committer, digest).
-- No extra tie-break field is invented; equal keys mean identical modeled branch
-- fields. No crypto/computational claim.

def cmpInt (a b : Int) : Ordering :=
  if a < b then .lt else if b < a then .gt else .eq

theorem cmpInt_eq_iff (a b : Int) : cmpInt a b = .eq ↔ a = b := by
  unfold cmpInt
  split
  · rename_i h; simp; omega
  · split
    · rename_i h1 h2; simp; omega
    · rename_i h1 h2; simp; omega

theorem cmpInt_lt_iff (a b : Int) : cmpInt a b = .lt ↔ a < b := by
  unfold cmpInt
  split
  · rename_i h; simp [h]
  · split
    · rename_i h1 h2; simp; omega
    · rename_i h1 h2; simp; omega

theorem cmpInt_gt_iff (a b : Int) : cmpInt a b = .gt ↔ b < a := by
  unfold cmpInt
  split
  · rename_i h; simp; omega
  · split
    · rename_i h1 h2; simp; omega
    · rename_i h1 h2; simp; omega

theorem cmpInt_total (a b : Int) : cmpInt a b = .lt ∨ cmpInt a b = .eq ∨ cmpInt a b = .gt := by
  rcases Int.lt_trichotomy a b with h | h | h
  · left; exact (cmpInt_lt_iff a b).2 h
  · right; left; exact (cmpInt_eq_iff a b).2 h
  · right; right; exact (cmpInt_gt_iff a b).2 h

theorem cmpInt_antisymm_lt {a b : Int} (h : cmpInt a b = .lt) : cmpInt b a = .gt := by
  rw [cmpInt_gt_iff]
  exact (cmpInt_lt_iff a b).1 h

theorem cmpInt_antisymm_gt {a b : Int} (h : cmpInt a b = .gt) : cmpInt b a = .lt := by
  rw [cmpInt_lt_iff]
  exact (cmpInt_gt_iff a b).1 h

def lex : List Int → List Int → Ordering
  | [], [] => .eq
  | [], _::_ => .lt
  | _::_, [] => .gt
  | a::as, b::bs =>
      match cmpInt a b with
      | .lt => .lt
      | .gt => .gt
      | .eq => lex as bs

theorem lex_refl (xs : List Int) : lex xs xs = .eq := by
  induction xs with
  | nil => rfl
  | cons a as ih =>
      simp [lex, (cmpInt_eq_iff a a).2 rfl, ih]

theorem lex_total (xs ys : List Int) : lex xs ys = .lt ∨ lex xs ys = .eq ∨ lex xs ys = .gt := by
  induction xs generalizing ys with
  | nil =>
      cases ys with
      | nil => simp [lex]
      | cons b bs => simp [lex]
  | cons a as ih =>
      cases ys with
      | nil => simp [lex]
      | cons b bs =>
          rcases cmpInt_total a b with h | h | h <;> simp [lex, h]
          rcases ih bs with h2 | h2 | h2 <;> simp [h2]

theorem lex_antisymm_lt {xs ys : List Int} (h : lex xs ys = .lt) : lex ys xs = .gt := by
  induction xs generalizing ys with
  | nil =>
      cases ys with
      | nil => simp [lex] at h
      | cons b bs => simp [lex]
  | cons a as ih =>
      cases ys with
      | nil => simp [lex] at h
      | cons b bs =>
          simp [lex] at h
          rcases cmpInt_total a b with hab | hab | hab
          · simp [hab] at h
            simp [lex, cmpInt_antisymm_lt hab]
          · simp [hab] at h
            have hba : cmpInt b a = .eq := by
              rw [cmpInt_eq_iff]
              exact ((cmpInt_eq_iff a b).1 hab).symm
            have h' := ih h
            simp [lex, hba, h']
          · simp [hab] at h

theorem lex_antisymm_gt {xs ys : List Int} (h : lex xs ys = .gt) : lex ys xs = .lt := by
  induction xs generalizing ys with
  | nil =>
      cases ys with
      | nil => simp [lex] at h
      | cons b bs => simp [lex] at h
  | cons a as ih =>
      cases ys with
      | nil => simp [lex]
      | cons b bs =>
          simp [lex] at h
          rcases cmpInt_total a b with hab | hab | hab
          · simp [hab] at h
          · simp [hab] at h
            have hba : cmpInt b a = .eq := by
              rw [cmpInt_eq_iff]
              exact ((cmpInt_eq_iff a b).1 hab).symm
            have h' := ih h
            simp [lex, hba, h']
          · simp [hab] at h
            simp [lex, cmpInt_antisymm_gt hab]

theorem lex_antisymm_eq {xs ys : List Int} (h : lex xs ys = .eq) : lex ys xs = .eq := by
  induction xs generalizing ys with
  | nil =>
      cases ys with
      | nil => rfl
      | cons b bs => simp [lex] at h
  | cons a as ih =>
      cases ys with
      | nil => simp [lex] at h
      | cons b bs =>
          simp [lex] at h
          rcases cmpInt_total a b with hab | hab | hab
          · simp [hab] at h
          · simp [hab] at h
            have hba : cmpInt b a = .eq := by
              rw [cmpInt_eq_iff]
              exact ((cmpInt_eq_iff a b).1 hab).symm
            have h' := ih h
            simp [lex, hba, h']
          · simp [hab] at h

theorem lex_eq_imp_eq {xs ys : List Int} (h : lex xs ys = .eq) : xs = ys := by
  induction xs generalizing ys with
  | nil =>
      cases ys with
      | nil => rfl
      | cons b bs => simp [lex] at h
  | cons a as ih =>
      cases ys with
      | nil => simp [lex] at h
      | cons b bs =>
          simp [lex] at h
          rcases cmpInt_total a b with hab | hab | hab
          · simp [hab] at h
          · simp [hab] at h
            have habeq := (cmpInt_eq_iff a b).1 hab
            have htail := ih h
            rw [habeq, htail]
          · simp [hab] at h

structure Branch where
  effectiveDepth : Nat
  quorum : Bool
  score : Nat
  priority : Nat
  committer : Nat
  digest : Nat
  deriving DecidableEq, Repr

-- Exactly the six upstream branch-selection comparison criteria, in order.
def key (b : Branch) : List Int :=
  [-(b.effectiveDepth : Int),
   (if b.quorum then (0 : Int) else 1),
   -(b.score : Int),
   (b.priority : Int),
   (b.committer : Int),
   (b.digest : Int)]

def better (a b : Branch) : Bool := lex (key a) (key b) == .lt

theorem better_irrefl (a : Branch) : better a a = false := by
  unfold better
  rw [lex_refl]
  rfl

theorem better_asymm {a b : Branch} (h : better a b = true) : better b a = false := by
  unfold better at *
  have hlt : lex (key a) (key b) = .lt := by
    cases hh : lex (key a) (key b) <;> simp [hh] at h ⊢
  have hgt := lex_antisymm_lt hlt
  simp [hgt]

theorem key_eq_imp_eq {a b : Branch} (h : key a = key b) : a = b := by
  unfold key at h
  simp at h
  rcases h with ⟨hd, hq, hs, hp, hc, hg⟩
  have hdepth : a.effectiveDepth = b.effectiveDepth := by omega
  have hscore : a.score = b.score := by omega
  have hprio : a.priority = b.priority := by omega
  have hcomm : a.committer = b.committer := by omega
  have hdig : a.digest = b.digest := by omega
  have hquorum : a.quorum = b.quorum := by
    cases ha : a.quorum <;> cases hb : b.quorum <;> simp [ha, hb] at hq ⊢
  cases a; cases b; simp_all

theorem better_trichotomy (a b : Branch) : a = b ∨ better a b = true ∨ better b a = true := by
  rcases lex_total (key a) (key b) with h | h | h
  · right; left
    unfold better
    rw [h]
    rfl
  · left
    exact key_eq_imp_eq (lex_eq_imp_eq h)
  · right; right
    unfold better
    rw [lex_antisymm_gt h]
    rfl
