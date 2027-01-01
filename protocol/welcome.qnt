// Marmot Welcome / joining state machine.
// Upstream: spec-source/protocol-core/joining.md (cited below as J Lnn), with
// foundation/key-packages.md (KP Lnn), features/ratchet-tree-reference.md
// (RTR Lnn) and foundation/errors.md (ERR Lnn) where joining.md refers to them.
//
// Actors: one joiner device (account OwnAccount) with two published local
// KeyPackages; one conforming inviter that commits Adds and sends Welcome
// deliveries; an adversary / faulty peer that injects arbitrary deliveries and
// re-wraps Welcome bytes it has seen under a new envelope (RTR L243-244).
// The network is a grow-only map of deliveries: any delivery can be withheld,
// processed in any order, and processed again (duplicate / replay).
//
// The joiner runs the receiving flow (J L84-118) as an ordered procedure:
//   recvBegin           unwrap + steps 1-3             (no mutation possible)
//   recvProcessMls      step 4: tree source, fetch, MLS Welcome processing
//   recvValidate        steps 5-9, then step 10 (durable store) when all pass
//   recvFinalize        steps 11-12: rotate, delete init_key
// with crash/restart between any two of them.
//
// Abstractions: cryptography is symbolic (a Welcome carries the verdict each
// MLS / Marmot check would reach); ReInit predecessor checks, device-pairing
// checks and v3 pin checks are single flags; clocks (KP grace period, RTR
// available_until) are replaced by nondeterministic choice; steps 13-14
// (catch-up, SHOULD self-update, J L117-118, L138-139) are out of scope.
module welcome {
  // ---------------------------------------------------------------- domains
  pure val OwnAccount = 1
  pure val AdminAccount = 2
  pure val MemberAccount = 3
  // Local KeyPackages of this device; 2 is a last-resort package (KP L302-304).
  pure val LocalKps = Set(1, 2)
  pure val LastResortKps = Set(2)
  // KeyPackage of another device of the joiner's own account (J L74-77).
  pure val SiblingKp = 3
  // KeyPackage of some other account.
  pure val ForeignKp = 4
  // KeyPackages advertising marmot.feature.ratchet_tree_reference.v1 (J L44-45).
  pure val RefAdvertisingKps = Set(1, 3)
  pure val GroupIds = Set(1, 2)
  pure val MaxDeliveries = 4
  pure val MaxCommits = 2
  pure val MaxCrashes = 1

  // One KeyPackage per logical device per Commit (KP L232-235): the joiner
  // device contributes 1 or 2, the sibling device contributes 3.
  pure val AddChoices: Set[Set[int]] = Set(Set(1), Set(2), Set(1, 3), Set(2, 3))

  // ------------------------------------------------------------------ types
  // What the MLS Welcome bytes determine. Two deliveries carry "the same
  // Welcome" (J L188-189) exactly when these records are equal.
  type Welcome = {
    wid: int,
    group: int,             // MLS group id of the resulting state
    inline_tree: bool,      // GroupInfo includes the ratchet_tree extension
    entries: Set[int],      // KeyPackages with an EncryptedGroupSecrets entry
    mls_ok: bool,           // MLS accepts the Welcome given the right tree
    proofs_ok: bool,        // step 5: member identity / account proofs
    author_leaf_ok: bool,   // step 6: GroupInfo signer is a member leaf
    author_id_ok: bool,     // step 6: author's Marmot account identity valid
    state_ok: bool,         // step 7: Marmot group state, required components
    caps_ok: bool,          // J L223: client supports every required capability
    feature_ok: bool,       // J L120-123: checks a feature adds before joining
    author: int,            // account of the Welcome author
    author_admin: bool,     // author is an active admin in the resulting state
    requires_ad: bool,      // resulting state requires account-devices.v1
    pin_needed: bool,       // v3 pin checks hold this external Welcome (J L111-113)
    reinit: bool            // ReInit Welcome using resumption_psk_secret
  }

