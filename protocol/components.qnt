// Generative app-component negotiation, activation eligibility, opaque unknown data and
// per-Commit GroupContext update processing.
// Upstream: spec-source/app-components/README.md
//  - "Negotiation" L150-154 (a member never drops support for a required component),
//  - "Eligibility"/"Activation" L165-176,
//  - "GroupContext Update Processing" L247-267,
//  - "Unknown Data" L323-358, "Opaque GroupContext updates" L371-380.
module components {
  import types.* from "./types"

  // op is "update" or "remove". owner_valid says whether the bytes satisfy the owning
  // component document's encoding/value rules; it is irrelevant under the opaque rule.
  type CUpdate = { id: int, component: str, op: str, value: int, owner_valid: bool }

  type CommitRecord = {
    ops: Set[int],
    valid: bool,
    parent_required: Set[str],
    required_after: Set[str],
    before: str -> int,
    after: str -> int
  }

  type ActivationRecord = {
    component: str,
    outcome: str,
    leaves: Set[str],
    blank: Set[str],
    support: str -> Set[str],
    parent_required: Set[str]
  }

  type CState = {
    // occupied (non-blank) leaves and blank tree slots
    leaves: Set[str],
    blank_leaves: Set[str],
    // LeafNode support advertisement, kept per slot (stale for blank slots)
    support: str -> Set[str],
    // Component class metadata supplied by the conformance requirement table
    // (app-components/README.md L328-L336); the model does not carry its own copy.
    registered: Set[str],
    always_owned: Set[str],
    required: Set[str],
    ever_required: Set[str],
    entries: str -> int,
    updates: int -> CUpdate,
    outcomes: int -> str,
    applied_updates: Set[int],
    commit_log: List[CommitRecord],
    activation_log: List[ActivationRecord],
    leaf_rejections: int,
    last_outcome: str,
    nextId: int
  }

  var s: CState

  // README.md L167-168: only non-blank leaves count; blank slots are ignored.
  pure def nonBlankLeaves(st: CState): Set[str] = st.leaves

  pure def isEligible(st: CState, id: str): bool =
    id.in(st.registered) and
    nonBlankLeaves(st).forall(l => st.support.keys().contains(l) and st.support.get(l).contains(id))

  // README.md L352: "A client MUST reject an unsupported or forbidden requirement even if
  // no entry exists."
  pure def activationOutcome(st: CState, id: str): str =
    if (not(id.in(st.registered))) "unsupported_requirement"
    else if (st.required.contains(id)) "duplicate_ignored"
    else if (isEligible(st, id)) "activated"
    else "rejected_unsupported"

  // README.md L257-260: select exactly one update rule per id using the candidate parent.
  // The owning document's rules apply to always-owned ids even when optional (L333) and to
  // any required id; every other id uses the opaque whole-entry rule while unrequired
  // (L334, L371-380). The class metadata is supplied by the requirement table through
  // configure (single copy in properties/components_properties.qnt).
  pure def ownerRuleApplies(st: CState, comp: str): bool =
    comp.in(st.always_owned) or st.required.contains(comp)

  pure def updateOutcome(st: CState, u: CUpdate): str =
    if (ownerRuleApplies(st, u.component))
      // README.md L239: required GroupContext state MUST NOT be removed while required.
      if (u.op == "remove" and st.required.contains(u.component)) "rejected_required_removal"
      else if (u.op == "remove") (if (st.entries.keys().contains(u.component)) "removed" else "rejected_absent_remove")
      else if (u.owner_valid) "updated"
      else "rejected_invalid"
    // README.md L377-378: update sets the entire entry to exactly the supplied bytes; a
    // remove MUST fail if the entry is absent.
    else if (u.op == "remove") (if (st.entries.keys().contains(u.component)) "opaque_removed" else "rejected_absent_remove")
    else "opaque_updated"

