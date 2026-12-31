// Marmot identity, credentials, required account-identity proofs, devices with
// multiple leaves per account, and capability negotiation.
// Upstream: foundation/identity.md; foundation/key-packages.md L82-85 (feature
// compatibility for later joiners).
module identity {
  pure val ProofV2 = "0x8009"
  pure val ProofV3 = "0x8011"
  pure val ProofComponents = Set(ProofV2, ProofV3)
  pure val FeatureDevices = "0x800d"
  pure val FeatureAppUpdate = "0x0008"
  pure val OtherFeatures = Set(FeatureDevices, FeatureAppUpdate)

  pure val Absent = 0
  pure val Valid = 1
  pure val Malformed = 2
  pure val BadSignature = 3
  pure val WrongSigner = 4
  pure val WrongKey = 5

  // Every subset of the four modelled features (proof v2, proof v3, account
  // devices, app-data update).
  pure val FeatureChoices = List(
    Set(),
    Set(ProofV2), Set(ProofV3), Set(ProofV2, ProofV3),
    Set(FeatureDevices), Set(ProofV2, FeatureDevices),
    Set(ProofV3, FeatureDevices), Set(ProofV2, ProofV3, FeatureDevices),
    Set(FeatureAppUpdate), Set(ProofV2, FeatureAppUpdate),
    Set(ProofV3, FeatureAppUpdate), Set(ProofV2, ProofV3, FeatureAppUpdate),
    Set(FeatureDevices, FeatureAppUpdate),
    Set(ProofV2, FeatureDevices, FeatureAppUpdate),
    Set(ProofV3, FeatureDevices, FeatureAppUpdate),
    Set(ProofV2, ProofV3, FeatureDevices, FeatureAppUpdate)
  )

  type LeafSpec = {
    account: str,
    device: int,
    credential_valid: bool,
    sig_key: int,
    proof_v2: int,
    proof_v3: int,
    advertised: Set[str]
  }

  type CreateEvent = {
    creator: LeafSpec,
    invitee: LeafSpec,
    required: Set[str],
    accepted: bool
  }

  type JoinEvent = {
    leaf_id: int,
    leaf: LeafSpec,
    required: Set[str],
    prior_members: int -> LeafSpec,
    accepted: bool
  }

  type UpgradeEvent = {
    old_required: Set[str],
    requested: Set[str],
    members_snapshot: int -> LeafSpec,
    accepted: bool
  }

  type IdState = {
    group_exists: bool,
    required: Set[str],
    members: int -> LeafSpec,
    next_leaf: int,
    create_events: List[CreateEvent],
    join_events: List[JoinEvent],
    upgrade_events: List[UpgradeEvent]
  }

  var s: IdState

  // Model decision functions (properties must not call these).
  pure def proofState(l: LeafSpec, c: str): int =
    if (c == ProofV2) l.proof_v2 else if (c == ProofV3) l.proof_v3 else Absent

  pure def requiredProofComponents(req: Set[str]): Set[str] =
    req.filter(c => ProofComponents.contains(c))

  pure def proofPresentOk(l: LeafSpec, req: Set[str]): bool =
    requiredProofComponents(req).forall(c => proofState(l, c) != Absent)

  pure def proofValidOk(l: LeafSpec, req: Set[str]): bool =
    requiredProofComponents(req).forall(c => proofState(l, c) == Valid)

  pure def capsCover(l: LeafSpec, req: Set[str]): bool =
    req.subseteq(l.advertised)

  pure def leafAccepts(l: LeafSpec, req: Set[str]): bool = all {
    l.credential_valid,
    proofPresentOk(l, req),
    proofValidOk(l, req),
    capsCover(l, req)
  }

  pure def modelLeaf(account: str, device: int, cred: bool, key: int,
    v2: int, v3: int, caps: Set[str]): LeafSpec = {
      account: account, device: device, credential_valid: cred, sig_key: key,
      proof_v2: v2, proof_v3: v3, advertised: caps
  }

  type CreateChoice = { creator: LeafSpec, invitee: LeafSpec, requested: Set[str] }

