-- Lean 4.33.1 proof target for C-LEAN-03 (retained-history horizon invariant).
-- Assumptions: natural-number epoch arithmetic with pinned maxRewind = 5 and
-- app_payload_past_epoch_limit = 5 (values parametric here); symbolic epochs;
-- no storage/crypto erasure or implementation claim.

def maxRewindPinned : Nat := 5
def appPayloadWindowPinned : Nat := 5

def Eligible (tip anchor maxRewind forkEpoch : Nat) : Prop :=
  forkEpoch <= tip ∧ tip - forkEpoch <= maxRewind ∧ forkEpoch >= anchor

theorem eligible_anchor_containment {tip anchor maxRewind forkEpoch : Nat}
    (h : Eligible tip anchor maxRewind forkEpoch) : forkEpoch >= anchor :=
  h.2.2

theorem eligible_rollback_horizon {tip anchor maxRewind forkEpoch : Nat}
    (h : Eligible tip anchor maxRewind forkEpoch) :
    forkEpoch <= tip ∧ tip - forkEpoch <= maxRewind :=
  ⟨h.1, h.2.1⟩

theorem stale_beyond_anchor_not_eligible {tip anchor maxRewind forkEpoch : Nat}
    (h : forkEpoch < anchor) : ¬ Eligible tip anchor maxRewind forkEpoch := by
  intro he
  rcases he with ⟨_, _, hge⟩
  omega

theorem stale_beyond_horizon_not_eligible {tip anchor maxRewind forkEpoch : Nat}
    (h : tip - forkEpoch > maxRewind) : ¬ Eligible tip anchor maxRewind forkEpoch := by
  intro he
  rcases he with ⟨_, hhor, _⟩
  omega

def PayloadEligible (tip appWindow epoch : Nat) : Prop :=
  epoch <= tip ∧ tip - epoch <= appWindow

theorem payload_delivery_window_bound {tip appWindow epoch : Nat}
    (h : PayloadEligible tip appWindow epoch) :
    epoch <= tip ∧ tip - epoch <= appWindow := h

theorem payload_stale_not_deliverable {tip appWindow epoch : Nat}
    (h : tip - epoch > appWindow) : ¬ PayloadEligible tip appWindow epoch := by
  intro hp
  rcases hp with ⟨_, hwin⟩
  omega

theorem future_payload_not_currently_deliverable {tip appWindow epoch : Nat}
    (h : epoch > tip) : ¬ PayloadEligible tip appWindow epoch := by
  intro hp
  rcases hp with ⟨hle, _⟩
  omega

def pruneAnchor (tip maxRewind anchor : Nat) : Nat :=
  max anchor (tip - maxRewind)

theorem prune_anchor_monotone (tip maxRewind anchor : Nat) :
    anchor <= pruneAnchor tip maxRewind anchor := by
  unfold pruneAnchor
  exact Nat.le_max_left anchor (tip - maxRewind)

theorem prune_preserves_horizon (tip maxRewind anchor : Nat)
    (hle : anchor <= tip) (hhor : tip - anchor <= maxRewind) :
    pruneAnchor tip maxRewind anchor <= tip ∧
      tip - pruneAnchor tip maxRewind anchor <= maxRewind := by
  unfold pruneAnchor
  omega

theorem advance_tip_preserves_horizon (tip maxRewind anchor : Nat)
    (hle : anchor <= tip) (hhor : tip - anchor <= maxRewind) :
    pruneAnchor (tip + 1) maxRewind anchor <= tip + 1 ∧
      (tip + 1) - pruneAnchor (tip + 1) maxRewind anchor <= maxRewind := by
  unfold pruneAnchor
  omega

theorem pinned_constants_match_spec :
    maxRewindPinned = 5 ∧ appPayloadWindowPinned = 5 := by
  decide
