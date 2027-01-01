// Joining / Welcome properties over the state machine in protocol/welcome.qnt.
// Upstream: spec-source/protocol-core/joining.md (J Lnn), with
// foundation/key-packages.md (KP Lnn) and features/ratchet-tree-reference.md
// (RTR Lnn) where joining.md refers to them.
//
// Every property is stated over protocol state (retained groups, KeyPackage
// store, remembered refusals, network contents, inviter Commits) and over the
// ghost record of the last finished attempt (`s.last`: durable state before
// and after, what the environment did, what the client kept). None of them
// calls a decision helper of the model.
module welcome_properties {
  import welcome.* from "../protocol/welcome"

  // Deliveries whose Welcome produced a group the joiner retains now.
  val joinedVia: Set[Delivery] =
    GroupIds.filter(g => s.dur.groups.get(g).present and s.dur.groups.get(g).via != 0)
      .map(g => s.net.get(s.dur.groups.get(g).via))

  // Deliveries made by the conforming inviter.
  val honest: Set[Delivery] =
    s.net.keys().filter(i => s.net.get(i).commit != 0).map(i => s.net.get(i))

  // The receiving flow is between step 3 and step 10 for delivery s.proc.d.
  val inFlight = s.proc.stage == "admitted" or s.proc.stage == "processed"
  // Step 4 has completed for delivery s.proc.d.
  val pastStep4 = s.proc.stage == "processed"

  // The last finished attempt created or replaced no group.
  val lastNoJoin = s.last.valid and s.last.after.groups == s.last.before.groups
  val lastJoin = s.last.valid and s.last.after.groups != s.last.before.groups

  // ------------------------------------------------------------ inviter side

  // P-JOIN-PUBLISH-01 (J L19-21, founding exception L23-33): every Welcome
  // delivery of a non-founding Commit exists only once that Commit's publish
  // obligation has succeeded.
  val P_JOIN_PUBLISH_01 = honest.forall(d =>
    s.commits.get(d.commit).founding or s.commits.get(d.commit).published)
  val NV_P_JOIN_PUBLISH_01 = honest.exists(d =>
    not(s.commits.get(d.commit).founding) and s.commits.get(d.commit).published)

  // P-JOIN-SOURCE-CHOICE-01 (J L37-45): an inviter's delivery carries a tree
  // reference only when every KeyPackage its Commit adds advertises the
  // reference feature, and it offers exactly one tree source.
  val P_JOIN_SOURCE_CHOICE_01 = honest.forall(d => and {
    d.has_ref implies s.commits.get(d.commit).adds.forall(k => RefAdvertisingKps.contains(k)),
    d.has_ref != d.w.inline_tree
  })
  val NV_P_JOIN_SOURCE_CHOICE_01 = honest.exists(d => d.has_ref)

  // P-JOIN-DELIVERIES-01 (J L62-66): each delivery names one KeyPackage its
  // Commit added, and a Commit whose Welcome fan-out is closed has a delivery
  // naming every KeyPackage it added.
  val P_JOIN_DELIVERIES_01 = and {
    honest.forall(d => s.commits.get(d.commit).adds.contains(d.named_kp)),
    1.to(MaxCommits).forall(cid =>
      s.commits.get(cid).fanout_done implies
        s.commits.get(cid).adds.forall(k =>
          honest.exists(d => d.commit == cid and d.named_kp == k)))
  }
  val NV_P_JOIN_DELIVERIES_01 = 1.to(MaxCommits).exists(cid =>
    s.commits.get(cid).fanout_done and s.commits.get(cid).adds.size() >= 2)

  // P-JOIN-CONTENT-01 (J L68-69): a delivery that carries a ratchet tree
  // reference contains only the EncryptedGroupSecrets entry for the KeyPackage
  // it names. (For inline deliveries this is SHOULD and left open.)
  val P_JOIN_CONTENT_01 = s.net.keys().forall(i =>
    (s.net.get(i).commit != 0 and s.net.get(i).has_ref) implies
      s.net.get(i).w.entries == Set(s.net.get(i).named_kp))
  val NV_P_JOIN_CONTENT_01 = honest.exists(d =>
    d.has_ref and s.commits.get(d.commit).adds.size() >= 2)

  // ------------------------------------------------------------- joiner side

