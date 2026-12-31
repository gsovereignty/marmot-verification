-- Lean 4.33.1 unbounded proof module for core retained-history safety properties.
-- Models the retained-history state machine (protocol/retained_history.qnt) with
-- unbounded commit/message/witness identifier spaces and unbounded event histories.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

import RetainedHistory

set_option linter.unusedSimpArgs false
set_option linter.unusedVariables false
set_option linter.unnecessarySimpa false

-- Pinned upstream constants (retained-history.md L14-L98, convergence.md L212-L279).
def maxRewind : Nat := 5
def appWindow : Nat := 5

inductive Disp where
  | accepted
  | deferred
  | stale
  deriving DecidableEq, Repr

inductive Cat where
  | beyond
  | missing
  | deferredCat
  | deferredExpired
  | outside
  | acceptedCat
  | ineligible
  | other
  deriving DecidableEq, Repr

inductive Lifecycle where
  | stable
  | unrecoverable
  deriving DecidableEq, Repr

structure Commit where
  id : Nat
  source : Nat
  fork : Nat
  parentPresent : Bool
  lost : Bool
  deriving DecidableEq, Repr

structure AppMsg where
  id : Nat
  epoch : Nat
  deriving DecidableEq, Repr

structure Witness where
  id : Nat
  epoch : Nat
  candidateTip : Nat
  fork : Nat
  counted : Bool
  deriving DecidableEq, Repr

def insideH (e anchor base : Nat) : Bool :=
  decide (e >= anchor) && decide (base - e <= maxRewind)

def expiredRule (tip source : Nat) : Bool :=
  decide (tip - source > maxRewind)

-- convergence.md L219-221, retained-history.md L55-65.
def lateCat (c : Commit) (anchor base tip : Nat) : Cat :=
  if c.source < anchor then .beyond
  else if c.lost && insideH c.source anchor base then .missing
  else if c.lost then .outside
  else if !c.parentPresent then
    (if expiredRule tip c.source then .deferredExpired else .deferredCat)
  else if c.fork > base || !insideH c.fork anchor base then .outside
  else .acceptedCat

def dispOfCat (cat : Cat) : Disp :=
  if cat = .missing then .deferred
  else if (cat = .beyond ∨ cat = .deferredExpired ∨ cat = .outside) then .stale
  else if cat = .deferredCat then .deferred
  else if cat = .acceptedCat then .accepted
  else .stale

def lateDisp (c : Commit) (anchor base tip : Nat) : Disp :=
  dispOfCat (lateCat c anchor base tip)

structure RetState where
  anchor : Nat
  passOpen : Bool
  passBase : Nat
  canonicalTip : Nat
  lifecycle : Lifecycle
  tipWhenUnrecoverable : Option Nat
  commits : Nat -> Option Commit
  dispositions : Nat -> Option Disp
  categories : Nat -> Option Cat
  evalBase : Nat -> Option Nat
  deferred : Nat -> Bool
  stale : Nat -> Bool
  appMsgs : Nat -> Option AppMsg
  delivered : Nat -> Bool
  expired : Nat -> Bool
  deliveredRefTip : Nat -> Option Nat
  witnesses : Nat -> Option Witness

def emptyRet : RetState := {
  anchor := 1, passOpen := false, passBase := 6, canonicalTip := 6,
  lifecycle := .stable, tipWhenUnrecoverable := none,
  commits := fun _ => none, dispositions := fun _ => none,
  categories := fun _ => none, evalBase := fun _ => none,
  deferred := fun _ => false, stale := fun _ => false,
  appMsgs := fun _ => none, delivered := fun _ => false,
  expired := fun _ => false, deliveredRefTip := fun _ => none,
  witnesses := fun _ => none
}

def putMap {α : Type} (f : Nat -> Option α) (k : Nat) (v : α) : Nat -> Option α :=
  fun x => if x = k then some v else f x

def putBool (f : Nat -> Bool) (k : Nat) (v : Bool) : Nat -> Bool :=
  fun x => if x = k then v else f x

def judged (s : RetState) (id : Nat) : Prop := (s.dispositions id).isSome

-- Property predicates directly re-expressing retained_properties.qnt.

def PAnchor (s : RetState) : Prop :=
  (∀ id d c cat base,
      s.dispositions id = some d -> s.commits id = some c -> s.categories id = some cat ->
      s.evalBase id = some base ->
      (c.source < s.anchor -> d = .stale ∧ cat = .beyond) ∧
      (cat = .beyond -> c.source < s.anchor) ∧
      (cat = .missing -> c.lost = true ∧ c.source >= s.anchor ∧ base - c.source <= maxRewind ∧
        d = .deferred ∧ s.lifecycle = .unrecoverable) ∧
      (c.lost = true ∧ c.source >= s.anchor ∧ base - c.source <= maxRewind -> cat = .missing)) ∧
  (s.lifecycle = .unrecoverable ->
      ∃ id d c cat base, s.dispositions id = some d ∧ s.commits id = some c ∧
        s.categories id = some cat ∧ s.evalBase id = some base ∧ cat = .missing) ∧
  (s.lifecycle = .unrecoverable -> ∃ t, s.tipWhenUnrecoverable = some t ∧ s.canonicalTip = t) ∧
  (s.lifecycle = .stable ∨ s.lifecycle = .unrecoverable)

def PAppwin (s : RetState) : Prop :=
  (∀ id, s.delivered id = true ->
    ∃ m ref, s.appMsgs id = some m ∧ s.deliveredRefTip id = some ref ∧
      m.epoch <= ref ∧ ref - m.epoch <= appWindow ∧ ref <= s.canonicalTip) ∧
  (∀ id, s.expired id = true ->
    ∃ m, s.appMsgs id = some m ∧ s.canonicalTip - m.epoch > appWindow) ∧
  (∀ id, ¬ (s.delivered id = true ∧ s.expired id = true)) ∧
  (∀ id w, s.witnesses id = some w ->
    w.counted = (decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)))

def PReclass (s : RetState) : Prop :=
  (∀ id d c cat base,
      s.dispositions id = some d -> s.commits id = some c ->
      s.categories id = some cat -> s.evalBase id = some base ->
      (d = .deferred ∧ cat ≠ .missing -> s.canonicalTip - c.source <= maxRewind) ∧
      (d = .accepted -> s.canonicalTip - c.fork <= maxRewind ∧ c.fork >= s.anchor ∧
        c.parentPresent = true)) ∧
  (∀ id, s.deferred id = true ↔ s.dispositions id = some .deferred) ∧
  (∀ id, s.stale id = true ↔ s.dispositions id = some .stale) ∧
  s.passBase <= s.canonicalTip ∧
  (∀ id base, s.evalBase id = some base -> base <= s.canonicalTip)

def RetInv (s : RetState) : Prop := PAnchor s ∧ PAppwin s ∧ PReclass s

-- Structural map/entry invariants used to prove the three properties inductively.
def EntryOk (s : RetState) : Prop :=
  ∀ id d, s.dispositions id = some d ->
    ∃ c cat base, s.commits id = some c ∧ s.categories id = some cat ∧
      s.evalBase id = some base

def AppMsgOk (s : RetState) : Prop :=
  (∀ id m, s.appMsgs id = some m -> m.id = id) ∧
  (∀ id ref, s.deliveredRefTip id = some ref -> s.delivered id = true ∨ s.expired id = true) ∧
  (∀ id, s.delivered id = true -> s.appMsgs id ≠ none) ∧
  (∀ id, s.expired id = true -> s.appMsgs id ≠ none)

def StructInv (s : RetState) : Prop := EntryOk s ∧ s.passBase = s.canonicalTip

-- Transition relation matching the main state actions of protocol/retained_history.qnt.

