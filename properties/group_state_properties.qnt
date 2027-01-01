// Group-state properties expressed over recorded events, transitions, epochs and
// visibility, with expected legal predicates written here from protocol-core/group-state.md.
module group_state_properties {
  import types.* from "../protocol/types"
  import group_state.* from "../protocol/group_state"

  pure val AllowedRepairPaths = Set("restore", "rejoin", "future")
  pure val UnresolvedStatuses = Set(Syncing, Resolving, Blocked)
  pure val TerminalStates = Set(Disbanded, Reinitialized)

  pure def legalPair(l: int, st: int): bool =
    (st == Syncing and (l == Stable or l == Recovering)) or
    (st == Resolving and (l == Stable or l == Recovering)) or
    (st == Settled and (l == Stable or l == Disbanded or l == Reinitialized)) or
    (st == Blocked and (l == Stable or l == Recovering or l == Unrecoverable))

  // P-GS-CANON-01: one canonical state is visible; candidate/pending states held
  // separately are not visible as canonical (group-state.md L5-L6).
  val P_GS_CANON_01 = and {
    s.visible.size() == 1,
    s.visible.contains(s.canonical_id),
    s.candidates.indices().forall(i => not(s.visible.contains(s.candidates[i].id))),
    s.pending_id != 0 implies not(s.visible.contains(s.pending_id)),
    s.epoch_events.indices().forall(i =>
      s.epoch_events[i].epoch >= 1 and s.epoch_events[i].epoch <= s.canonical_epoch)
  }

  val NV_P_GS_CANON_01 =
    (s.candidates.length() > 0 or s.pending_id != 0) and s.visible.size() == 1

  // P-GS-STABLE-01: in Stable at Settled, normal inbound processing and outbound
  // work proceed (group-state.md L12).
  val P_GS_STABLE_01 = and {
    s.inbound_events.indices().forall(i => {
      val e = s.inbound_events[i]
      (e.state == Stable and e.status == Settled and e.outcome != "applied_retained") implies e.outcome == "applied"
    }),
    s.commit_events.indices().forall(i => {
      val e = s.commit_events[i]
      (e.kind == "commit" and e.state == Stable and e.status == Settled) implies e.outcome == "prepared"
    }),
    s.app_events.indices().forall(i => {
      val e = s.app_events[i]
      (e.state == Stable and e.status == Settled) implies e.outcome == "prepared"
    }),
    s.delivery_events.indices().forall(i => {
      val e = s.delivery_events[i]
      (e.state == Stable and e.status == Settled) implies e.outcome == "delivered"
    })
  }

