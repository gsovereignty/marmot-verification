-- Lean 4.33.1 unbounded proof module for core re-init atomicity/PSK safety
-- (P-REINIT-ATOMIC-01) over a projection of protocol/reinit.qnt.
-- Tracked state: phase, G_new installation, resumption PSK, lineage, offers,
-- accepted Welcome digests, Welcome install count and Welcome log. Sets are
-- represented by duplicate-free lists; list equality implies set equality.
-- Standard Lean kernel only; no Mathlib, no sorry/admit.

structure LogEntry where
  kind : String
  outcome : String
  phaseBefore : Nat
  pskBefore : Bool
  pskAfter : Bool
  offersBefore : List Nat
  offersAfter : List Nat
  lineageBefore : Bool
  lineageAfter : Bool
  acceptedBefore : List Nat
  acceptedAfter : List Nat
  deriving DecidableEq, Repr

structure RState where
  phase : Nat
  gnewInstalled : Bool
  pskPresent : Bool
  lineage : Bool
  offers : List Nat
  acceptedWelcomes : List Nat
  welcomeInstallCount : Nat
  log : List LogEntry
  deriving DecidableEq, Repr

def rInit : RState :=
  { phase := 0, gnewInstalled := false, pskPresent := false, lineage := false,
    offers := [], acceptedWelcomes := [], welcomeInstallCount := 0, log := [] }

def isInstalledEntry (e : LogEntry) : Bool :=
  if e.outcome = "installed" then true else false

def installedLogCount (s : RState) : Nat :=
  (s.log.filter isInstalledEntry).length

def logEntryOk (e : LogEntry) : Prop :=
  if e.outcome = "installed" then
    e.kind = "reinit" ∧ e.phaseBefore = 2 ∧ e.pskBefore = true ∧
    e.pskAfter = false ∧ e.offersAfter = [] ∧ e.lineageBefore = false ∧
    e.lineageAfter = true ∧ e.acceptedAfter.length = e.acceptedBefore.length + 1
  else
    e.pskAfter = e.pskBefore ∧ e.offersAfter = e.offersBefore ∧
    e.lineageAfter = e.lineageBefore ∧ e.acceptedAfter = e.acceptedBefore

def PReinitAtomic (s : RState) : Prop :=
  (s.gnewInstalled = true →
    (s.pskPresent = false ∧ s.offers = [] ∧ s.lineage = true ∧ s.phase = 3)) ∧
  (s.phase = 4 →
    (s.pskPresent = false ∧ s.offers = [] ∧ s.gnewInstalled = false ∧ s.lineage = false)) ∧
  (s.pskPresent = true ↔ s.phase = 2) ∧
  (s.lineage = true ↔ s.gnewInstalled = true) ∧
  s.welcomeInstallCount ≤ 1 ∧
  s.welcomeInstallCount = s.acceptedWelcomes.length ∧
  installedLogCount s = s.welcomeInstallCount ∧
  (∀ e ∈ s.log, logEntryOk e)

structure RInv (s : RState) : Prop where
  atomic : PReinitAtomic s
  early : s.phase ≤ 1 →
    (s.gnewInstalled = false ∧ s.lineage = false ∧ s.pskPresent = false ∧
      s.welcomeInstallCount = 0)
  at2 : s.phase = 2 →
    (s.gnewInstalled = false ∧ s.lineage = false ∧ s.welcomeInstallCount = 0 ∧
      s.pskPresent = true)
  at3 : s.phase = 3 → (s.gnewInstalled = true ∧ s.pskPresent = false)
  acceptedNodup : s.acceptedWelcomes.Nodup

def abandonedState (s : RState) : RState :=
  { s with phase := 4, pskPresent := false, offers := [] }

def installedState (s : RState) : RState :=
  { s with phase := 3, gnewInstalled := true, pskPresent := false,
           offers := [], lineage := true }

