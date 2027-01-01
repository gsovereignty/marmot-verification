// Marmot durability and restart: one client process holding two retained groups,
// with a durable store that survives a crash and volatile state that does not.
// Upstream: protocol-core/durability.md (all line numbers below refer to it unless
// another file is named) and protocol-core/publish-lifecycle.md L35-43, L104-111.
//
// Group A exercises the local publish pipeline (durability.md L71-97, L119-124,
// L148-154): prepare -> persist obligation -> mark attempt -> publish -> ack ->
// apply. Every arrow is a separate durable write or external effect, and the
// process can crash between any two of them.
//
// Group B exercises inbound convergence and application effects (L60-65,
// L99-117, L156-179, L181-222): admit -> freeze batch -> write selected tip ->
// write dispositions, then emit / acknowledge / re-expose effects.
//
// Fields are grouped by what a crash does to them:
//   a_*, b_*   durable: survive `crash` unchanged;
//   va_*, vb_* volatile: reset by `crash`, recomputed by `restart` from durable
//              state only (`recovered`);
//   g_*, ref_* ghost history for properties. No client guard reads them, except
//              nonce freshness (`g_prepared`), transport truthfulness
//              (`g_accepted`) and the application's own memory (`g_appVol`).
//
// Client actions are total: a request the client must refuse leaves the state
// unchanged. Environment and fault actions are guarded.
//
// Abstractions: commits and inputs are small integers; branch selection is the
// deterministic stand-in "lowest id wins" for convergence.md; a publish failure
// report, retained-history horizons, ReInit/disband atomic transitions (L127-146)
// and resuming a durably frozen batch (L106, a MAY) are not modelled.
module durability {
  import types.* from "./types"

  type Proj = {
    a_epoch: int, a_tip: int, a_life: int,
    b_tip: int, b_done: Set[int], b_known: Set[int], b_life: int
  }
  type Freeze = {
    batch: Set[int], admitted: Set[int], done: Set[int], lost: Set[int], precrash: Set[int]
  }
  type Apply = { batch: Set[int], missing: Set[int] }
  type PendingState = { nonce: int, epoch: int }
  type Snap = { epoch: int, tip: int, pubs: int, life: int }
  type Complete = { tip: int, done: Set[int] }

  type DState = {
    up: bool,

    // ---- group A, durable ----
    a_epoch: int,        // canonical state: epoch
    a_tip: int,          // canonical state: commit that produced it (0 = genesis)
    a_pending: int,      // pending-state record: nonce of the prepared Commit (0 = none)
    a_prior: int,        // prior canonical epoch stored with the pending state
    a_oblig: int,        // publish-obligation record: exact bytes, scope, prior state (0 = none)
    a_attempt: bool,     // "an external publish attempt might have occurred" (L35)
    a_ack: bool,         // "the required acknowledgement is known to have succeeded" (L36)
    a_unavail: bool,     // the pending state cannot be read right now (temporary, L67-69)
    // ---- group A, volatile ----
    va_life: int,        // exposed lifecycle

    // ---- group B, durable ----
    b_bytes: Set[int],   // exact bytes of admitted inputs
    b_known: Set[int],   // identity/disposition records of admitted inputs (L29-33)
    b_tip: int,          // physical canonical tip
    b_done: Set[int],    // inputs already accounted for by a completed application
    b_journal: Set[int], // batch of a selected-branch application in progress
    b_jprior: int,       // tip before that application
    b_observed: Set[int],// effect identities with a recoverable application acknowledgement (L210)
    b_recorded: Set[int],// effect identities the client recorded as emitted (L216-217)
    b_unrec: bool,       // durable Unrecoverable gate (L37-38)
    // ---- group B, volatile ----
    vb_tip: int,         // exposed canonical tip
    vb_done: Set[int],   // exposed terminal dispositions
    vb_known: Set[int],  // exposed admitted inputs
    vb_life: int,        // exposed gate: Stable or Unrecoverable
    vb_window: Set[int], // inputs seen in this process lifetime (volatile pass membership)
    vb_batch: Set[int],  // frozen batch not yet written
    vb_handled: Set[int],// effects emitted or suppressed in this lifetime
    vb_emitted: Set[int],// effects emitted in this lifetime
    vb_reexposed: bool,  // current projection was re-exposed to the application (L211-215)

    // ---- ghost history ----
    g_prepared: Set[int],
    g_pendings: Set[PendingState],
    g_published: Set[int],   // nonces whose bytes became externally observable
    g_pubCount: int,
    g_accepted: Set[int],    // nonces an endpoint accepted
    g_acked: Set[int],       // nonces whose acknowledgement reached the client
    g_appliedA: Set[int],
    g_reappliedA: Set[int],
    g_lostA: bool,
    g_snap: Snap,
    g_admitted: Set[int],
    g_proc2: Set[int],       // inputs processed as new more than once
    g_dups: Set[int],        // duplicates seen after a restart
    ref_tip: int,            // reference client that never crashes
    ref_done: Set[int],
    g_frozen: Set[Set[int]],
    g_freezes: Set[Freeze],
    g_applies: Set[Apply],
    g_resolved: Set[Set[int]],
    g_completeB: Set[Complete],
    g_lostB: Set[int],
    g_repaired: Set[int],
    g_everUnrecB: bool,
    g_precrash: Set[int],
    g_crashMid: bool,
    g_restarts: int,
    g_pre: Proj,
    g_post: Proj,
    g_cmp: bool,
    g_faultDown: bool,
    g_appVol: Set[int],      // effects the application holds in memory
    g_appDur: Set[int],      // effects the application acknowledged durably
    g_emitted: Set[int],
    g_reemitted: Set[int]
  }