  pure def outcomeApplies(outcome: str): bool =
    outcome == "updated" or outcome == "opaque_updated" or outcome == "removed" or outcome == "opaque_removed"

  pure def applyEntry(entries: str -> int, u: CUpdate): str -> int =
    if (u.op == "remove") entries.keys().exclude(Set(u.component)).fold(Map(), (acc, k) => acc.put(k, entries.get(k)))
    else entries.put(u.component, u.value)

  // Component class metadata starts empty and is installed once by configure from the
  // requirement table (properties/components_properties.qnt); the model does not carry
  // its own id-class table.
  // Setup action only: property witnesses and simulation_init call it right after init.
  action configure(registered: Set[str], alwaysOwned: Set[str]): bool = all {
    s.leaves == Set("a0", "a1"),
    s.blank_leaves == Set("b0"),
    s.required == Set("c1"),
    s.entries == Map("c1" -> 1),
    s.commit_log.length() == 0,
    s.activation_log.length() == 0,
    s' = s.with("registered", registered).with("always_owned", alwaysOwned)
  }

  action init = all {
    s' = {
      leaves: Set("a0", "a1"),
      blank_leaves: Set("b0"),
      support: Map("a0" -> Set("c1", "c2"), "a1" -> Set("c1", "c2", "c3"), "b0" -> Set()),
      registered: Set(),
      always_owned: Set(),
      required: Set("c1"),
      ever_required: Set("c1"),
      entries: Map("c1" -> 1),
      updates: Map(),
      outcomes: Map(),
      applied_updates: Set(),
      commit_log: List(),
      activation_log: List(),
      leaf_rejections: 0,
      last_outcome: "initialized",
      nextId: 1
    }
  }

  action attemptActivate(id: str): bool = {
    val outcome = activationOutcome(s, id)
    val rec: ActivationRecord = {
      component: id, outcome: outcome, leaves: s.leaves, blank: s.blank_leaves, support: s.support,
      parent_required: s.required
    }
    all {
      s' = s.with("last_outcome", outcome)
        .with("required", if (outcome == "activated") s.required.union(Set(id)) else s.required)
        .with("ever_required", if (outcome == "activated") s.ever_required.union(Set(id)) else s.ever_required)
        // README.md L172-174: activation installs the initial state, replacing any
        // pre-existing opaque entry.
        .with("entries", if (outcome == "activated") s.entries.put(id, 0) else s.entries)
        .with("activation_log", s.activation_log.append(rec))
    }
  }

  // A replacement LeafNode for an occupied leaf. README.md L150-154: a member cannot
  // withdraw support for a required component and stay in the group, so such a
  // replacement is refused and the leaf is unchanged.
  action setSupport(leaf: str, comps: Set[str]): bool = {
    val ok = s.required.subseteq(comps)
    all {
      s.leaves.contains(leaf),
      s' = s.with("support", if (ok) s.support.put(leaf, comps) else s.support)
        .with("leaf_rejections", if (ok) s.leaf_rejections else s.leaf_rejections + 1)
        .with("last_outcome", if (ok) "leaf_replaced" else "rejected_leaf_support")
    }
  }

  // Add fills a blank slot. README.md L192: after activation a member whose KeyPackage
  // does not advertise a required id cannot be added.
  action addLeaf(slot: str, comps: Set[str]): bool = {
    val ok = s.required.subseteq(comps)
    all {
      s.blank_leaves.contains(slot),
      s' = s.with("leaves", if (ok) s.leaves.union(Set(slot)) else s.leaves)
        .with("blank_leaves", if (ok) s.blank_leaves.exclude(Set(slot)) else s.blank_leaves)
        .with("support", if (ok) s.support.put(slot, comps) else s.support)
        .with("leaf_rejections", if (ok) s.leaf_rejections else s.leaf_rejections + 1)
        .with("last_outcome", if (ok) "leaf_added" else "rejected_leaf_support")
    }
  }

  // Remove blanks the leaf; its stale advertisement no longer counts for eligibility.
  action removeLeaf(leaf: str): bool = all {
    s.leaves.contains(leaf),
    s.leaves.size() > 1,
    s' = s.with("leaves", s.leaves.exclude(Set(leaf)))
      .with("blank_leaves", s.blank_leaves.union(Set(leaf)))
      .with("last_outcome", "leaf_removed")
  }

  // README.md L253-262: a Commit groups AppDataUpdate operations by component id; more
  // than one operation for the same id makes the Commit invalid; every operation is
  // judged against the candidate parent; any invalid operation makes the whole Commit
  // invalid; last-wins processing is not defined.
  action submitCommit(ops: int -> CUpdate): bool = {
    val components = ops.keys().map(k => ops.get(k).component)
    val duplicate = components.size() < ops.keys().size()
    val opOutcomes: int -> str = ops.keys().mapBy(k => updateOutcome(s, ops.get(k)))
    val valid = not(duplicate) and ops.keys().forall(k => outcomeApplies(opOutcomes.get(k)))
    val newEntries = if (valid) ops.keys().fold(s.entries, (acc, k) => applyEntry(acc, ops.get(k))) else s.entries
    val rec: CommitRecord = {
      ops: ops.keys(), valid: valid, parent_required: s.required, required_after: s.required,
      before: s.entries, after: newEntries
    }
    all {
      ops.keys().size() > 0,
      ops.keys().forall(k => not(s.updates.keys().contains(k))),
      s' = s.with("entries", newEntries)
        .with("updates", ops.keys().fold(s.updates, (acc, k) => acc.put(k, ops.get(k))))
        .with("outcomes", ops.keys().fold(s.outcomes, (acc, k) =>
          acc.put(k, if (duplicate) "invalid_duplicate_operation" else opOutcomes.get(k))))
        .with("applied_updates", if (valid) s.applied_updates.union(ops.keys()) else s.applied_updates)
        .with("commit_log", s.commit_log.append(rec))
        .with("last_outcome",
          if (duplicate) "invalid_duplicate_operation"
          else if (not(valid)) "invalid_commit"
          else "commit_applied")
        .with("nextId", ops.keys().fold(s.nextId, (acc, k) => if (k >= acc) k + 1 else acc))
    }
  }

  pure val AllComponents = Set("c1", "c2", "c3", "c99")

  action randomUpdate = {
    nondet comp = AllComponents.oneOf()
    nondet opDraw = 0.to(3).oneOf()
    nondet value = Set(0, 1, 2).oneOf()
    nondet validDraw = 0.to(3).oneOf()
    all {
      s.nextId < 200,
      submitCommit(Map(s.nextId -> {
        id: s.nextId, component: comp, op: if (opDraw == 0) "remove" else "update", value: value, owner_valid: validDraw > 0
      }))
    }
  }

  action twoOpCommit = {
    nondet comp1 = AllComponents.oneOf()
    nondet comp2 = AllComponents.oneOf()
    nondet valid1 = Set(true, false).oneOf()
    nondet value = Set(1, 2).oneOf()
    all {
      s.nextId < 200,
      submitCommit(Map(
        s.nextId -> { id: s.nextId, component: comp1, op: "update", value: value, owner_valid: valid1 },
        s.nextId + 1 -> { id: s.nextId + 1, component: comp2, op: "update", value: value + 1, owner_valid: true }
      ))
    }
  }

  action randomLeafChange = {
    nondet leaf = Set("a0", "a1", "b0").oneOf()
    nondet comps = Set(Set("c1", "c2", "c3"), Set("c1", "c2"), Set("c1", "c3"), Set("c2", "c3"), Set("c1")).oneOf()
    any { setSupport(leaf, comps), addLeaf(leaf, comps), removeLeaf(leaf) }
  }

  action step = {
    nondet act = AllComponents.oneOf()
    any { randomUpdate, twoOpCommit, attemptActivate(act), randomLeafChange }
  }
}
