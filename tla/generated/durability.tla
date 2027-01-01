------------------------------ MODULE durability ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Int));
*)
Nonces == { 10, 11 }

(*
  @type: (() => Set(Int));
*)
Inputs == { 1, 2 }

(*
  @type: ((Set(Int)) => Int);
*)
lowest(xs_172) == IF 1 \in xs_172 THEN 1 ELSE IF 2 \in xs_172 THEN 2 ELSE 0

VARIABLE
  (*
    @type: { a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) };
  *)
  s

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Set(Int));
*)
pendingIds(st_203) == st_203["b_known"] \ st_203["b_done"]

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }, Int) => Bool);
*)
isKnown(st_227, i_227) == i_227 \in st_227["b_known"]

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Bool);
*)
canPublish(st_311) ==
  (((((st_311["up"] /\ st_311["a_pending"] /= 0)
            /\ st_311["a_tip"] /= st_311["a_pending"])
          /\ st_311["a_oblig"] = st_311["a_pending"])
        /\ st_311["a_attempt"])
      /\ ~(st_311["a_ack"]))
    /\ ~(st_311["a_unavail"])

(*
  @type: (() => Int);
*)
Merging == 2

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Bool);
*)
canAbandon(st_370) ==
  (((st_370["up"] /\ st_370["a_pending"] /= 0)
        /\ st_370["a_tip"] /= st_370["a_pending"])
      /\ ~(st_370["a_attempt"]))
    /\ ~(st_370["a_unavail"])

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }, Int) => Bool);
*)
canRelease(st_392, i_392) ==
  (st_392["up"] /\ i_392 \in st_392["b_bytes"]) /\ i_392 \in st_392["b_done"]

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }, Int) => Bool);
*)
canSuppress(st_428, e_428) ==
  e_428 \in st_428["b_observed"] \/ st_428["vb_reexposed"]

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Set(Int));
*)
due(st_445) == IF st_445["vb_tip"] = 0 THEN {} ELSE {st_445["vb_tip"]}

(*
  @type: (() => Int);
*)
Unrecoverable == 4

(*
  @type: (() => Int);
*)
PendingPublish == 1

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int });
*)
proj(st_598) ==
  [a_epoch |-> st_598["a_epoch"],
    a_tip |-> st_598["a_tip"],
    a_life |-> st_598["va_life"],
    b_tip |-> st_598["vb_tip"],
    b_done |-> st_598["vb_done"],
    b_known |-> st_598["vb_known"],
    b_life |-> st_598["vb_life"]]

(*
  @type: ((Int, Set(Int)) => Int);
*)
winner(tip_190, batch_190) ==
  lowest((IF tip_190 = 0 THEN batch_190 ELSE batch_190 \union {tip_190}))

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Bool);
*)
canFreeze(st_267) ==
  ((st_267["up"] /\ st_267["vb_life"] = Stable)
      /\ Cardinality(st_267["b_journal"]) = 0)
    /\ Cardinality(st_267["vb_batch"]) = 0

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Bool);
*)
canApply(st_338) ==
  ((st_338["up"] /\ st_338["va_life"] = Merging)
      /\ st_338["a_pending"] = st_338["a_oblig"])
    /\ ~(st_338["a_unavail"])

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Int);
*)
recoverLifeA(st_486) ==
  IF st_486["a_oblig"] = 0
  THEN Stable
  ELSE IF st_486["a_tip"] = st_486["a_oblig"]
  THEN Stable
  ELSE IF st_486["a_pending"] /= st_486["a_oblig"]
  THEN IF st_486["a_attempt"] THEN Unrecoverable ELSE Stable
  ELSE IF st_486["a_ack"] THEN Merging ELSE PendingPublish

(*
  @type: (() => { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int });
*)
NoProj ==
  [a_epoch |-> 0,
    a_tip |-> 0,
    a_life |-> Stable,
    b_tip |-> 0,
    b_done |-> {},
    b_known |-> {},
    b_life |-> Stable]