  // P-JOIN-RECV-ADDRESS-01 (J L86 step 1, L199): no delivery addressed to
  // another account gets past step 1, and no retained group came from one.
  val P_JOIN_RECV_ADDRESS_01 = and {
    joinedVia.forall(d => d.to_account == OwnAccount),
    inFlight implies s.proc.d.to_account == OwnAccount
  }
  val NV_P_JOIN_RECV_ADDRESS_01 =
    s.last.valid and s.last.marked and s.last.d.unwrap_ok and s.last.d.to_account != OwnAccount

  // P-JOIN-RECV-NOFETCH-01 (J L87 step 2 before step 4; RTR L220): the device
  // never starts step 4, and so never fetches a referenced tree, for a
  // delivery that names a KeyPackage that is not its own.
  val P_JOIN_RECV_NOFETCH_01 = and {
    inFlight implies LocalKps.contains(s.proc.d.named_kp),
    (s.last.valid and s.last.fetch != "none") implies LocalKps.contains(s.last.d.named_kp)
  }
  val NV_P_JOIN_RECV_NOFETCH_01 =
    s.last.valid and s.last.marked and s.last.d.has_ref and
    s.last.d.unwrap_ok and s.last.d.to_account == OwnAccount and
    not(LocalKps.contains(s.last.d.named_kp))

  // P-JOIN-WRONGDEVICE-01 (J L74-77): a delivery naming another device's
  // KeyPackage leaves the durable state unchanged and never becomes a refusal
  // of the Welcome, so it cannot prevent processing of a delivery that names
  // this device's KeyPackage.
  val P_JOIN_WRONGDEVICE_01 = and {
    s.blocks.forall(b => LocalKps.contains(s.net.get(b.by).named_kp)),
    (s.last.valid and not(LocalKps.contains(s.last.d.named_kp))) implies
      s.last.after == s.last.before
  }
  val NV_P_JOIN_WRONGDEVICE_01 =
    s.last.valid and s.last.marked and s.last.d.unwrap_ok and
    s.last.d.to_account == OwnAccount and s.last.d.named_kp == SiblingKp

  // P-JOIN-SOURCE-REJECT-01 (J L45-46, L72, L202-203): only a delivery with
  // exactly one tree source, and one entry when that source is a reference,
  // completes step 4 or yields a group; and a delivery is refused for its tree
  // source or entry count only when that is what is wrong with it, so an
  // inline Welcome with one or several entries is not refused on that ground.
  val P_JOIN_SOURCE_REJECT_01 = and {
    joinedVia.forall(d =>
      d.w.inline_tree != d.has_ref and (d.has_ref implies d.w.entries.size() == 1)),
    pastStep4 implies and {
      s.proc.d.w.inline_tree != s.proc.d.has_ref,
      s.proc.d.has_ref implies s.proc.d.w.entries.size() == 1
    },
    (s.last.valid and s.last.reason == "tree_source") implies
      s.last.d.w.inline_tree == s.last.d.has_ref,
    (s.last.valid and s.last.reason == "ref_multi_entry") implies
      (s.last.d.has_ref and s.last.d.w.entries.size() != 1)
  }
  val NV_P_JOIN_SOURCE_REJECT_01 =
    s.last.valid and s.last.marked and s.last.tentative and
    s.last.d.w.inline_tree == s.last.d.has_ref and lastNoJoin

  // P-JOIN-TREE-UNAVAILABLE-01 (J L132-134; RTR L248-250): when no locator
  // serves the referenced tree the delivery is kept, gets no terminal marker,
  // is not a refusal of its Welcome, and the durable state is unchanged.
  val P_JOIN_TREE_UNAVAILABLE_01 =
    (s.last.valid and s.last.fetch == "unserved") implies and {
      s.last.kept,
      not(s.last.marked),
      s.last.after == s.last.before,
      not(s.blocks.exists(b => b.by == s.last.d.did))
    }
  val NV_P_JOIN_TREE_UNAVAILABLE_01 = s.last.valid and s.last.fetch == "unserved"

