// KeyPackage lifecycle properties over protocol state and history.
// Upstream: spec-source/foundation/key-packages.md (line numbers refer to that
// file unless another path is given). Expected behaviour is written here from
// the upstream text; nothing calls the model's own decision helpers.
module keypackages_properties {
  import keypackages.* from "../protocol/keypackages"

  def K(i: int): KP = s.kps.get(i)

  // transports/nostr.md L779-L788.
  def pCoveredDirect(i: int, ds: Set[Deletion]): bool =
    ds.exists(dl => dl.slot == K(i).slot and dl.slot_suite == K(i).slot_suite and
      K(i).pub_time <= dl.time)
  def pCoveredViaPrimary(i: int, ds: Set[Deletion]): bool =
    K(i).slot_suite != 1 and K(i).suite == K(i).slot_suite and
    ds.exists(dl => dl.slot == K(i).slot and dl.slot_suite == 1 and K(i).pub_time <= dl.time)
  def pCovered(i: int, ds: Set[Deletion]): bool =
    pCoveredDirect(i, ds) or pCoveredViaPrimary(i, ds)

  // L296-L298.
  def pCurrentAt(i: int, t: int): bool = K(i).nb <= t and t <= K(i).na
  def pSpan(i: int): int = K(i).na - K(i).nb
  // L237-L239, L293-L294: valid, authenticated, current and not deleted.
  def pSound(i: int, c: Commit): bool =
    K(i).proof_ok and K(i).author_ok and pCurrentAt(i, c.time) and pSpan(i) <= 7261200 and
    not(pCovered(i, c.dels))
  // L245-L249.
  def pFits(i: int, c: Commit): bool = K(i).suite == c.suite and (c.req implies K(i).adv)
  // L253-L255.
  def pFresh(i: int, t: int): bool = K(i).pub_time + 2592000 >= t
  // L253-L254: the later publication in a slot is the current one.
  def pSlotCurrent(i: int, c: Commit): bool =
    not(c.fetched.exists(j => j != i and K(j).slot == K(i).slot and
      K(j).slot_suite == K(i).slot_suite and
      (K(j).pub_time > K(i).pub_time or (K(j).pub_time == K(i).pub_time and j < i))))
  // L284-L287.
  def pOutranks(i: int, j: int): bool =
    (not(K(i).lr) and K(j).lr) or
    (K(i).lr == K(j).lr and
      (K(i).pub_time > K(j).pub_time or (K(i).pub_time == K(j).pub_time and i < j)))
  // A candidate the inviter could have selected in Commit c.
  def pEligible(i: int, c: Commit): bool =
    c.fetched.contains(i) and pSlotCurrent(i, c) and pSound(i, c) and pFits(i, c)

  // L259-L263: a slot is one logical device; a secondary-slot candidate of
  // that slot's own ciphersuite joins its primary slot's device when the
  // primary slot holds a valid 0x0001 candidate.
  def pPaired(i: int, c: Commit): bool =
    K(i).slot_suite != 1 and K(i).suite == K(i).slot_suite and
    c.fetched.exists(p => K(p).slot == K(i).slot and K(p).slot_suite == 1 and
      K(p).suite == 1 and pSlotCurrent(p, c) and pSound(p, c))
  def pSameDevice(i: int, j: int, c: Commit): bool =
    K(i).slot == K(j).slot and or {
      K(i).slot_suite == K(j).slot_suite,
      K(i).slot_suite == 1 and pPaired(j, c),
      K(j).slot_suite == 1 and pPaired(i, c),
      pPaired(i, c) and pPaired(j, c)
    }

  def honestPubs: Set[int] = s.kps.keys().filter(i => K(i).pub_by != 0)