(*
  @type: (() => Bool);
*)
ack ==
  s'
      := (IF ((s["up"] /\ s["va_life"] = PendingPublish)
          /\ s["a_oblig"] \in s["g_accepted"])
        /\ ~(s["a_unavail"])
      THEN [
        [ [ s EXCEPT !["a_ack"] = TRUE ] EXCEPT !["va_life"] = Merging ] EXCEPT
          !["g_acked"] = s["g_acked"] \union {s["a_oblig"]}
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
abandon ==
  s'
      := (IF canAbandon(s)
      THEN [
        [ [ s EXCEPT !["a_pending"] = 0 ] EXCEPT !["a_oblig"] = 0 ] EXCEPT
          !["va_life"] = Stable
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
applyRest ==
  s'
      := (IF (s["up"] /\ Cardinality(s["b_journal"]) > 0)
        /\ s["vb_life"] = Stable
      THEN [
        [
          [
            [
              [
                [
                  [ s EXCEPT !["b_done"] = s["b_done"] \union s["b_journal"] ] EXCEPT
                    !["b_journal"] = {}
                ] EXCEPT
                  !["vb_tip"] = s["b_tip"]
              ] EXCEPT
                !["vb_done"] = s["b_done"] \union s["b_journal"]
            ] EXCEPT
              !["vb_reexposed"] = s["vb_reexposed"] /\ s["b_tip"] = s["vb_tip"]
          ] EXCEPT
            !["g_resolved"] = s["g_resolved"] \union {s["b_journal"]}
        ] EXCEPT
          !["g_completeB"] =
            s["g_completeB"]
              \union {[tip |-> s["b_tip"],
                done |-> s["b_done"] \union s["b_journal"]]}
      ]
      ELSE s)

(*
  @type: ((Int) => Bool);
*)
release(i_1489) ==
  i_1489 \in Inputs
    /\ s'
      := (IF canRelease(s, i_1489)
      THEN [ s EXCEPT !["b_bytes"] = s["b_bytes"] \ {i_1489} ]
      ELSE s)

(*
  @type: ((Int) => Bool);
*)
emit(e_1594) ==
  s'
      := (IF (s["up"] /\ e_1594 \in due(s)) /\ ~(e_1594 \in s["vb_handled"])
      THEN [
        [
          [
            [
              [
                [ s EXCEPT !["vb_emitted"] = s["vb_emitted"] \union {e_1594} ] EXCEPT
                  !["vb_handled"] = s["vb_handled"] \union {e_1594}
              ] EXCEPT
                !["b_recorded"] = s["b_recorded"] \union {e_1594}
            ] EXCEPT
              !["g_appVol"] = s["g_appVol"] \union {e_1594}
          ] EXCEPT
            !["g_emitted"] = s["g_emitted"] \union {e_1594}
        ] EXCEPT
          !["g_reemitted"] =
            IF e_1594 \in s["g_emitted"] /\ s["g_restarts"] > 0
            THEN s["g_reemitted"] \union {e_1594}
            ELSE s["g_reemitted"]
      ]
      ELSE s)

(*
  @type: ((Int) => Bool);
*)
appAck(e_1627) ==
  s["up"]
    /\ e_1627 \in s["g_appVol"]
    /\ s'
      := [
        [ s EXCEPT !["b_observed"] = s["b_observed"] \union {e_1627} ] EXCEPT
          !["g_appDur"] = s["g_appDur"] \union {e_1627}
      ]

(*
  @type: (() => Bool);
*)
reexpose ==
  s'
      := (IF (s["up"] /\ ~(s["vb_reexposed"])) /\ s["vb_tip"] /= 0
      THEN [
        [ s EXCEPT !["vb_reexposed"] = TRUE ] EXCEPT
          !["g_appVol"] = s["g_appVol"] \union due(s)
      ]
      ELSE s)

(*
  @type: ((Int) => Bool);
*)
suppress(e_1698) ==
  s'
      := (IF ((s["up"] /\ e_1698 \in due(s)) /\ ~(e_1698 \in s["vb_handled"]))
        /\ canSuppress(s, e_1698)
      THEN [ s EXCEPT !["vb_handled"] = s["vb_handled"] \union {e_1698} ]
      ELSE s)

(*
  @type: (() => Bool);
*)
crash ==
  s["up"]
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [
                          [
                            [
                              [
                                [
                                  [
                                    [
                                      [ s EXCEPT !["up"] = FALSE ] EXCEPT
                                        !["va_life"] = Stable
                                    ] EXCEPT
                                      !["vb_tip"] = 0
                                  ] EXCEPT
                                    !["vb_done"] = {}
                                ] EXCEPT
                                  !["vb_known"] = {}
                              ] EXCEPT
                                !["vb_life"] = Stable
                            ] EXCEPT
                              !["vb_window"] = {}
                          ] EXCEPT
                            !["vb_batch"] = {}
                        ] EXCEPT
                          !["vb_handled"] = {}
                      ] EXCEPT
                        !["vb_emitted"] = {}
                    ] EXCEPT
                      !["vb_reexposed"] = FALSE
                  ] EXCEPT
                    !["g_appVol"] = {}
                ] EXCEPT
                  !["g_pre"] = proj(s)
              ] EXCEPT
                !["g_cmp"] = FALSE
            ] EXCEPT
              !["g_faultDown"] = FALSE
          ] EXCEPT
            !["g_precrash"] = s["g_admitted"]
        ] EXCEPT
          !["g_crashMid"] =
            (s["g_crashMid"] \/ Cardinality((pendingIds(s))) > 0)
              \/ Cardinality(s["b_journal"]) > 0
      ]