  // P-JOIN-REFFAIL-01 (J L134-136; RTR L243-255): a failure of the reference
  // rejects that delivery only. A remembered refusal of a whole Welcome never
  // rests on a delivery whose reference, or the tree behind it, was at fault.
  val P_JOIN_REFFAIL_01 = s.blocks.forall(b => {
    val d = s.net.get(b.by)
    d.has_ref implies or {
      s.declined.contains(b.wid),
      d.ref_bytes_ok and d.w.mls_ok and not(d.w.inline_tree) and d.w.entries.size() == 1
    }
  })
  val NV_P_JOIN_REFFAIL_01 =
    s.last.valid and s.last.marked and s.last.fetch == "served" and lastNoJoin and
    (not(s.last.d.ref_bytes_ok) or not(s.last.d.w.mls_ok))

  // P-JOIN-RECV-PROOFS-01 (J L98-101 step 5, L207): no retained group came
  // from a Welcome in which a member leaf fails the account proof checks.
  val P_JOIN_RECV_PROOFS_01 = GroupIds.forall(g =>
    (s.dur.groups.get(g).present and s.dur.groups.get(g).via != 0) implies
      s.net.get(s.dur.groups.get(g).via).w.proofs_ok)
  val NV_P_JOIN_RECV_PROOFS_01 =
    s.last.valid and s.last.marked and s.last.tentative and lastNoJoin and
    not(s.last.d.w.proofs_ok) and s.last.reason == "proofs"

  // P-JOIN-AUTHENTICATE-01 (J L102 step 6, L164-165, L208): the joiner joins
  // only when the Welcome author is identified as a member leaf and that
  // author's account identity is authenticated. (Presenting the identity to
  // the user is SHOULD and left open.)
  val P_JOIN_AUTHENTICATE_01 = GroupIds.forall(g =>
    (s.dur.groups.get(g).present and s.dur.groups.get(g).via != 0) implies and {
      s.net.get(s.dur.groups.get(g).via).w.author_leaf_ok,
      s.net.get(s.dur.groups.get(g).via).w.author_id_ok
    })
  val NV_P_JOIN_AUTHENTICATE_01 =
    s.last.valid and s.last.marked and lastNoJoin and
    (s.last.reason == "author_unidentified" or s.last.reason == "author_identity")

  // P-JOIN-RECV-STATE-01 (J L103 step 7, L209): no retained group came from a
  // Welcome whose resulting state lacks required Marmot state.
  val P_JOIN_RECV_STATE_01 = GroupIds.forall(g =>
    (s.dur.groups.get(g).present and s.dur.groups.get(g).via != 0) implies
      s.net.get(s.dur.groups.get(g).via).w.state_ok)
  val NV_P_JOIN_RECV_STATE_01 =
    s.last.valid and s.last.marked and lastNoJoin and s.last.reason == "state"

  // P-JOIN-AUTHOR-01 (J L104-108 step 8, L219-222): every retained group came
  // from a Welcome whose author is an active admin of the resulting state, or
  // is the joiner's own account in a state requiring account-devices.v1.
  val P_JOIN_AUTHOR_01 = GroupIds.forall(g => {
    val gr = s.dur.groups.get(g)
    (gr.present and gr.via != 0) implies or {
      s.net.get(gr.via).w.author_admin,
      s.net.get(gr.via).w.author == OwnAccount and s.net.get(gr.via).w.requires_ad
    }
  })
  val NV_P_JOIN_AUTHOR_01 =
    s.last.valid and s.last.marked and lastNoJoin and s.last.reason == "authorization_failed"

  // P-JOIN-RETAINEDID-01 (J L109-110 step 9, L144-147): a Welcome never
  // replaces or merges into a retained group. Every step-10 store of a group
  // id after the first is preceded by an explicit discard of that group.
  val P_JOIN_RETAINEDID_01 = GroupIds.forall(g => {
    val gr = s.dur.groups.get(g)
    and {
      gr.joins <= gr.discards + 1,
      gr.present iff gr.joins == gr.discards + 1
    }
  })
  val NV_P_JOIN_RETAINEDID_01 =
    s.last.valid and s.last.marked and s.last.tentative and lastNoJoin and
    s.last.before.groups.get(s.last.d.w.group).present and
    s.last.reason == "group_id_retained"