  // P-KP-SLOTS-01 (L123, L129-L131): a device keeps one primary slot for its
  // lifetime and never publishes a KeyPackage of one ciphersuite into a slot
  // of another (so 0x0001 only ever goes into the primary slot).
  val P_KP_SLOTS_01 = s.kps.keys().forall(i => K(i).pub_by != 0 implies and {
    K(i).suite == K(i).slot_suite,
    s.kps.keys().forall(j => K(j).pub_by == K(i).pub_by implies K(j).slot == K(i).slot)
  })
  // Two publications of one device on either side of a restart.
  val NV_P_KP_SLOTS_01 = honestPubs.exists(i => honestPubs.exists(j =>
    K(i).pub_by == K(j).pub_by and K(i).boot != K(j).boot))
  // A device publishing into both its primary and a secondary slot.
  val NV_P_KP_SLOTS_01_SECONDARY = honestPubs.exists(i => honestPubs.exists(j =>
    K(i).pub_by == K(j).pub_by and K(i).slot_suite == 1 and K(j).slot_suite == 32))

  // P-KP-SLOT-OWNER-01 (L132-L133, L186-L187, L217-L218): a device publishes
  // into and deletes only slots it created.
  val P_KP_SLOT_OWNER_01 = and {
    honestPubs.forall(i => s.slot_creator.get(K(i).slot) == K(i).pub_by),
    s.dels.forall(dl => dl.issuer != 0 implies s.slot_creator.get(dl.slot) == dl.issuer)
  }
  // A device signed out and deleted its slots while a sibling had a publication.
  val NV_P_KP_SLOT_OWNER_01 = s.dels.exists(dl => and {
    dl.issuer != 0,
    not(s.signed_in.get(dl.issuer)),
    honestPubs.exists(i => K(i).pub_by != dl.issuer and K(i).pub_time <= dl.time)
  })

  // P-KP-LIFETIME-01 (L296-L298, L145-L146): a selected candidate is current
  // at selection time and its range is at most 7,261,200 s; a candidate is not
  // rejected when its range is within that limit and nothing else is wrong.
  val P_KP_LIFETIME_01 = s.commits.forall(c => and {
    c.selected.forall(i => pCurrentAt(i, c.time) and pSpan(i) <= 7261200),
    c.rejected.forall(i => not(pSound(i, c)))
  })
  // A range longer than the 2,595,600 s publishing target was accepted.
  val NV_P_KP_LIFETIME_01 = s.commits.exists(c => c.selected.exists(i => pSpan(i) > 2595600))
  // One second over the limit, nothing else wrong, rejected.
  val NV_P_KP_LIFETIME_01_TOOLONG = s.commits.exists(c => c.rejected.exists(i => and {
    K(i).proof_ok, K(i).author_ok, pCurrentAt(i, c.time), not(pCovered(i, c.dels)),
    pSpan(i) == 7261201
  }))
  // Selected exactly at not_after, after that much time really passed.
  val NV_P_KP_LIFETIME_01_EDGE = s.commits.exists(c => c.selected.exists(i =>
    c.time == K(i).na and K(i).pub_by != 0))
  // One second after not_after, nothing else wrong, rejected.
  val NV_P_KP_LIFETIME_01_EXPIRED = s.commits.exists(c => c.rejected.exists(i => and {
    K(i).proof_ok, K(i).author_ok, not(pCovered(i, c.dels)), pSpan(i) <= 7261200,
    c.time == K(i).na + 1
  }))

  // P-KP-INITKEY-NONLR-01 (L304-L305): after a Welcome consumed a
  // non-last-resort KeyPackage no device holds its init_key, so no second
  // Welcome to it (second inviter, replay, republication) can be processed.
  val P_KP_INITKEY_NONLR_01 = and {
    s.consumed.forall(x => not(K(x).lr) implies Devices.forall(d => not(s.held_keys.get(d).contains(x)))),
    s.joins.forall(a => s.joins.forall(b =>
      (a.key == b.key and not(K(a.key).lr)) implies a == b))
  }
  // After the KeyPackage was consumed, another intact Welcome built from it
  // (a replay, or a second inviter's) reached the device, which no longer
  // held the key.
  val NV_P_KP_INITKEY_NONLR_01 = s.attempts.exists(a => and {
    not(K(a.key).lr), s.consumed.contains(a.key), not(a.garbled), a.signed_in, not(a.had_key)
  })

