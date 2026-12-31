// Identity, credential proof, multi-leaf account devices, and capability-negotiation
// properties. Expected results are re-expressed independently over recorded leaf fields.
// Upstream: foundation/identity.md.
module identity_properties {
  import identity.* from "../protocol/identity"

  pure val IdProofV2 = "0x8009"
  pure val IdProofV3 = "0x8011"
  pure val ProofAbsent = 0
  pure val ProofValid = 1

  pure def reqProofIds(req: Set[str]): Set[str] =
    req.filter(c => c == IdProofV2 or c == IdProofV3)

  pure def leafProofState(l: LeafSpec, c: str): int =
    if (c == IdProofV2) l.proof_v2 else if (c == IdProofV3) l.proof_v3 else ProofAbsent

  pure def proofsPresent(l: LeafSpec, req: Set[str]): bool =
    reqProofIds(req).forall(c => leafProofState(l, c) != ProofAbsent)

  pure def proofsValid(l: LeafSpec, req: Set[str]): bool =
    reqProofIds(req).forall(c => leafProofState(l, c) == ProofValid)

  pure def capsOk(l: LeafSpec, req: Set[str]): bool =
    req.subseteq(l.advertised)

  pure def leafOk(l: LeafSpec, req: Set[str]): bool = and {
    l.credential_valid,
    proofsPresent(l, req),
    proofsValid(l, req),
    capsOk(l, req)
  }

  pure def mkLeaf(account: str, device: int, cred: bool, key: int,
    v2: int, v3: int, caps: Set[str]): LeafSpec = {
      account: account, device: device, credential_valid: cred, sig_key: key,
      proof_v2: v2, proof_v3: v3, advertised: caps
  }

  // P-IDENTITY-MULTILEAF-01: multiple leaves for one account (different devices)
  // are permitted, and an accepted joining leaf is retained in the member set.
  val P_IDENTITY_MULTILEAF_01 = and {
    s.join_events.indices().forall(i => {
      val e = s.join_events[i]
      val duplicateDevice = e.prior_members.keys().exists(k =>
        e.prior_members.get(k).account == e.leaf.account and
        e.prior_members.get(k).device != e.leaf.device)
      (duplicateDevice and leafOk(e.leaf, e.required)) implies e.accepted
    }),
    s.join_events.indices().forall(i =>
      s.join_events[i].accepted implies s.members.keys().contains(s.join_events[i].leaf_id))
  }

  val NV_P_IDENTITY_MULTILEAF_01 =
    s.join_events.indices().exists(i => {
      val e = s.join_events[i]
      e.accepted and
        e.prior_members.keys().exists(k =>
          e.prior_members.get(k).account == e.leaf.account and
          e.prior_members.get(k).device != e.leaf.device)
    })