  var s: DState

  pure val Nonces = Set(10, 11)
  pure val Inputs = Set(1, 2)

  pure def lowest(xs: Set[int]): int =
    if (xs.contains(1)) 1 else if (xs.contains(2)) 2 else 0

  // Deterministic selection (stand-in for convergence.md): the lowest id among
  // the batch and the current tip wins, whatever the pass partitioning.
  pure def winner(tip: int, batch: Set[int]): int =
    lowest(if (tip == 0) batch else batch.union(Set(tip)))

  pure def pendingIds(st: DState): Set[int] = st.b_known.exclude(st.b_done)
  pure def missingIds(st: DState): Set[int] = pendingIds(st).exclude(st.b_bytes)

  // L29-33: an input is a duplicate when its durable identity record exists.
  pure def isKnown(st: DState, i: int): bool =
    st.b_known.contains(i)

  // L103-105: a pass takes every still-eligible retained input, from durable
  // state; volatile pass membership (vb_window) must not decide it.
  pure def frozenBatch(st: DState): Set[int] =
    pendingIds(st).intersect(st.b_bytes)

  // L67-69, L115-117, L167-168: no pass while selection-relevant material is missing.
  pure def canFreeze(st: DState): bool =
    st.up and st.vb_life == Stable and
    st.b_journal.size() == 0 and st.vb_batch.size() == 0

  // L90-91: obligation, prior state and pending state are durable before bytes
  // can become observable. L35: so is the fact that an attempt may have happened.
  // L67-68: outbound work is blocked while a required fact is unavailable.
  pure def canPublish(st: DState): bool =
    st.up and st.a_pending != 0 and st.a_tip != st.a_pending and
    st.a_oblig == st.a_pending and
    st.a_attempt and not(st.a_ack) and
    not(st.a_unavail)

  // publish-lifecycle.md L8-9, durability.md L83-85: only a confirmed obligation is applied.
  pure def canApply(st: DState): bool =
    st.up and st.va_life == Merging and
    st.a_pending == st.a_oblig and not(st.a_unavail)

  // L76-77 (MAY abandon when no external publish is possible); L79-82 (MUST NOT
  // discard or replace an obligation that may have been published).
  pure def canAbandon(st: DState): bool =
    st.up and st.a_pending != 0 and st.a_tip != st.a_pending and
    not(st.a_attempt) and not(st.a_unavail)

