// Marmot KeyPackage lifecycle as a state machine.
// Upstream: spec-source/foundation/key-packages.md (line numbers below refer to
// that file unless another path is given) and the "Slot deletion" section of
// spec-source/transports/nostr.md that key-packages.md L238-L239 refers to.
//
// One invitee account with three devices publishes KeyPackages into its slots
// over time. Inviters fetch whatever the relays serve, select, commit and send
// Welcomes. Devices process Welcomes, delete init_key material, replace
// publications, crash, restart and sign out. An adversary who can sign as the
// account (L172) publishes, republishes and deletes; relays replay, withhold
// and reorder (a fetch is any subset of everything ever published).
//
// Abstractions: KeyPackage bytes, proofs and signatures are opaque (two
// booleans say whether the account-identity proof and the transport author
// binding verify); slot ids are small integers; time is integer seconds; the
// 20-device selection limit (L279) is scaled to SelectLimit with three devices;
// founding-time ciphersuite choice (L265-L276) is a free choice of the creator,
// so cross-ciphersuite grouping of one logical device (L259-L263) is never
// needed by the model: the ciphersuite is fixed before candidates are ranked.
module keypackages {
  pure val classical = 1
  pure val pq = 32
  pure val Suites = Set(1, 32)
  pure val Devices = Set(1, 2, 3)
  pure val Groups = Set(1, 2)
  // Slot id of a slot no honest device created.
  pure val AdvSlot = 9
  pure val MaxKp = 5
  pure val MaxCommits = 3
  // L296-L298: Lifetime span limit, 84 days plus one hour.
  pure val MaxLifetime = 7261200
  // L144-L145: publishing target (SHOULD), 30 days plus one hour.
  pure val PublishTarget = 2595600
  // L253-L255: freshness window, 30 days.
  pure val FreshWindow = 2592000
  // L308-L309: replacement grace period, 24 hours.
  pure val ReplacementGrace = 86400
  // L279-L280 says 20; scaled so that three devices can exceed it.
  pure val SelectLimit = 2
  pure val Ticks = Set(1, 86399, 86400, 2592000, 7261200)
  pure val HonestRanges = Set(86400, 2595600, 7261200)
  pure val AdvRanges = Set(2595600, 7261200, 7261201)
  pure val RetainChoices = Set(0, 86400, 172800)

  // One publication of a KeyPackage. `key` names the init_key it was built
  // with: a republication of old bytes (L177-L178) keeps `key` and gets a new
  // `id` and `pub_time`. `dev` is the device whose leaf the KeyPackage carries
  // (0: forged by the adversary), `pub_by` who published it (0: adversary).
  type KP = {
    id: int, key: int, dev: int, pub_by: int,
    slot: int, slot_suite: int, suite: int,
    lr: bool, nb: int, na: int, pub_time: int,
    adv: bool, proof_ok: bool, author_ok: bool, boot: int
  }
  // transports/nostr.md L767-L788: one request per slot; `time` is created_at.
  type Deletion = { issuer: int, slot: int, slot_suite: int, time: int }
  type Welcome = { kp: int, g: int }
  type Group = { founded: bool, suite: int, req: bool, leaves: Set[int] }
  // History of one Commit: what the inviter fetched and held, what it rejected
  // in validation and what it selected.
  type Commit = {
    g: int, time: int, founding: bool, suite: int, req: bool,
    fetched: Set[int], dels: Set[Deletion], rejected: Set[int], selected: Set[int]
  }
  type Join = { dev: int, kp: int, key: int, g: int, time: int, signed_in: bool }
  // History of one Welcome that was not processed successfully.
  type Attempt = {
    dev: int, kp: int, key: int, g: int, time: int, garbled: bool, signed_in: bool,
    had_key: bool, has_key: bool, cur_before: int, cur_after: int
  }
  type AddSeen = { g: int, kp: int, time: int }