  // One Welcome delivery: transport envelope plus the Welcome it carries.
  type Delivery = {
    did: int,
    commit: int,            // ghost: inviter Commit that produced it, 0 = adversary
    unwrap_ok: bool,        // transport unwrapping succeeds
    to_account: int,        // account the delivery is addressed to
    named_kp: int,          // the one consumed KeyPackage it names (J L62-63)
    is_welcome: bool,       // content decodes as MLSMessage / mls_welcome
    has_ref: bool,          // delivery carries a ratchet tree reference
    ref_bytes_ok: bool,     // bytes matching the reference hash decrypt/decode
                            // and MLS accepts the tree they carry
    hint_group: int,        // group id suggested by envelope metadata
    w: Welcome
  }

  type Kp = { init_key: bool, consumed: bool, rotated: bool }
  // joins / discards are ghost counters of step-10 stores and explicit discards.
  type Group = { present: bool, via: int, joins: int, discards: int }

  // Everything that survives a restart and that J L123-130 protects.
  type Durable = {
    kp: int -> Kp,
    groups: int -> Group,
    psk: bool,              // retained resumption_psk_secret
    pending: Set[int]       // consumed KeyPackages awaiting steps 11-12
  }

  type Commit = {
    exists: bool, group: int, adds: Set[int], use_ref: bool, founding: bool,
    published: bool, single: bool, fanout_done: bool
  }

  // In-memory state of the receiving-flow procedure. `before` is a ghost copy
  // of the durable state when the attempt began.
  type Proc = { stage: str, d: Delivery, before: Durable, fetch: str, early: bool }

  // Ghost record of the most recently finished attempt (any ending other than
  // reaching the next stage): environment facts (fetch, early), the durable
  // state before and after, and what the client kept / marked.
  type Last = {
    valid: bool, d: Delivery, reason: str, category: str, fetch: str,
    early: bool, tentative: bool, before: Durable, after: Durable,
    kept: bool, marked: bool
  }

  // A remembered refusal of a whole Welcome, caused by delivery `by`.
  type Block = { wid: int, by: int }

  type St = {
    // environment
    net: int -> Delivery,
    next_did: int,
    commits: int -> Commit,
    next_commit: int,
    crashes: int,
    // joiner, durable
    dur: Durable,
    held: Set[int],         // deliveries kept while their tree is unavailable
    pin_held: Set[int],     // deliveries held for pin confirmation
    pins_ok: Set[int],      // Welcomes whose pins the user confirmed
    // joiner, volatile (lost on crash)
    done: Set[int],         // per-delivery terminal markers
    blocks: Set[Block],     // per-Welcome refusals
    staged: Set[int],       // KeyPackage consumption staged by MLS processing
    proc: Proc,
    // ghost
    skipped: Set[int],      // deliveries not processed because of a block
    declined: Set[int],     // Welcomes the user declined
    last: Last
  }

  var s: St

  // -------------------------------------------------------------- constants
  pure val NoWelcome: Welcome = {
    wid: 0, group: 1, inline_tree: true, entries: Set(), mls_ok: false,
    proofs_ok: false, author_leaf_ok: false, author_id_ok: false, state_ok: false,
    caps_ok: false, feature_ok: false, author: 0, author_admin: false,
    requires_ad: false, pin_needed: false, reinit: false
  }
  pure val NoDelivery: Delivery = {
    did: 0, commit: 0, unwrap_ok: false, to_account: 0, named_kp: 0,
    is_welcome: false, has_ref: false, ref_bytes_ok: false, hint_group: 1,
    w: NoWelcome
  }
  pure val NoCommit: Commit = {
    exists: false, group: 1, adds: Set(), use_ref: false, founding: false,
    published: false, single: true, fanout_done: false
  }
  pure val NoGroup: Group = { present: false, via: 0, joins: 0, discards: 0 }
  pure val FreshKp: Kp = { init_key: true, consumed: false, rotated: false }

  pure def initDurable(preJoined: bool): Durable = {
    kp: Map(1 -> FreshKp, 2 -> FreshKp),
    groups: Map(
      1 -> (if (preJoined) { present: true, via: 0, joins: 1, discards: 0 } else NoGroup),
      2 -> NoGroup),
    psk: true,
    pending: Set()
  }

  // ------------------------------------------------------- inviter (honest)
  // J L19-20 (wait for the Commit publish obligation), L23-33 (founding
  // exception), L44-45 (tree source), L62-66 (one delivery per added
  // KeyPackage), L68-69 (entries), L185-186 (MAY retry / choose another).