  // P-JOIN-REJECT-01 (J L196-223, the listed conditions not owned by a more
  // specific property above): no retained group came from a delivery that
  // fails transport unwrapping, is not an MLS Welcome, names a KeyPackage that
  // is not local, has no usable entry or tree, or requires an unsupported
  // capability or a failed feature check.
  val P_JOIN_REJECT_01 = GroupIds.forall(g => {
    val gr = s.dur.groups.get(g)
    (gr.present and gr.via != 0) implies and {
      s.net.get(gr.via).unwrap_ok,
      s.net.get(gr.via).is_welcome,
      LocalKps.contains(s.net.get(gr.via).named_kp),
      s.net.get(gr.via).w.entries.contains(s.net.get(gr.via).named_kp),
      s.net.get(gr.via).w.mls_ok,
      s.net.get(gr.via).has_ref implies s.net.get(gr.via).ref_bytes_ok,
      s.net.get(gr.via).w.caps_ok,
      s.net.get(gr.via).w.feature_ok
    }
  })
  val NV_P_JOIN_REJECT_01 =
    s.last.valid and s.last.marked and lastNoJoin and
    (not(s.last.d.unwrap_ok) or not(s.last.d.is_welcome) or not(s.last.d.w.caps_ok) or
     not(s.last.d.w.feature_ok) or not(s.last.d.w.mls_ok))

  // P-JOIN-ENVELOPE-01 (J L79-80; L48-50): the group a Welcome yields is the
  // one MLS processing binds, never one chosen by the delivery envelope.
  val P_JOIN_ENVELOPE_01 = GroupIds.forall(g => {
    val gr = s.dur.groups.get(g)
    (gr.present and gr.via != 0) implies s.net.get(gr.via).w.group == g
  })
  val NV_P_JOIN_ENVELOPE_01 = GroupIds.exists(g => {
    val gr = s.dur.groups.get(g)
    gr.present and gr.via != 0 and s.net.get(gr.via).hint_group != g
  })

  // P-JOIN-ATOMIC-01 (J L120-125, L183-185): while steps 4-9 run, and after
  // any attempt that did not join (refused, held, pin hold, crash), the
  // KeyPackage store, init_key material, group state and resumption PSK are
  // exactly as they were before processing.
  val P_JOIN_ATOMIC_01 = and {
    inFlight implies s.dur == s.proc.before,
    lastNoJoin implies s.last.after == s.last.before
  }
  val NV_P_JOIN_ATOMIC_01 = s.last.valid and s.last.tentative and lastNoJoin

  // P-JOIN-ROLLBACK-01 (J L125-127): when MLS processing consumes KeyPackage
  // material before exposing the group, that consumption is staged: the
  // durable init_key is still there while it is staged, and once the attempt
  // ends nothing staged remains.
  val P_JOIN_ROLLBACK_01 = and {
    not(inFlight) implies s.staged == Set(),
    s.staged.forall(k => LocalKps.contains(k) and s.dur.kp.get(k).init_key)
  }
  val NV_P_JOIN_ROLLBACK_01 =
    s.last.valid and s.last.early and s.last.marked and lastNoJoin

  // P-JOIN-REFUSAL-01 (J L188-194): a delivery is left unprocessed because of
  // an earlier refusal only when its Welcome alone makes refusal certain (or
  // the user declined the invitation). Refusals that depend on the delivery or
  // on local state that can change never stop another delivery.
  def welcomeAloneDefect(w: Welcome): bool = or {
    w.inline_tree and not(w.mls_ok),
    not(w.proofs_ok),
    not(w.author_leaf_ok),
    not(w.author_id_ok),
    not(w.state_ok),
    not(w.author_admin) and not(w.author == OwnAccount and w.requires_ad)
  }
  val P_JOIN_REFUSAL_01 = and {
    s.skipped.forall(i =>
      welcomeAloneDefect(s.net.get(i).w) or s.declined.contains(s.net.get(i).w.wid)),
    s.blocks.forall(b =>
      welcomeAloneDefect(s.net.get(b.by).w) or s.declined.contains(b.wid))
  }
  val NV_P_JOIN_REFUSAL_01 = s.skipped != Set()