(*
  @type: (() => Bool);
*)
stallA ==
  ~(s["a_unavail"])
    /\ s["a_pending"] /= 0
    /\ s["a_tip"] /= s["a_pending"]
    /\ s'
      := [
        [ s EXCEPT !["a_unavail"] = TRUE ] EXCEPT
          !["g_snap"] =
            [epoch |-> s["a_epoch"],
              tip |-> s["a_tip"],
              pubs |-> s["g_pubCount"],
              life |-> IF s["up"] THEN s["va_life"] ELSE s["g_pre"]["a_life"]]
      ]

(*
  @type: (() => Bool);
*)
healA == s["a_unavail"] /\ s' := [ s EXCEPT !["a_unavail"] = FALSE ]

(*
  @type: (() => Bool);
*)
loseA ==
  ~(s["up"])
    /\ ~(s["a_unavail"])
    /\ s["a_attempt"]
    /\ s["a_oblig"] /= 0
    /\ s["a_pending"] = s["a_oblig"]
    /\ s["a_tip"] /= s["a_oblig"]
    /\ s'
      := [
        [ [ s EXCEPT !["a_pending"] = 0 ] EXCEPT !["g_lostA"] = TRUE ] EXCEPT
          !["g_faultDown"] = TRUE
      ]

(*
  @type: ((Int) => Bool);
*)
loseB(i_1970) ==
  ~(s["up"])
    /\ i_1970 \in s["b_bytes"]
    /\ ~(i_1970 \in s["b_done"])
    /\ s'
      := [
        [
          [ s EXCEPT !["b_bytes"] = s["b_bytes"] \ {i_1970} ] EXCEPT
            !["g_lostB"] = s["g_lostB"] \union {i_1970}
        ] EXCEPT
          !["g_faultDown"] = TRUE
      ]

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Set(Int));
*)
missingIds(st_215) == pendingIds(st_215) \ st_215["b_bytes"]

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Set(Int));
*)
frozenBatch(st_239) == pendingIds(st_239) \intersect st_239["b_bytes"]