  pure def makeCommit(st: St, g: int, adds: Set[int], wantRef: bool, founding: bool,
                      wantSingle: bool): St = {
    // J L44-45: MUST use the inline source unless every added KeyPackage
    // advertises the reference feature; when all do it MAY use a reference.
    val useRef = wantRef and adds.subseteq(RefAdvertisingKps)
    // J L68-69: one entry per delivery is SHOULD, and MUST with a reference.
    val single = wantSingle or useRef
    if (st.next_commit > MaxCommits) st
    else {
      ...st,
      commits: st.commits.set(st.next_commit, {
        exists: true, group: g, adds: adds, use_ref: useRef, founding: founding,
        published: false, single: single, fanout_done: false
      }),
      next_commit: st.next_commit + 1
    }
  }

  pure def honestDelivery(did: int, cid: int, c: Commit, k: int): Delivery = {
    did: did, commit: cid, unwrap_ok: true, to_account: OwnAccount, named_kp: k,
    is_welcome: true, has_ref: c.use_ref, ref_bytes_ok: true, hint_group: c.group,
    w: {
      wid: if (c.single) 10 * cid + k else 10 * cid,
      group: c.group, inline_tree: not(c.use_ref),
      entries: if (c.single) Set(k) else c.adds,
      mls_ok: true, proofs_ok: true, author_leaf_ok: true, author_id_ok: true,
      state_ok: true, caps_ok: true, feature_ok: true, author: AdminAccount,
      author_admin: true, requires_ad: false, pin_needed: false, reinit: false
    }
  }

  // The inviter considers sending the delivery for added KeyPackage k. A
  // conforming inviter does nothing until the Commit publish obligation has
  // succeeded, except for a founding Commit (J L19-20, L23-33). Sending again
  // is a retry (J L185-186, MAY).
  pure def sendWelcome(st: St, cid: int, k: int): St = {
    val c = st.commits.get(cid)
    if (c.exists and c.adds.contains(k) and st.next_did <= MaxDeliveries and
        (c.founding or c.published))
      { ...st,
        net: st.net.put(st.next_did, honestDelivery(st.next_did, cid, c, k)),
        next_did: st.next_did + 1 }
    else st
  }

  pure def deliveredTo(st: St, cid: int, k: int): bool =
    st.net.keys().exists(i => st.net.get(i).commit == cid and st.net.get(i).named_kp == k)

  // The inviter closes the Welcome fan-out of a Commit only once it has made
  // one delivery for each added KeyPackage (J L63-66).
  pure def closeFanout(st: St, cid: int): St = {
    val c = st.commits.get(cid)
    if (c.exists and c.adds.forall(k => deliveredTo(st, cid, k)))
      { ...st, commits: st.commits.set(cid, { ...c, fanout_done: true }) }
    else st
  }

  // ------------------------------------------------------------- adversary
  pure val Defects = Set(
    "none", "unwrap", "other_account", "sibling_kp", "foreign_kp", "not_welcome",
    "both_sources", "no_source", "ref_multi", "ref_bytes", "mls", "no_entry",
    "proofs", "author_leaf", "author_id", "state", "caps", "feature",
    "not_admin", "own_no_ad")