  val P_IDENTITY_CRED_01 = and {
    s.group_exists implies s.members.keys().forall(k => s.members.get(k).credential_valid),
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      e.accepted implies (e.creator.credential_valid and e.invitee.credential_valid)
    }),
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      (not(e.creator.credential_valid) or not(e.invitee.credential_valid)) implies not(e.accepted)
    }),
    s.join_events.indices().forall(i =>
      s.join_events[i].accepted implies s.join_events[i].leaf.credential_valid),
    s.join_events.indices().forall(i =>
      not(s.join_events[i].leaf.credential_valid) implies not(s.join_events[i].accepted))
  }

  val NV_P_IDENTITY_CRED_01 =
    s.join_events.indices().exists(i =>
      not(s.join_events[i].leaf.credential_valid) and not(s.join_events[i].accepted))

  val P_IDENTITY_PROOF_01 = and {
    s.group_exists implies s.members.keys().forall(k => proofsPresent(s.members.get(k), s.required)),
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      e.accepted implies (proofsPresent(e.creator, e.required) and proofsPresent(e.invitee, e.required))
    }),
    s.join_events.indices().forall(i =>
      s.join_events[i].accepted implies proofsPresent(s.join_events[i].leaf, s.join_events[i].required))
  }

  val NV_P_IDENTITY_PROOF_01 =
    s.create_events.indices().exists(i =>
      s.create_events[i].accepted and reqProofIds(s.create_events[i].required).size() > 0)

  val P_IDENTITY_PROOF_REJECT_01 = and {
    s.group_exists implies s.members.keys().forall(k => proofsValid(s.members.get(k), s.required)),
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      e.accepted implies (proofsValid(e.creator, e.required) and proofsValid(e.invitee, e.required))
    }),
    s.join_events.indices().forall(i =>
      s.join_events[i].accepted implies proofsValid(s.join_events[i].leaf, s.join_events[i].required))
  }

  val NV_P_IDENTITY_PROOF_REJECT_01 =
    s.join_events.indices().exists(i => {
      val e = s.join_events[i]
      not(e.accepted) and e.leaf.credential_valid and capsOk(e.leaf, e.required) and
        proofsPresent(e.leaf, e.required) and not(proofsValid(e.leaf, e.required))
    })

  val P_IDENTITY_CREATE_CAPS_01 =
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      val supported = e.required.subseteq(e.creator.advertised) and
        e.required.subseteq(e.invitee.advertised)
      and {
        e.accepted implies supported,
        (leafOk(e.creator, e.required) and leafOk(e.invitee, e.required)) implies e.accepted
      }
    })

  val NV_P_IDENTITY_CREATE_CAPS_01 =
    s.create_events.indices().exists(i => {
      val e = s.create_events[i]
      not(e.accepted) and e.creator.credential_valid and e.invitee.credential_valid and
        proofsValid(e.creator, e.required) and proofsValid(e.invitee, e.required) and
        not(e.required.subseteq(e.invitee.advertised))
    })

  val P_IDENTITY_JOIN_CAPS_01 =
    s.join_events.indices().forall(i => {
      val e = s.join_events[i]
      val supported = e.required.subseteq(e.leaf.advertised)
      and {
        e.accepted implies supported,
        leafOk(e.leaf, e.required) implies e.accepted
      }
    })

  val NV_P_IDENTITY_JOIN_CAPS_01 =
    s.join_events.indices().exists(i => {
      val e = s.join_events[i]
      not(e.accepted) and e.leaf.credential_valid and proofsValid(e.leaf, e.required) and
        not(e.required.subseteq(e.leaf.advertised))
    })

  val P_IDENTITY_VARIED_CAPS_01 = and {
    s.create_events.indices().forall(i => {
      val e = s.create_events[i]
      (leafOk(e.creator, e.required) and leafOk(e.invitee, e.required)) implies e.accepted
    }),
    s.join_events.indices().forall(i => {
      val e = s.join_events[i]
      val differs = e.prior_members.keys().exists(k =>
        e.prior_members.get(k).advertised != e.leaf.advertised)
      (differs and leafOk(e.leaf, e.required)) implies e.accepted
    })
  }

  val NV_P_IDENTITY_VARIED_CAPS_01 =
    s.create_events.indices().exists(i =>
      s.create_events[i].accepted and s.create_events[i].creator.advertised != s.create_events[i].invitee.advertised) or
    s.join_events.indices().exists(i => {
      val e = s.join_events[i]
      e.accepted and e.prior_members.keys().exists(k =>
        e.prior_members.get(k).advertised != e.leaf.advertised)
    })

  val P_IDENTITY_RECORD_01 = and {
    s.group_exists implies s.members.keys().forall(k =>
      s.required.subseteq(s.members.get(k).advertised)),
    s.create_events.indices().forall(i =>
      s.create_events[i].accepted implies s.create_events[i].required.subseteq(s.required)),
    s.upgrade_events.indices().forall(i =>
      s.upgrade_events[i].accepted implies s.upgrade_events[i].requested.subseteq(s.required)),
    s.group_exists implies (
      s.create_events.indices().exists(i =>
        s.create_events[i].accepted and s.create_events[i].required == s.required) or
      s.upgrade_events.indices().exists(i =>
        s.upgrade_events[i].accepted and s.upgrade_events[i].requested == s.required)
    )
  }

  val NV_P_IDENTITY_RECORD_01 =
    s.upgrade_events.indices().exists(i =>
      s.upgrade_events[i].accepted and s.upgrade_events[i].requested != s.upgrade_events[i].old_required and
        s.upgrade_events[i].requested == s.required) or
    s.create_events.indices().exists(i =>
      s.create_events[i].accepted and s.create_events[i].required == s.required and
        s.create_events[i].required.size() > 0)

  val P_IDENTITY_UPGRADE_01 =
    s.upgrade_events.indices().forall(i => {
      val e = s.upgrade_events[i]
      val allSupport = e.members_snapshot.keys().forall(k =>
        leafOk(e.members_snapshot.get(k), e.requested))
      val canUpgrade = e.old_required.subseteq(e.requested) and allSupport
      and {
        e.accepted implies canUpgrade,
        canUpgrade implies e.accepted
      }
    })

  val NV_P_IDENTITY_UPGRADE_01 =
    s.upgrade_events.indices().exists(i =>
      s.upgrade_events[i].accepted and s.upgrade_events[i].old_required != s.upgrade_events[i].requested)

  val NV_P_IDENTITY_UPGRADE_01_UNSUPPORTED =
    s.upgrade_events.indices().exists(i => {
      val e = s.upgrade_events[i]
      not(e.accepted) and e.old_required.subseteq(e.requested) and
        not(e.members_snapshot.keys().forall(k => leafOk(e.members_snapshot.get(k), e.requested)))
    })

  run PropertyWitness_P_IDENTITY_MULTILEAF_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 0, 0, Set()),
      mkLeaf("a1", 0, true, 2, 0, 0, Set()), Set()))
    .then(attemptJoin(mkLeaf("a0", 1, true, 1, 0, 0, Set())))
    .expect(P_IDENTITY_MULTILEAF_01 and NV_P_IDENTITY_MULTILEAF_01 and
      s.members.keys().size() == 3 and
      s.join_events.indices().exists(i =>
        s.join_events[i].accepted and s.join_events[i].leaf.account == "a0" and
        s.join_events[i].leaf.device == 1))

  run PropertyWitness_P_IDENTITY_CRED_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 0, 0, Set()),
      mkLeaf("a1", 0, true, 2, 0, 0, Set()), Set()))
    .then(attemptJoin(mkLeaf("a1", 1, false, 2, 0, 0, Set())))
    .expect(P_IDENTITY_CRED_01 and NV_P_IDENTITY_CRED_01 and s.members.keys().size() == 2 and
      s.join_events.indices().forall(i => not(s.join_events[i].accepted)))

  run PropertyWitness_P_IDENTITY_PROOF_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set(IdProofV2)), Set(IdProofV2)))
    .then(attemptJoin(mkLeaf("a1", 1, true, 2, 0, 0, Set(IdProofV2))))
    .expect(P_IDENTITY_PROOF_01 and NV_P_IDENTITY_PROOF_01 and s.members.keys().size() == 2 and
      s.join_events.indices().forall(i => not(s.join_events[i].accepted)))

  run PropertyWitness_P_IDENTITY_PROOF_REJECT_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set(IdProofV2)), Set(IdProofV2)))
    .then(attemptJoin(mkLeaf("a0", 1, true, 1, 2, 0, Set(IdProofV2))))
    .then(attemptJoin(mkLeaf("a0", 2, true, 1, 3, 0, Set(IdProofV2))))
    .then(attemptJoin(mkLeaf("a0", 3, true, 1, 4, 0, Set(IdProofV2))))
    .then(attemptJoin(mkLeaf("a0", 4, true, 1, 5, 0, Set(IdProofV2))))
    .expect(P_IDENTITY_PROOF_REJECT_01 and NV_P_IDENTITY_PROOF_REJECT_01 and
      s.members.keys().size() == 2 and s.join_events.indices().forall(i => not(s.join_events[i].accepted)))

  run PropertyWitness_P_IDENTITY_CREATE_CAPS_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set()), Set(IdProofV2)))
    .expect(P_IDENTITY_CREATE_CAPS_01 and NV_P_IDENTITY_CREATE_CAPS_01 and
      not(s.group_exists) and s.create_events.indices().forall(i => not(s.create_events[i].accepted)))

  run PropertyWitness_P_IDENTITY_JOIN_CAPS_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set(IdProofV2)), Set(IdProofV2)))
    .then(attemptJoin(mkLeaf("a1", 1, true, 2, 1, 0, Set())))
    .expect(P_IDENTITY_JOIN_CAPS_01 and NV_P_IDENTITY_JOIN_CAPS_01 and
      s.members.keys().size() == 2 and s.join_events.indices().forall(i => not(s.join_events[i].accepted)))

  run PropertyWitness_P_IDENTITY_VARIED_CAPS_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 0, 0, Set()),
      mkLeaf("a1", 0, true, 2, 0, 0, Set("0x800d")), Set()))
    .then(attemptJoin(mkLeaf("a1", 1, true, 2, 0, 0, Set("0x0008"))))
    .expect(P_IDENTITY_VARIED_CAPS_01 and NV_P_IDENTITY_VARIED_CAPS_01 and
      s.members.keys().size() == 3 and s.join_events.indices().exists(i => s.join_events[i].accepted))

  run PropertyWitness_P_IDENTITY_RECORD_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set(IdProofV2)), Set()))
    .then(attemptUpgrade(Set(IdProofV2)))
    .expect(P_IDENTITY_RECORD_01 and NV_P_IDENTITY_RECORD_01 and
      s.required == Set(IdProofV2) and s.group_exists)

  run PropertyWitness_P_IDENTITY_UPGRADE_01 = init
    .then(attemptCreate(mkLeaf("a0", 0, true, 1, 1, 0, Set(IdProofV2)),
      mkLeaf("a1", 0, true, 2, 1, 0, Set(IdProofV2)), Set()))
    .then(attemptUpgrade(Set(IdProofV2, "0x800d")))
    .then(attemptUpgrade(Set(IdProofV2)))
    .expect(P_IDENTITY_UPGRADE_01 and NV_P_IDENTITY_UPGRADE_01 and
      NV_P_IDENTITY_UPGRADE_01_UNSUPPORTED and s.required == Set(IdProofV2) and
      s.upgrade_events.indices().exists(i => not(s.upgrade_events[i].accepted)) and
      s.upgrade_events.indices().exists(i => s.upgrade_events[i].accepted))
}