  // P-JOIN-RECV-STORE-01 (J L114 step 10, L127-130): a successful attempt
  // stores the group under the Welcome's group id, from that delivery, and
  // marks the named KeyPackage consumed.
  val P_JOIN_RECV_STORE_01 = and {
    lastJoin implies and {
      s.last.after.groups.get(s.last.d.w.group).present,
      s.last.after.groups.get(s.last.d.w.group).via == s.last.d.did,
      LocalKps.contains(s.last.d.named_kp),
      LocalKps.contains(s.last.d.named_kp) implies
        s.last.after.kp.get(s.last.d.named_kp).consumed
    },
    joinedVia.forall(d =>
      LocalKps.contains(d.named_kp) implies s.dur.kp.get(d.named_kp).consumed)
  }
  val NV_P_JOIN_RECV_STORE_01 = lastJoin

  // P-JOIN-RECV-INITKEY-01 (J L116 step 12; KP L302-304): once steps 11-12
  // are no longer pending for a consumed non-last-resort KeyPackage, its
  // init_key is deleted. Pending work survives a restart.
  val P_JOIN_RECV_INITKEY_01 = LocalKps.forall(k =>
    (s.dur.kp.get(k).consumed and not(LastResortKps.contains(k)) and
     not(s.dur.pending.contains(k))) implies not(s.dur.kp.get(k).init_key))
  val NV_P_JOIN_RECV_INITKEY_01 = LocalKps.exists(k =>
    s.dur.kp.get(k).consumed and not(LastResortKps.contains(k)) and
    not(s.dur.pending.contains(k)))

  // ----------------------------------------------------------------- witness
  // advInjectWith(defect, group, kp, useRef, multi, authorOwn, pin, reinit, hint)

  run PropertyWitness_P_JOIN_PUBLISH_01 = initWith(false)
    .then(inviterCommitWith(1, Set(1), false, false, true))
    .then(inviterSendWelcomeWith(1, 1))
    .expect(P_JOIN_PUBLISH_01 and s.net.keys() == Set())
    .then(inviterCommitPublishedWith(1))
    .then(inviterSendWelcomeWith(1, 1))
    .expect(P_JOIN_PUBLISH_01 and NV_P_JOIN_PUBLISH_01 and s.net.keys() == Set(1))

  run PropertyWitness_P_JOIN_SOURCE_CHOICE_01 = initWith(false)
    .then(inviterCommitWith(1, Set(2, 3), true, true, true))
    .then(inviterSendWelcomeWith(1, 2))
    .expect(P_JOIN_SOURCE_CHOICE_01 and not(s.net.get(1).has_ref) and s.net.get(1).w.inline_tree)
    .then(inviterCommitWith(2, Set(1, 3), true, true, true))
    .then(inviterSendWelcomeWith(2, 1))
    .expect(P_JOIN_SOURCE_CHOICE_01 and NV_P_JOIN_SOURCE_CHOICE_01 and s.net.get(2).has_ref)

  run PropertyWitness_P_JOIN_DELIVERIES_01 = initWith(false)
    .then(inviterCommitWith(1, Set(1, 3), false, true, true))
    .then(inviterSendWelcomeWith(1, 1))
    .then(inviterFanoutDoneWith(1))
    .expect(P_JOIN_DELIVERIES_01 and not(s.commits.get(1).fanout_done))
    .then(inviterSendWelcomeWith(1, 3))
    .then(inviterFanoutDoneWith(1))
    .expect(P_JOIN_DELIVERIES_01 and NV_P_JOIN_DELIVERIES_01)

  run PropertyWitness_P_JOIN_CONTENT_01 = initWith(false)
    .then(inviterCommitWith(1, Set(1, 3), true, true, false))
    .then(inviterSendWelcomeWith(1, 1))
    .expect(P_JOIN_CONTENT_01 and NV_P_JOIN_CONTENT_01 and s.net.get(1).w.entries == Set(1))