  // A delivery built by the adversary: well formed except for one defect.
  // Without a defect it is a Welcome the joiner may accept; its author is an
  // admin of the (possibly forked) group it describes, or the joiner's own
  // account in a group requiring account-devices.v1 (J L153-159).
  pure def advDelivery(did: int, defect: str, g: int, k: int, useRef: bool, multi: bool,
                       authorOwn: bool, pin: bool, reinit: bool, hint: int): Delivery = {
    val named =
      if (defect == "sibling_kp") SiblingKp
      else if (defect == "foreign_kp") ForeignKp
      else k
    val hasRef =
      if (defect == "both_sources" or defect == "ref_multi" or defect == "ref_bytes") true
      else if (defect == "no_source") false
      else useRef
    val inline =
      if (defect == "both_sources") true
      else if (defect == "no_source" or defect == "ref_multi" or defect == "ref_bytes") false
      else not(useRef)
    val entries =
      if (defect == "no_entry") Set(SiblingKp)
      else if (defect == "ref_multi" or (multi and not(hasRef))) Set(named, SiblingKp)
      else Set(named)
    val ownAuthor = defect == "own_no_ad" or (authorOwn and defect != "not_admin")
    {
      did: did, commit: 0,
      unwrap_ok: defect != "unwrap",
      to_account: if (defect == "other_account") AdminAccount else OwnAccount,
      named_kp: named,
      is_welcome: defect != "not_welcome",
      has_ref: hasRef,
      ref_bytes_ok: defect != "ref_bytes",
      hint_group: hint,
      w: {
        wid: 100 + did, group: g, inline_tree: inline, entries: entries,
        mls_ok: defect != "mls",
        proofs_ok: defect != "proofs",
        author_leaf_ok: defect != "author_leaf",
        author_id_ok: defect != "author_id",
        state_ok: defect != "state",
        caps_ok: defect != "caps",
        feature_ok: defect != "feature",
        author:
          if (defect == "not_admin") MemberAccount
          else if (ownAuthor) OwnAccount
          else AdminAccount,
        author_admin: not(ownAuthor) and defect != "not_admin",
        requires_ad: ownAuthor and defect != "own_no_ad",
        pin_needed: pin, reinit: reinit
      }
    }
  }

  // ------------------------------------------------------ joiner: procedure

  // ERR L11-21: a rejected input SHOULD map to a shared category. Only the
  // mappings errors.md states literally are recorded; the rest stay unspecified.
  pure def categoryOf(reason: str): str =
    if (reason == "") "none"
    else if (reason == "not_addressed" or reason == "kp_not_local") "wrong_recipient"
    else if (reason == "not_welcome") "invalid_encoding"
    else if (reason == "unsupported") "unsupported_required_feature"
    else if (reason == "authorization_failed") "authorization_failed"
    else "unspecified"

  // Ends the current attempt without joining. Nothing durable is written: the
  // tentative operation keeps its effects in `staged` until step 10.
  //   kind "refused": this delivery is refused (J L196-223)
  //   kind "skipped": not processed, its Welcome is already refused (J L188-189)
  //   kind "held":    tree unavailable, delivery kept for retry (J L132-134)
  //   kind "pin":     held for pin confirmation (J L183-185)
  pure def endAttempt(st: St, d: Delivery, reason: str, kind: str, block: bool): St = {
    val tentative = st.proc.stage != "idle" and st.proc.stage != "stored"
    val done2 =
      if (kind == "refused" or kind == "skipped") st.done.union(Set(d.did)) else st.done
    val held2 =
      if (kind == "held") st.held.union(Set(d.did)) else st.held.exclude(Set(d.did))
    val pin2 =
      if (kind == "pin") st.pin_held.union(Set(d.did)) else st.pin_held.exclude(Set(d.did))
    { ...st,
      done: done2,
      held: held2,
      pin_held: pin2,
      blocks: if (block) st.blocks.union(Set({ wid: d.w.wid, by: d.did })) else st.blocks,
      skipped: if (kind == "skipped") st.skipped.union(Set(d.did)) else st.skipped,
      staged: Set(), // rollback of staged KeyPackage consumption (J L125-127)
      proc: { ...st.proc, stage: if (tentative) "idle" else st.proc.stage },
      last: {
        valid: true, d: d, reason: reason, category: categoryOf(reason),
        fetch: if (tentative) st.proc.fetch else "none",
        early: tentative and st.proc.early,
        tentative: tentative,
        before: if (tentative) st.proc.before else st.dur,
        after: st.dur,
        kept: held2.contains(d.did),
        marked: done2.contains(d.did)
      } }
  }

  // Unwrap and steps 1-3 (J L86-88, L198-201). None of these can touch state.
  pure def admitReason(d: Delivery): str =
    if (not(d.unwrap_ok)) "unwrap"
    else if (d.to_account != OwnAccount) "not_addressed"
    else if (not(LocalKps.contains(d.named_kp))) "kp_not_local"
    else if (not(d.is_welcome)) "not_welcome"
    else ""