  // The deletion bound of L306-L310 for key x has been reached.
  def pBoundReached(x: int): bool =
    s.now >= K(x).na or (s.repl_time.get(x) >= 0 and s.now >= s.repl_time.get(x) + 86400)

  // P-KP-INITKEY-LR-01 (L305-L310): a running device holds the init_key of a
  // consumed last-resort KeyPackage only before the earlier of its not_after
  // and 24 h after the confirmed replacement.
  val P_KP_INITKEY_LR_01 = Devices.forall(d => s.up.get(d) implies
    s.held_keys.get(d).forall(x => (s.consumed.contains(x) and K(x).lr) implies not(pBoundReached(x))))
  // A consumed last-resort key whose bound has been reached on a running device.
  val NV_P_KP_INITKEY_LR_01 = s.consumed.exists(x =>
    K(x).lr and s.up.get(K(x).dev) and pBoundReached(x))
  // A consumed last-resort key still held one second before not_after.
  val NV_P_KP_INITKEY_LR_01_HELD = Devices.exists(d => s.up.get(d) and
    s.held_keys.get(d).exists(x => s.consumed.contains(x) and K(x).lr and s.now == K(x).na - 1))
  // P-KP-BOUNDS-01 (L323-L324): a local retention preference longer than the
  // grace period does not keep the key past either bound.
  val P_KP_BOUNDS_01 = Devices.forall(d => (s.up.get(d) and s.retain.get(d) > 86400) implies
    s.held_keys.get(d).forall(x => (s.consumed.contains(x) and K(x).lr) implies and {
      s.now < K(x).na,
      s.repl_time.get(x) >= 0 implies s.now < s.repl_time.get(x) + 86400
    }))
  // Grace ended before not_after on a device that prefers to keep keys longer.
  val NV_P_KP_BOUNDS_01 = s.consumed.exists(x => and {
    K(x).lr, s.up.get(K(x).dev), s.retain.get(K(x).dev) > 86400,
    s.repl_time.get(x) >= 0, s.now >= s.repl_time.get(x) + 86400, s.now < K(x).na
  })

  // P-KP-SIGNEDOUT-KEY-01 (L227-L228): a signed-out device no longer accepts
  // Welcomes, whether or not it deleted its key material at once.
  val P_KP_SIGNEDOUT_KEY_01 = s.joins.forall(j => j.signed_in)
  // An intact Welcome reached a signed-out device that still held the key.
  val NV_P_KP_SIGNEDOUT_KEY_01 = s.attempts.exists(a =>
    not(a.signed_in) and a.had_key and not(a.garbled))

  // P-KP-WELCOME-FAIL-01 (L335-L336): failed Welcome processing neither
  // deletes the KeyPackage's key nor rotates the slot's publication.
  val P_KP_WELCOME_FAIL_01 = s.attempts.forall(a =>
    a.had_key implies (a.has_key and a.cur_after == a.cur_before))
  // A Welcome failed while the key was held.
  val NV_P_KP_WELCOME_FAIL_01 = s.attempts.exists(a => a.had_key and a.garbled)
  // ... and a retry with the same KeyPackage then succeeded.
  val NV_P_KP_WELCOME_FAIL_01_RETRY = s.attempts.exists(a => a.had_key and a.garbled and
    s.joins.exists(j => j.key == a.key and j.dev == a.dev))