(*
  @type: ((Int) => Bool);
*)
prepare(n_836) ==
  n_836 \in Nonces
    /\ s'
      := (IF ((s["up"] /\ s["va_life"] = Stable) /\ ~(s["a_unavail"]))
        /\ ~(n_836 \in s["g_prepared"])
      THEN [
        [
          [
            [
              [
                [
                  [
                    [ s EXCEPT !["a_pending"] = n_836 ] EXCEPT
                      !["a_prior"] = s["a_epoch"]
                  ] EXCEPT
                    !["a_oblig"] = 0
                ] EXCEPT
                  !["a_attempt"] = FALSE
              ] EXCEPT
                !["a_ack"] = FALSE
            ] EXCEPT
              !["va_life"] = Stable
          ] EXCEPT
            !["g_prepared"] = s["g_prepared"] \union {n_836}
        ] EXCEPT
          !["g_pendings"] =
            s["g_pendings"]
              \union {[nonce |-> n_836, epoch |-> s["a_epoch"] + 1]}
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
persistObligation ==
  s'
      := (IF (((s["up"] /\ s["va_life"] = Stable) /\ s["a_pending"] /= 0)
          /\ s["a_oblig"] = 0)
        /\ ~(s["a_unavail"])
      THEN [
        [ s EXCEPT !["a_oblig"] = s["a_pending"] ] EXCEPT
          !["va_life"] = PendingPublish
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
markAttempt ==
  s'
      := (IF (((s["up"] /\ s["a_pending"] /= 0) /\ s["a_tip"] /= s["a_pending"])
          /\ ~(s["a_attempt"]))
        /\ ~(s["a_unavail"])
      THEN [ s EXCEPT !["a_attempt"] = TRUE ]
      ELSE s)

(*
  @type: ((Bool) => Bool);
*)
publish(accept_961) ==
  s'
      := (IF canPublish(s)
      THEN [
        [
          [
            s EXCEPT
              !["g_published"] = s["g_published"] \union {s["a_pending"]}
          ] EXCEPT
            !["g_pubCount"] = s["g_pubCount"] + 1
        ] EXCEPT
          !["g_accepted"] =
            IF accept_961
            THEN s["g_accepted"] \union {s["a_pending"]}
            ELSE s["g_accepted"]
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
applyPending ==
  s'
      := (IF canApply(s)
      THEN [
        [
          [
            [
              [ s EXCEPT !["a_epoch"] = s["a_prior"] + 1 ] EXCEPT
                !["a_tip"] = s["a_pending"]
            ] EXCEPT
              !["va_life"] = Stable
          ] EXCEPT
            !["g_appliedA"] = s["g_appliedA"] \union {s["a_pending"]}
        ] EXCEPT
          !["g_reappliedA"] =
            IF s["a_pending"] \in s["g_appliedA"]
            THEN s["g_reappliedA"] \union {s["a_pending"]}
            ELSE s["g_reappliedA"]
      ]
      ELSE s)

(*
  @type: ((Int) => Bool);
*)
admit(i_1252) ==
  i_1252 \in Inputs
    /\ s'
      := (IF ~(s["up"])
      THEN s
      ELSE IF ~(isKnown(s, i_1252))
      THEN [
        [
          [
            [
              [
                [
                  [
                    [ s EXCEPT !["b_known"] = s["b_known"] \union {i_1252} ] EXCEPT
                      !["b_bytes"] = s["b_bytes"] \union {i_1252}
                  ] EXCEPT
                    !["vb_known"] = s["vb_known"] \union {i_1252}
                ] EXCEPT
                  !["vb_window"] = s["vb_window"] \union {i_1252}
              ] EXCEPT
                !["g_admitted"] = s["g_admitted"] \union {i_1252}
            ] EXCEPT
              !["g_proc2"] =
                IF i_1252 \in s["g_admitted"]
                THEN s["g_proc2"] \union {i_1252}
                ELSE s["g_proc2"]
          ] EXCEPT
            !["ref_tip"] =
              IF i_1252 \in s["g_admitted"]
              THEN s["ref_tip"]
              ELSE winner(s["ref_tip"], {i_1252})
        ] EXCEPT
          !["ref_done"] = s["ref_done"] \union {i_1252}
      ]
      ELSE IF ~(i_1252 \in s["b_bytes"]) /\ ~(i_1252 \in s["b_done"])
      THEN [
        [
          [
            [ s EXCEPT !["b_bytes"] = s["b_bytes"] \union {i_1252} ] EXCEPT
              !["vb_window"] = s["vb_window"] \union {i_1252}
          ] EXCEPT
            !["g_lostB"] = s["g_lostB"] \ {i_1252}
        ] EXCEPT
          !["g_repaired"] = s["g_repaired"] \union {i_1252}
      ]
      ELSE [
        s EXCEPT
          !["g_dups"] =
            IF i_1252 \in s["g_precrash"]
            THEN s["g_dups"] \union {i_1252}
            ELSE s["g_dups"]
      ])

(*
  @type: (() => Bool);
*)
applyTip ==
  s'
      := (IF (s["up"] /\ Cardinality(s["vb_batch"]) > 0)
        /\ Cardinality(s["b_journal"]) = 0
      THEN [
        [
          [
            [
              [ s EXCEPT !["b_journal"] = s["vb_batch"] ] EXCEPT
                !["b_jprior"] = s["b_tip"]
            ] EXCEPT
              !["b_tip"] = winner(s["b_tip"], s["vb_batch"])
          ] EXCEPT
            !["vb_batch"] = {}
        ] EXCEPT
          !["g_applies"] =
            s["g_applies"]
              \union {[batch |-> s["vb_batch"], missing |-> s["g_lostB"]]}
      ]
      ELSE s)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [up |-> TRUE,
        a_epoch |-> 0,
        a_tip |-> 0,
        a_pending |-> 0,
        a_prior |-> 0,
        a_oblig |-> 0,
        a_attempt |-> FALSE,
        a_ack |-> FALSE,
        a_unavail |-> FALSE,
        va_life |-> Stable,
        b_bytes |-> {},
        b_known |-> {},
        b_tip |-> 0,
        b_done |-> {},
        b_journal |-> {},
        b_jprior |-> 0,
        b_observed |-> {},
        b_recorded |-> {},
        b_unrec |-> FALSE,
        vb_tip |-> 0,
        vb_done |-> {},
        vb_known |-> {},
        vb_life |-> Stable,
        vb_window |-> {},
        vb_batch |-> {},
        vb_handled |-> {},
        vb_emitted |-> {},
        vb_reexposed |-> FALSE,
        g_prepared |-> {},
        g_pendings |-> {},
        g_published |-> {},
        g_pubCount |-> 0,
        g_accepted |-> {},
        g_acked |-> {},
        g_appliedA |-> {},
        g_reappliedA |-> {},
        g_lostA |-> FALSE,
        g_snap |-> [epoch |-> 0, tip |-> 0, pubs |-> 0, life |-> Stable],
        g_admitted |-> {},
        g_proc2 |-> {},
        g_dups |-> {},
        ref_tip |-> 0,
        ref_done |-> {},
        g_frozen |-> {},
        g_freezes |-> {},
        g_applies |-> {},
        g_resolved |-> {},
        g_completeB |-> {[tip |-> 0, done |-> {}]},
        g_lostB |-> {},
        g_repaired |-> {},
        g_everUnrecB |-> FALSE,
        g_precrash |-> {},
        g_crashMid |-> FALSE,
        g_restarts |-> 0,
        g_pre |-> NoProj,
        g_post |-> NoProj,
        g_cmp |-> FALSE,
        g_faultDown |-> FALSE,
        g_appVol |-> {},
        g_appDur |-> {},
        g_emitted |-> {},
        g_reemitted |-> {}]

(*
  @type: (() => Bool);
*)
freeze ==
  s'
      := (IF canFreeze(s) /\ Cardinality((frozenBatch(s))) > 0
      THEN [
        [
          [ s EXCEPT !["vb_batch"] = frozenBatch(s) ] EXCEPT
            !["g_frozen"] = s["g_frozen"] \union {(frozenBatch(s))}
        ] EXCEPT
          !["g_freezes"] =
            s["g_freezes"]
              \union {[batch |-> frozenBatch(s),
                admitted |-> s["g_admitted"],
                done |-> s["b_done"],
                lost |-> s["g_lostB"],
                precrash |-> s["g_precrash"]]}
      ]
      ELSE s)

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => Bool);
*)
canResume(st_412) ==
  (st_412["up"] /\ st_412["vb_life"] = Unrecoverable)
    /\ Cardinality((missingIds(st_412))) = 0

(*
  @type: (({ a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) }) => { a_ack: Bool, a_attempt: Bool, a_epoch: Int, a_oblig: Int, a_pending: Int, a_prior: Int, a_tip: Int, a_unavail: Bool, b_bytes: Set(Int), b_done: Set(Int), b_journal: Set(Int), b_jprior: Int, b_known: Set(Int), b_observed: Set(Int), b_recorded: Set(Int), b_tip: Int, b_unrec: Bool, g_accepted: Set(Int), g_acked: Set(Int), g_admitted: Set(Int), g_appDur: Set(Int), g_appVol: Set(Int), g_appliedA: Set(Int), g_applies: Set({ batch: Set(Int), missing: Set(Int) }), g_cmp: Bool, g_completeB: Set({ done: Set(Int), tip: Int }), g_crashMid: Bool, g_dups: Set(Int), g_emitted: Set(Int), g_everUnrecB: Bool, g_faultDown: Bool, g_freezes: Set({ admitted: Set(Int), batch: Set(Int), done: Set(Int), lost: Set(Int), precrash: Set(Int) }), g_frozen: Set(Set(Int)), g_lostA: Bool, g_lostB: Set(Int), g_pendings: Set({ epoch: Int, nonce: Int }), g_post: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_pre: { a_epoch: Int, a_life: Int, a_tip: Int, b_done: Set(Int), b_known: Set(Int), b_life: Int, b_tip: Int }, g_precrash: Set(Int), g_prepared: Set(Int), g_proc2: Set(Int), g_pubCount: Int, g_published: Set(Int), g_reappliedA: Set(Int), g_reemitted: Set(Int), g_repaired: Set(Int), g_resolved: Set(Set(Int)), g_restarts: Int, g_snap: { epoch: Int, life: Int, pubs: Int, tip: Int }, ref_done: Set(Int), ref_tip: Int, up: Bool, va_life: Int, vb_batch: Set(Int), vb_done: Set(Int), vb_emitted: Set(Int), vb_handled: Set(Int), vb_known: Set(Int), vb_life: Int, vb_reexposed: Bool, vb_tip: Int, vb_window: Set(Int) });
*)
recovered(st_564) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [ st_564 EXCEPT !["up"] = TRUE ] EXCEPT
                          !["va_life"] = recoverLifeA(st_564)
                      ] EXCEPT
                        !["b_unrec"] =
                          st_564["b_unrec"]
                            \/ Cardinality((missingIds(st_564))) > 0
                    ] EXCEPT
                      !["vb_life"] =
                        IF st_564["b_unrec"]
                          \/ Cardinality((missingIds(st_564))) > 0
                        THEN Unrecoverable
                        ELSE Stable
                  ] EXCEPT
                    !["vb_tip"] =
                      IF Cardinality(st_564["b_journal"]) > 0
                      THEN st_564["b_jprior"]
                      ELSE st_564["b_tip"]
                ] EXCEPT
                  !["vb_done"] = st_564["b_done"]
              ] EXCEPT
                !["vb_known"] = st_564["b_known"]
            ] EXCEPT
              !["vb_window"] = {}
          ] EXCEPT
            !["vb_batch"] = {}
        ] EXCEPT
          !["vb_handled"] = {}
      ] EXCEPT
        !["vb_emitted"] = {}
    ] EXCEPT
      !["vb_reexposed"] = FALSE
  ]

