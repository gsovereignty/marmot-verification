-- Lean 4.33.1 proof target for C-LEAN-02 (canonicalization/disposition confluence).
-- Built on Selector.lean's total strict branch order. Assumptions: frozen finite
-- candidate set; resolution returns an order-maximal admitted candidate. No
-- transport/external-state claim.

import Selector

def Resolves (xs : List Branch) (r : Branch) : Prop :=
  r ∈ xs ∧ ∀ y, y ∈ xs → y = r ∨ better r y = true

def SameElements (xs ys : List Branch) : Prop :=
  ∀ b, b ∈ xs ↔ b ∈ ys

theorem resolves_unique {xs : List Branch} {r s : Branch} (hr : Resolves xs r) (hs : Resolves xs s) : r = s := by
  have hsr := hs.2 r hr.1
  rcases hsr with h | h
  · exact h
  · have hrs := hr.2 s hs.1
    rcases hrs with h2 | h2
    · exact h2.symm
    · have hb : better r s = false := better_asymm h
      simp [h2] at hb

theorem resolves_iff_same_elements {xs ys : List Branch} {r : Branch}
    (h : SameElements xs ys) : Resolves xs r ↔ Resolves ys r := by
  constructor
  · intro hr
    constructor
    · exact (h r).1 hr.1
    · intro y hy
      exact hr.2 y ((h y).2 hy)
  · intro hr
    constructor
    · exact (h r).2 hr.1
    · intro y hy
      exact hr.2 y ((h y).1 hy)

theorem resolution_independent_of_order {xs ys : List Branch} {r s : Branch}
    (h : SameElements xs ys) (hr : Resolves xs r) (hs : Resolves ys s) : r = s := by
  have hr' : Resolves ys r := (resolves_iff_same_elements h).1 hr
  exact resolves_unique hr' hs

theorem resolves_losing_insert {xs : List Branch} {r b : Branch}
    (hr : Resolves xs r) (hlose : better r b = true) : Resolves (b :: xs) r := by
  constructor
  · exact List.mem_cons_of_mem b hr.1
  · intro y hy
    rcases List.mem_cons.mp hy with rfl | hyx
    · right; exact hlose
    · exact hr.2 y hyx

def Disposition (eligible : Branch → Bool) (w b : Branch) : Nat :=
  if b = w then 1 else if eligible b then 2 else 3
-- 1=accepted winner, 2=deferred eligible loser, 3=stale/ineligible.

theorem disposition_confluent {xs ys : List Branch} {r s : Branch} {elig : Branch → Bool}
    (h : SameElements xs ys) (hr : Resolves xs r) (hs : Resolves ys s) :
    ∀ b, Disposition elig r b = Disposition elig s b := by
  have hrs : r = s := resolution_independent_of_order h hr hs
  intro b
  rw [hrs]