  // P-KP-SELECT-DEVICE-01 (L233-L235): at most one KeyPackage per logical
  // device in one Commit.
  val P_KP_SELECT_DEVICE_01 = s.commits.forall(c =>
    c.selected.forall(i => c.selected.forall(j => (i != j) implies not(pSameDevice(i, j, c)))))
  // A relay also served an older publication of the selected slot that is
  // itself valid, compatible and fresh.
  val NV_P_KP_SELECT_DEVICE_01 = s.commits.exists(c => c.selected.exists(i =>
    c.fetched.exists(j => and {
      j != i, K(j).slot == K(i).slot, K(j).slot_suite == K(i).slot_suite,
      pSound(j, c), pFits(j, c), pFresh(j, c.time)
    })))
  // Primary and secondary slot of one device were both served and only the
  // group's ciphersuite was taken.
  val NV_P_KP_SELECT_DEVICE_01_SUITES = s.commits.exists(c => c.selected.exists(i =>
    c.fetched.exists(j => j != i and pSameDevice(i, j, c) and
      K(j).slot_suite != K(i).slot_suite and pSound(j, c))))

  // P-KP-SELECT-VALIDATE-01 (L237-L239, transports/nostr.md L790-L791): no
  // malformed candidate and no candidate covered by a deletion request the
  // inviter holds is selected.
  val P_KP_SELECT_VALIDATE_01 = s.commits.forall(c =>
    c.selected.forall(i => K(i).proof_ok and not(pCovered(i, c.dels))))
  def pOtherwiseFine(i: int, c: Commit): bool = and {
    K(i).author_ok, pCurrentAt(i, c.time), pSpan(i) <= 7261200, pFits(i, c), pSlotCurrent(i, c)
  }
  // A candidate covered by a deletion of its own slot, nothing else wrong.
  val NV_P_KP_SELECT_VALIDATE_01 = s.commits.exists(c => c.fetched.exists(i =>
    K(i).proof_ok and pOtherwiseFine(i, c) and pCoveredDirect(i, c.dels)))
  // A secondary-slot candidate covered only by a deletion of its primary slot.
  val NV_P_KP_SELECT_VALIDATE_01_SECONDARY = s.commits.exists(c => c.fetched.exists(i =>
    K(i).proof_ok and pOtherwiseFine(i, c) and
    pCoveredViaPrimary(i, c.dels) and not(pCoveredDirect(i, c.dels))))
  // A malformed candidate, nothing else wrong.
  val NV_P_KP_SELECT_VALIDATE_01_MALFORMED = s.commits.exists(c => c.fetched.exists(i =>
    not(K(i).proof_ok) and pOtherwiseFine(i, c) and not(pCovered(i, c.dels))))

  // P-KP-ADD-RECEIVER-01 (L242-L243): a member applies an Add only when the
  // account-identity proof checks pass, also for a KeyPackage it would not
  // have selected itself.
  val P_KP_ADD_RECEIVER_01 = Groups.forall(g => s.member_leaves.get(g).forall(i => K(i).proof_ok))
  // An Add with a failing proof was delivered.
  val NV_P_KP_ADD_RECEIVER_01 = s.member_seen.exists(a => not(K(a.kp).proof_ok))
  // An Add of a stale or deleted KeyPackage with a passing proof was applied.
  val NV_P_KP_ADD_RECEIVER_01_EXCLUDED = s.member_seen.exists(a => and {
    s.member_leaves.get(a.g).contains(a.kp),
    not(pFresh(a.kp, a.time)) or pCovered(a.kp, s.dels)
  })

  // P-KP-COMPAT-01 (L245-L249): every leaf added to a group has the group's
  // ciphersuite and advertises what the group requires; at founding that is
  // the set the creator requires.
  val P_KP_COMPAT_01 = Groups.forall(g => s.groups.get(g).founded implies
    s.groups.get(g).leaves.forall(i =>
      K(i).suite == s.groups.get(g).suite and (s.groups.get(g).req implies K(i).adv)))
  // The account's only candidate was fresh, valid and incompatible.
  val NV_P_KP_COMPAT_01 = s.commits.exists(c => c.fetched.exists(i => and {
    c.fetched == Set(i), pSound(i, c), pFresh(i, c.time), not(pFits(i, c)), c.selected == Set()
  }))
  // A founding Commit with a creator requirement added a leaf.
  val NV_P_KP_COMPAT_01_FOUNDING = s.commits.exists(c =>
    c.founding and c.req and c.selected != Set())