def mkLogEntry (before after : RState) (kind outcome : String) : LogEntry :=
  { kind := kind,
    outcome := outcome,
    phaseBefore := before.phase,
    pskBefore := before.pskPresent,
    pskAfter := after.pskPresent,
    offersBefore := before.offers,
    offersAfter := after.offers,
    lineageBefore := before.lineage,
    lineageAfter := after.lineage,
    acceptedBefore := before.acceptedWelcomes,
    acceptedAfter := after.acceptedWelcomes }

def logOnlyState (s : RState) (kind outcome : String) : RState :=
  let e := mkLogEntry s s kind outcome
  { s with log := s.log ++ [e] }

def reinitInstalledCore (s : RState) (digest : Nat) : RState :=
  let base := installedState s
  { base with acceptedWelcomes := s.acceptedWelcomes ++ [digest],
              welcomeInstallCount := s.welcomeInstallCount + 1 }

def reinitInstalledResult (s : RState) (digest : Nat) : RState :=
  let core := reinitInstalledCore s digest
  let e := mkLogEntry s core "reinit" "installed"
  { core with log := s.log ++ [e] }

def addOfferState (s : RState) (id : Nat) : RState :=
  { s with offers := s.offers ++ [id] }

inductive RStep : RState -> RState -> Prop where
  | observeReinit (s : RState) (h : s.phase = 0) :
      RStep s { s with phase := 1 }
  | reinitLoses (s : RState) (h : s.phase = 1) :
      RStep s { s with phase := 0 }
  | settleSettled (s : RState) (h : s.phase = 1) :
      RStep s { s with phase := 2, pskPresent := true }
  | settleAbandoned (s : RState) (h : s.phase = 1) :
      RStep s (abandonedState s)
  | tickAbandon (s : RState) (h : s.phase = 2) :
      RStep s (abandonedState s)
  | creatorInstalled (s : RState) (h : s.phase = 2) :
      RStep s (installedState s)
  | creatorAbandoned (s : RState) (h : s.phase = 2) :
      RStep s (abandonedState s)
  | dismissAbandoned (s : RState) (h : s.phase = 2) :
      RStep s (abandonedState s)
  | addOffer (s : RState) (id : Nat) (hp : s.phase < 2) (hf : id ∉ s.offers) :
      RStep s (addOfferState s id)
  | reinitInstalled (s : RState) (digest : Nat)
      (hp : s.phase = 2) (hpsk : s.pskPresent = true)
      (hf : digest ∉ s.acceptedWelcomes) :
      RStep s (reinitInstalledResult s digest)
  | reinitOther (s : RState) (outcome : String) (ho : outcome ≠ "installed") :
      RStep s (logOnlyState s "reinit" outcome)
  | nonReinit (s : RState) (outcome : String) (ho : outcome ≠ "installed") :
      RStep s (logOnlyState s "non_reinit" outcome)
  | noop (s : RState) : RStep s s