  pure def begin(st: St, d: Delivery): St = {
    val reason = admitReason(d)
    // A refusal here depends on the delivery, never on the Welcome alone, so
    // it is remembered per delivery only (J L74-77, L188-191).
    if (reason != "") endAttempt(st, d, reason, "refused", false)
    else if (st.blocks.exists(b => b.wid == d.w.wid))
      endAttempt(st, d, "welcome_refused", "skipped", false)
    else
      { ...st, proc: { stage: "admitted", d: d, before: st.dur, fetch: "none", early: false } }
  }

  pure def kpUsable(st: St, k: int): bool =
    LocalKps.contains(k) and st.dur.kp.get(k).init_key and not(st.staged.contains(k))

  // Step 4 after the tree is in hand (J L89-97, L200-206).
  pure def mlsReason(st: St, d: Delivery): str =
    if (not(kpUsable(st, d.named_kp))) "kp_material"
    else if (d.w.reinit and not(st.dur.psk)) "reinit_state"
    else if (not(d.w.entries.contains(d.named_kp))) "no_entry"
    else if (d.w.inline_tree == d.has_ref) "tree_source"
    else if (d.has_ref and not(d.ref_bytes_ok)) "ref_invalid"
    else if (not(d.w.mls_ok)) "mls"
    else ""

  // Step 4. `served`: some locator served the referenced tree. `early`: this
  // MLS implementation consumes KeyPackage material before exposing the group
  // (J L125-127). `remember`: the client chooses to remember a refusal for the
  // whole Welcome where that is permitted (J L188-191).
  pure def processMls(st: St, served: bool, early: bool, remember: bool): St = {
    val d = st.proc.d
    // J L202-203, RTR L252: a reference with more than one entry.
    if (d.has_ref and d.w.entries.size() != 1)
      endAttempt(st, d, "ref_multi_entry", "refused", false)
    else {
      val fetch = if (not(d.has_ref)) "none" else if (served) "served" else "unserved"
      val st1 = { ...st, proc: { ...st.proc, fetch: fetch } }
      // J L132-134, RTR L248-250: an unserved tree is not a rejection.
      if (fetch == "unserved") endAttempt(st1, d, "", "held", false)
      else {
        val reason = mlsReason(st1, d)
        val decrypted = reason == "" or reason == "tree_source" or reason == "ref_invalid" or
          reason == "mls"
        val st2 = { ...st1, proc: { ...st1.proc, early: early and decrypted } }
        if (reason != "")
          // J L134-136, RTR L251-255: with a reference, a tree MLS does not
          // accept and a bad GroupInfo look alike; that refusal is the
          // delivery's only. With the inline tree it follows from the Welcome.
          endAttempt(st2, d, reason, "refused", remember and reason == "mls" and not(d.has_ref))
        else
          { ...st2,
            staged: if (early) Set(d.named_kp) else Set(),
            proc: { ...st2.proc, stage: "processed" } }
      }
    }
  }

  // J L104-108: the author may add in the resulting state.
  pure def authorMayAdd(w: Welcome): bool =
    w.author_admin or (w.author == OwnAccount and w.requires_ad)

  // Steps 5-9 (J L98-113, L207-223), first failing check.
  pure def validateReason(st: St, w: Welcome): str =
    if (not(w.proofs_ok)) "proofs"
    else if (not(w.author_leaf_ok)) "author_unidentified"
    else if (not(w.author_id_ok)) "author_identity"
    else if (not(w.state_ok)) "state"
    else if (not(w.caps_ok)) "unsupported"
    else if (not(authorMayAdd(w))) "authorization_failed"
    else if (not(w.feature_ok)) "feature_check"
    else if (st.dur.groups.get(w.group).present) "group_id_retained"
    else ""

  // Refusals that follow from the Welcome message alone (J L189-191). The
  // others depend on local state that can change or on the delivery.
  pure val WelcomeAloneReasons = Set("proofs", "author_unidentified", "author_identity", "state", "authorization_failed")