def stepAddCommit (s s' : RetState) (c : Commit) : Prop :=
  s.commits c.id = none ∧
  s' = { s with commits := putMap s.commits c.id c }

def verdictUpdate (s : RetState) (id : Nat) (c : Commit) (base : Nat) : RetState :=
  let cat := lateCat c s.anchor base s.canonicalTip
  let disp := lateDisp c s.anchor base s.canonicalTip
  let unrecoverableNow := cat = .missing && s.lifecycle ≠ .unrecoverable
  { s with
      dispositions := putMap s.dispositions id disp,
      categories := putMap s.categories id cat,
      evalBase := putMap s.evalBase id base,
      deferred := putBool s.deferred id (disp = .deferred),
      stale := putBool s.stale id (disp = .stale),
      lifecycle := if cat = .missing then .unrecoverable else s.lifecycle,
      tipWhenUnrecoverable := if unrecoverableNow then some s.canonicalTip else s.tipWhenUnrecoverable }

def stepEnqueue (s s' : RetState) (id : Nat) (c : Commit) : Prop :=
  s.commits id = some c ∧ s.dispositions id = none ∧
  let base := if s.passOpen then s.passBase else s.canonicalTip
  s' = verdictUpdate { s with passOpen := true, passBase := base } id c base

def stepSupplyParent (s s' : RetState) (id : Nat) (c : Commit) : Prop :=
  s.commits id = some c ∧
  (∃ d cat base, s.dispositions id = some d ∧ s.categories id = some cat ∧
    s.evalBase id = some base ∧ d = .deferred ∧ cat = .deferredCat) ∧
  let c2 := { c with parentPresent := true }
  let base := if s.passOpen then s.passBase else s.canonicalTip
  let baseState : RetState := { s with commits := putMap s.commits id c2, passOpen := true, passBase := base }
  s' = verdictUpdate baseState id c2 base

def isExpiredDeferredAt (s : RetState) (newTip id : Nat) : Bool :=
  match s.dispositions id, s.commits id, s.categories id with
  | some d, some c, some cat =>
    (d = .deferred) && (cat ≠ .missing) && expiredRule newTip c.source
  | _, _, _ => false

def isAgedCandidateAt (s : RetState) (newTip id : Nat) : Bool :=
  match s.dispositions id, s.commits id with
  | some d, some c => (d = .accepted) && decide (newTip - c.fork > maxRewind)
  | _, _ => false

def newlyStaleAt (s : RetState) (newTip id : Nat) : Bool :=
  isExpiredDeferredAt s newTip id || isAgedCandidateAt s newTip id

def reclassUpdate (s : RetState) (newTip : Nat) : RetState :=
  let newDisp : Nat -> Option Disp := fun id =>
    if newlyStaleAt s newTip id = true then some .stale else s.dispositions id
  let newCat : Nat -> Option Cat := fun id =>
    if isExpiredDeferredAt s newTip id = true then some .deferredExpired
    else if isAgedCandidateAt s newTip id = true then some .ineligible
    else s.categories id
  let newDeferred : Nat -> Bool := fun id =>
    if newlyStaleAt s newTip id = true then false else s.deferred id
  let newStale : Nat -> Bool := fun id =>
    if newlyStaleAt s newTip id = true then true else s.stale id
  { s with
      canonicalTip := newTip,
      passOpen := false,
      passBase := newTip,
      dispositions := newDisp,
      categories := newCat,
      deferred := newDeferred,
      stale := newStale }

def stepAdvanceTip (s s' : RetState) (newTip : Nat) : Prop :=
  newTip >= s.canonicalTip ∧
  (s.lifecycle = .unrecoverable -> s' = s) ∧
  (s.lifecycle ≠ .unrecoverable ->
    s' = reclassUpdate { s with canonicalTip := newTip, passOpen := false, passBase := newTip } newTip)

def stepAddAppMsg (s s' : RetState) (m : AppMsg) : Prop :=
  s.appMsgs m.id = none ∧
  s' = { s with appMsgs := putMap s.appMsgs m.id m }

def stepDeliverMsg (s s' : RetState) (id : Nat) (m : AppMsg) : Prop :=
  s.appMsgs id = some m ∧ s.delivered id = false ∧ s.expired id = false ∧
  let ref := s.canonicalTip
  let future := m.epoch > ref
  let inWindow := !future && decide (ref - m.epoch <= appWindow)
  s' = { s with
      delivered := if inWindow then putBool s.delivered id true else s.delivered,
      deliveredRefTip := if inWindow then putMap s.deliveredRefTip id ref else s.deliveredRefTip,
      expired := if (!future && !inWindow) then putBool s.expired id true else s.expired }

def stepRecordWitness (s s' : RetState) (w : Witness) : Prop :=
  s.witnesses w.id = none ∧
  let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
    decide (w.candidateTip - w.epoch <= appWindow)
  s' = { s with witnesses := putMap s.witnesses w.id { w with counted := counted } }

inductive RetStep : RetState -> RetState -> Prop where
  | addCommit {s s' c} : stepAddCommit s s' c -> RetStep s s'
  | enqueue {s s' id c} : stepEnqueue s s' id c -> RetStep s s'
  | supplyParent {s s' id c} : stepSupplyParent s s' id c -> RetStep s s'
  | advanceTip {s s' n} : stepAdvanceTip s s' n -> RetStep s s'
  | addAppMsg {s s' m} : stepAddAppMsg s s' m -> RetStep s s'
  | deliverMsg {s s' id m} : stepDeliverMsg s s' id m -> RetStep s s'
  | recordWitness {s s' w} : stepRecordWitness s s' w -> RetStep s s'

inductive RetReach : RetState -> Prop where
  | init : RetReach emptyRet
  | step {s s'} : RetReach s -> RetStep s s' -> RetReach s'

-- Helper lemmas for map updates.
theorem putMap_same {α : Type} (f : Nat -> Option α) (k : Nat) (v : α) :
    putMap f k v k = some v := by simp [putMap]

theorem putMap_other {α : Type} (f : Nat -> Option α) (k x : Nat) (v : α) (h : x ≠ k) :
    putMap f k v x = f x := by simp [putMap, h]

theorem putBool_same (f : Nat -> Bool) (k : Nat) (v : Bool) :
    putBool f k v k = v := by simp [putBool]

theorem putBool_other (f : Nat -> Bool) (k x : Nat) (v : Bool) (h : x ≠ k) :
    putBool f k v x = f x := by simp [putBool, h]

theorem insideH_true_iff (e anchor base : Nat) :
    insideH e anchor base = true ↔ e >= anchor ∧ base - e <= maxRewind := by
  unfold insideH
  simp

theorem insideH_false_iff (e anchor base : Nat) :
    insideH e anchor base = false ↔ ¬ (e >= anchor ∧ base - e <= maxRewind) := by
  unfold insideH
  by_cases h1 : e >= anchor <;> by_cases h2 : base - e <= maxRewind <;> simp [h1, h2]

theorem expiredRule_true_iff (tip source : Nat) :
    expiredRule tip source = true ↔ tip - source > maxRewind := by
  unfold expiredRule
  simp

theorem expiredRule_false_iff (tip source : Nat) :
    expiredRule tip source = false ↔ tip - source <= maxRewind := by
  unfold expiredRule
  by_cases h : tip - source > maxRewind <;> simp [h] <;> omega

theorem lateCat_beyond_iff (c : Commit) (anchor base tip : Nat) :
    lateCat c anchor base tip = .beyond ↔ c.source < anchor := by
  unfold lateCat
  by_cases h : c.source < anchor
  · rw [if_pos h]; simp [h]
  · rw [if_neg h]
    constructor
    · intro heq
      exfalso
      split at heq
      · simp at heq
      · split at heq
        · simp at heq
        · split at heq
          · split at heq <;> simp at heq
          · split at heq <;> simp at heq
    · intro hbad; exact absurd hbad h

theorem lateCat_missing_iff (c : Commit) (anchor base tip : Nat) :
    lateCat c anchor base tip = .missing ↔
      c.source >= anchor ∧ c.lost = true ∧ insideH c.source anchor base = true := by
  unfold lateCat
  by_cases h1 : c.source < anchor
  · have hs : ¬ (c.source >= anchor) := by omega
    rw [if_pos h1]
    simp [hs]
  · have hs : c.source >= anchor := by omega
    rw [if_neg h1]
    by_cases hcond : (c.lost && insideH c.source anchor base) = true
    · rw [if_pos hcond]
      have hh : c.lost = true ∧ insideH c.source anchor base = true := by simpa using hcond
      simp [hs, hh.1, hh.2]
    · rw [if_neg hcond]
      constructor
      · intro hcat
        exfalso
        split at hcat
        · simp at hcat
        · split at hcat
          · split at hcat <;> simp at hcat
          · split at hcat <;> simp at hcat
      · intro hrhs
        rcases hrhs with ⟨-, hl, hi⟩
        exact absurd (by simp [hl, hi]) hcond

theorem lateCat_deferredCat_iff (c : Commit) (anchor base tip : Nat) :
    lateCat c anchor base tip = .deferredCat ↔
      c.source >= anchor ∧ c.lost = false ∧ c.parentPresent = false ∧
        expiredRule tip c.source = false := by
  unfold lateCat
  by_cases h1 : c.source < anchor
  · have hs : ¬ (c.source >= anchor) := by omega
    rw [if_pos h1]; simp [hs]
  · have hs : c.source >= anchor := by omega
    rw [if_neg h1]
    by_cases hcond : (c.lost && insideH c.source anchor base) = true
    · rw [if_pos hcond]
      have hh : c.lost = true ∧ insideH c.source anchor base = true := by simpa using hcond
      have hlf : ¬ (c.lost = false) := by simp [hh.1]
      simp [hs, hh.1, hlf]
    · rw [if_neg hcond]
      by_cases hl : c.lost = true
      · rw [if_pos hl]; simp [hs, hl]
      · have hlf : c.lost = false := by simp [hl]
        rw [if_neg hl]
        by_cases hp : (!c.parentPresent) = true
        · rw [if_pos hp]
          have hpf : c.parentPresent = false := by simpa using hp
          by_cases he : expiredRule tip c.source = true
          · rw [if_pos he]; simp [hs, hlf, hpf, he]
          · have hef : expiredRule tip c.source = false := by simp [he]
            rw [if_neg he]
            simp [hs, hlf, hpf, hef]
        · rw [if_neg hp]
          have hpt : c.parentPresent = true := by
            cases h : c.parentPresent <;> simp_all
          have hpf : ¬ (c.parentPresent = false) := by simp [hpt]
          simp [hs, hlf, hpt, hpf]
          split <;> simp

theorem lateCat_acceptedCat_iff (c : Commit) (anchor base tip : Nat) :
    lateCat c anchor base tip = .acceptedCat ↔
      c.source >= anchor ∧ c.lost = false ∧ c.parentPresent = true ∧
        c.fork <= base ∧ insideH c.fork anchor base = true := by
  unfold lateCat
  by_cases h1 : c.source < anchor
  · have hs : ¬ (c.source >= anchor) := by omega
    rw [if_pos h1]; simp [hs]
  · have hs : c.source >= anchor := by omega
    rw [if_neg h1]
    by_cases hcond : (c.lost && insideH c.source anchor base) = true
    · rw [if_pos hcond]
      have hh : c.lost = true ∧ insideH c.source anchor base = true := by simpa using hcond
      have hlf : ¬ (c.lost = false) := by simp [hh.1]
      simp [hs, hh.1, hlf]
    · rw [if_neg hcond]
      by_cases hl : c.lost = true
      · rw [if_pos hl]; simp [hs, hl]
      · have hlf : c.lost = false := by simp [hl]
        rw [if_neg hl]
        by_cases hp : (!c.parentPresent) = true
        · rw [if_pos hp]
          have hpf : c.parentPresent = false := by simpa using hp
          have hpt : ¬ (c.parentPresent = true) := by simp [hpf]
          split <;> simp [hs, hlf, hpf, hpt]
        · rw [if_neg hp]
          have hpt : c.parentPresent = true := by
            cases h : c.parentPresent <;> simp_all
          have hpf : ¬ (c.parentPresent = false) := by simp [hpt]
          by_cases hf : (c.fork > base || !insideH c.fork anchor base) = true
          · rw [if_pos hf]
            have hnot : ¬ (c.fork <= base ∧ insideH c.fork anchor base = true) := by
              intro hc
              have hngt : ¬ (c.fork > base) := by omega
              have hzero : (c.fork > base || !insideH c.fork anchor base) = false := by
                simp [hngt, hc.2]
              rw [hzero] at hf
              simp at hf
            simp [hs, hlf, hpt, hpf, hnot]
          · rw [if_neg hf]
            have hfork : ¬ (c.fork > base) := by
              intro hgt; exact hf (by simp [hgt])
            have hih : insideH c.fork anchor base = true := by
              cases hi : insideH c.fork anchor base
              · simp [hi] at hf
              · rfl
            have hle : c.fork <= base := by omega
            simp [hs, hlf, hpt, hpf, hle, hih]

theorem dispOfCat_accepted_iff (cat : Cat) :
    dispOfCat cat = .accepted ↔ cat = .acceptedCat := by
  cases cat <;> simp [dispOfCat]

theorem dispOfCat_deferred_iff (cat : Cat) :
    dispOfCat cat = .deferred ↔ cat = .missing ∨ cat = .deferredCat := by
  cases cat <;> simp [dispOfCat]

theorem dispOfCat_stale_iff (cat : Cat) :
    dispOfCat cat = .stale ↔
      cat = .beyond ∨ cat = .deferredExpired ∨ cat = .outside ∨ cat = .other ∨ cat = .ineligible := by
  cases cat <;> simp [dispOfCat]

theorem dispOfCat_missing_deferred (cat : Cat) (h : cat = .missing) :
    dispOfCat cat = .deferred := by subst h; rfl

theorem dispOfCat_beyond_stale (cat : Cat) (h : cat = .beyond) :
    dispOfCat cat = .stale := by subst h; rfl

theorem dispOfCat_deferredCat_deferred (cat : Cat) (h : cat = .deferredCat) :
    dispOfCat cat = .deferred := by subst h; rfl

theorem dispOfCat_acceptedCat_accepted (cat : Cat) (h : cat = .acceptedCat) :
    dispOfCat cat = .accepted := by subst h; rfl

theorem lateDisp_accepted_iff (c : Commit) (anchor base tip : Nat) :
    lateDisp c anchor base tip = .accepted ↔ lateCat c anchor base tip = .acceptedCat := by
  unfold lateDisp
  exact dispOfCat_accepted_iff _

theorem lateDisp_deferred_iff (c : Commit) (anchor base tip : Nat) :
    lateDisp c anchor base tip = .deferred ↔
      lateCat c anchor base tip = .missing ∨ lateCat c anchor base tip = .deferredCat := by
  unfold lateDisp
  exact dispOfCat_deferred_iff _

theorem lateDisp_stale_iff (c : Commit) (anchor base tip : Nat) :
    lateDisp c anchor base tip = .stale ↔
      lateCat c anchor base tip = .beyond ∨ lateCat c anchor base tip = .deferredExpired ∨
        lateCat c anchor base tip = .outside ∨ lateCat c anchor base tip = .other ∨
        lateCat c anchor base tip = .ineligible := by
  unfold lateDisp
  exact dispOfCat_stale_iff _

theorem lateDisp_missing_deferred (c : Commit) (anchor base tip : Nat)
    (h : lateCat c anchor base tip = .missing) :
    lateDisp c anchor base tip = .deferred := by
  unfold lateDisp
  exact dispOfCat_missing_deferred _ h

theorem lateDisp_beyond_stale (c : Commit) (anchor base tip : Nat)
    (h : lateCat c anchor base tip = .beyond) :
    lateDisp c anchor base tip = .stale := by
  unfold lateDisp
  exact dispOfCat_beyond_stale _ h

theorem lateCat_never_other (c : Commit) (anchor base tip : Nat) :
    lateCat c anchor base tip ≠ .other := by
  unfold lateCat
  split
  · simp
  · split
    · simp
    · split
      · simp
      · split
        · split <;> simp
        · split <;> simp

theorem lateCat_missing_facts {c : Commit} {anchor base tip : Nat}
    (h : lateCat c anchor base tip = .missing) :
    c.source >= anchor ∧ c.lost = true ∧ base - c.source <= maxRewind := by
  have hm := (lateCat_missing_iff c anchor base tip).mp h
  have hi := (insideH_true_iff c.source anchor base).mp hm.2.2
  exact ⟨hm.1, hm.2.1, hi.2⟩

theorem lateDisp_deferred_facts {c : Commit} {anchor base tip : Nat}
    (hd : lateDisp c anchor base tip = .deferred) (hnot : lateCat c anchor base tip ≠ .missing) :
    tip - c.source <= maxRewind := by
  have hcat := (lateDisp_deferred_iff c anchor base tip).mp hd
  have hdc : lateCat c anchor base tip = .deferredCat := by
    rcases hcat with hm | hd2
    · exact absurd hm hnot
    · exact hd2
  have hf := (lateCat_deferredCat_iff c anchor base tip).mp hdc
  exact (expiredRule_false_iff tip c.source).mp hf.2.2.2

theorem lateDisp_accepted_facts_tip {c : Commit} {anchor tip : Nat}
    (hd : lateDisp c anchor tip tip = .accepted) :
    tip - c.fork <= maxRewind ∧ c.fork >= anchor ∧ c.parentPresent = true := by
  have hcat := (lateDisp_accepted_iff c anchor tip tip).mp hd
  have hf := (lateCat_acceptedCat_iff c anchor tip tip).mp hcat
  have hi := (insideH_true_iff c.fork anchor tip).mp hf.2.2.2.2
  exact ⟨hi.2, hi.1, hf.2.2.1⟩

theorem lateDisp_stale_of_beyond {c : Commit} {anchor base tip : Nat}
    (h : lateCat c anchor base tip = .beyond) :
    lateDisp c anchor base tip = .stale :=
  lateDisp_beyond_stale c anchor base tip h

theorem lateCat_missing_of_bounds {c : Commit} {anchor base tip : Nat}
    (hs : c.source >= anchor) (hlost : c.lost = true) (hwin : base - c.source <= maxRewind) :
    lateCat c anchor base tip = .missing := by
  apply (lateCat_missing_iff c anchor base tip).mpr
  have hi : insideH c.source anchor base = true := by
    apply (insideH_true_iff c.source anchor base).mpr
    exact ⟨hs, hwin⟩
  exact ⟨hs, hlost, hi⟩



theorem init_inv : RetInv emptyRet ∧ StructInv emptyRet := by
  constructor
  · refine ⟨?_, ?_, ?_⟩
    · simp [PAnchor, emptyRet]
    · simp [PAppwin, emptyRet]
    · simp [PReclass, emptyRet]
  · simp [StructInv, EntryOk, emptyRet]



theorem verdict_disp_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).dispositions id =
      some (lateDisp c s.anchor base s.canonicalTip) := by
  unfold verdictUpdate; simp [putMap]

theorem verdict_disp_other (s : RetState) (id x : Nat) (c : Commit) (base : Nat) (h : x ≠ id) :
    (verdictUpdate s id c base).dispositions x = s.dispositions x := by
  unfold verdictUpdate; simp [putMap, h]

theorem verdict_cat_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).categories id =
      some (lateCat c s.anchor base s.canonicalTip) := by
  unfold verdictUpdate; simp [putMap]

theorem verdict_cat_other (s : RetState) (id x : Nat) (c : Commit) (base : Nat) (h : x ≠ id) :
    (verdictUpdate s id c base).categories x = s.categories x := by
  unfold verdictUpdate; simp [putMap, h]

theorem verdict_eval_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).evalBase id = some base := by
  unfold verdictUpdate; simp [putMap]

theorem verdict_eval_other (s : RetState) (id x : Nat) (c : Commit) (base : Nat) (h : x ≠ id) :
    (verdictUpdate s id c base).evalBase x = s.evalBase x := by
  unfold verdictUpdate; simp [putMap, h]

theorem verdict_commits_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) (x : Nat) :
    (verdictUpdate s id c base).commits x = s.commits x := by
  unfold verdictUpdate; simp

theorem verdict_deferred_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).deferred id =
      decide (lateDisp c s.anchor base s.canonicalTip = .deferred) := by
  unfold verdictUpdate; simp [putBool]

theorem verdict_deferred_other (s : RetState) (id x : Nat) (c : Commit) (base : Nat) (h : x ≠ id) :
    (verdictUpdate s id c base).deferred x = s.deferred x := by
  unfold verdictUpdate; simp [putBool, h]

theorem verdict_stale_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).stale id =
      decide (lateDisp c s.anchor base s.canonicalTip = .stale) := by
  unfold verdictUpdate; simp [putBool]

theorem verdict_stale_other (s : RetState) (id x : Nat) (c : Commit) (base : Nat) (h : x ≠ id) :
    (verdictUpdate s id c base).stale x = s.stale x := by
  unfold verdictUpdate; simp [putBool, h]

theorem verdict_life (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).lifecycle =
      if lateCat c s.anchor base s.canonicalTip = .missing then .unrecoverable else s.lifecycle := by
  unfold verdictUpdate; simp

theorem verdict_tipW (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).tipWhenUnrecoverable =
      if lateCat c s.anchor base s.canonicalTip = .missing then
        (if s.lifecycle = .unrecoverable then s.tipWhenUnrecoverable else some s.canonicalTip)
      else s.tipWhenUnrecoverable := by
  unfold verdictUpdate
  by_cases hc : lateCat c s.anchor base s.canonicalTip = .missing <;>
    by_cases hl : s.lifecycle = .unrecoverable <;> simp [hc, hl]

theorem verdict_tip_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).canonicalTip = s.canonicalTip := by
  unfold verdictUpdate; simp

theorem verdict_anchor_same (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).anchor = s.anchor := by
  unfold verdictUpdate; simp

theorem verdict_pass (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).passBase = s.passBase := by
  unfold verdictUpdate; simp

theorem verdict_passOpen (s : RetState) (id : Nat) (c : Commit) (base : Nat) :
    (verdictUpdate s id c base).passOpen = s.passOpen := by
  unfold verdictUpdate; simp

theorem reclass_tip (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).canonicalTip = newTip := by
  unfold reclassUpdate; simp

theorem reclass_passBase (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).passBase = newTip := by
  unfold reclassUpdate; simp

theorem reclass_passOpen (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).passOpen = false := by
  unfold reclassUpdate; simp

theorem reclass_anchor (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).anchor = s.anchor := by
  unfold reclassUpdate; simp

theorem reclass_lifecycle (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).lifecycle = s.lifecycle := by
  unfold reclassUpdate; simp

theorem reclass_tipW (s : RetState) (newTip : Nat) :
    (reclassUpdate s newTip).tipWhenUnrecoverable = s.tipWhenUnrecoverable := by
  unfold reclassUpdate; simp

theorem reclass_commits (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).commits id = s.commits id := by
  unfold reclassUpdate; simp

theorem reclass_evalBase (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).evalBase id = s.evalBase id := by
  unfold reclassUpdate; simp

theorem reclass_disp (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).dispositions id =
      if newlyStaleAt s newTip id = true then some .stale else s.dispositions id := by
  unfold reclassUpdate; simp

theorem reclass_cat (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).categories id =
      if isExpiredDeferredAt s newTip id = true then some .deferredExpired
      else if isAgedCandidateAt s newTip id = true then some .ineligible
      else s.categories id := by
  unfold reclassUpdate; simp

theorem reclass_deferred (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).deferred id =
      if newlyStaleAt s newTip id = true then false else s.deferred id := by
  unfold reclassUpdate; simp

theorem reclass_stale (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).stale id =
      if newlyStaleAt s newTip id = true then true else s.stale id := by
  unfold reclassUpdate; simp

theorem expiredDeferredAt_facts {s : RetState} {newTip id : Nat}
    (h : isExpiredDeferredAt s newTip id = true) :
    ∃ d c cat, s.dispositions id = some d ∧ s.commits id = some c ∧
      s.categories id = some cat ∧ d = .deferred ∧ cat ≠ .missing ∧
      expiredRule newTip c.source = true := by
  unfold isExpiredDeferredAt at h
  split at h
  · rename_i d c cat hd hc hcat
    simp only [Bool.and_eq_true] at h
    refine ⟨d, c, cat, hd, hc, hcat, ?_, ?_, ?_⟩
    · simpa using h.1.1
    · simpa using h.1.2
    · exact h.2
  · simp at h

theorem agedCandidateAt_facts {s : RetState} {newTip id : Nat}
    (h : isAgedCandidateAt s newTip id = true) :
    ∃ d c, s.dispositions id = some d ∧ s.commits id = some c ∧ d = .accepted ∧
      newTip - c.fork > maxRewind := by
  unfold isAgedCandidateAt at h
  split at h
  · rename_i d c hd hc
    simp only [Bool.and_eq_true] at h
    refine ⟨d, c, hd, hc, ?_, ?_⟩
    · simpa using h.1
    · simpa using h.2
  · simp at h

theorem newlyStaleAt_iff {s : RetState} {newTip id : Nat} :
    newlyStaleAt s newTip id = true ↔
      isExpiredDeferredAt s newTip id = true ∨ isAgedCandidateAt s newTip id = true := by
  unfold newlyStaleAt
  simp

theorem expiredDeferredAt_of {s : RetState} {newTip id : Nat} {d : Disp} {c : Commit} {cat : Cat}
    (hd : s.dispositions id = some d) (hc : s.commits id = some c) (hcat : s.categories id = some cat)
    (hd' : d = .deferred) (hnot : cat ≠ .missing) (he : expiredRule newTip c.source = true) :
    isExpiredDeferredAt s newTip id = true := by
  unfold isExpiredDeferredAt
  rw [hd, hc, hcat]
  simp [hd', hnot, he]

theorem agedCandidateAt_of {s : RetState} {newTip id : Nat} {d : Disp} {c : Commit}
    (hd : s.dispositions id = some d) (hc : s.commits id = some c)
    (hd' : d = .accepted) (hage : newTip - c.fork > maxRewind) :
    isAgedCandidateAt s newTip id = true := by
  unfold isAgedCandidateAt
  rw [hd, hc]
  simp [hd', hage]


theorem verdict_PAnchor (s : RetState) (id : Nat) (c : Commit) (base : Nat)
    (hcommit : s.commits id = some c)
    (hbase : base = s.canonicalTip)
    (hprev : s.dispositions id = none ∨
      ∃ d cat base0, s.dispositions id = some d ∧ s.categories id = some cat ∧
        s.evalBase id = some base0 ∧ cat ≠ .missing)
    (ha : PAnchor s) : PAnchor (verdictUpdate s id c base) := by
  subst base
  rcases ha with ⟨h1, h2, h3, h4⟩
  constructor
  · intro x d c2 cat base2 hdisp hcomm hcat heval
    by_cases hx : x = id
    · subst x
      have hd_eq : some (lateDisp c s.anchor s.canonicalTip s.canonicalTip) = some d := by
        rw [← verdict_disp_same]; exact hdisp
      have hd : d = lateDisp c s.anchor s.canonicalTip s.canonicalTip := (Option.some.inj hd_eq).symm
      have hc_eq : some (lateCat c s.anchor s.canonicalTip s.canonicalTip) = some cat := by
        rw [← verdict_cat_same]; exact hcat
      have hcat_eq : cat = lateCat c s.anchor s.canonicalTip s.canonicalTip := (Option.some.inj hc_eq).symm
      have he_eq : s.canonicalTip = base2 := by
        have h := verdict_eval_same s id c s.canonicalTip
        rw [h] at heval
        exact Option.some.inj heval
      have hc2 : c2 = c := by
        have hcomm' : s.commits id = some c2 := by
          rw [verdict_commits_same] at hcomm
          exact hcomm
        rw [hcommit] at hcomm'
        exact (Option.some.inj hcomm').symm
      subst c2
      subst base2
      constructor
      · intro hsrc
        have hb : lateCat c s.anchor s.canonicalTip s.canonicalTip = .beyond :=
          (lateCat_beyond_iff c s.anchor s.canonicalTip s.canonicalTip).mpr hsrc
        refine ⟨?_, hcat_eq.trans hb⟩
        rw [hd]
        exact lateDisp_beyond_stale c s.anchor s.canonicalTip s.canonicalTip hb
      constructor
      · intro hcatb
        have hcat_l : lateCat c s.anchor s.canonicalTip s.canonicalTip = .beyond := by
          rw [← hcat_eq]; exact hcatb
        exact (lateCat_beyond_iff c s.anchor s.canonicalTip s.canonicalTip).mp hcat_l
      constructor
      · intro hcatm
        have hcat_l : lateCat c s.anchor s.canonicalTip s.canonicalTip = .missing := by
          rw [← hcat_eq]; exact hcatm
        have hf := lateCat_missing_facts hcat_l
        refine ⟨hf.2.1, hf.1, hf.2.2, ?_, ?_⟩
        · rw [hd]
          exact lateDisp_missing_deferred c s.anchor s.canonicalTip s.canonicalTip hcat_l
        · rw [verdict_life]
          simp [hcat_l]
      · intro hcond
        rcases hcond with ⟨hlost, hs, hwin⟩
        have hb := lateCat_missing_of_bounds (c := c) (anchor := s.anchor) (base := s.canonicalTip)
          (tip := s.canonicalTip) hs hlost hwin
        exact hcat_eq.trans hb
    · have hdisp_old : s.dispositions x = some d := by
        rw [verdict_disp_other s id x c s.canonicalTip hx] at hdisp
        exact hdisp
      have hcomm_old : s.commits x = some c2 := by
        rw [verdict_commits_same] at hcomm
        exact hcomm
      have hcat_old : s.categories x = some cat := by
        rw [verdict_cat_other s id x c s.canonicalTip hx] at hcat
        exact hcat
      have heval_old : s.evalBase x = some base2 := by
        rw [verdict_eval_other s id x c s.canonicalTip hx] at heval
        exact heval
      have hold := h1 x d c2 cat base2 hdisp_old hcomm_old hcat_old heval_old
      rcases hold with ⟨i1, i2, i3, i4⟩
      refine ⟨i1, i2, ?_, i4⟩
      intro hcatm
      rcases i3 hcatm with ⟨hlost, hs, hwin, hdisp_d, hlife⟩
      refine ⟨hlost, hs, hwin, hdisp_d, ?_⟩
      rw [verdict_life]
      simp [hlife]
  constructor
  · intro hlifeN
    by_cases htarget : lateCat c s.anchor s.canonicalTip s.canonicalTip = .missing
    · refine ⟨id, lateDisp c s.anchor s.canonicalTip s.canonicalTip, c, .missing, s.canonicalTip, ?_⟩
      refine ⟨?_, ?_, ?_, ?_, rfl⟩
      · rw [verdict_disp_same]
      · rw [verdict_commits_same]; exact hcommit
      · rw [verdict_cat_same]; simp [htarget]
      · rw [verdict_eval_same]
    · have hlifeOld : s.lifecycle = .unrecoverable := by
        rw [verdict_life] at hlifeN
        simpa [htarget] using hlifeN
      rcases h2 hlifeOld with ⟨wid, wd, wc, wcat, wbase, hwd, hwcomm, hwcat, hweval, hwmissing⟩
      by_cases hwid : wid = id
      · subst hwid
        exfalso
        rcases hprev with hnone | ⟨od, ocat, obase, hdisp_old, hcat_old, heval_old, hcat_not⟩
        · rw [hnone] at hwd; simp at hwd
        · rw [hwd] at hdisp_old
          have hwo : wd = od := Option.some.inj hdisp_old
          rw [hwcat] at hcat_old
          have hco : wcat = ocat := Option.some.inj hcat_old
          exact hcat_not ((hco.symm).trans hwmissing)
      · refine ⟨wid, wd, wc, wcat, wbase, ?_⟩
        refine ⟨?_, ?_, ?_, ?_, hwmissing⟩
        · rw [verdict_disp_other s id wid c s.canonicalTip hwid]; exact hwd
        · rw [verdict_commits_same]; exact hwcomm
        · rw [verdict_cat_other s id wid c s.canonicalTip hwid]; exact hwcat
        · rw [verdict_eval_other s id wid c s.canonicalTip hwid]; exact hweval
  constructor
  · intro hlifeN
    by_cases htarget : lateCat c s.anchor s.canonicalTip s.canonicalTip = .missing
    · by_cases hlifeOld : s.lifecycle = .unrecoverable
      · rcases h3 hlifeOld with ⟨t, htw, htip⟩
        refine ⟨t, ?_, ?_⟩
        · rw [verdict_tipW]; simp [htarget, hlifeOld, htw]
        · rw [verdict_tip_same]; exact htip
      · refine ⟨s.canonicalTip, ?_, rfl⟩
        rw [verdict_tipW]; simp [htarget, hlifeOld]
    · have hlifeOld : s.lifecycle = .unrecoverable := by
        rw [verdict_life] at hlifeN
        simpa [htarget] using hlifeN
      rcases h3 hlifeOld with ⟨t, htw, htip⟩
      refine ⟨t, ?_, ?_⟩
      · rw [verdict_tipW]; simp [htarget, hlifeOld, htw]
      · rw [verdict_tip_same]; exact htip
  · rcases h4 with hstable | hunrec
    · by_cases htarget : lateCat c s.anchor s.canonicalTip s.canonicalTip = .missing
      · right; rw [verdict_life]; simp [htarget]
      · left; rw [verdict_life]; simp [htarget, hstable]
    · right; rw [verdict_life]
      by_cases htarget : lateCat c s.anchor s.canonicalTip s.canonicalTip = .missing <;>
        simp [htarget, hunrec]



theorem verdict_PAppwin (s : RetState) (id : Nat) (c : Commit) (base : Nat)
    (ha : PAppwin s) : PAppwin (verdictUpdate s id c base) := by
  unfold PAppwin at ha ⊢
  simpa [verdictUpdate] using ha

theorem verdict_EntryOk (s : RetState) (id : Nat) (c : Commit) (base : Nat)
    (hcommit : s.commits id = some c)
    (he : EntryOk s) : EntryOk (verdictUpdate s id c base) := by
  unfold EntryOk at he ⊢
  intro x d hdisp
  by_cases hx : x = id
  · subst x
    rw [verdict_disp_same] at hdisp
    refine ⟨c, lateCat c s.anchor base s.canonicalTip, base, ?_, ?_, ?_⟩
    · rw [verdict_commits_same]; exact hcommit
    · rw [verdict_cat_same]
    · rw [verdict_eval_same]
  · rw [verdict_disp_other s id x c base hx] at hdisp
    rcases he x d hdisp with ⟨c2, cat, b, hcomm, hcat, heval⟩
    refine ⟨c2, cat, b, ?_, ?_, ?_⟩
    · rw [verdict_commits_same]; exact hcomm
    · rw [verdict_cat_other s id x c base hx]; exact hcat
    · rw [verdict_eval_other s id x c base hx]; exact heval

theorem verdict_PReclass (s : RetState) (id : Nat) (c : Commit) (base : Nat)
    (hcommit : s.commits id = some c)
    (hbase : base = s.canonicalTip)
    (hr : PReclass s) : PReclass (verdictUpdate s id c base) := by
  subst base
  unfold PReclass at hr ⊢
  simp only [verdict_tip_same, verdict_anchor_same, verdict_pass]
  rcases hr with ⟨h1, hdef, hstale, hpass, hevaltip⟩
  constructor
  · intro x d c2 cat base2 hdisp hcomm hcat heval
    by_cases hx : x = id
    · subst x
      have hd_eq : some (lateDisp c s.anchor s.canonicalTip s.canonicalTip) = some d := by
        rw [← verdict_disp_same]; exact hdisp
      have hd : d = lateDisp c s.anchor s.canonicalTip s.canonicalTip := (Option.some.inj hd_eq).symm
      have hc_eq : some (lateCat c s.anchor s.canonicalTip s.canonicalTip) = some cat := by
        rw [← verdict_cat_same]; exact hcat
      have hcat_eq : cat = lateCat c s.anchor s.canonicalTip s.canonicalTip := (Option.some.inj hc_eq).symm
      have he_eq : s.canonicalTip = base2 := by
        have h := verdict_eval_same s id c s.canonicalTip
        rw [h] at heval
        exact Option.some.inj heval
      have hc2 : c2 = c := by
        have hcomm' : s.commits id = some c2 := by
          rw [verdict_commits_same] at hcomm
          exact hcomm
        rw [hcommit] at hcomm'
        exact (Option.some.inj hcomm').symm
      subst c2
      subst base2
      constructor
      · intro hcond
        rcases hcond with ⟨hd_, hcat_not⟩
        have hd_disp : lateDisp c s.anchor s.canonicalTip s.canonicalTip = .deferred := by
          rw [← hd]; exact hd_
        have hcat_not' : lateCat c s.anchor s.canonicalTip s.canonicalTip ≠ .missing := by
          intro hm; exact hcat_not (hcat_eq.trans hm)
        exact lateDisp_deferred_facts hd_disp hcat_not'
      · intro hacc
        have hd_disp : lateDisp c s.anchor s.canonicalTip s.canonicalTip = .accepted := by
          rw [← hd]; exact hacc
        exact lateDisp_accepted_facts_tip hd_disp
    · have hdisp_old : s.dispositions x = some d := by
        rw [verdict_disp_other s id x c s.canonicalTip hx] at hdisp
        exact hdisp
      have hcomm_old : s.commits x = some c2 := by
        rw [verdict_commits_same] at hcomm
        exact hcomm
      have hcat_old : s.categories x = some cat := by
        rw [verdict_cat_other s id x c s.canonicalTip hx] at hcat
        exact hcat
      have heval_old : s.evalBase x = some base2 := by
        rw [verdict_eval_other s id x c s.canonicalTip hx] at heval
        exact heval
      exact h1 x d c2 cat base2 hdisp_old hcomm_old hcat_old heval_old
  constructor
  · intro x
    by_cases hx : x = id
    · subst x
      rw [verdict_deferred_same, verdict_disp_same]
      by_cases h : lateDisp c s.anchor s.canonicalTip s.canonicalTip = .deferred <;> simp [h]
    · rw [verdict_deferred_other s id x c s.canonicalTip hx,
          verdict_disp_other s id x c s.canonicalTip hx]
      exact hdef x
  constructor
  · intro x
    by_cases hx : x = id
    · subst x
      rw [verdict_stale_same, verdict_disp_same]
      by_cases h : lateDisp c s.anchor s.canonicalTip s.canonicalTip = .stale <;> simp [h]
    · rw [verdict_stale_other s id x c s.canonicalTip hx,
          verdict_disp_other s id x c s.canonicalTip hx]
      exact hstale x
  constructor
  · exact hpass
  · intro x b he
    by_cases hx : x = id
    · subst x
      have h := verdict_eval_same s id c s.canonicalTip
      rw [h] at he
      have hb : s.canonicalTip = b := Option.some.inj he
      omega
    · rw [verdict_eval_other s id x c s.canonicalTip hx] at he
      exact hevaltip x b he


theorem reclass_appMsgs (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).appMsgs id = s.appMsgs id := by
  unfold reclassUpdate; simp

theorem reclass_delivered (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).delivered id = s.delivered id := by
  unfold reclassUpdate; simp

theorem reclass_expired (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).expired id = s.expired id := by
  unfold reclassUpdate; simp

theorem reclass_deliveredRefTip (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).deliveredRefTip id = s.deliveredRefTip id := by
  unfold reclassUpdate; simp

theorem reclass_witnesses (s : RetState) (newTip id : Nat) :
    (reclassUpdate s newTip).witnesses id = s.witnesses id := by
  unfold reclassUpdate; simp

theorem reclass_EntryOk (s : RetState) (newTip : Nat) (he : EntryOk s) :
    EntryOk (reclassUpdate s newTip) := by
  unfold EntryOk at he ⊢
  intro x d hdisp
  rw [reclass_disp] at hdisp
  by_cases hnew : newlyStaleAt s newTip x = true
  · rw [if_pos hnew] at hdisp
    have hd_eq : d = .stale := (Option.some.inj hdisp).symm
    subst d
    have hns := (newlyStaleAt_iff (s := s) (newTip := newTip) (id := x)).mp hnew
    by_cases hexp : isExpiredDeferredAt s newTip x = true
    · rcases expiredDeferredAt_facts hexp with ⟨od, c, cat0, hdispx, hcomm, hcat0, hd_def, hcat_not, hrule⟩
      rcases he x od hdispx with ⟨c', cat', base', hcomm', hcat', heval'⟩
      have hcomm_eq : s.commits x = some c' := hcomm'
      rw [hcomm] at hcomm_eq
      have hc : c' = c := (Option.some.inj hcomm_eq).symm
      subst c'
      have hcat_eq : s.categories x = some cat' := hcat'
      rw [hcat0] at hcat_eq
      have hcatv : cat' = cat0 := (Option.some.inj hcat_eq).symm
      subst cat'
      refine ⟨c, .deferredExpired, base', ?_, ?_, ?_⟩
      · rw [reclass_commits]; exact hcomm
      · rw [reclass_cat, if_pos hexp]
      · rw [reclass_evalBase]; exact heval'
    · have haged : isAgedCandidateAt s newTip x = true := by
        rcases hns with h | h
        · exact absurd h hexp
        · exact h
      rcases agedCandidateAt_facts haged with ⟨od, c, hdispx, hcomm, hd_acc, hage⟩
      rcases he x od hdispx with ⟨c', cat', base', hcomm', hcat', heval'⟩
      have hcomm_eq' : s.commits x = some c' := hcomm'
      rw [hcomm] at hcomm_eq'
      have hc : c' = c := (Option.some.inj hcomm_eq').symm
      subst c'
      refine ⟨c, .ineligible, base', ?_, ?_, ?_⟩
      · rw [reclass_commits]; exact hcomm
      · rw [reclass_cat, if_neg hexp, if_pos haged]
      · rw [reclass_evalBase]; exact heval'
  · have hnewf : newlyStaleAt s newTip x = false := by
      cases h : newlyStaleAt s newTip x <;> simp_all
    have hne : ¬ (isExpiredDeferredAt s newTip x = true) := by
      intro h
      have hs : newlyStaleAt s newTip x = true := (newlyStaleAt_iff).mpr (Or.inl h)
      rw [hnewf] at hs
      cases hs
    have hna : ¬ (isAgedCandidateAt s newTip x = true) := by
      intro h
      have hs : newlyStaleAt s newTip x = true := (newlyStaleAt_iff).mpr (Or.inr h)
      rw [hnewf] at hs
      cases hs
    rw [if_neg hnew] at hdisp
    rcases he x d hdisp with ⟨c', cat', base', hcomm', hcat', heval'⟩
    refine ⟨c', cat', base', ?_, ?_, ?_⟩
    · rw [reclass_commits]; exact hcomm'
    · rw [reclass_cat, if_neg hne, if_neg hna]; exact hcat'
    · rw [reclass_evalBase]; exact heval'

theorem reclass_PAppwin (s : RetState) (newTip : Nat)
    (hP : PAppwin s) (hle : s.canonicalTip <= newTip) :
    PAppwin (reclassUpdate s newTip) := by
  unfold PAppwin at hP ⊢
  rcases hP with ⟨hd, he, hdisj, hw⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro id hdel
    rw [reclass_delivered] at hdel
    rcases hd id hdel with ⟨m, ref, hm, href, he1, he2, hrefle⟩
    refine ⟨m, ref, ?_, ?_, he1, he2, ?_⟩
    · rw [reclass_appMsgs]; exact hm
    · rw [reclass_deliveredRefTip]; exact href
    · rw [reclass_tip]; omega
  · intro id hexp
    rw [reclass_expired] at hexp
    rcases he id hexp with ⟨m, hm, hgt⟩
    refine ⟨m, ?_, ?_⟩
    · rw [reclass_appMsgs]; exact hm
    · rw [reclass_tip]; omega
  · intro id hcon
    rcases hcon with ⟨hdel, hexp⟩
    rw [reclass_delivered] at hdel
    rw [reclass_expired] at hexp
    exact hdisj id ⟨hdel, hexp⟩
  · intro id w hw'
    rw [reclass_witnesses] at hw'
    exact hw id w hw'

theorem reclass_PAnchor (s : RetState) (newTip : Nat)
    (he : EntryOk s) (hA : PAnchor s) (hlife : s.lifecycle ≠ .unrecoverable) :
    PAnchor (reclassUpdate s newTip) := by
  unfold PAnchor at hA ⊢
  rcases hA with ⟨h1, h2, h3, h4⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x d c cat base hdisp hcomm hcat heval
    by_cases hnew : newlyStaleAt s newTip x = true
    · rw [reclass_disp, if_pos hnew] at hdisp
      have hd_eq : d = .stale := (Option.some.inj hdisp).symm
      subst d
      have hcomm_old : s.commits x = some c := by rw [reclass_commits] at hcomm; exact hcomm
      have heval_old : s.evalBase x = some base := by rw [reclass_evalBase] at heval; exact heval
      have hns := (newlyStaleAt_iff (s := s) (newTip := newTip) (id := x)).mp hnew
      by_cases hexp : isExpiredDeferredAt s newTip x = true
      · rcases expiredDeferredAt_facts hexp with ⟨od, c0, cat0, hdispx, hcomm0, hcat0, hd_def, hcat_not, hrule⟩
        have hcomm_eq : some c = some c0 := by rw [← hcomm_old, hcomm0]
        have hc : c = c0 := Option.some.inj hcomm_eq
        subst c0
        have hcat_new : (reclassUpdate s newTip).categories x = some .deferredExpired := by
          rw [reclass_cat, if_pos hexp]
        have hcat_eq : cat = .deferredExpired :=
          (Option.some.inj (hcat_new.symm.trans hcat)).symm
        subst cat
        rcases h1 x od c cat0 base hdispx hcomm_old hcat0 heval_old with ⟨o1, o2, o3, o4⟩
        refine ⟨?_, ?_, ?_, ?_⟩
        · intro hsrc
          exfalso
          have ho := (o1 hsrc).1
          have hbad : (.deferred : Disp) = .stale := by rw [← hd_def]; exact ho
          cases hbad
        · intro hb; exact absurd hb (by simp)
        · intro hm; exact absurd hm (by simp)
        · intro hcond
          rcases hcond with ⟨hlost, hs, hwin⟩
          exact (hcat_not (o4 ⟨hlost, hs, hwin⟩)).elim
      · have haged : isAgedCandidateAt s newTip x = true := by
          rcases hns with h | h
          · exact absurd h hexp
          · exact h
        rcases agedCandidateAt_facts haged with ⟨od, c0, hdispx, hcomm0, hd_acc, hage⟩
        have hcomm_eq : some c = some c0 := by rw [← hcomm_old, hcomm0]
        have hc : c = c0 := Option.some.inj hcomm_eq
        subst c0
        have hcat_new : (reclassUpdate s newTip).categories x = some .ineligible := by
          rw [reclass_cat, if_neg hexp, if_pos haged]
        have hcat_eq : cat = .ineligible :=
          (Option.some.inj (hcat_new.symm.trans hcat)).symm
        subst cat
        rcases he x od hdispx with ⟨c', cat0, base0, hcomm', hcat0, heval'⟩
        have hcomm_eq' : some c = some c' := by rw [← hcomm_old, hcomm']
        have hc' : c' = c := (Option.some.inj hcomm_eq').symm
        subst c'
        have heval_eq : some base = some base0 := by rw [← heval_old, heval']
        have hbeq : base0 = base := (Option.some.inj heval_eq).symm
        subst base0
        rcases h1 x od c cat0 base hdispx hcomm_old hcat0 heval_old with ⟨o1, o2, o3, o4⟩
        refine ⟨?_, ?_, ?_, ?_⟩
        · intro hsrc
          exfalso
          have ho := (o1 hsrc).1
          have hbad : (.accepted : Disp) = .stale := by rw [← hd_acc]; exact ho
          cases hbad
        · intro hb; exact absurd hb (by simp)
        · intro hm; exact absurd hm (by simp)
        · intro hcond
          rcases hcond with ⟨hlost, hs, hwin⟩
          have hm := o4 ⟨hlost, hs, hwin⟩
          have hdef : od = .deferred := (o3 hm).2.2.2.1
          have hbad : (.accepted : Disp) = .deferred := by rw [← hd_acc]; exact hdef
          cases hbad
    · have hne : ¬ (isExpiredDeferredAt s newTip x = true) := by
        intro h; apply hnew; exact (newlyStaleAt_iff).mpr (Or.inl h)
      have hna : ¬ (isAgedCandidateAt s newTip x = true) := by
        intro h; apply hnew; exact (newlyStaleAt_iff).mpr (Or.inr h)
      rw [reclass_disp, if_neg hnew] at hdisp
      have hcomm_old : s.commits x = some c := by rw [reclass_commits] at hcomm; exact hcomm
      have heval_old : s.evalBase x = some base := by rw [reclass_evalBase] at heval; exact heval
      rw [reclass_cat, if_neg hne, if_neg hna] at hcat
      have hold := h1 x d c cat base hdisp hcomm_old hcat heval_old
      simpa [reclass_anchor, reclass_lifecycle] using hold
  · intro hlifeN
    rw [reclass_lifecycle] at hlifeN
    exact absurd hlifeN hlife
  · intro hlifeN
    rw [reclass_lifecycle] at hlifeN
    exact absurd hlifeN hlife
  · rw [reclass_lifecycle]
    exact h4

theorem reclass_PReclass (s : RetState) (newTip : Nat)
    (hP : PReclass s) (hle : s.canonicalTip <= newTip) :
    PReclass (reclassUpdate s newTip) := by
  unfold PReclass at hP ⊢
  simp only [reclass_tip, reclass_anchor]
  rcases hP with ⟨h1, hdef, hstale, hpass, hevaltip⟩
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · intro x d c cat base hdisp hcomm hcat heval
    by_cases hnew : newlyStaleAt s newTip x = true
    · rw [reclass_disp, if_pos hnew] at hdisp
      have hd_eq : d = .stale := (Option.some.inj hdisp).symm
      subst d
      constructor
      · intro hcond
        rcases hcond with ⟨hd_def, -⟩
        simp at hd_def
      · intro hacc
        simp at hacc
    · have hne : ¬ (isExpiredDeferredAt s newTip x = true) := by
        intro h; apply hnew; exact (newlyStaleAt_iff).mpr (Or.inl h)
      have hna : ¬ (isAgedCandidateAt s newTip x = true) := by
        intro h; apply hnew; exact (newlyStaleAt_iff).mpr (Or.inr h)
      rw [reclass_disp, if_neg hnew] at hdisp
      have hcomm_old : s.commits x = some c := by rw [reclass_commits] at hcomm; exact hcomm
      have heval_old : s.evalBase x = some base := by rw [reclass_evalBase] at heval; exact heval
      rw [reclass_cat, if_neg hne, if_neg hna] at hcat
      have hold := h1 x d c cat base hdisp hcomm_old hcat heval_old
      constructor
      · intro hcond
        rcases hcond with ⟨hd_def, hcat_not⟩
        refine Nat.le_of_not_gt ?_
        intro hgt
        have hf : expiredRule newTip c.source = true := (expiredRule_true_iff newTip c.source).mpr hgt
        have hexp := expiredDeferredAt_of (s := s) (newTip := newTip) (id := x) (d := d)
          (c := c) (cat := cat) hdisp hcomm_old hcat hd_def hcat_not hf
        exact hne hexp
      · intro hdacc
        have hagele : newTip - c.fork <= maxRewind := by
          refine Nat.le_of_not_gt ?_
          intro hgt
          have haged := agedCandidateAt_of (s := s) (newTip := newTip) (id := x) (d := d)
            (c := c) hdisp hcomm_old hdacc hgt
          exact hna haged
        rcases (hold.2 hdacc) with ⟨_, hforkanchor, hparent⟩
        exact ⟨hagele, hforkanchor, hparent⟩
  · intro x
    rw [reclass_deferred, reclass_disp]
    by_cases hnew : newlyStaleAt s newTip x = true
    · rw [if_pos hnew, if_pos hnew]; simp
    · rw [if_neg hnew, if_neg hnew]; exact hdef x
  · intro x
    rw [reclass_stale, reclass_disp]
    by_cases hnew : newlyStaleAt s newTip x = true
    · rw [if_pos hnew, if_pos hnew]; simp
    · rw [if_neg hnew, if_neg hnew]; exact hstale x
  · rw [reclass_passBase]
    exact Nat.le_refl newTip
  · intro x base he
    rw [reclass_evalBase] at he
    have hb := hevaltip x base he
    omega

theorem reclass_StructInv (s : RetState) (newTip : Nat) (he : EntryOk s) :
    StructInv (reclassUpdate s newTip) := by
  unfold StructInv
  constructor
  · exact reclass_EntryOk s newTip he
  · rw [reclass_passBase, reclass_tip]


theorem addCommit_EntryOk (s : RetState) (c : Commit)
    (hfresh : s.commits c.id = none) (hE : EntryOk s) :
    EntryOk { s with commits := putMap s.commits c.id c } := by
  unfold EntryOk at hE ⊢
  intro x d hdisp
  have hdisp_old : s.dispositions x = some d := hdisp
  rcases hE x d hdisp_old with ⟨c', cat, base, hcomm, hcat, heval⟩
  have hxne : x ≠ c.id := by
    intro hx; subst x
    rw [hfresh] at hcomm; simp at hcomm
  refine ⟨c', cat, base, ?_, ?_, ?_⟩
  · show putMap s.commits c.id c x = some c'
    rw [putMap_other _ _ _ _ hxne]; exact hcomm
  · exact hcat
  · exact heval

theorem addCommit_StructInv (s : RetState) (c : Commit)
    (hfresh : s.commits c.id = none) (hS : StructInv s) :
    StructInv { s with commits := putMap s.commits c.id c } := by
  unfold StructInv at hS ⊢
  rcases hS with ⟨he, hp⟩
  exact ⟨addCommit_EntryOk s c hfresh he, hp⟩

theorem addCommit_PAppwin (s : RetState) (c : Commit) (hP : PAppwin s) :
    PAppwin { s with commits := putMap s.commits c.id c } := by
  unfold PAppwin at hP ⊢
  exact hP

theorem addCommit_PAnchor (s : RetState) (c : Commit)
    (hfresh : s.commits c.id = none) (hE : EntryOk s) (hA : PAnchor s) :
    PAnchor { s with commits := putMap s.commits c.id c } := by
  unfold PAnchor at hA ⊢
  rcases hA with ⟨h1, h2, h3, h4⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x d c' cat base hdisp hcomm hcat heval
    have hdisp_old : s.dispositions x = some d := hdisp
    have hcomm_map : putMap s.commits c.id c x = some c' := hcomm
    have hcat_old : s.categories x = some cat := hcat
    have heval_old : s.evalBase x = some base := heval
    have hxne : x ≠ c.id := by
      intro hx; subst x
      rcases hE c.id d hdisp_old with ⟨c0, cat0, base0, hcomm0, hcat0, heval0⟩
      rw [hfresh] at hcomm0; simp at hcomm0
    rw [putMap_other _ _ _ _ hxne] at hcomm_map
    have hold := h1 x d c' cat base hdisp_old hcomm_map hcat_old heval_old
    simpa using hold
  · intro hlife
    rcases h2 hlife with ⟨x, d, c', cat, base, hdisp, hcomm, hcat, heval, hcatm⟩
    have hxne : x ≠ c.id := by
      intro hx; subst x
      rw [hfresh] at hcomm; simp at hcomm
    refine ⟨x, d, c', cat, base, hdisp, ?_, hcat, heval, hcatm⟩
    show putMap s.commits c.id c x = some c'
    rw [putMap_other _ _ _ _ hxne]; exact hcomm
  · intro hlife
    exact h3 hlife
  · exact h4

theorem addCommit_PReclass (s : RetState) (c : Commit)
    (hfresh : s.commits c.id = none) (hE : EntryOk s) (hR : PReclass s) :
    PReclass { s with commits := putMap s.commits c.id c } := by
  unfold PReclass at hR ⊢
  rcases hR with ⟨h1, hdef, hstale, hpass, hevaltip⟩
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · intro x d c' cat base hdisp hcomm hcat heval
    have hdisp_old : s.dispositions x = some d := hdisp
    have hcomm_map : putMap s.commits c.id c x = some c' := hcomm
    have hcat_old : s.categories x = some cat := hcat
    have heval_old : s.evalBase x = some base := heval
    have hxne : x ≠ c.id := by
      intro hx; subst x
      rcases hE c.id d hdisp_old with ⟨c0, cat0, base0, hcomm0, hcat0, heval0⟩
      rw [hfresh] at hcomm0; simp at hcomm0
    rw [putMap_other _ _ _ _ hxne] at hcomm_map
    exact h1 x d c' cat base hdisp_old hcomm_map hcat_old heval_old
  · exact hdef
  · exact hstale
  · exact hpass
  · exact hevaltip

theorem addAppMsg_PAppwin (s : RetState) (m : AppMsg)
    (hfresh : s.appMsgs m.id = none) (hP : PAppwin s) :
    PAppwin { s with appMsgs := putMap s.appMsgs m.id m } := by
  unfold PAppwin at hP ⊢
  rcases hP with ⟨hd, he, hdisj, hw⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x hdel
    have hdel_old : s.delivered x = true := hdel
    rcases hd x hdel_old with ⟨m0, ref, hm, href, he1, he2, hrefle⟩
    have hxne : x ≠ m.id := by
      intro hx; subst x
      rw [hfresh] at hm; simp at hm
    refine ⟨m0, ref, ?_, ?_, he1, he2, hrefle⟩
    · show putMap s.appMsgs m.id m x = some m0
      rw [putMap_other _ _ _ _ hxne]; exact hm
    · exact href
  · intro x hexp
    have hexp_old : s.expired x = true := hexp
    rcases he x hexp_old with ⟨m0, hm, hgt⟩
    have hxne : x ≠ m.id := by
      intro hx; subst x
      rw [hfresh] at hm; simp at hm
    refine ⟨m0, ?_, hgt⟩
    show putMap s.appMsgs m.id m x = some m0
    rw [putMap_other _ _ _ _ hxne]; exact hm
  · intro x hcon
    rcases hcon with ⟨hdel, hexp⟩
    have hdel_old : s.delivered x = true := hdel
    have hexp_old : s.expired x = true := hexp
    exact hdisj x ⟨hdel_old, hexp_old⟩
  · intro x w hw'
    exact hw x w hw'

theorem addAppMsg_PAnchor (s : RetState) (m : AppMsg) (hA : PAnchor s) :
    PAnchor { s with appMsgs := putMap s.appMsgs m.id m } := by
  unfold PAnchor at hA ⊢
  exact hA

theorem addAppMsg_PReclass (s : RetState) (m : AppMsg) (hR : PReclass s) :
    PReclass { s with appMsgs := putMap s.appMsgs m.id m } := by
  unfold PReclass at hR ⊢
  exact hR

theorem addAppMsg_EntryOk (s : RetState) (m : AppMsg) (hE : EntryOk s) :
    EntryOk { s with appMsgs := putMap s.appMsgs m.id m } := by
  unfold EntryOk at hE ⊢
  exact hE

theorem addAppMsg_StructInv (s : RetState) (m : AppMsg) (hS : StructInv s) :
    StructInv { s with appMsgs := putMap s.appMsgs m.id m } := by
  unfold StructInv at hS ⊢
  exact hS

theorem recordWitness_PAppwin (s : RetState) (w : Witness)
    (hfresh : s.witnesses w.id = none) (hP : PAppwin s) :
    let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)
    PAppwin { s with witnesses := putMap s.witnesses w.id { w with counted := counted } } := by
  intro counted
  unfold PAppwin at hP ⊢
  rcases hP with ⟨hd, he, hdisj, hw⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · exact hd
  · exact he
  · exact hdisj
  · intro id w' hw'
    have hmap : putMap s.witnesses w.id { w with counted := counted } id = some w' := hw'
    by_cases hid : id = w.id
    · subst id
      rw [putMap_same] at hmap
      have hw'_eq : w' = { w with counted := counted } := (Option.some.inj hmap).symm
      subst w'
      unfold counted
      rfl
    · rw [putMap_other _ _ _ _ hid] at hmap
      exact hw id w' hmap

theorem recordWitness_PAnchor (s : RetState) (w : Witness)
    (hA : PAnchor s) :
    let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)
    PAnchor { s with witnesses := putMap s.witnesses w.id { w with counted := counted } } := by
  intro counted
  unfold PAnchor at hA ⊢
  exact hA

theorem recordWitness_PReclass (s : RetState) (w : Witness)
    (hR : PReclass s) :
    let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)
    PReclass { s with witnesses := putMap s.witnesses w.id { w with counted := counted } } := by
  intro counted
  unfold PReclass at hR ⊢
  exact hR

theorem recordWitness_EntryOk (s : RetState) (w : Witness) (hE : EntryOk s) :
    let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)
    EntryOk { s with witnesses := putMap s.witnesses w.id { w with counted := counted } } := by
  intro counted
  unfold EntryOk at hE ⊢
  exact hE

theorem recordWitness_StructInv (s : RetState) (w : Witness) (hS : StructInv s) :
    let counted := decide (w.epoch > w.fork) && decide (w.epoch <= w.candidateTip) &&
      decide (w.candidateTip - w.epoch <= appWindow)
    StructInv { s with witnesses := putMap s.witnesses w.id { w with counted := counted } } := by
  intro counted
  unfold StructInv at hS ⊢
  exact hS



theorem deliverMsg_PAppwin (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m) (hP : PAppwin s) :
    PAppwin s' := by
  unfold stepDeliverMsg at hstep
  rcases hstep with ⟨happ, hdel0, hexp0, hEq⟩
  dsimp only at hEq
  unfold PAppwin at hP ⊢
  rcases hP with ⟨hd, he, hdisj, hw⟩
  by_cases hf : m.epoch > s.canonicalTip
  · simp [hf] at hEq
    rw [hEq]; dsimp only
    exact ⟨hd, he, hdisj, hw⟩
  · by_cases hwin : s.canonicalTip - m.epoch <= appWindow
    · simp [hf, hwin] at hEq
      rw [hEq]; dsimp only
      refine ⟨?_, ?_, ?_, ?_⟩
      · intro x hdel
        by_cases hx : x = id
        · subst x
          refine ⟨m, s.canonicalTip, ?_, ?_, ?_, ?_, ?_⟩
          · exact happ
          · rw [putMap_same]
          · omega
          · exact hwin
          · omega
        · rw [putBool_other _ _ _ _ hx] at hdel
          rcases hd x hdel with ⟨m0, ref, hm, href, he1, he2, hrefle⟩
          refine ⟨m0, ref, hm, ?_, he1, he2, hrefle⟩
          rw [putMap_other _ _ _ _ hx]
          exact href
      · intro x hexp
        rcases he x hexp with ⟨m0, hm, hgt⟩
        exact ⟨m0, hm, hgt⟩
      · intro x hcon
        rcases hcon with ⟨hdel, hexp⟩
        by_cases hx : x = id
        · subst x
          rw [hexp] at hexp0
          simp at hexp0
        · rw [putBool_other _ _ _ _ hx] at hdel
          exact hdisj x ⟨hdel, hexp⟩
      · intro x w hw'
        exact hw x w hw'
    · simp [hf, hwin] at hEq
      rw [hEq]; dsimp only
      refine ⟨?_, ?_, ?_, ?_⟩
      · intro x hdel
        exact hd x hdel
      · intro x hexp
        by_cases hx : x = id
        · subst x
          refine ⟨m, ?_, ?_⟩
          · exact happ
          · omega
        · rw [putBool_other _ _ _ _ hx] at hexp
          exact he x hexp
      · intro x hcon
        rcases hcon with ⟨hdel, hexp⟩
        by_cases hx : x = id
        · subst x
          rw [hdel] at hdel0
          simp at hdel0
        · rw [putBool_other _ _ _ _ hx] at hexp
          exact hdisj x ⟨hdel, hexp⟩
      · intro x w hw'
        exact hw x w hw'

theorem deliverMsg_PAnchor (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m) (hA : PAnchor s) : PAnchor s' := by
  unfold stepDeliverMsg at hstep
  rcases hstep with ⟨-, -, -, hEq⟩
  dsimp only at hEq
  have hEq' : s' = { s with
      delivered := if (!decide (m.epoch > s.canonicalTip) &&
          decide (s.canonicalTip - m.epoch ≤ appWindow)) = true then
        putBool s.delivered id true else s.delivered,
      expired := if (!decide (m.epoch > s.canonicalTip) &&
          !(!decide (m.epoch > s.canonicalTip) &&
            decide (s.canonicalTip - m.epoch ≤ appWindow))) = true then
        putBool s.expired id true else s.expired,
      deliveredRefTip := if (!decide (m.epoch > s.canonicalTip) &&
          decide (s.canonicalTip - m.epoch ≤ appWindow)) = true then
        putMap s.deliveredRefTip id s.canonicalTip else s.deliveredRefTip } := hEq
  unfold PAnchor at hA ⊢
  rw [hEq']
  exact hA

theorem deliverMsg_PReclass (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m) (hR : PReclass s) : PReclass s' := by
  unfold stepDeliverMsg at hstep
  rcases hstep with ⟨-, -, -, hEq⟩
  dsimp only at hEq
  unfold PReclass at hR ⊢
  rw [hEq]; dsimp only
  exact hR

theorem deliverMsg_EntryOk (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m) (hE : EntryOk s) : EntryOk s' := by
  unfold stepDeliverMsg at hstep
  rcases hstep with ⟨-, -, -, hEq⟩
  dsimp only at hEq
  unfold EntryOk at hE ⊢
  rw [hEq]; dsimp only
  exact hE

theorem deliverMsg_StructInv (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m) (hS : StructInv s) : StructInv s' := by
  unfold stepDeliverMsg at hstep
  rcases hstep with ⟨-, -, -, hEq⟩
  dsimp only at hEq
  unfold StructInv at hS ⊢
  rw [hEq]; dsimp only
  exact hS


theorem passBase_EntryOk (s : RetState) (base : Nat) (h : EntryOk s) :
    EntryOk { s with passOpen := true, passBase := base } := by
  unfold EntryOk at h ⊢
  exact h

theorem passBase_PAnchor (s : RetState) (base : Nat) (h : PAnchor s) :
    PAnchor { s with passOpen := true, passBase := base } := by
  unfold PAnchor at h ⊢
  exact h

theorem passBase_PAppwin (s : RetState) (base : Nat) (h : PAppwin s) :
    PAppwin { s with passOpen := true, passBase := base } := by
  unfold PAppwin at h ⊢
  exact h

theorem passBase_PReclass (s : RetState) (base : Nat)
    (hbase : base = s.canonicalTip) (h : PReclass s) :
    PReclass { s with passOpen := true, passBase := base } := by
  unfold PReclass at h ⊢
  rcases h with ⟨h1, hdef, hstale, hpass, hevaltip⟩
  refine ⟨h1, hdef, hstale, ?_, hevaltip⟩
  show base <= s.canonicalTip
  rw [hbase]
  exact Nat.le_refl s.canonicalTip

theorem passBase_StructInv (s : RetState) (base : Nat)
    (hbase : base = s.canonicalTip) (h : StructInv s) :
    StructInv { s with passOpen := true, passBase := base } := by
  unfold StructInv at h ⊢
  rcases h with ⟨he, hp⟩
  constructor
  · exact passBase_EntryOk s base he
  · show base = s.canonicalTip
    exact hbase

theorem replaceCommit_PAppwin (s : RetState) (id : Nat) (c2 : Commit)
    (h : PAppwin s) :
    PAppwin { s with commits := putMap s.commits id c2 } := by
  unfold PAppwin at h ⊢
  exact h

theorem replaceCommit_EntryOk (s : RetState) (id : Nat) (c2 : Commit)
    (h : EntryOk s) :
    EntryOk { s with commits := putMap s.commits id c2 } := by
  unfold EntryOk at h ⊢
  intro x d hdisp
  have hdisp_old : s.dispositions x = some d := hdisp
  rcases h x d hdisp_old with ⟨c', cat, base, hcomm, hcat, heval⟩
  by_cases hx : x = id
  · subst x
    refine ⟨c2, cat, base, ?_, hcat, heval⟩
    show putMap s.commits id c2 id = some c2
    rw [putMap_same]
  · refine ⟨c', cat, base, ?_, hcat, heval⟩
    show putMap s.commits id c2 x = some c'
    rw [putMap_other _ _ _ _ hx]
    exact hcomm

theorem replaceCommit_PAnchor (s : RetState) (id : Nat) (c c2 : Commit)
    (hold : s.commits id = some c)
    (hsrc : c2.source = c.source) (hlost : c2.lost = c.lost)
    (hA : PAnchor s) :
    PAnchor { s with commits := putMap s.commits id c2 } := by
  unfold PAnchor at hA ⊢
  rcases hA with ⟨h1, h2, h3, h4⟩
  refine ⟨?_, ?_, ?_, ?_⟩
  · intro x d cT cat base hdisp hcomm hcat heval
    have hdisp_old : s.dispositions x = some d := hdisp
    have hcat_old : s.categories x = some cat := hcat
    have heval_old : s.evalBase x = some base := heval
    by_cases hx : x = id
    · subst x
      have hcomm_map : putMap s.commits id c2 id = some cT := hcomm
      rw [putMap_same] at hcomm_map
      have hcT : cT = c2 := (Option.some.inj hcomm_map).symm
      subst cT
      have hold_entry := h1 id d c cat base hdisp_old hold hcat_old heval_old
      simpa [hsrc, hlost] using hold_entry
    · have hcomm_map : putMap s.commits id c2 x = some cT := hcomm
      rw [putMap_other _ _ _ _ hx] at hcomm_map
      have hold_entry := h1 x d cT cat base hdisp_old hcomm_map hcat_old heval_old
      simpa using hold_entry
  · intro hlife
    rcases h2 hlife with ⟨x, d, cT, cat, base, hdisp, hcomm, hcat, heval, hcatm⟩
    by_cases hx : x = id
    · subst x
      refine ⟨id, d, c2, cat, base, hdisp, ?_, hcat, heval, hcatm⟩
      show putMap s.commits id c2 id = some c2
      rw [putMap_same]
    · refine ⟨x, d, cT, cat, base, hdisp, ?_, hcat, heval, hcatm⟩
      show putMap s.commits id c2 x = some cT
      rw [putMap_other _ _ _ _ hx]
      exact hcomm
  · exact h3
  · exact h4

theorem supplyBase_PReclass (s : RetState) (id : Nat) (c c2 : Commit) (base : Nat)
    (hbase : base = s.canonicalTip)
    (hold : s.commits id = some c)
    (hsrc : c2.source = c.source)
    (hfork : c2.fork = c.fork)
    (hpres : c2.parentPresent = true)
    (hR : PReclass s) :
    PReclass { s with commits := putMap s.commits id c2, passOpen := true, passBase := base } := by
  unfold PReclass at hR ⊢
  rcases hR with ⟨h1, hdef, hstale, hpass, hevaltip⟩
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · intro x d cT cat b0 hdisp hcomm hcat heval
    have hdisp_old : s.dispositions x = some d := hdisp
    have hcat_old : s.categories x = some cat := hcat
    have heval_old : s.evalBase x = some b0 := heval
    by_cases hx : x = id
    · subst x
      have hcomm_map : putMap s.commits id c2 id = some cT := hcomm
      rw [putMap_same] at hcomm_map
      have hcT : cT = c2 := (Option.some.inj hcomm_map).symm
      subst cT
      have holdR := h1 id d c cat b0 hdisp_old hold hcat_old heval_old
      constructor
      · intro hcond
        rcases hcond with ⟨hddef, hcatnot⟩
        have ho := holdR.1 ⟨hddef, hcatnot⟩
        simpa [hsrc] using ho
      · intro hacc
        rcases holdR.2 hacc with ⟨hforkle, hforkanchor, hp⟩
        refine ⟨?_, ?_, ?_⟩
        · simpa [hfork] using hforkle
        · simpa [hfork] using hforkanchor
        · exact hpres
    · have hcomm_map : putMap s.commits id c2 x = some cT := hcomm
      rw [putMap_other _ _ _ _ hx] at hcomm_map
      exact h1 x d cT cat b0 hdisp_old hcomm_map hcat_old heval_old
  · exact hdef
  · exact hstale
  · show base <= s.canonicalTip
    rw [hbase]
    exact Nat.le_refl s.canonicalTip
  · exact hevaltip

theorem supplyBase_StructInv (s : RetState) (id : Nat) (c2 : Commit) (base : Nat)
    (hbase : base = s.canonicalTip) (hS : StructInv s) :
    StructInv { s with commits := putMap s.commits id c2, passOpen := true, passBase := base } := by
  unfold StructInv at hS ⊢
  rcases hS with ⟨he, hp⟩
  constructor
  · exact replaceCommit_EntryOk s id c2 he
  · show base = s.canonicalTip
    exact hbase

theorem supplyBase_PAnchor (s : RetState) (id : Nat) (c c2 : Commit) (base : Nat)
    (hold : s.commits id = some c)
    (hsrc : c2.source = c.source) (hlost : c2.lost = c.lost)
    (hA : PAnchor s) :
    PAnchor { s with commits := putMap s.commits id c2, passOpen := true, passBase := base } := by
  have h1 : PAnchor { s with commits := putMap s.commits id c2 } :=
    replaceCommit_PAnchor s id c c2 hold hsrc hlost hA
  have h2 : PAnchor { { s with commits := putMap s.commits id c2 } with
      passOpen := true, passBase := base } :=
    passBase_PAnchor { s with commits := putMap s.commits id c2 } base h1
  exact h2

theorem supplyBase_PAppwin (s : RetState) (id : Nat) (c2 : Commit) (base : Nat)
    (hP : PAppwin s) :
    PAppwin { s with commits := putMap s.commits id c2, passOpen := true, passBase := base } := by
  unfold PAppwin at hP ⊢
  exact hP


theorem addCommit_preserves (s s' : RetState) (c : Commit)
    (hstep : stepAddCommit s s' c)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepAddCommit at hstep
  rcases hstep with ⟨hfresh, hEq⟩
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  have hEp := addCommit_EntryOk s c hfresh hS.1
  have hSp := addCommit_StructInv s c hfresh hS
  have hAp := addCommit_PAnchor s c hfresh hS.1 hA
  have hPp := addCommit_PAppwin s c hP
  have hRp := addCommit_PReclass s c hfresh hS.1 hR
  subst s'
  exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem enqueue_preserves (s s' : RetState) (id : Nat) (c : Commit)
    (hstep : stepEnqueue s s' id c)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepEnqueue at hstep
  rcases hstep with ⟨hcomm, hdispNone, hEq⟩
  dsimp only at hEq
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  let base := if s.passOpen then s.passBase else s.canonicalTip
  have hbase : base = s.canonicalTip := by
    unfold base
    by_cases hp : s.passOpen <;> simp [hp, hS.2]
  let s1 : RetState := { s with passOpen := true, passBase := base }
  have hEq' : s' = verdictUpdate s1 id c base := hEq
  have hE1 : EntryOk s1 := passBase_EntryOk s base hS.1
  have hS1 : StructInv s1 := passBase_StructInv s base hbase hS
  have hA1 : PAnchor s1 := passBase_PAnchor s base hA
  have hP1 : PAppwin s1 := passBase_PAppwin s base hP
  have hR1 : PReclass s1 := passBase_PReclass s base hbase hR
  have hcomm1 : s1.commits id = some c := hcomm
  have hbase1 : base = s1.canonicalTip := by
    show base = s.canonicalTip
    exact hbase
  have hprev1 : s1.dispositions id = none ∨
      ∃ d cat b, s1.dispositions id = some d ∧ s1.categories id = some cat ∧
        s1.evalBase id = some b ∧ cat ≠ .missing := by
    left
    exact hdispNone
  have hAp : PAnchor (verdictUpdate s1 id c base) :=
    verdict_PAnchor s1 id c base hcomm1 hbase1 hprev1 hA1
  have hPp : PAppwin (verdictUpdate s1 id c base) :=
    verdict_PAppwin s1 id c base hP1
  have hRp : PReclass (verdictUpdate s1 id c base) :=
    verdict_PReclass s1 id c base hcomm1 hbase1 hR1
  have hEp : EntryOk (verdictUpdate s1 id c base) :=
    verdict_EntryOk s1 id c base hcomm1 hE1
  have hSp : StructInv (verdictUpdate s1 id c base) := by
    unfold StructInv
    constructor
    · exact hEp
    · rw [verdict_pass, verdict_tip_same]
      exact hS1.2
  subst s'
  exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem supplyParent_preserves (s s' : RetState) (id : Nat) (c : Commit)
    (hstep : stepSupplyParent s s' id c)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepSupplyParent at hstep
  rcases hstep with ⟨hcomm, hpre, hEq⟩
  dsimp only at hEq
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  rcases hpre with ⟨d, cat, b0, hdisp, hcat, heval, hddef, hcatdef⟩
  subst d
  subst cat
  let c2 : Commit := { c with parentPresent := true }
  let base := if s.passOpen then s.passBase else s.canonicalTip
  have hbase : base = s.canonicalTip := by
    unfold base
    by_cases hp : s.passOpen <;> simp [hp, hS.2]
  let bs : RetState := { s with commits := putMap s.commits id c2, passOpen := true, passBase := base }
  have hEq' : s' = verdictUpdate bs id c2 base := hEq
  have hE2 : EntryOk bs :=
    supplyBase_StructInv s id c2 base hbase hS |>.1
  have hS2 : StructInv bs := supplyBase_StructInv s id c2 base hbase hS
  have hA2 : PAnchor bs :=
    supplyBase_PAnchor s id c c2 base hcomm rfl rfl hA
  have hP2 : PAppwin bs := supplyBase_PAppwin s id c2 base hP
  have hR2 : PReclass bs :=
    supplyBase_PReclass s id c c2 base hbase hcomm rfl rfl rfl hR
  have hcommBS : bs.commits id = some c2 := by
    show putMap s.commits id c2 id = some c2
    rw [putMap_same]
  have hbaseBS : base = bs.canonicalTip := by
    show base = s.canonicalTip
    exact hbase
  have hdispBS : bs.dispositions id = some .deferred := hdisp
  have hcatBS : bs.categories id = some .deferredCat := hcat
  have hevalBS : bs.evalBase id = some b0 := heval
  have hprevBS : bs.dispositions id = none ∨
      ∃ d' cat' b', bs.dispositions id = some d' ∧ bs.categories id = some cat' ∧
        bs.evalBase id = some b' ∧ cat' ≠ .missing := by
    right
    refine ⟨.deferred, .deferredCat, b0, hdispBS, hcatBS, hevalBS, ?_⟩
    simp
  have hAp : PAnchor (verdictUpdate bs id c2 base) :=
    verdict_PAnchor bs id c2 base hcommBS hbaseBS hprevBS hA2
  have hPp : PAppwin (verdictUpdate bs id c2 base) :=
    verdict_PAppwin bs id c2 base hP2
  have hRp : PReclass (verdictUpdate bs id c2 base) :=
    verdict_PReclass bs id c2 base hcommBS hbaseBS hR2
  have hEp : EntryOk (verdictUpdate bs id c2 base) :=
    verdict_EntryOk bs id c2 base hcommBS hE2
  have hSp : StructInv (verdictUpdate bs id c2 base) := by
    unfold StructInv
    constructor
    · exact hEp
    · rw [verdict_pass, verdict_tip_same]
      exact hS2.2
  subst s'
  exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem advanceTip_preserves (s s' : RetState) (newTip : Nat)
    (hstep : stepAdvanceTip s s' newTip)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepAdvanceTip at hstep
  rcases hstep with ⟨hle, hUnrec, hStable⟩
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  by_cases hlife : s.lifecycle = .unrecoverable
  · have hEq := hUnrec hlife
    subst s'
    exact ⟨⟨hA, hP, hR⟩, hS⟩
  · have hEq := hStable hlife
    have hEq' : s' = reclassUpdate s newTip := by
      rw [hEq]
      rfl
    have hEp := reclass_EntryOk s newTip hS.1
    have hAp := reclass_PAnchor s newTip hS.1 hA hlife
    have hPp := reclass_PAppwin s newTip hP hle
    have hRp := reclass_PReclass s newTip hR hle
    have hSp := reclass_StructInv s newTip hS.1
    subst s'
    exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem addAppMsg_preserves (s s' : RetState) (m : AppMsg)
    (hstep : stepAddAppMsg s s' m)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepAddAppMsg at hstep
  rcases hstep with ⟨hfresh, hEq⟩
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  have hAp := addAppMsg_PAnchor s m hA
  have hPp := addAppMsg_PAppwin s m hfresh hP
  have hRp := addAppMsg_PReclass s m hR
  have hSp := addAppMsg_StructInv s m hS
  subst s'
  exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem deliverMsg_preserves (s s' : RetState) (id : Nat) (m : AppMsg)
    (hstep : stepDeliverMsg s s' id m)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  exact ⟨⟨deliverMsg_PAnchor s s' id m hstep hA,
           deliverMsg_PAppwin s s' id m hstep hP,
           deliverMsg_PReclass s s' id m hstep hR⟩,
         deliverMsg_StructInv s s' id m hstep hS⟩

theorem recordWitness_preserves (s s' : RetState) (w : Witness)
    (hstep : stepRecordWitness s s' w)
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  unfold stepRecordWitness at hstep
  rcases hstep with ⟨hfresh, hEq⟩
  dsimp only at hEq
  rcases hInv with ⟨⟨hA, hP, hR⟩, hS⟩
  have hAp := recordWitness_PAnchor s w hA
  have hPp := recordWitness_PAppwin s w hfresh hP
  have hRp := recordWitness_PReclass s w hR
  have hSp := recordWitness_StructInv s w hS
  subst s'
  exact ⟨⟨hAp, hPp, hRp⟩, hSp⟩

theorem RetStep_preserves (s s' : RetState) (h : RetStep s s')
    (hInv : RetInv s ∧ StructInv s) : RetInv s' ∧ StructInv s' := by
  cases h with
  | addCommit h => exact addCommit_preserves _ _ _ h hInv
  | enqueue h => exact enqueue_preserves _ _ _ _ h hInv
  | supplyParent h => exact supplyParent_preserves _ _ _ _ h hInv
  | advanceTip h => exact advanceTip_preserves _ _ _ h hInv
  | addAppMsg h => exact addAppMsg_preserves _ _ _ h hInv
  | deliverMsg h => exact deliverMsg_preserves _ _ _ _ h hInv
  | recordWitness h => exact recordWitness_preserves _ _ _ h hInv

theorem RetReach_inv (s : RetState) (h : RetReach s) : RetInv s ∧ StructInv s := by
  induction h with
  | init => exact init_inv
  | step hreach hstep ih => exact RetStep_preserves _ _ hstep ih

-- Core safety supporting theorems for epoch monotonicity / anchor stability.
-- @core-safety CS-EPOCH-MONOTONICITY
-- @assumptions Every single retained-history transition of the projected protocol/retained_history.qnt transition relation preserves the retained anchor.
theorem RetStep_anchor_same (s s' : RetState) (h : RetStep s s') : s'.anchor = s.anchor := by
  cases h with
  | addCommit h =>
      unfold stepAddCommit at h
      rcases h with ⟨_, rfl⟩
      rfl
  | enqueue h =>
      unfold stepEnqueue at h
      rcases h with ⟨_, _, rfl⟩
      unfold verdictUpdate
      rfl
  | supplyParent h =>
      unfold stepSupplyParent at h
      rcases h with ⟨_, _, _, rfl⟩
      unfold verdictUpdate
      rfl
  | advanceTip h =>
      unfold stepAdvanceTip at h
      rcases h with ⟨_, hUnrec, hStable⟩
      by_cases hl : s.lifecycle = .unrecoverable
      · rw [hUnrec hl]
      · rw [hStable hl]
        unfold reclassUpdate
        rfl
  | addAppMsg h =>
      unfold stepAddAppMsg at h
      rcases h with ⟨_, rfl⟩
      rfl
  | deliverMsg h =>
      unfold stepDeliverMsg at h
      rcases h with ⟨_, _, _, rfl⟩
      rfl
  | recordWitness h =>
      unfold stepRecordWitness at h
      rcases h with ⟨_, rfl⟩
      rfl

-- @core-safety CS-EPOCH-MONOTONICITY
-- @assumptions Every single retained-history transition preserves or advances canonicalTip (advanceTip requires newTip >= canonicalTip).
theorem RetStep_tip_mono (s s' : RetState) (h : RetStep s s') :
    s'.canonicalTip >= s.canonicalTip := by
  cases h with
  | addCommit h =>
      unfold stepAddCommit at h
      rcases h with ⟨_, rfl⟩
      exact Nat.le_refl _
  | enqueue h =>
      unfold stepEnqueue at h
      rcases h with ⟨_, _, rfl⟩
      unfold verdictUpdate
      simp
  | supplyParent h =>
      unfold stepSupplyParent at h
      rcases h with ⟨_, _, _, rfl⟩
      unfold verdictUpdate
      simp
  | advanceTip h =>
      unfold stepAdvanceTip at h
      rcases h with ⟨hle, hUnrec, hStable⟩
      by_cases hl : s.lifecycle = .unrecoverable
      · rw [hUnrec hl]
        exact Nat.le_refl _
      · rw [hStable hl]
        simpa [reclassUpdate] using hle
  | addAppMsg h =>
      unfold stepAddAppMsg at h
      rcases h with ⟨_, rfl⟩
      exact Nat.le_refl _
  | deliverMsg h =>
      unfold stepDeliverMsg at h
      rcases h with ⟨_, _, _, rfl⟩
      exact Nat.le_refl _
  | recordWitness h =>
      unfold stepRecordWitness at h
      rcases h with ⟨_, rfl⟩
      exact Nat.le_refl _

-- @core-safety CS-EPOCH-MONOTONICITY
-- @assumptions Induction over the projected retained-history transition relation starting from emptyRet (anchor 1, canonicalTip 6).
theorem RetReach_anchor_le_tip (s : RetState) (h : RetReach s) :
    s.anchor <= s.canonicalTip := by
  induction h with
  | init =>
      decide
  | step hreach hstep ih =>
      rw [RetStep_anchor_same _ _ hstep]
      exact Nat.le_trans ih (RetStep_tip_mono _ _ hstep)

-- @property P-RET-ANCHOR-01
-- @assumptions Reached states of the projected retained-history transition relation of protocol/retained_history.qnt (retained-history.md L14-L98, convergence.md L212-L279); pinned max_rewind_commits = 5 and app_payload_past_epoch_limit = 5; unbounded commit/message/witness identifier spaces; no storage or cryptographic-erasure claim.
theorem P_RET_ANCHOR_01 (s : RetState) (h : RetReach s) : PAnchor s :=
  (RetReach_inv s h).1.1

-- @property P-RET-APPWIN-01
-- @assumptions Reached states of the projected retained-history transition relation; pinned app_payload_past_epoch_limit = 5; delivery uses selected canonical tip and witness counting uses candidate tip; unbounded message/witness identifier spaces; no transport-ordering claim.
theorem P_RET_APPWIN_01 (s : RetState) (h : RetReach s) : PAppwin s :=
  (RetReach_inv s h).1.2.1

-- @property P-RET-RECLASS-01
-- @assumptions Reached states of the projected retained-history transition relation; pinned max_rewind_commits = 5; deferred commits and retained losing candidates reclassify on live canonical tip; unbounded commit identifier space.
theorem P_RET_RECLASS_01 (s : RetState) (h : RetReach s) : PReclass s :=
  (RetReach_inv s h).1.2.2



