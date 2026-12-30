// Generative app-component negotiation, activation eligibility, fail-closed unknown data and deterministic updates.
module components {
  import types.* from "./types"

  type CUpdate = { id: int, component: str, key: str, value: int }
  type CState = {
    leaves: Set[str],
    support: str -> Set[str],
    required: Set[str],
    ever_required: Set[str],
    entries: str -> int,
    updates: int -> CUpdate,
    applied_updates: Set[int],
    outcomes: int -> str,
    rejected_unknown: int,
    last_outcome: str,
    nextId: int
  }

  var s: CState

  pure val Registered = Set("c1", "c2", "c3")
  pure val Unknown = "c99"

  pure def nonBlankLeaves(support: str -> Set[str], leaves: Set[str]): Set[str] =
    leaves.filter(l => support.keys().contains(l) and support.get(l).size() > 0)

  pure def isEligible(st: CState, id: str): bool =
    id.in(Registered) and
    nonBlankLeaves(st.support, st.leaves).forall(l => st.support.get(l).contains(id))

  pure def activationOutcome(st: CState, id: str): str =
    if (id == Unknown or not(id.in(Registered))) "unknown_fail_closed"
    else if (isEligible(st, id)) "activated"
    else "rejected_unsupported"

  pure def updateOutcome(st: CState, u: CUpdate): str =
    if (not(u.component.in(Registered))) "unknown_fail_closed"
    else if (not(st.required.contains(u.component))) "rejected_inactive"
    else if (st.applied_updates.contains(u.id)) "duplicate_ignored"
    else "updated"

  action init = all {
    s' = {
      leaves: Set("a0", "a1"),
      support: Map("a0" -> Set("c1", "c2"), "a1" -> Set("c1", "c2", "c3")),
      required: Set("c1"),
      ever_required: Set("c1"),
      entries: Map("c1" -> 1),
      updates: Map(),
      applied_updates: Set(),
      outcomes: Map(),
      rejected_unknown: 0,
      last_outcome: "initialized",
      nextId: 1
    }
  }

  action attemptActivate(id: str): bool = {
    val outcome = activationOutcome(s, id)
    all {
      not(s.required.contains(id)) or outcome == "duplicate_ignored",
      s' = s.with("last_outcome", if (s.required.contains(id)) "duplicate_ignored" else outcome)
        .with("required", if (outcome == "activated") s.required.union(Set(id)) else s.required)
        .with("ever_required", if (outcome == "activated") s.ever_required.union(Set(id)) else s.ever_required)
        .with("entries", if (outcome == "activated") s.entries.put(id, 0) else s.entries)
        .with("rejected_unknown", if (outcome == "unknown_fail_closed") s.rejected_unknown + 1 else s.rejected_unknown)
    }
  }

  action setSupport(leaf: str, comps: Set[str]): bool = {
    val isNonBlank = comps.size() > 0
    all {
      s.leaves.contains(leaf),
      // A required component remains supported by every remaining non-blank leaf.
      isNonBlank implies s.required.subseteq(comps),
      s' = s.with("support", s.support.put(leaf, comps))
    }
  }

  action submitUpdate(u: CUpdate): bool = {
    val outcome = updateOutcome(s, u)
    all {
      not(s.updates.keys().contains(u.id)) or s.updates.get(u.id) == u,
      s' = s.with("updates", if (s.updates.keys().contains(u.id)) s.updates else s.updates.put(u.id, u))
        .with("applied_updates", if (outcome == "updated") s.applied_updates.union(Set(u.id)) else s.applied_updates)
        .with("entries", if (outcome == "updated") s.entries.put(u.component, u.value) else s.entries)
        .with("outcomes", if (s.outcomes.keys().contains(u.id)) s.outcomes else s.outcomes.put(u.id, outcome))
        .with("rejected_unknown", if (outcome == "unknown_fail_closed") s.rejected_unknown + 1 else s.rejected_unknown)
        .with("last_outcome", outcome)
    }
  }

  action randomUpdate = {
    nondet comp = Set("c1", "c2", "c99").oneOf()
    nondet key = Set("k1", "k2").oneOf()
    nondet value = Set(0, 1, 2).oneOf()
    all {
      s.nextId < 200,
      submitUpdate({ id: s.nextId, component: comp, key: key, value: value })
    }
  }

  action step = any { randomUpdate, attemptActivate("c2"), attemptActivate("c3"), attemptActivate("c99") }
}
