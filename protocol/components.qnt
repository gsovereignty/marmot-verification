// Generative app-component negotiation, activation eligibility, opaque unknown data and deterministic per-Commit updates.
module components {
  import types.* from "./types"

  type CUpdate = { id: int, component: str, key: str, value: int }
  type CState = {
    leaves: Set[str],
    blank_leaves: Set[str],
    support: str -> Set[str],
    required: Set[str],
    ever_required: Set[str],
    entries: str -> int,
    updates: int -> CUpdate,
    applied_updates: Set[int],
    outcomes: int -> str,
    rejected_unknown: int,
    rejected_duplicates: int,
    last_outcome: str,
    nextId: int
  }

  var s: CState

  pure val Registered = Set("c1", "c2", "c3")
  pure val Unknown = "c99"

  // A non-blank leaf is an occupied LeafNode, regardless of how many component
  // ids it advertises. Blank tree leaves are tracked separately and ignored.
  pure def nonBlankLeaves(st: CState): Set[str] = st.leaves

  pure def isEligible(st: CState, id: str): bool =
    id.in(Registered) and
    nonBlankLeaves(st).forall(l => st.support.keys().contains(l) and st.support.get(l).contains(id))

  pure def activationOutcome(st: CState, id: str): str =
    if (not(id.in(Registered))) "unsupported_requirement"
    else if (st.required.contains(id)) "duplicate_ignored"
    else if (isEligible(st, id)) "activated"
    else "rejected_unsupported"

  // Updates are deterministic. Unknown ids follow the opaque rule while
  // unrequired: the supplied entry is preserved byte-for-value without
  // inferring support or requiring the id.
  pure def updateOutcome(st: CState, u: CUpdate): str =
    if (not(u.component.in(Registered)))
      if (st.required.contains(u.component)) "unsupported_requirement" else "opaque_updated"
    else if (not(st.required.contains(u.component))) "rejected_inactive"
    else "updated"

  pure def applyOne(st: CState, u: CUpdate): CState = {
    val outcome = updateOutcome(st, u)
    st.with("updates", st.updates.put(u.id, u))
      .with("applied_updates", if (outcome == "updated" or outcome == "opaque_updated") st.applied_updates.union(Set(u.id)) else st.applied_updates)
      .with("entries", if (outcome == "updated" or outcome == "opaque_updated") st.entries.put(u.component, u.value) else st.entries)
      .with("outcomes", st.outcomes.put(u.id, outcome))
      .with("rejected_unknown", if (outcome == "unsupported_requirement") st.rejected_unknown + 1 else st.rejected_unknown)
      .with("last_outcome", outcome)
  }

  action init = all {
    s' = {
      leaves: Set("a0", "a1"),
      blank_leaves: Set("b0"),
      support: Map("a0" -> Set("c1", "c2"), "a1" -> Set("c1", "c2", "c3")),
      required: Set("c1"),
      ever_required: Set("c1"),
      entries: Map("c1" -> 1),
      updates: Map(),
      applied_updates: Set(),
      outcomes: Map(),
      rejected_unknown: 0,
      rejected_duplicates: 0,
      last_outcome: "initialized",
      nextId: 1
    }
  }

  action attemptActivate(id: str): bool = {
    val outcome = activationOutcome(s, id)
    all {
      if (s.required.contains(id)) outcome == "duplicate_ignored" else true,
      s' = s.with("last_outcome", outcome)
        .with("required", if (outcome == "activated") s.required.union(Set(id)) else s.required)
        .with("ever_required", if (outcome == "activated") s.ever_required.union(Set(id)) else s.ever_required)
        .with("entries", if (outcome == "activated") s.entries.put(id, 0) else s.entries)
        .with("rejected_unknown", if (outcome == "unsupported_requirement") s.rejected_unknown + 1 else s.rejected_unknown)
    }
  }

  action setSupport(leaf: str, comps: Set[str]): bool = {
    all {
      s.leaves.contains(leaf),
      // Every non-blank leaf (even one advertising no components) must keep
      // advertising every required component. Blank leaves are not affected.
      s.required.subseteq(comps),
      s' = s.with("support", s.support.put(leaf, comps))
    }
  }

  // A Commit carries a map of operations keyed by operation id. At most one
  // operation may target a component id; a repeated component makes the whole
  // Commit invalid and leaves state unchanged (last-wins is not defined).
  action submitCommit(ops: int -> CUpdate): bool = {
    val components = ops.keys().map(k => ops.get(k).component)
    val duplicate = components.size() < ops.keys().size()
    val applied = if (duplicate) s else ops.keys().fold(s, (acc, k) => applyOne(acc, ops.get(k)))
    all {
      ops.keys().size() > 0,
      ops.keys().forall(k => not(s.updates.keys().contains(k))),
      s' = applied
        .with("rejected_duplicates", if (duplicate) s.rejected_duplicates + 1 else s.rejected_duplicates)
        .with("last_outcome", if (duplicate) "invalid_duplicate_operation" else applied.last_outcome)
        .with("nextId", ops.keys().fold(s.nextId, (acc, k) => if (k >= acc) k + 1 else acc))
    }
  }

  action randomUpdate = {
    nondet comp = Set("c1", "c2", "c99").oneOf()
    nondet key = Set("k1", "k2").oneOf()
    nondet value = Set(0, 1, 2).oneOf()
    all {
      s.nextId < 200,
      submitCommit(Map(s.nextId -> { id: s.nextId, component: comp, key: key, value: value }))
    }
  }

  action duplicateCommit = {
    nondet comp = Set("c1", "c2", "c99").oneOf()
    all {
      s.nextId < 200,
      submitCommit(Map(
        s.nextId -> { id: s.nextId, component: comp, key: "k1", value: 1 },
        s.nextId + 1 -> { id: s.nextId + 1, component: comp, key: "k2", value: 2 }
      ))
    }
  }

  action step = any { randomUpdate, duplicateCommit, attemptActivate("c2"), attemptActivate("c3"), attemptActivate("c99") }
}