inductive RReach : RState -> Prop where
  | init : RReach rInit
  | step {s s'} : RReach s -> RStep s s' -> RReach s'

theorem rInit_inv : RInv rInit := by
  refine ⟨?_, ?_, ?_, ?_, ?_⟩
  · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;> simp [rInit, installedLogCount]
  · intro _; simp [rInit]
  · intro h; simp [rInit] at h
  · intro h; simp [rInit] at h
  · simp [rInit]

theorem list_filter_installed_append_true (l : List LogEntry) (e : LogEntry)
    (h : e.outcome = "installed") :
    (List.filter isInstalledEntry (l ++ [e])).length =
      (List.filter isInstalledEntry l).length + 1 := by
  rw [List.filter_append]
  simp [isInstalledEntry, h]

theorem list_filter_installed_append_false (l : List LogEntry) (e : LogEntry)
    (h : e.outcome ≠ "installed") :
    (List.filter isInstalledEntry (l ++ [e])).length =
      (List.filter isInstalledEntry l).length := by
  rw [List.filter_append]
  have hb : isInstalledEntry e = false := by
    unfold isInstalledEntry
    simp [h]
  simp [hb]

theorem nodup_append_single_nat {l : List Nat} {x : Nat}
    (hl : l.Nodup) (hx : x ∉ l) : (l ++ [x]).Nodup := by
  rw [List.nodup_append]
  refine ⟨hl, ?_, ?_⟩
  · simp
  · intro a ha b hb
    simp at hb
    rw [hb]
    intro heq
    exact hx (by subst heq; exact ha)

theorem reinitStep_preserves (s s' : RState) (hstep : RStep s s')
    (hinv : RInv s) : RInv s' := by
  cases hstep with
  | observeReinit h =>
    rcases hinv.early (by omega) with ⟨hgnew, hlin, hpsk, hcnt⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; simp_all
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; exact ⟨hgnew, hlin, hpsk, hcnt⟩
    · intro h2; simp at h2
    · intro h3; simp at h3
  | reinitLoses h =>
    rcases hinv.early (by omega) with ⟨hgnew, hlin, hpsk, hcnt⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; simp_all
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; exact ⟨hgnew, hlin, hpsk, hcnt⟩
    · intro h2; simp at h2
    · intro h3; simp at h3
  | settleSettled h =>
    rcases hinv.early (by omega) with ⟨hgnew, hlin, hpsk, hcnt⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; simp_all
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp_all
    · intro h3; simp at h3
  | settleAbandoned h =>
    rcases hinv.early (by omega) with ⟨hgnew, hlin, hpsk, hcnt⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold abandonedState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; exact ⟨rfl, rfl, hgnew, hlin⟩
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro h3; simp at h3
  | tickAbandon h =>
    rcases hinv.at2 h with ⟨hgnew, hlin, hcnt, hpsk⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold abandonedState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; exact ⟨rfl, rfl, hgnew, hlin⟩
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro h3; simp at h3
  | creatorInstalled h =>
    rcases hinv.at2 h with ⟨hgnew, hlin, hcnt, hpsk⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold installedState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; exact ⟨rfl, rfl, rfl, rfl⟩
      · intro h4; simp at h4
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro h3; exact ⟨rfl, rfl⟩
  | creatorAbandoned h =>
    rcases hinv.at2 h with ⟨hgnew, hlin, hcnt, hpsk⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold abandonedState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; exact ⟨rfl, rfl, hgnew, hlin⟩
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro h3; simp at h3
  | dismissAbandoned h =>
    rcases hinv.at2 h with ⟨hgnew, hlin, hcnt, hpsk⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold abandonedState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; exact ⟨rfl, rfl, hgnew, hlin⟩
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro h3; simp at h3
  | addOffer id hp hf =>
    rcases hinv.early (by omega : s.phase ≤ 1) with ⟨hgnew, hlin, hpsk, hcnt⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    unfold addOfferState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; simp_all
      · intro h4; simp_all
      · simp_all [installedLogCount]
      · simp_all
      · simp_all
      · simp_all [installedLogCount]
      · simp_all [installedLogCount]
      · intro e he; exact hatom8 e he
    · intro hle; exact ⟨hgnew, hlin, hpsk, hcnt⟩
    · intro h2; exfalso; simp at h2; omega
    · intro h3; exfalso; simp at h3; omega
  | reinitInstalled digest hp hpsk hf =>
    rcases hinv.at2 hp with ⟨hgnew, hlin, hcnt, hpsk2⟩
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    have hlen0 : s.acceptedWelcomes.length = 0 := by omega
    have hlist0 : s.acceptedWelcomes = [] := List.length_eq_zero_iff.mp hlen0
    have hlog0 : (List.filter isInstalledEntry s.log).length = 0 := by
      have h : installedLogCount s = s.welcomeInstallCount := hatom7
      unfold installedLogCount at h
      omega
    have hok : logEntryOk (mkLogEntry s { phase := 3, gnewInstalled := true, pskPresent := false, lineage := true, offers := [], acceptedWelcomes := [] ++ [digest], welcomeInstallCount := s.welcomeInstallCount + 1, log := s.log } "reinit" "installed") := by
      simp [logEntryOk, mkLogEntry, hpsk, hlin, hp, hlist0]
    unfold reinitInstalledResult reinitInstalledCore installedState
    simp only [hlist0]
    refine ⟨?_, ?_, ?_, ?_, ?_⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro _; exact ⟨rfl, rfl, rfl, rfl⟩
      · intro h4; simp at h4
      · constructor
        · intro h1; simp at h1
        · intro h2; simp at h2
      · constructor
        · intro _; rfl
        · intro _; rfl
      · simp [hcnt]
      · simp [hcnt]
      · unfold installedLogCount
        rw [list_filter_installed_append_true _ _ rfl]
        simp [hlog0, hcnt]
      · intro e he
        rw [List.mem_append] at he
        rcases he with he' | heEq
        · exact hatom8 e he'
        · rw [List.mem_singleton] at heEq
          subst e
          exact hok
    · intro hle; simp at hle
    · intro h2; simp at h2
    · intro _; exact ⟨rfl, rfl⟩
    · simp
  | reinitOther outcome ho =>
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    have hok : logEntryOk (mkLogEntry s s "reinit" outcome) := by
      simp [logEntryOk, mkLogEntry, ho]
    unfold logOnlyState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; exact hatom1 h1
      · intro h4; exact hatom2 h4
      · exact hatom3
      · exact hatom4
      · exact hatom5
      · exact hatom6
      · unfold installedLogCount
        rw [list_filter_installed_append_false _ _ ho]
        exact hatom7
      · intro e he
        rw [List.mem_append] at he
        rcases he with he' | heEq
        · exact hatom8 e he'
        · rw [List.mem_singleton] at heEq
          subst e
          exact hok
    · simpa using hinv.early
    · simpa using hinv.at2
    · simpa using hinv.at3
  | nonReinit outcome ho =>
    rcases hinv.atomic with ⟨hatom1, hatom2, hatom3, hatom4, hatom5, hatom6, hatom7, hatom8⟩
    have hok : logEntryOk (mkLogEntry s s "non_reinit" outcome) := by
      simp [logEntryOk, mkLogEntry, ho]
    unfold logOnlyState
    refine ⟨?_, ?_, ?_, ?_, hinv.acceptedNodup⟩
    · refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
      · intro h1; exact hatom1 h1
      · intro h4; exact hatom2 h4
      · exact hatom3
      · exact hatom4
      · exact hatom5
      · exact hatom6
      · unfold installedLogCount
        rw [list_filter_installed_append_false _ _ ho]
        exact hatom7
      · intro e he
        rw [List.mem_append] at he
        rcases he with he' | heEq
        · exact hatom8 e he'
        · rw [List.mem_singleton] at heEq
          subst e
          exact hok
    · simpa using hinv.early
    · simpa using hinv.at2
    · simpa using hinv.at3
  | noop => exact hinv

theorem reinitReach_inv (s : RState) (h : RReach s) : RInv s := by
  induction h with
  | init => exact rInit_inv
  | step hreach hstep ih => exact reinitStep_preserves _ _ hstep ih

-- @property P-REINIT-ATOMIC-01
-- @assumptions Reached states of the projected re-init transition relation of protocol/reinit.qnt (reinit.md L127-130, L147-148, L188-196, L262-265); phase, G_new installation, resumption PSK, lineage, offers (duplicate-free list keys), accepted Welcome digests, Welcome install count and Welcome log; non-observed offer/deadline fields abstracted while all tracked updates match the model.
theorem P_REINIT_ATOMIC_01 (s : RState) (h : RReach s) : PReinitAtomic s :=
  (reinitReach_inv s h).atomic