  type KPState = {
    now: int,
    // Everything ever published, by publication id. Relays may serve any of it.
    kps: int -> KP,
    next_kp: int,
    dels: Set[Deletion],
    // Device state. `primary` (0: none yet), `held_keys` and `latest` are durable.
    up: int -> bool,
    signed_in: int -> bool,
    boots: int -> int,
    primary: int -> int,
    next_slot: int,
    slot_creator: int -> int,
    held_keys: int -> Set[int],
    latest: (int, int) -> int,
    repl_time: int -> int,
    consumed: Set[int],
    supports: int -> bool,
    retain: int -> int,
    // Inviter and group state.
    groups: int -> Group,
    commits: Set[Commit],
    n_commits: int,
    welcomes: Set[Welcome],
    joins: Set[Join],
    attempts: Set[Attempt],
    // An existing member's view of the leaves added to each group.
    member_leaves: int -> Set[int],
    member_seen: Set[AddSeen]
  }

  var s: KPState

  pure def minInt(a: int, b: int): int = if (a < b) a else b

  // L284-L287: non-last-resort first, then most recently published, then the
  // transport's deterministic tie-breaker (abstracted as the lower id).
  pure def outranks(a: KP, b: KP): bool =
    if (a.lr != b.lr) not(a.lr)
    else if (a.pub_time != b.pub_time) a.pub_time > b.pub_time
    else a.id < b.id

  // L253-L254: one current publication per slot; the later publication wins.
  pure def supersedes(a: KP, b: KP): bool =
    a.slot == b.slot and a.slot_suite == b.slot_suite and a.id != b.id and
    (a.pub_time > b.pub_time or (a.pub_time == b.pub_time and a.id < b.id))

  // transports/nostr.md L779-L788: a request covers every event in its slot
  // dated at or before it, and a primary-slot request also covers derived
  // secondary slots.
  pure def deletionCovers(dl: Deletion, k: KP): bool =
    dl.slot == k.slot and k.pub_time <= dl.time and
    (dl.slot_suite == k.slot_suite or
     (dl.slot_suite == classical and k.slot_suite != classical and k.suite == k.slot_suite))

  // L296-L298.
  pure def lifetimeValid(k: KP, t: int): bool =
    k.nb <= t and t <= k.na and k.na - k.nb <= MaxLifetime

  // L237-L239, L293-L294, L338-L346, transports/nostr.md L790-L791.
  pure def candidateValid(k: KP, t: int, held: Set[Deletion]): bool =
    k.proof_ok and k.author_ok and lifetimeValid(k, t) and
    not(held.exists(dl => deletionCovers(dl, k)))

  // L245-L249.
  pure def compatible(k: KP, suite: int, req: bool): bool =
    k.suite == suite and (not(req) or k.adv)

  // L253-L255.
  pure def isFresh(k: KP, t: int): bool = t - k.pub_time <= FreshWindow

  // Key material a device still holds at time t. L304-L310 (MUST delete at the
  // earlier bound), L160-L162 and L318-L319 (SHOULD keep through the grace
  // period: `ret` is the local retention preference), L323-L324 (a local
  // preference never extends either bound).
  pure def retained(ks: Set[int], pubs: int -> KP, repl: int -> int, ret: int, t: int): Set[int] =
    ks.filter(x =>
      t < pubs.get(x).na and
      (repl.get(x) < 0 or t < repl.get(x) + minInt(ret, ReplacementGrace)))

  pure def honestKp(id: int, d: int, slot: int, suite: int, lr: bool, span: int,
    t: int, adv: bool, boot: int): KP = {
    id: id, key: id, dev: d, pub_by: d,
    slot: slot, slot_suite: suite, suite: suite,
    lr: lr, nb: t, na: t + span, pub_time: t,
    adv: adv, proof_ok: true, author_ok: true, boot: boot
  }