  pure val CreateChoices = List(
    // accepted, no required feature
    { creator: modelLeaf("a0", 0, true, 1, 0, 0, Set()),
      invitee: modelLeaf("a1", 0, true, 2, 0, 0, Set()), requested: Set() },
    // accepted, v2 proof required and present
    { creator: modelLeaf("a0", 0, true, 1, 1, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set(ProofV2)), requested: Set(ProofV2) },
    // accepted, both proofs required and present
    { creator: modelLeaf("a0", 0, true, 1, 1, 1, Set(ProofV2, ProofV3)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 1, Set(ProofV2, ProofV3)),
      requested: Set(ProofV2, ProofV3) },
    // rejected, invalid credential
    { creator: modelLeaf("a0", 0, true, 1, 0, 0, Set()),
      invitee: modelLeaf("a1", 0, false, 2, 0, 0, Set()), requested: Set() },
    // rejected, invitee cannot process required feature
    { creator: modelLeaf("a0", 0, true, 1, 1, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set()), requested: Set(ProofV2) },
    // rejected, required proof missing
    { creator: modelLeaf("a0", 0, true, 1, 0, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set(ProofV2)), requested: Set(ProofV2) },
    // rejected, required proof malformed
    { creator: modelLeaf("a0", 0, true, 1, 2, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set(ProofV2)), requested: Set(ProofV2) },
    // accepted, differing advertised capabilities
    { creator: modelLeaf("a0", 0, true, 1, 1, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set(ProofV2, FeatureDevices)),
      requested: Set(ProofV2) },
    // accepted, both members support ProofV2 for later upgrade
    { creator: modelLeaf("a0", 0, true, 1, 1, 0, Set(ProofV2)),
      invitee: modelLeaf("a1", 0, true, 2, 1, 0, Set(ProofV2)), requested: Set() }
  )

  pure val JoinChoices = List(
    modelLeaf("a0", 1, true, 1, 0, 0, Set()),
    modelLeaf("a0", 1, true, 1, 1, 0, Set(ProofV2)),
    modelLeaf("a0", 1, true, 1, 1, 1, Set(ProofV2, ProofV3)),
    modelLeaf("a1", 1, false, 2, 1, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 0, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 2, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 3, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 4, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 5, 0, Set(ProofV2)),
    modelLeaf("a1", 1, true, 2, 1, 0, Set(ProofV2, FeatureDevices)),
    modelLeaf("a1", 1, true, 2, 1, 0, Set()),
    modelLeaf("a1", 1, true, 2, 1, 1, Set(ProofV2, ProofV3))
  )

  action init = all {
    s' = {
      group_exists: false,
      required: Set(),
      members: Map(),
      next_leaf: 2,
      create_events: List(),
      join_events: List(),
      upgrade_events: List()
    }
  }

  action attemptCreate(creator: LeafSpec, invitee: LeafSpec, requested: Set[str]): bool = {
    val accepted = leafAccepts(creator, requested) and leafAccepts(invitee, requested)
    val ev: CreateEvent = {
      creator: creator, invitee: invitee, required: requested, accepted: accepted
    }
    all {
      not(s.group_exists),
      s' = if (accepted)
        s.with("group_exists", true)
         .with("required", requested)
         .with("members", Map(0 -> creator, 1 -> invitee))
         .with("next_leaf", 2)
         .with("create_events", s.create_events.append(ev))
      else
        s.with("create_events", s.create_events.append(ev))
    }
  }

  action attemptJoin(leaf: LeafSpec): bool = {
    val accepted = leafAccepts(leaf, s.required)
    val lid = s.next_leaf
    val ev: JoinEvent = {
      leaf_id: lid, leaf: leaf, required: s.required,
      prior_members: s.members, accepted: accepted
    }
    all {
      s.group_exists,
      s' = if (accepted)
        s.with("members", s.members.put(lid, leaf))
         .with("next_leaf", lid + 1)
         .with("join_events", s.join_events.append(ev))
      else
        s.with("next_leaf", lid + 1)
         .with("join_events", s.join_events.append(ev))
    }
  }

  action attemptUpgrade(requested: Set[str]): bool = {
    val accepted = s.required.subseteq(requested) and
      s.members.keys().forall(k => leafAccepts(s.members.get(k), requested))
    val ev: UpgradeEvent = {
      old_required: s.required, requested: requested,
      members_snapshot: s.members, accepted: accepted
    }
    all {
      s.group_exists,
      s' = if (accepted)
        s.with("required", requested)
         .with("upgrade_events", s.upgrade_events.append(ev))
      else
        s.with("upgrade_events", s.upgrade_events.append(ev))
    }
  }

  action randomCreate = {
    nondet choiceIdx = CreateChoices.indices().oneOf()
    val choice = CreateChoices.nth(choiceIdx)
    attemptCreate(choice.creator, choice.invitee, choice.requested)
  }

  action randomJoin = {
    nondet leafIdx = JoinChoices.indices().oneOf()
    attemptJoin(JoinChoices.nth(leafIdx))
  }

  action randomUpgrade = {
    nondet reqIdx = FeatureChoices.indices().oneOf()
    attemptUpgrade(FeatureChoices.nth(reqIdx))
  }

  action step = any { randomCreate, randomJoin, randomUpgrade }
}