  // P-KP-VALIDITY-01 (L293-L294): freshness does not override validity, proof
  // validity, compatibility or the transport author binding.
  val P_KP_VALIDITY_01 = s.commits.forall(c => c.selected.forall(i => and {
    K(i).author_ok, K(i).proof_ok, pFits(i, c)
  }))
  // A candidate failing only the author binding was fresher than all selected.
  val NV_P_KP_VALIDITY_01 = s.commits.exists(c => c.selected != Set() and
    c.fetched.exists(j => and {
      not(K(j).author_ok), K(j).proof_ok, pCurrentAt(j, c.time), pSpan(j) <= 7261200,
      pFits(j, c), not(pCovered(j, c.dels)), pSlotCurrent(j, c), pFresh(j, c.time),
      c.selected.forall(i => K(j).pub_time > K(i).pub_time)
    }))

  // P-KP-SELECT-LIMIT-01 (L279-L280, limit scaled from 20 to SelectLimit): at
  // most SelectLimit KeyPackages per account per Commit, and when the limit is
  // reached no unselected fresh candidate outranks a selected one.
  val P_KP_SELECT_LIMIT_01 = s.commits.forall(c => and {
    c.selected.size() <= SelectLimit,
    c.selected.size() == SelectLimit implies
      c.selected.forall(i => c.fetched.forall(u => and {
        not(c.selected.contains(u)), pEligible(u, c), pFresh(u, c.time)
      } implies not(pOutranks(u, i))))
  })
  // More fresh logical devices than the limit.
  val NV_P_KP_SELECT_LIMIT_01 = s.commits.exists(c => and {
    c.selected.size() == SelectLimit,
    c.fetched.exists(u => and {
      not(c.selected.contains(u)), pEligible(u, c), pFresh(u, c.time)
    })
  })

  // P-KP-SELECT-FALLBACK-01 (L253-L255, L281-L282): a candidate published
  // more than 2,592,000 s before selection is selected only alone, only when
  // the account has no fresh candidate, and only if it is the highest-ranked.
  val P_KP_SELECT_FALLBACK_01 = s.commits.forall(c => c.selected.forall(i =>
    not(pFresh(i, c.time)) implies and {
      c.selected == Set(i),
      c.fetched.forall(u => pEligible(u, c) implies
        (not(pFresh(u, c.time)) and not(pOutranks(u, i))))
    }))
  // One second past the window: one of two stale devices selected alone.
  val NV_P_KP_SELECT_FALLBACK_01 = s.commits.exists(c => c.selected.exists(i => and {
    c.time == K(i).pub_time + 2592001,
    c.fetched.exists(u => u != i and pEligible(u, c))
  }))
  // Exactly on the window: still fresh, so two devices selected together.
  val NV_P_KP_SELECT_FALLBACK_01_EDGE = s.commits.exists(c => c.selected.exists(i => and {
    c.time == K(i).pub_time + 2592000,
    c.selected.size() > 1
  }))

  // ---- Witnesses ----
  pure val wRetain = Devices.mapBy(d => 86400)
  pure val wLongRetain = Devices.mapBy(d => 172800)
  pure val wAll = Devices.mapBy(d => true)
  pure val wNone = Devices.mapBy(d => false)
  pure val wNoDels: Set[Deletion] = Set()

  run PropertyWitness_P_KP_SLOTS_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(crash(1))
    .then(restart(1))
    .then(publish(1, 32, false, 2595600))
    .expect(P_KP_SLOTS_01 and NV_P_KP_SLOTS_01 and NV_P_KP_SLOTS_01_SECONDARY)

  run PropertyWitness_P_KP_SLOT_OWNER_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(publish(2, 1, false, 2595600))
    .then(publish(2, 32, false, 2595600))
    .then(signOut(1, false, true))
    .expect(P_KP_SLOT_OWNER_01 and NV_P_KP_SLOT_OWNER_01)