  run PropertyWitness_P_JOIN_RECV_ADDRESS_01 = initWith(false)
    .then(advInjectWith("other_account", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .expect(P_JOIN_RECV_ADDRESS_01 and NV_P_JOIN_RECV_ADDRESS_01 and
      s.proc.stage == "idle" and s.last.category == "wrong_recipient")

  run PropertyWitness_P_JOIN_RECV_NOFETCH_01 = initWith(false)
    .then(advInjectWith("sibling_kp", 1, 1, true, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .expect(P_JOIN_RECV_NOFETCH_01 and NV_P_JOIN_RECV_NOFETCH_01 and
      s.proc.stage == "idle" and s.last.fetch == "none")

  run PropertyWitness_P_JOIN_WRONGDEVICE_01 = initWith(false)
    .then(inviterCommitWith(1, Set(1, 3), false, true, false))
    .then(inviterSendWelcomeWith(1, 3))
    .then(inviterSendWelcomeWith(1, 1))
    .then(recvBeginWith(1))
    .expect(P_JOIN_WRONGDEVICE_01 and NV_P_JOIN_WRONGDEVICE_01 and s.blocks == Set() and
      s.net.get(1).w == s.net.get(2).w and s.last.category == "wrong_recipient")
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_WRONGDEVICE_01 and s.dur.groups.get(1).present and
      s.dur.groups.get(1).via == 2)

  run PropertyWitness_P_JOIN_SOURCE_REJECT_01 = initWith(false)
    .then(advInjectWith("both_sources", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .expect(P_JOIN_SOURCE_REJECT_01 and NV_P_JOIN_SOURCE_REJECT_01 and
      s.last.reason == "tree_source")
    .then(advInjectWith("none", 1, 1, false, true, false, false, false, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_SOURCE_REJECT_01 and s.net.get(2).w.entries.size() == 2 and
      s.dur.groups.get(1).present)

  run PropertyWitness_P_JOIN_TREE_UNAVAILABLE_01 = initWith(false)
    .then(advInjectWith("none", 1, 1, true, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(false, false, false))
    .expect(P_JOIN_TREE_UNAVAILABLE_01 and NV_P_JOIN_TREE_UNAVAILABLE_01 and
      s.held == Set(1) and s.done == Set() and s.proc.stage == "idle")
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_TREE_UNAVAILABLE_01 and s.dur.groups.get(1).present and s.held == Set())

  run PropertyWitness_P_JOIN_REFFAIL_01 = initWith(false)
    .then(advInjectWith("mls", 1, 1, true, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, true))
    .expect(P_JOIN_REFFAIL_01 and NV_P_JOIN_REFFAIL_01 and s.blocks == Set() and
      s.done == Set(1))
    .then(advRewrapWith(1, 1, false, true, 1))
    .then(recvBeginWith(2))
    .expect(P_JOIN_REFFAIL_01 and s.skipped == Set() and s.proc.stage == "admitted")

  run PropertyWitness_P_JOIN_RECV_PROOFS_01 = initWith(false)
    .then(advInjectWith("proofs", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_RECV_PROOFS_01 and NV_P_JOIN_RECV_PROOFS_01 and
      not(s.dur.groups.get(1).present))

  run PropertyWitness_P_JOIN_AUTHENTICATE_01 = initWith(false)
    .then(advInjectWith("author_id", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(false, false, false))
    .expect(P_JOIN_AUTHENTICATE_01 and NV_P_JOIN_AUTHENTICATE_01 and
      not(s.dur.groups.get(1).present))
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(false, false, false))
    .expect(P_JOIN_AUTHENTICATE_01 and s.dur.groups.get(1).present)

  run PropertyWitness_P_JOIN_RECV_STATE_01 = initWith(false)
    .then(advInjectWith("state", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_RECV_STATE_01 and NV_P_JOIN_RECV_STATE_01 and
      not(s.dur.groups.get(1).present))

  run PropertyWitness_P_JOIN_AUTHOR_01 = initWith(false)
    .then(advInjectWith("own_no_ad", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_AUTHOR_01 and NV_P_JOIN_AUTHOR_01 and not(s.dur.groups.get(1).present) and
      s.last.category == "authorization_failed")
    .then(advInjectWith("none", 1, 1, false, false, true, false, false, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_AUTHOR_01 and s.dur.groups.get(1).present and
      s.net.get(2).w.author == OwnAccount)

  run PropertyWitness_P_JOIN_RETAINEDID_01 = initWith(true)
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_RETAINEDID_01 and NV_P_JOIN_RETAINEDID_01 and
      s.dur.groups.get(1).via == 0 and s.dur.kp.get(1) == FreshKp)
    .then(discardGroupWith(1))
    .then(advRewrapWith(1, 1, false, true, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_RETAINEDID_01 and s.dur.groups.get(1).present and
      s.dur.groups.get(1).via == 2 and s.dur.groups.get(1).joins == 2)

  run PropertyWitness_P_JOIN_REJECT_01 = initWith(false)
    .then(advInjectWith("caps", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_REJECT_01 and NV_P_JOIN_REJECT_01 and not(s.dur.groups.get(1).present) and
      s.last.category == "unsupported_required_feature")
    .then(advInjectWith("not_welcome", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(2))
    .expect(P_JOIN_REJECT_01 and NV_P_JOIN_REJECT_01 and s.last.category == "invalid_encoding")

  run PropertyWitness_P_JOIN_ENVELOPE_01 = initWith(false)
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 2))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_ENVELOPE_01 and NV_P_JOIN_ENVELOPE_01 and s.dur.groups.get(1).present and
      not(s.dur.groups.get(2).present))

  run PropertyWitness_P_JOIN_ATOMIC_01 = initWith(false)
    .then(advInjectWith("proofs", 1, 1, false, false, false, false, true, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, true, false))
    .expect(P_JOIN_ATOMIC_01 and s.proc.stage == "processed")
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_ATOMIC_01 and NV_P_JOIN_ATOMIC_01 and s.dur.psk and
      s.dur.kp.get(1) == FreshKp)
    .then(advInjectWith("none", 1, 1, false, false, false, true, false, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, true, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_ATOMIC_01 and NV_P_JOIN_ATOMIC_01 and s.pin_held == Set(2) and
      not(s.last.marked) and s.dur.kp.get(1) == FreshKp)
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, true, false))
    .then(crash)
    .expect(P_JOIN_ATOMIC_01 and NV_P_JOIN_ATOMIC_01 and s.last.reason == "crash" and
      s.dur.kp.get(1) == FreshKp and not(s.dur.groups.get(1).present))

  run PropertyWitness_P_JOIN_ROLLBACK_01 = initWith(false)
    .then(advInjectWith("state", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, true, false))
    .expect(P_JOIN_ROLLBACK_01 and s.staged == Set(1) and s.dur.kp.get(1).init_key)
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_ROLLBACK_01 and NV_P_JOIN_ROLLBACK_01 and s.staged == Set())
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, true, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_ROLLBACK_01 and s.dur.groups.get(1).present and s.staged == Set())

  run PropertyWitness_P_JOIN_REFUSAL_01 = initWith(true)
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, true))
    .then(advRewrapWith(1, 1, false, true, 1))
    .then(recvBeginWith(2))
    .expect(P_JOIN_REFUSAL_01 and s.blocks == Set() and s.proc.stage == "admitted")
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .then(advInjectWith("proofs", 2, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(3))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, true))
    .expect(P_JOIN_REFUSAL_01 and s.blocks == Set({ wid: 103, by: 3 }))
    .then(advRewrapWith(3, 1, false, true, 1))
    .then(recvBeginWith(4))
    .expect(P_JOIN_REFUSAL_01 and NV_P_JOIN_REFUSAL_01 and s.skipped == Set(4))

  run PropertyWitness_P_JOIN_RECV_STORE_01 = initWith(false)
    .then(advInjectWith("none", 2, 1, false, false, false, false, true, 2))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .expect(P_JOIN_RECV_STORE_01 and NV_P_JOIN_RECV_STORE_01 and
      s.dur.groups.get(2).present and s.dur.pending == Set(1) and not(s.dur.psk))

  run PropertyWitness_P_JOIN_RECV_INITKEY_01 = initWith(false)
    .then(advInjectWith("none", 1, 1, false, false, false, false, false, 1))
    .then(recvBeginWith(1))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .then(crash)
    .expect(P_JOIN_RECV_INITKEY_01 and s.dur.pending == Set(1) and s.dur.kp.get(1).init_key)
    .then(recvFinalizeWith(1, true, true))
    .expect(P_JOIN_RECV_INITKEY_01 and NV_P_JOIN_RECV_INITKEY_01 and
      not(s.dur.kp.get(1).init_key))
    .then(advInjectWith("none", 2, 2, false, false, false, false, false, 2))
    .then(recvBeginWith(2))
    .then(recvProcessMlsWith(true, false, false))
    .then(recvValidateWith(true, false, false))
    .then(recvFinalizeWith(2, true, false))
    .expect(P_JOIN_RECV_INITKEY_01 and s.dur.kp.get(2).init_key and
      s.dur.groups.get(2).present)
}