  val NV_P_GS_STABLE_01 = and {
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Stable and s.inbound_events[i].status == Settled and s.inbound_events[i].outcome == "applied"),
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Stable and s.commit_events[i].status == Settled and s.commit_events[i].outcome == "prepared"),
    s.app_events.indices().exists(i =>
      s.app_events[i].state == Stable and s.app_events[i].status == Settled and s.app_events[i].outcome == "prepared")
  }

  // P-GS-COMMIT-01: only Stable at Settled prepares a local group-state commit;
  // PendingPublish, Merging, Recovering, Unrecoverable and terminal states reject it
  // (group-state.md L34, L120-L121).
  val P_GS_COMMIT_01 = and {
    s.commit_events.indices().forall(i => {
      val e = s.commit_events[i]
      and {
        (e.outcome == "prepared") implies (e.state == Stable and e.status == Settled),
        (Set(PendingPublish, Merging, Recovering, Unrecoverable, Disbanded, Reinitialized).contains(e.state))
          implies e.outcome == "rejected",
        (e.outcome == "queued") implies (e.state == Stable and e.status != Settled)
      }
    }),
    s.transitions.indices().forall(i => {
      val t = s.transitions[i]
      (t.cause == "local_commit_prepared") implies (t.src == Stable and t.dst == PendingPublish)
    })
  }

  val NV_P_GS_COMMIT_01 =
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == PendingPublish and s.commit_events[i].outcome == "rejected")

  val NV_P_GS_COMMIT_01_MERGING =
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Merging and s.commit_events[i].outcome == "rejected")

  val NV_P_GS_COMMIT_01_RECOVERING =
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Recovering and s.commit_events[i].outcome == "rejected")

  val NV_P_GS_COMMIT_01_UNRECOVERABLE =
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Unrecoverable and s.commit_events[i].outcome == "rejected")

  // P-GS-OUTBOUND-01: while convergence is unresolved a client does not prepare a
  // group-state change or encrypt an app payload; it may queue or reject locally
  // (group-state.md L34-L35, L212-L214).
  val P_GS_OUTBOUND_01 = and {
    s.commit_events.indices().forall(i => {
      val e = s.commit_events[i]
      and {
        (e.outcome == "prepared") implies e.status == Settled,
        (UnresolvedStatuses.contains(e.status)) implies (e.outcome == "queued" or e.outcome == "rejected")
      }
    }),
    s.app_events.indices().forall(i => {
      val e = s.app_events[i]
      and {
        (e.outcome == "prepared") implies e.status == Settled,
        (UnresolvedStatuses.contains(e.status)) implies (e.outcome == "queued" or e.outcome == "rejected")
      }
    })
  }

  val NV_P_GS_OUTBOUND_01 = and {
    s.commit_events.indices().exists(i =>
      s.commit_events[i].status == Syncing and s.commit_events[i].outcome == "queued"),
    s.commit_events.indices().exists(i =>
      s.commit_events[i].status == Syncing and s.commit_events[i].outcome == "rejected"),
    s.app_events.indices().exists(i =>
      s.app_events[i].status == Syncing and s.app_events[i].outcome == "queued"),
    s.app_events.indices().exists(i =>
      s.app_events[i].status == Syncing and s.app_events[i].outcome == "rejected")
  }

  // P-GS-RETAIN-01: inbound may be retained in non-Stable states; it is not applied
  // in PendingPublish, Merging or Unrecoverable, and terminal states reject it
  // (group-state.md L128, L131, L134-L135, L121-L122).
  val P_GS_RETAIN_01 = and {
    s.inbound_events.indices().forall(i => {
      val e = s.inbound_events[i]
      and {
        (e.outcome == "applied") implies (e.state == Stable and e.status == Settled),
        (e.outcome == "applied_retained") implies (e.state == Stable and e.status == Settled),
        (Set(PendingPublish, Merging, Unrecoverable).contains(e.state)) implies e.outcome == "retained",
        (TerminalStates.contains(e.state)) implies e.outcome == "rejected",
        (e.outcome == "retained") implies not(TerminalStates.contains(e.state)),
        (e.outcome == "rejected") implies TerminalStates.contains(e.state)
      }
    })
  }

  val NV_P_GS_RETAIN_01 =
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == PendingPublish and s.inbound_events[i].outcome == "retained")

  val NV_P_GS_RETAIN_01_MERGING =
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Merging and s.inbound_events[i].outcome == "retained")

  val NV_P_GS_RETAIN_01_UNRECOVERABLE =
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Unrecoverable and s.inbound_events[i].outcome == "retained")

  val NV_P_GS_RETAIN_01_APPLIED =
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Stable and s.inbound_events[i].outcome == "applied_retained")

  val NV_P_GS_RETAIN_01_REJECTED =
    s.inbound_events.indices().exists(i =>
      TerminalStates.contains(s.inbound_events[i].state) and s.inbound_events[i].outcome == "rejected")

  // P-GS-RECOVER-01: in Recovering retained input may be replayed as candidate
  // material, but outbound work is not released and no delivered app payload is
  // emitted until a selected branch is applied and the lifecycle returns to Stable
  // (group-state.md L140-L142).
  val P_GS_RECOVER_01 = and {
    s.recovery_events.indices().forall(i => {
      val e = s.recovery_events[i]
      (e.kind == "replay_retained") implies (e.state == Recovering and e.outcome == "candidate_material")
    }),
    s.transitions.indices().forall(i => {
      val t = s.transitions[i]
      (t.src == Recovering) implies Set(Stable, Disbanded, Reinitialized, Unrecoverable).contains(t.dst)
    }),
    s.commit_events.indices().forall(i => {
      val e = s.commit_events[i]
      (e.state == Recovering) implies e.outcome != "prepared"
    }),
    s.app_events.indices().forall(i => {
      val e = s.app_events[i]
      (e.state == Recovering) implies e.outcome != "prepared"
    }),
    s.delivery_events.indices().forall(i => {
      val e = s.delivery_events[i]
      and {
        (e.state == Recovering) implies e.outcome == "held",
        (e.outcome == "delivered") implies (e.state == Stable and e.status == Settled)
      }
    }),
    s.epoch_events.indices().forall(i => {
      val e = s.epoch_events[i]
      (e.state == Recovering) implies e.cause == "branch_applied"
    }),
    s.branch_events.indices().forall(i => {
      val b = s.branch_events[i]
      b.applied implies b.to_epoch == b.from_epoch + 1
    })
  }

  val NV_P_GS_RECOVER_01 =
    s.recovery_events.indices().exists(i => s.recovery_events[i].kind == "replay_retained")

  val NV_P_GS_RECOVER_01_HELD =
    s.delivery_events.indices().exists(i =>
      s.delivery_events[i].state == Recovering and s.delivery_events[i].outcome == "held")

  val NV_P_GS_RECOVER_01_BRANCH =
    s.branch_events.indices().exists(i => s.branch_events[i].applied)

  val NV_P_GS_RECOVER_01_DELIVERED =
    s.delivery_events.indices().exists(i =>
      s.delivery_events[i].state == Stable and s.delivery_events[i].outcome == "delivered")

  // P-GS-TERM-01: Disbanded rejects all local and inbound group traffic and terminal
  // states have no outgoing transition (group-state.md L121-L122).
  val P_GS_TERM_01 = and {
    s.transitions.indices().forall(i => not(TerminalStates.contains(s.transitions[i].src))),
    s.inbound_events.indices().forall(i =>
      (s.inbound_events[i].state == Disbanded) implies s.inbound_events[i].outcome == "rejected"),
    s.commit_events.indices().forall(i =>
      (s.commit_events[i].state == Disbanded) implies s.commit_events[i].outcome == "rejected"),
    s.app_events.indices().forall(i =>
      (s.app_events[i].state == Disbanded) implies s.app_events[i].outcome == "rejected"),
    s.delivery_events.indices().forall(i =>
      (s.delivery_events[i].state == Disbanded) implies s.delivery_events[i].outcome == "rejected"),
    (s.lifecycle == Disbanded) implies (s.convergence == Settled and s.candidates == List())
  }

  val NV_P_GS_TERM_01 = and {
    s.lifecycle == Disbanded,
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Disbanded and s.inbound_events[i].outcome == "rejected"),
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Disbanded and s.commit_events[i].outcome == "rejected")
  }

  // P-GS-REINIT-01: Reinitialized rejects local outbound commits and app payloads on
  // G_old, keeps history read-only, retains ReInitInfo and erases psk once G_new is
  // installed (group-state.md L122-L126).
  val P_GS_REINIT_01 = and {
    (s.lifecycle == Reinitialized) implies and {
      s.reinit_info,
      s.history_read_only,
      s.gnew_installed implies not(s.psk_present),
      not(s.gnew_installed) implies s.psk_present,
      s.canonical_epoch == s.terminal_epoch,
      s.convergence == Settled
    },
    s.transitions.indices().forall(i => s.transitions[i].src != Reinitialized),
    s.inbound_events.indices().forall(i =>
      (s.inbound_events[i].state == Reinitialized) implies s.inbound_events[i].outcome == "rejected"),
    s.commit_events.indices().forall(i =>
      (s.commit_events[i].state == Reinitialized) implies s.commit_events[i].outcome == "rejected"),
    s.app_events.indices().forall(i =>
      (s.app_events[i].state == Reinitialized) implies s.app_events[i].outcome == "rejected"),
    s.delivery_events.indices().forall(i =>
      (s.delivery_events[i].state == Reinitialized) implies s.delivery_events[i].outcome == "rejected"),
    s.reinit_events.indices().forall(i => {
      val e = s.reinit_events[i]
      (e.kind == "install_gnew") implies (e.gnew_installed and not(e.psk_present) and e.history_read_only)
    })
  }

  val NV_P_GS_REINIT_01 = and {
    s.lifecycle == Reinitialized,
    s.reinit_info,
    s.gnew_installed,
    not(s.psk_present),
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Reinitialized and s.inbound_events[i].outcome == "rejected"),
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Reinitialized and s.commit_events[i].outcome == "rejected")
  }

  // P-GS-UNREC-01: an Unrecoverable client stops applying changes, rejects outbound
  // traffic, does not choose the current local state, and leaves only through a
  // verified repair path (group-state.md L26-L28, L158-L159, L166-L167).
  val P_GS_UNREC_01 = and {
    (s.lifecycle == Unrecoverable) implies s.convergence == Blocked,
    s.transitions.indices().forall(i => {
      val t = s.transitions[i]
      (t.src == Unrecoverable) implies (t.dst == Stable and t.cause == "repair")
    }),
    s.repair_events.indices().forall(i => {
      val e = s.repair_events[i]
      e.from == Unrecoverable and AllowedRepairPaths.contains(e.path)
    }),
    s.epoch_events.indices().forall(i => s.epoch_events[i].state != Unrecoverable),
    s.inbound_events.indices().forall(i =>
      (s.inbound_events[i].state == Unrecoverable) implies s.inbound_events[i].outcome == "retained"),
    s.commit_events.indices().forall(i =>
      (s.commit_events[i].state == Unrecoverable) implies s.commit_events[i].outcome == "rejected"),
    s.app_events.indices().forall(i =>
      (s.app_events[i].state == Unrecoverable) implies s.app_events[i].outcome == "rejected"),
    s.delivery_events.indices().forall(i =>
      (s.delivery_events[i].state == Unrecoverable) implies s.delivery_events[i].outcome == "rejected")
  }

  val NV_P_GS_UNREC_01 = and {
    s.repair_events.indices().exists(i => s.repair_events[i].from == Unrecoverable),
    s.inbound_events.indices().exists(i =>
      s.inbound_events[i].state == Unrecoverable and s.inbound_events[i].outcome == "retained"),
    s.commit_events.indices().exists(i =>
      s.commit_events[i].state == Unrecoverable and s.commit_events[i].outcome == "rejected")
  }

  // P-GS-ABANDON-01: a wholly unapplied frozen batch is abandoned only under the
  // all-input restart exception (group-state.md L162-L163).
  val P_GS_ABANDON_01 = and {
    s.abandon_events.indices().forall(i => {
      val e = s.abandon_events[i]
      and {
        e.batch.size() > 0,
        e.abandoned implies e.all_input,
        not(e.all_input) implies not(e.abandoned)
      }
    })
  }

  val NV_P_GS_ABANDON_01 = and {
    s.abandon_events.indices().exists(i =>
      s.abandon_events[i].abandoned and s.abandon_events[i].all_input),
    s.abandon_events.indices().exists(i =>
      not(s.abandon_events[i].abandoned) and not(s.abandon_events[i].all_input))
  }

  // P-GS-CONVSTATUS-01: convergence status appears only in its legal lifecycle
  // combinations and Settled does not infer transport synchronization
  // (group-state.md L176-L199, L183-L184).
  val P_GS_CONVSTATUS_01 = and {
    ConvergenceStatuses.contains(s.convergence),
    not(Set(PendingPublish, Merging).contains(s.lifecycle)) implies legalPair(s.lifecycle, s.convergence),
    s.status_events.indices().forall(i => {
      val e = s.status_events[i]
      and {
        ConvergenceStatuses.contains(e.prev) and ConvergenceStatuses.contains(e.next),
        (e.next == Settled) implies (e.sync_before == e.sync_after),
        not(Set(PendingPublish, Merging).contains(e.state)) implies legalPair(e.state, e.next)
      }
    }),
    (s.lifecycle == Recovering) implies s.convergence != Settled
  }

  val NV_P_GS_CONVSTATUS_01 = and {
    s.status_events.indices().exists(i =>
      s.status_events[i].next == Settled and not(s.status_events[i].sync_after)),
    s.status_events.indices().exists(i => s.status_events[i].next == Syncing),
    s.status_events.indices().exists(i => s.status_events[i].next == Resolving),
    s.status_events.indices().exists(i => s.status_events[i].next == Blocked)
  }

  // P-GS-STAGED-01: a staged commit created before branch selection is not reused
  // after convergence changes the canonical state (group-state.md L220-L221).
  val P_GS_STAGED_01 = and {
    s.staged_events.indices().forall(i => {
      val e = s.staged_events[i]
      and {
        (e.outcome == "accepted") implies (e.staged_epoch == e.canonical_epoch),
        (e.outcome == "rejected") implies (e.staged_epoch != e.canonical_epoch),
        e.outcome == "accepted" or e.outcome == "rejected"
      }
    }),
    s.branch_events.indices().forall(i => {
      val b = s.branch_events[i]
      b.applied implies b.to_epoch == b.from_epoch + 1
    })
  }

  val NV_P_GS_STAGED_01 = and {
    s.staged_events.indices().exists(i =>
      s.staged_events[i].outcome == "rejected" and s.staged_events[i].staged_epoch != s.staged_events[i].canonical_epoch),
    s.staged_events.indices().exists(i =>
      s.staged_events[i].outcome == "accepted" and s.staged_events[i].staged_epoch == s.staged_events[i].canonical_epoch),
    s.branch_events.indices().exists(i => s.branch_events[i].applied)
  }

  // Witnesses.
  run PropertyWitness_P_GS_CANON_01 = init
    .then(receiveInbound(1))
    .then(enterRecovering("fork"))
    .then(all { assert(s.visible.size() == 1 and s.candidates.length() == 1 and s.visible == Set(2)), s' = s })
    .expect(P_GS_CANON_01 and NV_P_GS_CANON_01 and s.canonical_epoch == 2 and s.lifecycle == Recovering)

  run PropertyWitness_P_GS_STABLE_01 = init
    .then(receiveInbound(1))
    .then(requestAppPayload("queue"))
    .then(emitApp(1))
    .then(prepareLocalCommit)
    .expect(P_GS_STABLE_01 and NV_P_GS_STABLE_01 and s.delivered == List(1) and
      s.applied == Set(1) and s.lifecycle == PendingPublish and s.canonical_epoch == 2)

  run PropertyWitness_P_GS_COMMIT_01 = init
    .then(prepareLocalCommit)
    .then(requestLocalCommit("reject"))
    .then(confirmPublish)
    .then(requestLocalCommit("reject"))
    .then(enterUnrecoverable)
    .then(requestLocalCommit("reject"))
    .then(repairUnrecoverable("restore"))
    .then(enterRecovering("fork"))
    .then(requestLocalCommit("reject"))
    .expect(P_GS_COMMIT_01 and NV_P_GS_COMMIT_01 and NV_P_GS_COMMIT_01_MERGING and
      NV_P_GS_COMMIT_01_RECOVERING and NV_P_GS_COMMIT_01_UNRECOVERABLE and s.lifecycle == Recovering and
      s.commit_events.length() == 5)

  run PropertyWitness_P_GS_OUTBOUND_01 = init
    .then(startPass)
    .then(requestLocalCommit("queue"))
    .then(requestLocalCommit("reject"))
    .then(requestAppPayload("queue"))
    .then(requestAppPayload("reject"))
    .then(freezeBatch)
    .then(requestAppPayload("queue"))
    .then(resolvePass)
    .then(requestAppPayload("queue"))
    .expect(P_GS_OUTBOUND_01 and NV_P_GS_OUTBOUND_01 and s.convergence == Settled and
      s.app_events[3].outcome == "prepared" and s.canonical_epoch == 1)

  run PropertyWitness_P_GS_RETAIN_01 = init
    .then(prepareLocalCommit)
    .then(receiveInbound(1))
    .then(confirmPublish)
    .then(receiveInbound(2))
    .then(enterUnrecoverable)
    .then(receiveInbound(3))
    .then(repairUnrecoverable("restore"))
    .then(applyRetainedInbound(1))
    .then(enterRecovering("disband"))
    .then(selectBranch("disband"))
    .then(receiveInbound(2))
    .expect(P_GS_RETAIN_01 and NV_P_GS_RETAIN_01 and NV_P_GS_RETAIN_01_MERGING and
      NV_P_GS_RETAIN_01_UNRECOVERABLE and NV_P_GS_RETAIN_01_APPLIED and NV_P_GS_RETAIN_01_REJECTED and s.lifecycle == Disbanded and
      s.applied == Set(1) and s.retained == Set(2, 3) and s.canonical_epoch == 3)

  run PropertyWitness_P_GS_RECOVER_01 = init
    .then(prepareLocalCommit)
    .then(receiveInbound(1))
    .then(failPublish)
    .then(enterRecovering("fork"))
    .then(replayRetained(1))
    .then(emitApp(1))
    .then(requestLocalCommit("reject"))
    .then(requestAppPayload("queue"))
    .then(freezeBatch)
    .then(selectBranch("fork"))
    .then(emitApp(1))
    .expect(P_GS_RECOVER_01 and NV_P_GS_RECOVER_01 and NV_P_GS_RECOVER_01_HELD and
      NV_P_GS_RECOVER_01_BRANCH and NV_P_GS_RECOVER_01_DELIVERED and s.lifecycle == Stable and
      s.convergence == Settled and s.replays == 1 and s.delivered == List(1) and
      s.recovery_events.length() == 1 and s.branch_events.length() == 1)

  run PropertyWitness_P_GS_TERM_01 = init
    .then(enterRecovering("disband"))
    .then(selectBranch("disband"))
    .then(receiveInbound(1))
    .then(requestLocalCommit("reject"))
    .then(requestAppPayload("reject"))
    .then(emitApp(1))
    .expect(P_GS_TERM_01 and NV_P_GS_TERM_01 and s.lifecycle == Disbanded and
      s.terminal_epoch == 2 and s.canonical_epoch == 2 and s.candidates == List() and
      s.delivery_events[0].outcome == "rejected")

  run PropertyWitness_P_GS_REINIT_01 = init
    .then(enterRecovering("reinit"))
    .then(selectBranch("reinit"))
    .then(receiveInbound(1))
    .then(requestLocalCommit("reject"))
    .then(requestAppPayload("reject"))
    .then(emitApp(1))
    .then(installGNew)
    .expect(P_GS_REINIT_01 and NV_P_GS_REINIT_01 and s.lifecycle == Reinitialized and
      s.gnew_installed and not(s.psk_present) and s.reinit_info and s.history_read_only and
      s.reinit_events.length() == 1 and s.canonical_epoch == 2)

  run PropertyWitness_P_GS_UNREC_01 = init
    .then(prepareLocalCommit)
    .then(receiveInbound(1))
    .then(enterUnrecoverable)
    .then(requestLocalCommit("reject"))
    .then(requestAppPayload("reject"))
    .then(emitApp(1))
    .then(receiveInbound(2))
    .then(repairUnrecoverable("restore"))
    .expect(P_GS_UNREC_01 and NV_P_GS_UNREC_01 and s.lifecycle == Stable and
      s.convergence == Settled and s.canonical_epoch == 1 and s.repair_events.length() == 1 and
      s.repair_events[0].path == "restore")

  run PropertyWitness_P_GS_ABANDON_01 = init
    .then(startPass)
    .then(receiveInbound(1))
    .then(freezeBatch)
    .then(setAllInputRestart(false))
    .then(abandonFrozenBatch)
    .then(setAllInputRestart(true))
    .then(abandonFrozenBatch)
    .expect(P_GS_ABANDON_01 and NV_P_GS_ABANDON_01 and s.frozen_batch == Set() and
      s.abandon_events.length() == 2 and s.abandon_events[0].abandoned == false and
      s.abandon_events[1].abandoned == true)

  run PropertyWitness_P_GS_CONVSTATUS_01 = init
    .then(startPass)
    .then(freezeBatch)
    .then(resolvePass)
    .then(startPass)
    .then(blockPass("resource"))
    .then(resumeBlocked)
    .then(freezeBatch)
    .then(resolvePass)
    .expect(P_GS_CONVSTATUS_01 and NV_P_GS_CONVSTATUS_01 and s.lifecycle == Stable and
      s.convergence == Settled and s.transport_synced == false and s.status_events.length() >= 5)

  run PropertyWitness_P_GS_STAGED_01 = init
    .then(prepareLocalCommit)
    .then(failPublish)
    .then(enterRecovering("fork"))
    .then(selectBranch("fork"))
    .then(reuseStaged)
    .then(prepareLocalCommit)
    .then(reuseStaged)
    .expect(P_GS_STAGED_01 and NV_P_GS_STAGED_01 and s.staged_events.length() == 2 and
      s.staged_events[0].outcome == "rejected" and s.staged_events[0].staged_epoch == 1 and
      s.staged_events[0].canonical_epoch == 2 and s.staged_events[1].outcome == "accepted")

  // ---- Inductive invariant for P-GS-REINIT-01 (scripts/inductive_checks.py) ----
  // Checked by Apalache in three phases: init => IND, IND and step => IND' from every state
  // INDGEN_P_GS_REINIT_01 produces (unbounded integers, the model's message ids {1, 2, 3}),
  // and IND => P_GS_REINIT_01. Lists are generated with apalache::generate(IndListCap):
  // pre-states carry logs of at most IndListCap arbitrary entries. Every log is written
  // only by append (candidates is also reset to List()), no update reads an event log,
  // and the guard of selectBranch reads candidates only through "some entry has branch
  // kind", so the check over logs of at most one entry already covers every log length
  // (the P_GS_REINIT_01 log conjuncts are per entry and read no other state).
  pure val IndMsgIds = Set(1, 2, 3)
  pure val IndListCap = 3

  val IND_TYPE_GS = and {
    s.visible.size() == 1,
    s.retained.subseteq(IndMsgIds),
    s.applied.subseteq(IndMsgIds),
    s.frozen_batch.subseteq(IndMsgIds)
  }

  val IND_LEMMAS_GS_REINIT = and {
    // G_new is installed only on a Reinitialized predecessor, which is absorbing
    s.gnew_installed implies s.lifecycle == Reinitialized
  }

  val IND_P_GS_REINIT_01 = and { IND_TYPE_GS, P_GS_REINIT_01, IND_LEMMAS_GS_REINIT }

  action INDGEN_P_GS_REINIT_01 = {
    nondet lifecycle = Int.oneOf()
    nondet convergence = Int.oneOf()
    nondet canonical_id = Int.oneOf()
    nondet canonical_epoch = Int.oneOf()
    nondet vis = Int.oneOf()
    nondet candidates: List[Candidate] = apalache::generate(IndListCap)
    nondet pending_id = Int.oneOf()
    nondet staged_epoch = Int.oneOf()
    nondet staged_valid = Set(true, false).oneOf()
    nondet retained = powerset(IndMsgIds).oneOf()
    nondet applied = powerset(IndMsgIds).oneOf()
    nondet delivered: List[int] = apalache::generate(IndListCap)
    nondet commit_events: List[Event] = apalache::generate(IndListCap)
    nondet app_events: List[Event] = apalache::generate(IndListCap)
    nondet inbound_events: List[InboundEvent] = apalache::generate(IndListCap)
    nondet delivery_events: List[Event] = apalache::generate(IndListCap)
    nondet recovery_events: List[Event] = apalache::generate(IndListCap)
    nondet status_events: List[StatusEvent] = apalache::generate(IndListCap)
    nondet transitions: List[TransitionEvent] = apalache::generate(IndListCap)
    nondet epoch_events: List[EpochEvent] = apalache::generate(IndListCap)
    nondet repair_events: List[RepairEvent] = apalache::generate(IndListCap)
    nondet abandon_events: List[AbandonEvent] = apalache::generate(IndListCap)
    nondet branch_events: List[BranchEvent] = apalache::generate(IndListCap)
    nondet staged_events: List[StagedEvent] = apalache::generate(IndListCap)
    nondet reinit_events: List[ReinitEvent] = apalache::generate(IndListCap)
    nondet transport_synced = Set(true, false).oneOf()
    nondet frozen_batch = powerset(IndMsgIds).oneOf()
    nondet flags = tuples(Set(true, false), Set(true, false), Set(true, false), Set(true, false), Set(true, false)).oneOf()
    nondet terminal_epoch = Int.oneOf()
    nondet replays = Int.oneOf()
    nondet next_id = Int.oneOf()
    val st: GSState = {
      lifecycle: lifecycle, convergence: convergence, canonical_id: canonical_id,
      canonical_epoch: canonical_epoch, visible: Set(vis), candidates: candidates,
      pending_id: pending_id, staged_epoch: staged_epoch, staged_valid: staged_valid,
      retained: retained, applied: applied, delivered: delivered, commit_events: commit_events,
      app_events: app_events, inbound_events: inbound_events, delivery_events: delivery_events,
      recovery_events: recovery_events, status_events: status_events, transitions: transitions,
      epoch_events: epoch_events, repair_events: repair_events, abandon_events: abandon_events,
      branch_events: branch_events, staged_events: staged_events, reinit_events: reinit_events,
      transport_synced: transport_synced, frozen_batch: frozen_batch,
      all_input_restart: flags._1, reinit_info: flags._2, psk_present: flags._3,
      gnew_installed: flags._4, history_read_only: flags._5, terminal_epoch: terminal_epoch,
      replays: replays, next_id: next_id
    }
    all { s' = st, IND_P_GS_REINIT_01 }
  }

  // Non-vacuity: the state PropertyWitness_P_GS_REINIT_01 reaches after seven steps satisfies the inductive invariant and
  // the property's non-vacuity predicate.
  run IndWitness_P_GS_REINIT_01 = PropertyWitness_P_GS_REINIT_01.expect(IND_P_GS_REINIT_01 and NV_P_GS_REINIT_01)
}