  // Step 10 (J L114, L127-130): the first durable write of the procedure.
  pure def store(st: St): St = {
    val d = st.proc.d
    val g = d.w.group
    val k = d.named_kp
    val old = st.dur.groups.get(g)
    val dur2 = {
      kp: st.dur.kp.setBy(k, r => { ...r, consumed: true }),
      groups: st.dur.groups.set(g, {
        present: true, via: d.did, joins: old.joins + 1, discards: old.discards }),
      psk: st.dur.psk and not(d.w.reinit),
      pending: st.dur.pending.union(Set(k))
    }
    { ...st,
      dur: dur2,
      staged: Set(),
      done: st.done.union(Set(d.did)),
      held: st.held.exclude(Set(d.did)),
      pin_held: st.pin_held.exclude(Set(d.did)),
      proc: { ...st.proc, stage: "stored" },
      last: {
        valid: true, d: d, reason: "", category: "none", fetch: st.proc.fetch,
        early: st.proc.early, tentative: true, before: st.proc.before, after: dur2,
        kept: false, marked: true
      } }
  }

  // Steps 5-9 and, when every check succeeds, step 10. `present`: the client
  // shows the author identity to the user (J L165-166, SHOULD). `decline`: the
  // user declines the invitation after seeing it (J L192-194).
  pure def validate(st: St, present: bool, decline: bool, remember: bool): St = {
    val d = st.proc.d
    val reason = validateReason(st, d.w)
    if (reason != "")
      endAttempt(st, d, reason, "refused", remember and WelcomeAloneReasons.contains(reason))
    else if (present and decline)
      endAttempt({ ...st, declined: st.declined.union(Set(d.w.wid)) }, d, "user_declined",
        "refused", remember)
    else if (d.w.pin_needed and not(st.pins_ok.contains(d.w.wid)))
      endAttempt(st, d, "", "pin", false)
    else store(st)
  }

  // Steps 11-12 (J L115-116; KP L299-309). A replacement publication is
  // SHOULD; a last-resort package MAY keep its init_key for the grace period.
  pure def finalize(st: St, k: int, keep: bool, rotate: bool): St = {
    ...st,
    dur: { ...st.dur,
      kp: st.dur.kp.setBy(k, r => {
        ...r,
        init_key: r.init_key and LastResortKps.contains(k) and keep,
        rotated: r.rotated or rotate }),
      pending: st.dur.pending.exclude(Set(k)) },
    proc: { ...st.proc, stage: "idle" }
  }

  // Crash and restart: durable state survives, everything in memory is lost.
  pure def crashed(st: St): St = {
    val mid = st.proc.stage == "admitted" or st.proc.stage == "processed"
    { ...st,
      crashes: st.crashes + 1,
      done: Set(),
      blocks: Set(),
      staged: Set(),
      proc: { ...st.proc, stage: "idle" },
      last:
        if (mid) {
          valid: true, d: st.proc.d, reason: "crash", category: "none",
          fetch: st.proc.fetch, early: st.proc.early, tentative: true,
          before: st.proc.before, after: st.dur,
          kept: st.held.contains(st.proc.d.did), marked: false
        } else st.last }
  }