  action initWith(ret: int -> int, sup: int -> bool): bool = all {
    s' = {
      now: 1000000,
      kps: Map(),
      next_kp: 1,
      dels: Set(),
      up: Devices.mapBy(d => true),
      signed_in: Devices.mapBy(d => true),
      boots: Devices.mapBy(d => 0),
      primary: Devices.mapBy(d => 0),
      next_slot: 1,
      slot_creator: Map(AdvSlot -> 0),
      held_keys: Devices.mapBy(d => Set()),
      latest: tuples(Devices, Suites).mapBy(x => 0),
      repl_time: 1.to(MaxKp).mapBy(x => -1),
      consumed: Set(),
      supports: sup,
      retain: ret,
      groups: Groups.mapBy(g => { founded: false, suite: classical, req: false, leaves: Set() }),
      commits: Set(),
      n_commits: 0,
      welcomes: Set(),
      joins: Set(),
      attempts: Set(),
      member_leaves: Groups.mapBy(g => Set()),
      member_seen: Set()
    }
  }

  action init = {
    nondet ret = Devices.setOfMaps(RetainChoices).oneOf()
    nondet sup = Devices.setOfMaps(Set(true, false)).oneOf()
    initWith(ret, sup)
  }

  // A running, signed-in device publishes a newly generated KeyPackage into
  // its own slot for `suite` (L89-L91, L119-L125). This one action covers the
  // first publication, every refresh trigger of L148-L157 and the republication
  // after finding a foreign publication (L172-L178); all of those are SHOULD.
  action publish(d: int, suite: int, lr: bool, span: int): bool = {
    val fresh = s.primary.get(d) == 0
    val slot = if (fresh) s.next_slot else s.primary.get(d)
    val old = s.latest.get((d, suite))
    val rec = honestKp(s.next_kp, d, slot, suite, lr, span, s.now, s.supports.get(d), s.boots.get(d))
    all {
      s.up.get(d), s.signed_in.get(d), s.next_kp <= MaxKp,
      s' = { ...s,
        kps: s.kps.put(s.next_kp, rec),
        next_kp: s.next_kp + 1,
        primary: s.primary.set(d, slot),
        next_slot: if (fresh) s.next_slot + 1 else s.next_slot,
        slot_creator: if (fresh) s.slot_creator.put(slot, d) else s.slot_creator,
        held_keys: s.held_keys.setBy(d, ks => ks.union(Set(s.next_kp))),
        latest: s.latest.set((d, suite), s.next_kp),
        // L312-L314: a confirmed replacement supersedes the old publication.
        repl_time: if (old != 0) s.repl_time.set(old, s.now) else s.repl_time
      }
    }
  }

  // L172: anyone holding the account's signing key can publish into any of its
  // slots. The content is arbitrary: a forged or invalid KeyPackage, any
  // Lifetime, any publication time at or before now.
  action advPublish(slot: int, slotSuite: int, suite: int, lr: bool, adv: bool,
    proofOk: bool, authorOk: bool, span: int, when: str, age: int): bool = {
    val nb =
      if (when == "future") s.now + 1
      else if (when == "edge") s.now - span
      else if (when == "expired") s.now - span - 1
      else s.now
    val rec: KP = {
      id: s.next_kp, key: s.next_kp, dev: 0, pub_by: 0,
      slot: slot, slot_suite: slotSuite, suite: suite,
      lr: lr, nb: nb, na: nb + span, pub_time: s.now - age,
      adv: adv, proof_ok: proofOk, author_ok: authorOk, boot: 0
    }
    all {
      s.next_kp <= MaxKp, s.slot_creator.keys().contains(slot),
      s' = { ...s, kps: s.kps.put(s.next_kp, rec), next_kp: s.next_kp + 1 }
    }
  }

  // L177-L178: someone publishes an earlier KeyPackage again. Same bytes and
  // init_key, same slot, new publication time.
  action advRepublish(src: int): bool = {
    val rec = s.kps.get(src).with("id", s.next_kp).with("pub_by", 0).with("pub_time", s.now)
    all {
      s.next_kp <= MaxKp, s.kps.keys().contains(src),
      s' = { ...s, kps: s.kps.put(s.next_kp, rec), next_kp: s.next_kp + 1 }
    }
  }

  // L183-L187, L218-L220: a signed-in device asks the transport to delete one
  // of its own slots (delete-ahead, or stopping a ciphersuite). MAY / SHOULD.
  action requestDelete(d: int, suite: int): bool = all {
    s.up.get(d), s.signed_in.get(d), s.primary.get(d) != 0,
    s' = { ...s, dels: s.dels.union(Set({
      issuer: d, slot: s.primary.get(d), slot_suite: suite, time: s.now })) }
  }

  // transports/nostr.md L796-L800: a deletion request is authenticated only to
  // the account, so the key holder can delete any slot and date it ahead.
  action advDelete(slot: int, suite: int, ahead: bool): bool = all {
    s.slot_creator.keys().contains(slot),
    s' = { ...s, dels: s.dels.union(Set({
      issuer: 0, slot: slot, slot_suite: suite, time: if (ahead) s.now + 3600 else s.now })) }
  }

  // L216-L218: on sign-out a device SHOULD delete its own active slots (`del`)
  // and deletes only its own. L227-L228: it MAY delete key material at once
  // (`wipe`).
  action signOut(d: int, wipe: bool, del: bool): bool = {
    val mine = Devices.filter(x => x == d)
    val active = tuples(mine, Suites).filter(x => s.latest.get(x) != 0)
    val requests = active.map(x => {
      issuer: d, slot: s.primary.get(x._1), slot_suite: x._2, time: s.now })
    all {
      s.up.get(d), s.signed_in.get(d),
      s' = { ...s,
        signed_in: s.signed_in.set(d, false),
        held_keys: if (wipe) s.held_keys.set(d, Set()) else s.held_keys,
        dels: if (del) s.dels.union(requests) else s.dels
      }
    }
  }

  // L66-L69: the set of components the client supports changes.
  action capChange(d: int): bool = all {
    s.up.get(d),
    s' = { ...s, supports: s.supports.set(d, not(s.supports.get(d))) }
  }

  // The client stops. Durable state survives: key material, the primary slot
  // id (L123) and the latest publication.
  action crash(d: int): bool = all {
    s.up.get(d),
    s' = { ...s,
      up: s.up.set(d, false),
      primary: s.primary // durable: d_primary is kept for the device's lifetime
    }
  }

  // The client starts again and applies the deletion bounds that passed while
  // it was stopped (L306-L310).
  action restart(d: int): bool = all {
    not(s.up.get(d)),
    s' = { ...s,
      up: s.up.set(d, true),
      boots: s.boots.setBy(d, b => b + 1),
      held_keys: s.held_keys.setBy(d, ks =>
        retained(ks, s.kps, s.repl_time, s.retain.get(d), s.now))
    }
  }

  // Time passes. Running devices apply their deletion bounds as it does.
  action tick(dt: int): bool = all {
    s' = { ...s,
      now: s.now + dt,
      held_keys: Devices.mapBy(d =>
        if (s.up.get(d))
          retained(s.held_keys.get(d), s.kps, s.repl_time, s.retain.get(d), s.now + dt)
        else s.held_keys.get(d))
    }
  }

  // An inviter adds the account to group g (L232-L291). `fetchedIds` and
  // `held` are what the relays served it: any part of what was ever published
  // and requested. For a group not yet founded the creator fixes the
  // ciphersuite and the required set (L247-L248).
  action selectAdd(g: int, fetchedIds: Set[int], held: Set[Deletion],
    fSuite: int, fReq: bool, full: bool, fallback: bool): bool = {
    val grp = s.groups.get(g)
    val suite = if (grp.founded) grp.suite else fSuite
    val req = if (grp.founded) grp.req else fReq
    val current = fetchedIds.filter(i =>
      not(fetchedIds.exists(j => supersedes(s.kps.get(j), s.kps.get(i)))))
    val valid = current.filter(i => candidateValid(s.kps.get(i), s.now, held))
    val rejected = current.exclude(valid)
    val usable = valid.filter(i => compatible(s.kps.get(i), suite, req))
    // L259-L268: with one current publication per slot and one ciphersuite
    // fixed, each logical device has at most one usable candidate left.
    val freshOnes = usable.filter(i => isFresh(s.kps.get(i), s.now))
    val top = freshOnes.filter(i =>
      freshOnes.filter(j => outranks(s.kps.get(j), s.kps.get(i))).size() < SelectLimit)
    val bestFresh = freshOnes.filter(i =>
      not(freshOnes.exists(j => outranks(s.kps.get(j), s.kps.get(i)))))
    val bestAny = usable.filter(i =>
      not(usable.exists(j => outranks(s.kps.get(j), s.kps.get(i)))))
    // L278-L282: SHOULD take every fresh per-device candidate up to the limit
    // (`full`); taking only one is still valid (L289-L290); with no fresh
    // candidate MAY take the single highest-ranked one (`fallback`).
    val selected =
      if (freshOnes != Set()) (if (full) top else bestFresh)
      else if (fallback) bestAny
      else Set()
    val rec: Commit = {
      g: g, time: s.now, founding: not(grp.founded), suite: suite, req: req,
      fetched: fetchedIds, dels: held, rejected: rejected, selected: selected
    }
    all {
      s.n_commits < MaxCommits, fetchedIds.subseteq(s.kps.keys()), held.subseteq(s.dels),
      s' = { ...s,
        groups: s.groups.set(g, {
          founded: true, suite: suite, req: req, leaves: grp.leaves.union(selected) }),
        commits: s.commits.union(Set(rec)),
        n_commits: s.n_commits + 1,
        welcomes: s.welcomes.union(selected.map(i => { kp: i, g: g }))
      }
    }
  }

  // A Welcome reaches device d. Welcomes stay in transit, so one can arrive
  // again, late, or never; `garbled` is a Welcome that fails processing.
  // L301-L305, L335-L336. `rotate`: the device publishes a replacement into
  // the consumed KeyPackage's slot at once (SHOULD, L301-L302).
  action processWelcome(d: int, w: Welcome, garbled: bool, rotate: bool): bool = {
    val k = s.kps.get(w.kp)
    val hadKey = s.held_keys.get(d).contains(k.key)
    val already = s.joins.exists(j => j.dev == d and j.g == w.g)
    val ok = s.signed_in.get(d) and not(garbled) and hadKey and not(already)
    val dropKey = ok and not(k.lr)
    val own = s.kps.get(k.key)
    val old = s.latest.get((d, own.slot_suite))
    val doRotate = ok and rotate and s.next_kp <= MaxKp
    val rec = honestKp(s.next_kp, d, s.primary.get(d), own.slot_suite, own.lr, PublishTarget,
      s.now, s.supports.get(d), s.boots.get(d))
    val kept = if (dropKey) s.held_keys.get(d).exclude(Set(k.key)) else s.held_keys.get(d)
    val keysAfter = if (doRotate) kept.union(Set(s.next_kp)) else kept
    val curAfter = if (doRotate) s.next_kp else old
    all {
      s.up.get(d), s.welcomes.contains(w), k.dev == d,
      s' = { ...s,
        held_keys: s.held_keys.set(d, keysAfter),
        kps: if (doRotate) s.kps.put(s.next_kp, rec) else s.kps,
        next_kp: if (doRotate) s.next_kp + 1 else s.next_kp,
        latest: s.latest.set((d, own.slot_suite), curAfter),
        repl_time: if (doRotate and old != 0) s.repl_time.set(old, s.now) else s.repl_time,
        consumed: if (ok) s.consumed.union(Set(k.key)) else s.consumed,
        joins: if (ok) s.joins.union(Set({
          dev: d, kp: w.kp, key: k.key, g: w.g, time: s.now, signed_in: s.signed_in.get(d) }))
          else s.joins,
        attempts: if (ok) s.attempts else s.attempts.union(Set({
          dev: d, kp: w.kp, key: k.key, g: w.g, time: s.now, garbled: garbled,
          signed_in: s.signed_in.get(d), had_key: hadKey, has_key: keysAfter.contains(k.key),
          cur_before: old, cur_after: curAfter }))
      }
    }
  }

  // An existing member processes an authenticated Add of publication i sent by
  // any member, honest or not (L242-L243). It applies the account-identity
  // proof receiver checks whatever it would itself have selected.
  action memberApply(g: int, i: int): bool = {
    val accept = s.kps.get(i).proof_ok
    all {
      s.kps.keys().contains(i),
      not(s.member_seen.exists(a => a.g == g and a.kp == i)),
      s' = { ...s,
        member_leaves:
          if (accept) s.member_leaves.setBy(g, ls => ls.union(Set(i))) else s.member_leaves,
        member_seen: s.member_seen.union(Set({ g: g, kp: i, time: s.now }))
      }
    }
  }

  action stepPublish = {
    nondet d = Devices.oneOf()
    nondet suite = Suites.oneOf()
    nondet lr = Set(true, false).oneOf()
    nondet span = HonestRanges.oneOf()
    publish(d, suite, lr, span)
  }
  action stepAdvPublish = {
    nondet slot = s.slot_creator.keys().oneOf()
    nondet slotSuite = Suites.oneOf()
    nondet suite = Suites.oneOf()
    nondet lr = Set(true, false).oneOf()
    nondet adv = Set(true, false).oneOf()
    nondet proofOk = Set(true, false).oneOf()
    nondet authorOk = Set(true, false).oneOf()
    nondet span = AdvRanges.oneOf()
    nondet when = Set("now", "future", "edge", "expired").oneOf()
    nondet age = Set(0, 2592000, 2592001).oneOf()
    advPublish(slot, slotSuite, suite, lr, adv, proofOk, authorOk, span, when, age)
  }
  action stepAdvRepublish = {
    nondet src = s.kps.keys().oneOf()
    advRepublish(src)
  }
  action stepRequestDelete = {
    nondet d = Devices.oneOf()
    nondet suite = Suites.oneOf()
    requestDelete(d, suite)
  }
  action stepAdvDelete = {
    nondet slot = s.slot_creator.keys().oneOf()
    nondet suite = Suites.oneOf()
    nondet ahead = Set(true, false).oneOf()
    advDelete(slot, suite, ahead)
  }
  action stepSignOut = {
    nondet d = Devices.oneOf()
    nondet wipe = Set(true, false).oneOf()
    nondet del = Set(true, false).oneOf()
    signOut(d, wipe, del)
  }
  action stepCapChange = {
    nondet d = Devices.oneOf()
    capChange(d)
  }
  action stepCrash = {
    nondet d = Devices.oneOf()
    crash(d)
  }
  action stepRestart = {
    nondet d = Devices.oneOf()
    restart(d)
  }
  action stepTick = {
    nondet dt = Ticks.oneOf()
    tick(dt)
  }
  action stepSelect = {
    nondet g = Groups.oneOf()
    nondet fetchedIds = s.kps.keys().powerset().oneOf()
    nondet held = s.dels.powerset().oneOf()
    nondet fSuite = Suites.oneOf()
    nondet fReq = Set(true, false).oneOf()
    nondet full = Set(true, false).oneOf()
    nondet fallback = Set(true, false).oneOf()
    selectAdd(g, fetchedIds, held, fSuite, fReq, full, fallback)
  }
  action stepProcessWelcome = {
    nondet d = Devices.oneOf()
    nondet w = s.welcomes.oneOf()
    nondet garbled = Set(true, false).oneOf()
    nondet rotate = Set(true, false).oneOf()
    processWelcome(d, w, garbled, rotate)
  }
  action stepMemberApply = {
    nondet g = Groups.oneOf()
    nondet i = s.kps.keys().oneOf()
    memberApply(g, i)
  }

  action step = any {
    stepPublish, stepAdvPublish, stepAdvRepublish, stepRequestDelete, stepAdvDelete,
    stepSignOut, stepCapChange, stepCrash, stepRestart, stepTick,
    stepSelect, stepProcessWelcome, stepMemberApply
  }
}