(*
  @type: (() => Bool);
*)
resumeB ==
  s'
      := (IF canResume(s)
      THEN [ [ s EXCEPT !["b_unrec"] = FALSE ] EXCEPT !["vb_life"] = Stable ]
      ELSE s)

(*
  @type: (() => Bool);
*)
restart ==
  ~(s["up"])
    /\ s'
      := [
        [
          [
            [ (recovered(s)) EXCEPT !["g_post"] = proj((recovered(s))) ] EXCEPT
              !["g_cmp"] = ~(s["g_faultDown"])
          ] EXCEPT
            !["g_restarts"] = s["g_restarts"] + 1
        ] EXCEPT
          !["g_everUnrecB"] =
            s["g_everUnrecB"] \/ (recovered(s))["vb_life"] = Unrecoverable
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
step ==
  \E n \in Nonces:
    \E i \in Inputs:
      \E b \in { TRUE, FALSE }:
        prepare(n)
          \/ persistObligation
          \/ markAttempt
          \/ publish(b)
          \/ ack
          \/ applyPending
          \/ abandon
          \/ admit(i)
          \/ freeze
          \/ applyTip
          \/ applyRest
          \/ release(i)
          \/ resumeB
          \/ emit(i)
          \/ appAck(i)
          \/ reexpose
          \/ suppress(i)
          \/ crash
          \/ restart
          \/ stallA
          \/ healA
          \/ loseA
          \/ loseB(i)

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