  run PropertyWitness_P_KP_LIFETIME_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 7261200))
    .then(advPublish(9, 1, 1, false, true, true, true, 7261201, "s.now", 0))
    .then(selectAdd(1, Set(1, 2), wNoDels, 1, false, true, false))
    .expect(P_KP_LIFETIME_01 and NV_P_KP_LIFETIME_01 and NV_P_KP_LIFETIME_01_TOOLONG)
    .then(tick(7261200))
    .then(selectAdd(2, Set(1), wNoDels, 1, false, true, true))
    .expect(P_KP_LIFETIME_01 and NV_P_KP_LIFETIME_01_EDGE)
    .then(tick(1))
    .then(selectAdd(2, Set(1), wNoDels, 1, false, true, true))
    .expect(P_KP_LIFETIME_01 and NV_P_KP_LIFETIME_01_EXPIRED)

  run PropertyWitness_P_KP_INITKEY_NONLR_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(selectAdd(1, Set(1), wNoDels, 1, false, true, false))
    .then(selectAdd(2, Set(1), wNoDels, 1, false, true, false))
    .then(processWelcome(1, { kp: 1, g: 1 }, false, false))
    .expect(P_KP_INITKEY_NONLR_01)
    .then(processWelcome(1, { kp: 1, g: 2 }, false, false))
    .expect(P_KP_INITKEY_NONLR_01 and NV_P_KP_INITKEY_NONLR_01 and s.joins.size() == 1 and
      s.attempts.exists(a => a.g == 2))

  run PropertyWitness_P_KP_INITKEY_LR_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, true, 86400))
    .then(selectAdd(1, Set(1), wNoDels, 1, false, true, false))
    .then(selectAdd(2, Set(1), wNoDels, 1, false, true, false))
    .then(processWelcome(1, { kp: 1, g: 1 }, false, false))
    .then(processWelcome(1, { kp: 1, g: 2 }, false, false))
    .expect(P_KP_INITKEY_LR_01 and s.joins.size() == 2 and s.held_keys.get(1).contains(1))
    .then(tick(86399))
    .expect(P_KP_INITKEY_LR_01 and NV_P_KP_INITKEY_LR_01_HELD)
    .then(tick(1))
    .expect(P_KP_INITKEY_LR_01 and NV_P_KP_INITKEY_LR_01)

  run PropertyWitness_P_KP_BOUNDS_01 = initWith(wLongRetain, wAll)
    .then(publish(1, 1, true, 2595600))
    .then(selectAdd(1, Set(1), wNoDels, 1, false, true, false))
    .then(processWelcome(1, { kp: 1, g: 1 }, false, true))
    .then(tick(86399))
    .expect(P_KP_BOUNDS_01 and s.held_keys.get(1).contains(1))
    .then(tick(1))
    .expect(P_KP_BOUNDS_01 and NV_P_KP_BOUNDS_01)

  run PropertyWitness_P_KP_SIGNEDOUT_KEY_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(selectAdd(1, Set(1), wNoDels, 1, false, true, false))
    .then(signOut(1, false, false))
    .then(processWelcome(1, { kp: 1, g: 1 }, false, false))
    .expect(P_KP_SIGNEDOUT_KEY_01 and NV_P_KP_SIGNEDOUT_KEY_01)

  run PropertyWitness_P_KP_WELCOME_FAIL_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(selectAdd(1, Set(1), wNoDels, 1, false, true, false))
    .then(processWelcome(1, { kp: 1, g: 1 }, true, true))
    .expect(P_KP_WELCOME_FAIL_01 and NV_P_KP_WELCOME_FAIL_01)
    .then(processWelcome(1, { kp: 1, g: 1 }, false, false))
    .expect(P_KP_WELCOME_FAIL_01 and NV_P_KP_WELCOME_FAIL_01_RETRY)

  run PropertyWitness_P_KP_SELECT_DEVICE_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(publish(1, 32, false, 2595600))
    .then(tick(1))
    .then(publish(1, 1, false, 2595600))
    .then(selectAdd(1, Set(1, 2, 3), wNoDels, 1, false, true, false))
    .expect(P_KP_SELECT_DEVICE_01 and NV_P_KP_SELECT_DEVICE_01 and
      NV_P_KP_SELECT_DEVICE_01_SUITES and s.groups.get(1).leaves == Set(3))

  run PropertyWitness_P_KP_SELECT_VALIDATE_01 = initWith(wRetain, wAll)
    .then(publish(1, 32, false, 2595600))
    .then(publish(2, 1, false, 2595600))
    .then(requestDelete(1, 1))
    .then(requestDelete(2, 1))
    .then(advPublish(9, 32, 32, false, true, false, true, 2595600, "s.now", 0))
    .then(selectAdd(1, Set(1, 3), s.dels, 32, false, true, true))
    .expect(P_KP_SELECT_VALIDATE_01 and NV_P_KP_SELECT_VALIDATE_01_SECONDARY and
      NV_P_KP_SELECT_VALIDATE_01_MALFORMED)
    .then(selectAdd(2, Set(2), s.dels, 1, false, true, true))
    .expect(P_KP_SELECT_VALIDATE_01 and NV_P_KP_SELECT_VALIDATE_01)

  run PropertyWitness_P_KP_ADD_RECEIVER_01 = initWith(wRetain, wAll)
    .then(advPublish(9, 1, 1, false, true, false, true, 2595600, "s.now", 0))
    .then(advPublish(9, 32, 32, false, true, true, true, 2595600, "s.now", 2592001))
    .then(memberApply(1, 1))
    .then(memberApply(1, 2))
    .expect(P_KP_ADD_RECEIVER_01 and NV_P_KP_ADD_RECEIVER_01 and NV_P_KP_ADD_RECEIVER_01_EXCLUDED)

  run PropertyWitness_P_KP_COMPAT_01 = initWith(wRetain, wNone)
    .then(publish(1, 1, false, 2595600))
    .then(selectAdd(1, Set(1), wNoDels, 1, true, true, true))
    .expect(P_KP_COMPAT_01 and NV_P_KP_COMPAT_01)
    .then(capChange(2))
    .then(publish(2, 1, false, 2595600))
    .then(selectAdd(2, Set(1, 2), wNoDels, 1, true, true, true))
    .expect(P_KP_COMPAT_01 and NV_P_KP_COMPAT_01_FOUNDING and s.groups.get(2).leaves == Set(2))

  run PropertyWitness_P_KP_VALIDITY_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(tick(1))
    .then(advPublish(9, 1, 1, false, true, true, false, 2595600, "s.now", 0))
    .then(selectAdd(1, Set(1, 2), wNoDels, 1, false, true, false))
    .expect(P_KP_VALIDITY_01 and NV_P_KP_VALIDITY_01)

  run PropertyWitness_P_KP_SELECT_LIMIT_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 2595600))
    .then(tick(1))
    .then(publish(2, 1, false, 2595600))
    .then(tick(1))
    .then(publish(3, 1, false, 2595600))
    .then(selectAdd(1, Set(1, 2, 3), wNoDels, 1, false, true, false))
    .expect(P_KP_SELECT_LIMIT_01 and NV_P_KP_SELECT_LIMIT_01 and
      s.groups.get(1).leaves == Set(2, 3))

  run PropertyWitness_P_KP_SELECT_FALLBACK_01 = initWith(wRetain, wAll)
    .then(publish(1, 1, false, 7261200))
    .then(publish(2, 1, false, 7261200))
    .then(tick(2592000))
    .then(selectAdd(1, Set(1, 2), wNoDels, 1, false, true, true))
    .expect(P_KP_SELECT_FALLBACK_01 and NV_P_KP_SELECT_FALLBACK_01_EDGE)
    .then(tick(1))
    .then(selectAdd(2, Set(1, 2), wNoDels, 1, false, true, true))
    .expect(P_KP_SELECT_FALLBACK_01 and NV_P_KP_SELECT_FALLBACK_01 and
      s.groups.get(2).leaves == Set(1))
}