  // L50-51: a fact MAY be released when no decision depends on it any more.
  pure def canRelease(st: DState, i: int): bool =
    st.up and st.b_bytes.contains(i) and st.b_done.contains(i)

  // L174-175: leaving Unrecoverable needs the missing material back.
  pure def canResume(st: DState): bool =
    st.up and st.vb_life == Unrecoverable and missingIds(st).size() == 0

  // L207-217: re-emission may be suppressed only with a recoverable
  // acknowledgement or after re-exposing the recovered projection.
  pure def canSuppress(st: DState, e: int): bool =
    st.b_observed.contains(e) or st.vb_reexposed

  pure def due(st: DState): Set[int] =
    if (st.vb_tip == 0) Set() else Set(st.vb_tip)

  // Lifecycle of group A after restart, from durable facts only (L73-97).
  pure def recoverLifeA(st: DState): int =
    // no complete preparation: nothing was exposed (L123-124)
    if (st.a_oblig == 0) Stable
    // boundary 4 (L86-88): canonical apply complete
    else if (st.a_tip == st.a_oblig) Stable
    // L94-97: state needed to resolve a possibly published obligation is gone
    else if (st.a_pending != st.a_oblig)
      (if (st.a_attempt) Unrecoverable else Stable)
    // boundary 3 (L83-85): publication confirmed, resume Merging
    else if (st.a_ack) Merging
    // boundaries 1 and 2 (L76-82): unresolved
    else PendingPublish

  // Restart: every volatile field is recomputed from durable state (L56-58).
  pure def recovered(st: DState): DState = {
    ...st,
    up: true,
    va_life: recoverLifeA(st),
    // L158, L167-170: validation on restart finds permanently missing
    // selection-relevant input; the gate is durable (L37-38, L57)
    b_unrec: st.b_unrec or missingIds(st).size() > 0,
    vb_life: if (st.b_unrec or missingIds(st).size() > 0) Unrecoverable else Stable,
    // L110-112: expose the complete projection from before an unfinished application
    vb_tip: if (st.b_journal.size() > 0) st.b_jprior else st.b_tip,
    vb_done: st.b_done,
    vb_known: st.b_known,
    vb_window: Set(),
    vb_batch: Set(),
    // L219-220: nothing is treated as already delivered in the new lifetime
    vb_handled: Set(),
    vb_emitted: Set(),
    vb_reexposed: false
  }

  pure def proj(st: DState): Proj = {
    a_epoch: st.a_epoch, a_tip: st.a_tip, a_life: st.va_life,
    b_tip: st.vb_tip, b_done: st.vb_done, b_known: st.vb_known, b_life: st.vb_life
  }

  pure val NoProj: Proj = {
    a_epoch: 0, a_tip: 0, a_life: Stable, b_tip: 0, b_done: Set(), b_known: Set(), b_life: Stable
  }