  // ---------------------------------------------------------------- actions
  action initWith(preJoined: bool): bool = all {
    s' = {
      net: Map(), next_did: 1,
      commits: Map(1 -> NoCommit, 2 -> NoCommit), next_commit: 1,
      crashes: 0,
      dur: initDurable(preJoined),
      held: Set(), pin_held: Set(), pins_ok: Set(),
      done: Set(), blocks: Set(), staged: Set(),
      proc: { stage: "idle", d: NoDelivery, before: initDurable(preJoined), fetch: "none",
              early: false },
      skipped: Set(), declined: Set(),
      last: {
        valid: false, d: NoDelivery, reason: "", category: "none", fetch: "none",
        early: false, tentative: false, before: initDurable(preJoined),
        after: initDurable(preJoined), kept: false, marked: false
      }
    }
  }

  // The joiner may already retain group 1 from an earlier join.
  action init = {
    nondet preJoined = Set(true, false).oneOf()
    initWith(preJoined)
  }

  action inviterCommitWith(g: int, adds: Set[int], wantRef: bool, founding: bool,
                           wantSingle: bool): bool = all {
    s' = makeCommit(s, g, adds, wantRef, founding, wantSingle)
  }

  // The transport confirms the Commit publish obligation (may never happen).
  action inviterCommitPublishedWith(cid: int): bool = all {
    s.commits.get(cid).exists,
    not(s.commits.get(cid).founding),
    s' = { ...s, commits: s.commits.setBy(cid, c => { ...c, published: true }) }
  }

  action inviterSendWelcomeWith(cid: int, k: int): bool = all {
    s' = sendWelcome(s, cid, k)
  }

  action inviterFanoutDoneWith(cid: int): bool = all {
    s' = closeFanout(s, cid)
  }

  action advInjectWith(defect: str, g: int, k: int, useRef: bool, multi: bool,
                       authorOwn: bool, pin: bool, reinit: bool, hint: int): bool = all {
    s.next_did <= MaxDeliveries,
    s' = { ...s,
      net: s.net.put(s.next_did,
        advDelivery(s.next_did, defect, g, k, useRef, multi, authorOwn, pin, reinit, hint)),
      next_did: s.next_did + 1 }
  }

  // Anyone holding Welcome bytes can carry them in another delivery, under
  // another reference and naming another KeyPackage (RTR L243-244).
  action advRewrapWith(src: int, k: int, hasRef: bool, refBytesOk: bool, hint: int): bool = all {
    s.next_did <= MaxDeliveries,
    s.net.keys().contains(src),
    s' = { ...s,
      net: s.net.put(s.next_did, {
        ...s.net.get(src), did: s.next_did, commit: 0, named_kp: k, has_ref: hasRef,
        ref_bytes_ok: refBytesOk, hint_group: hint }),
      next_did: s.next_did + 1 }
  }

  // A delivery arrives (first time, again, or as a retry of a held one). The
  // client may start on it while steps 11-12 of an earlier join are pending.
  action recvBeginWith(id: int): bool = all {
    s.proc.stage == "idle" or s.proc.stage == "stored",
    s.net.keys().contains(id),
    not(s.done.contains(id)),
    s' = begin(s, s.net.get(id))
  }

  action recvProcessMlsWith(served: bool, early: bool, remember: bool): bool = all {
    s.proc.stage == "admitted",
    s' = processMls(s, served, early, remember)
  }

  action recvValidateWith(present: bool, decline: bool, remember: bool): bool = all {
    s.proc.stage == "processed",
    s' = validate(s, present, decline, remember)
  }

  action recvFinalizeWith(k: int, keep: bool, rotate: bool): bool = all {
    s.proc.stage == "idle" or s.proc.stage == "stored",
    s.dur.pending.contains(k),
    s' = finalize(s, k, keep, rotate)
  }

  action crash = all {
    s.crashes < MaxCrashes,
    s' = crashed(s)
  }

  // J L147-149: to rejoin, the client first explicitly discards the retained
  // active cryptographic state.
  action discardGroupWith(g: int): bool = all {
    s.proc.stage == "idle" or s.proc.stage == "stored",
    s.dur.groups.get(g).present,
    s' = { ...s, dur: { ...s.dur,
      groups: s.dur.groups.setBy(g, r => { ...r, present: false, discards: r.discards + 1 }) } }
  }

  // RTR L248-250: after available_until the held delivery is discarded
  // without a validity claim.
  action expireHeldWith(id: int): bool = all {
    s.held.contains(id),
    s.proc.stage == "idle" or s.proc.stage == "stored",
    s' = { ...s, held: s.held.exclude(Set(id)) }
  }

  // The user confirms the pins a held Welcome needs (J L183-185).
  action confirmPinWith(id: int): bool = all {
    s.pin_held.contains(id),
    s' = { ...s,
      pins_ok: s.pins_ok.union(Set(s.net.get(id).w.wid)),
      pin_held: s.pin_held.exclude(Set(id)) }
  }

  // The wrappers below pick the open parameters. Guards that do not depend on
  // a pick come first so that a disabled action is not searched pick by pick.
  action inviterCommit = all {
    s.next_commit <= MaxCommits,
    inviterCommitPick
  }
  action inviterCommitPick = {
    nondet g = GroupIds.oneOf()
    nondet adds = AddChoices.oneOf()
    nondet wantRef = Set(true, false).oneOf()
    nondet founding = Set(true, false).oneOf()
    nondet wantSingle = Set(true, false).oneOf()
    inviterCommitWith(g, adds, wantRef, founding, wantSingle)
  }
  action inviterCommitPublished = {
    nondet cid = 1.to(MaxCommits).oneOf()
    all { not(s.commits.get(cid).published), inviterCommitPublishedWith(cid) }
  }
  action inviterSendWelcome = all {
    s.next_did <= MaxDeliveries,
    s.next_commit > 1,
    inviterSendWelcomePick
  }
  action inviterSendWelcomePick = {
    nondet cid = 1.to(MaxCommits).oneOf()
    nondet k = Set(1, 2, 3).oneOf()
    inviterSendWelcomeWith(cid, k)
  }
  action inviterFanoutDone = {
    nondet cid = 1.to(MaxCommits).oneOf()
    all {
      s.commits.get(cid).exists,
      not(s.commits.get(cid).fanout_done),
      inviterFanoutDoneWith(cid)
    }
  }
  action advInject = all {
    s.next_did <= MaxDeliveries,
    advInjectPick
  }
  action advInjectPick = {
    nondet clean = Set(true, false).oneOf()
    nondet defect = Defects.oneOf()
    nondet g = GroupIds.oneOf()
    nondet k = LocalKps.oneOf()
    nondet useRef = Set(true, false).oneOf()
    nondet multi = Set(true, false).oneOf()
    nondet authorOwn = Set(true, false).oneOf()
    nondet pin = Set(true, false).oneOf()
    nondet reinit = Set(true, false).oneOf()
    nondet hint = GroupIds.oneOf()
    advInjectWith(if (clean) "none" else defect, g, k, useRef, multi, authorOwn, pin, reinit, hint)
  }
  action advRewrap = all {
    s.next_did <= MaxDeliveries,
    s.next_did > 1,
    advRewrapPick
  }
  action advRewrapPick = {
    nondet src = 1.to(MaxDeliveries).oneOf()
    nondet k = Set(1, 2, 3).oneOf()
    nondet hasRef = Set(true, false).oneOf()
    nondet refBytesOk = Set(true, false).oneOf()
    nondet hint = GroupIds.oneOf()
    advRewrapWith(src, k, hasRef, refBytesOk, hint)
  }
  action recvBegin = all {
    s.proc.stage == "idle" or s.proc.stage == "stored",
    recvBeginPick
  }
  action recvBeginPick = {
    nondet id = 1.to(MaxDeliveries).oneOf()
    recvBeginWith(id)
  }
  action recvProcessMls = all {
    s.proc.stage == "admitted",
    recvProcessMlsPick
  }
  action recvProcessMlsPick = {
    nondet served = Set(true, false).oneOf()
    nondet early = Set(true, false).oneOf()
    nondet remember = Set(true, false).oneOf()
    recvProcessMlsWith(served, early, remember)
  }
  action recvValidate = all {
    s.proc.stage == "processed",
    recvValidatePick
  }
  action recvValidatePick = {
    nondet present = Set(true, false).oneOf()
    nondet decline = Set(true, false).oneOf()
    nondet remember = Set(true, false).oneOf()
    recvValidateWith(present, decline, remember)
  }
  action recvFinalize = all {
    s.dur.pending != Set(),
    recvFinalizePick
  }
  action recvFinalizePick = {
    nondet k = LocalKps.oneOf()
    nondet keep = Set(true, false).oneOf()
    nondet rotate = Set(true, false).oneOf()
    recvFinalizeWith(k, keep, rotate)
  }
  action discardGroup = {
    nondet g = GroupIds.oneOf()
    discardGroupWith(g)
  }
  action expireHeld = all {
    s.held != Set(),
    expireHeldPick
  }
  action expireHeldPick = {
    nondet id = 1.to(MaxDeliveries).oneOf()
    expireHeldWith(id)
  }
  action confirmPin = all {
    s.pin_held != Set(),
    confirmPinPick
  }
  action confirmPinPick = {
    nondet id = 1.to(MaxDeliveries).oneOf()
    confirmPinWith(id)
  }

  action step = any {
    inviterCommit, inviterCommitPublished, inviterSendWelcome, inviterFanoutDone,
    advInject, advRewrap,
    recvBegin, recvProcessMls, recvValidate, recvFinalize,
    crash, discardGroup, expireHeld, confirmPin
  }
}