  action init = all {
    s' = {
      up: true,
      a_epoch: 0, a_tip: 0, a_pending: 0, a_prior: 0, a_oblig: 0,
      a_attempt: false, a_ack: false, a_unavail: false, va_life: Stable,
      b_bytes: Set(), b_known: Set(), b_tip: 0, b_done: Set(), b_journal: Set(), b_jprior: 0,
      b_observed: Set(), b_recorded: Set(), b_unrec: false,
      vb_tip: 0, vb_done: Set(), vb_known: Set(), vb_life: Stable, vb_window: Set(),
      vb_batch: Set(), vb_handled: Set(), vb_emitted: Set(), vb_reexposed: false,
      g_prepared: Set(), g_pendings: Set(), g_published: Set(), g_pubCount: 0,
      g_accepted: Set(), g_acked: Set(), g_appliedA: Set(), g_reappliedA: Set(),
      g_lostA: false, g_snap: { epoch: 0, tip: 0, pubs: 0, life: Stable },
      g_admitted: Set(), g_proc2: Set(), g_dups: Set(), ref_tip: 0, ref_done: Set(),
      g_frozen: Set(), g_freezes: Set(), g_applies: Set(), g_resolved: Set(),
      g_completeB: Set({ tip: 0, done: Set() }),
      g_lostB: Set(), g_repaired: Set(), g_everUnrecB: false, g_precrash: Set(),
      g_crashMid: false, g_restarts: 0, g_pre: NoProj, g_post: NoProj, g_cmp: false,
      g_faultDown: false, g_appVol: Set(), g_appDur: Set(), g_emitted: Set(), g_reemitted: Set()
    }
  }

  // ======================= group A: local publish =======================

  // First durable write of a preparation: the pending state with its prior epoch.
  // L123-124: the preparation is not observable until the obligation is durable too.
  action prepare(n: int): bool = all {
    Nonces.contains(n),
    s' = if (s.up and s.va_life == Stable and not(s.a_unavail) and not(s.g_prepared.contains(n)))
        { ...s,
          a_pending: n, a_prior: s.a_epoch, a_oblig: 0, a_attempt: false, a_ack: false,
          va_life: Stable,
          g_prepared: s.g_prepared.union(Set(n)),
          g_pendings: s.g_pendings.union(Set({ nonce: n, epoch: s.a_epoch + 1 })) }
      else s
  }

  // Second durable write: the complete obligation. Only now is PendingPublish exposed.
  action persistObligation: bool = all {
    s' = if (s.up and s.va_life == Stable and s.a_pending != 0 and s.a_oblig == 0 and not(s.a_unavail))
        { ...s, a_oblig: s.a_pending, va_life: PendingPublish }
      else s
  }

  // Durable note that an external attempt may follow (L35), written before it.
  action markAttempt: bool = all {
    s' = if (s.up and s.a_pending != 0 and s.a_tip != s.a_pending and not(s.a_attempt) and not(s.a_unavail))
        { ...s, a_attempt: true }
      else s
  }

  // The bytes become externally observable. An endpoint may accept them or not.
  // Repeating the action is the byte-identical republication of L80-81, L91-92.
  action publish(accept: bool): bool = all {
    s' = if (canPublish(s))
        { ...s,
          g_published: s.g_published.union(Set(s.a_pending)),
          g_pubCount: s.g_pubCount + 1,
          g_accepted: if (accept) s.g_accepted.union(Set(s.a_pending)) else s.g_accepted }
      else s
  }

  // An acknowledged accept reaches the client and is recorded durably
  // (publish-lifecycle.md L54-58). A relay that withholds it never enables this.
  action ack: bool = all {
    s' = if (s.up and s.va_life == PendingPublish and s.g_accepted.contains(s.a_oblig) and not(s.a_unavail))
        { ...s, a_ack: true, va_life: Merging, g_acked: s.g_acked.union(Set(s.a_oblig)) }
      else s
  }

  // Canonical apply, replayed from the last complete prior state (L83-85): one
  // durable write of the whole pending state.
  action applyPending: bool = all {
    s' = if (canApply(s))
        { ...s,
          a_epoch: s.a_prior + 1, a_tip: s.a_pending, va_life: Stable,
          g_appliedA: s.g_appliedA.union(Set(s.a_pending)),
          g_reappliedA: if (s.g_appliedA.contains(s.a_pending)) s.g_reappliedA.union(Set(s.a_pending))
            else s.g_reappliedA }
      else s
  }

  action abandon: bool = all {
    s' = if (canAbandon(s))
        { ...s, a_pending: 0, a_oblig: 0, va_life: Stable }
      else s
  }

  // ======================= group B: inbound convergence =======================

  // A relay delivers input i (first delivery, duplicate, replay after restart, or
  // the authenticated bytes of an input whose bytes were lost, L161-162).
  action admit(i: int): bool = all {
    Inputs.contains(i),
    s' = if (not(s.up)) s
      else if (not(isKnown(s, i)))
        { ...s,
          b_known: s.b_known.union(Set(i)), b_bytes: s.b_bytes.union(Set(i)),
          vb_known: s.vb_known.union(Set(i)), vb_window: s.vb_window.union(Set(i)),
          g_admitted: s.g_admitted.union(Set(i)),
          g_proc2: if (s.g_admitted.contains(i)) s.g_proc2.union(Set(i)) else s.g_proc2,
          ref_tip: if (s.g_admitted.contains(i)) s.ref_tip else winner(s.ref_tip, Set(i)),
          ref_done: s.ref_done.union(Set(i)) }
      else if (not(s.b_bytes.contains(i)) and not(s.b_done.contains(i)))
        { ...s,
          b_bytes: s.b_bytes.union(Set(i)), vb_window: s.vb_window.union(Set(i)),
          g_lostB: s.g_lostB.exclude(Set(i)), g_repaired: s.g_repaired.union(Set(i)) }
      else
        { ...s, g_dups: if (s.g_precrash.contains(i)) s.g_dups.union(Set(i)) else s.g_dups }
  }

  // Freeze a batch for one bounded pass (volatile until the tip is written).
  action freeze: bool = all {
    s' = if (canFreeze(s) and frozenBatch(s).size() > 0)
        { ...s,
          vb_batch: frozenBatch(s),
          g_frozen: s.g_frozen.union(Set(frozenBatch(s))),
          g_freezes: s.g_freezes.union(Set({
            batch: frozenBatch(s), admitted: s.g_admitted, done: s.b_done,
            lost: s.g_lostB, precrash: s.g_precrash })) }
      else s
  }

  // Selected-branch application, first physical write: the new tip together with
  // a journal of the exact frozen batch and the prior tip (L106-112, L150).
  action applyTip: bool = all {
    s' = if (s.up and s.vb_batch.size() > 0 and s.b_journal.size() == 0)
        { ...s,
          b_journal: s.vb_batch,
          b_jprior: s.b_tip,
          b_tip: winner(s.b_tip, s.vb_batch),
          vb_batch: Set(),
          g_applies: s.g_applies.union(Set({ batch: s.vb_batch, missing: s.g_lostB })) }
      else s
  }

  // Second physical write: dispositions of the whole batch. Only now does the
  // observer see the new projection (L125-126). Also finishes the application
  // after a restart, from the journal.
  action applyRest: bool = all {
    s' = if (s.up and s.b_journal.size() > 0 and s.vb_life == Stable)
        { ...s,
          b_done: s.b_done.union(s.b_journal),
          b_journal: Set(),
          vb_tip: s.b_tip,
          vb_done: s.b_done.union(s.b_journal),
          vb_reexposed: s.vb_reexposed and s.b_tip == s.vb_tip,
          g_resolved: s.g_resolved.union(Set(s.b_journal)),
          g_completeB: s.g_completeB.union(Set({ tip: s.b_tip, done: s.b_done.union(s.b_journal) })) }
      else s
  }

  action release(i: int): bool = all {
    Inputs.contains(i),
    s' = if (canRelease(s, i)) { ...s, b_bytes: s.b_bytes.exclude(Set(i)) } else s
  }

  // L161-162: once the material is reproduced the client MAY continue. Not
  // taking this action (staying blocked) is equally allowed.
  action resumeB: bool = all {
    s' = if (canResume(s)) { ...s, b_unrec: false, vb_life: Stable } else s
  }

  // ======================= application effects =======================

  // Invoke the application callback for effect e and record that (L216-217:
  // neither establishes observation).
  action emit(e: int): bool = all {
    s' = if (s.up and due(s).contains(e) and not(s.vb_handled.contains(e)))
        { ...s,
          vb_emitted: s.vb_emitted.union(Set(e)), vb_handled: s.vb_handled.union(Set(e)),
          b_recorded: s.b_recorded.union(Set(e)),
          g_appVol: s.g_appVol.union(Set(e)),
          g_emitted: s.g_emitted.union(Set(e)),
          g_reemitted: if (s.g_emitted.contains(e) and s.g_restarts > 0) s.g_reemitted.union(Set(e))
            else s.g_reemitted }
      else s
  }

  // The application acknowledges an effect it holds; the acknowledgement is
  // recoverable on both sides (L210).
  action appAck(e: int): bool = all {
    s.up,
    s.g_appVol.contains(e),
    s' = { ...s, b_observed: s.b_observed.union(Set(e)), g_appDur: s.g_appDur.union(Set(e)) }
  }

  // Re-expose the recovered selected-branch projection (L211-215).
  action reexpose: bool = all {
    s' = if (s.up and not(s.vb_reexposed) and s.vb_tip != 0)
        { ...s, vb_reexposed: true, g_appVol: s.g_appVol.union(due(s)) }
      else s
  }

  // Decide not to emit e again in this lifetime.
  action suppress(e: int): bool = all {
    s' = if (s.up and due(s).contains(e) and not(s.vb_handled.contains(e)) and canSuppress(s, e))
        { ...s, vb_handled: s.vb_handled.union(Set(e)) }
      else s
  }

  // ======================= environment and faults =======================

  // Process interruption: volatile state is gone, including what the
  // application held in memory. Durable state is untouched.
  action crash: bool = all {
    s.up,
    s' = { ...s,
      up: false,
      va_life: Stable,
      vb_tip: 0, vb_done: Set(), vb_known: Set(), vb_life: Stable, vb_window: Set(),
      vb_batch: Set(), vb_handled: Set(), vb_emitted: Set(), vb_reexposed: false,
      g_appVol: Set(),
      g_pre: proj(s), g_cmp: false, g_faultDown: false,
      g_precrash: s.g_admitted,
      g_crashMid: s.g_crashMid or pendingIds(s).size() > 0 or s.b_journal.size() > 0 }
  }

  action restart: bool = all {
    not(s.up),
    s' = { ...recovered(s),
      g_post: proj(recovered(s)),
      g_cmp: not(s.g_faultDown),
      g_restarts: s.g_restarts + 1,
      g_everUnrecB: s.g_everUnrecB or recovered(s).vb_life == Unrecoverable }
  }

  // The pending state of an unfinished preparation becomes temporarily unreadable.
  action stallA: bool = all {
    not(s.a_unavail),
    s.a_pending != 0,
    s.a_tip != s.a_pending,
    s' = { ...s,
      a_unavail: true,
      g_snap: { epoch: s.a_epoch, tip: s.a_tip, pubs: s.g_pubCount,
                life: if (s.up) s.va_life else s.g_pre.a_life } }
  }

  action healA: bool = all {
    s.a_unavail,
    s' = { ...s, a_unavail: false }
  }

  // Storage fault while down: the pending state of an obligation that may have
  // been published is permanently lost (L94-97).
  action loseA: bool = all {
    not(s.up),
    not(s.a_unavail),
    s.a_attempt,
    s.a_oblig != 0,
    s.a_pending == s.a_oblig,
    s.a_tip != s.a_oblig,
    s' = { ...s, a_pending: 0, g_lostA: true, g_faultDown: true }
  }

  // Storage fault while down: the bytes of an admitted, unresolved input are lost
  // (L115-117, L167-170). Its identity record survives.
  action loseB(i: int): bool = all {
    not(s.up),
    s.b_bytes.contains(i),
    not(s.b_done.contains(i)),
    s' = { ...s,
      b_bytes: s.b_bytes.exclude(Set(i)),
      g_lostB: s.g_lostB.union(Set(i)),
      g_faultDown: true }
  }

  action step = {
    nondet n = Nonces.oneOf()
    nondet i = Inputs.oneOf()
    nondet b = Set(true, false).oneOf()
    any {
      prepare(n), persistObligation, markAttempt, publish(b), ack, applyPending, abandon,
      admit(i), freeze, applyTip, applyRest, release(i), resumeB,
      emit(i), appAck(i), reexpose, suppress(i),
      crash, restart, stallA, healA, loseA, loseB(i)
    }
  }
}
