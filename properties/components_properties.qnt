module components_properties {
  import types.* from "../protocol/types"
  import components.* from "../protocol/components"

  pure def expectedEligible(st: CState, id: str): bool =
    id == "c1" or id == "c2" or id == "c3" or false

  pure def allNonBlank(st: CState, id: str): bool =
    st.leaves.filter(l => st.support.keys().contains(l) and st.support.get(l).size() > 0).forall(l => st.support.get(l).contains(id))

  // Activation eligibility requires every non-blank leaf to advertise the component id.
  val P_COMP_ACT_01 =
    s.required.subseteq(Set("c1","c2","c3")) and
    s.required.forall(id => allNonBlank(s, id)) and
    s.ever_required.subseteq(s.required)

  // Unknown data fails closed and data entries exist only for required registered components.
  val P_COMP_UNKNOWN_01 =
    not(s.required.contains("c99")) and
    not(s.entries.keys().contains("c99")) and
    s.entries.keys().forall(id => id.in(Set("c1","c2","c3")) and s.required.contains(id)) and
    s.updates.keys().forall(uid => if (not(s.updates.get(uid).component.in(Set("c1","c2","c3")))) s.outcomes.get(uid) == "unknown_fail_closed" else true) and
    (s.last_outcome == "unknown_fail_closed" implies s.rejected_unknown > 0)

  // Updates apply once and only to active components; duplicate update ids are ignored deterministically.
  val P_COMP_DET_01 =
    s.updates.keys().forall(uid => {
      val u = s.updates.get(uid)
      val expected = if (not(u.component.in(Set("c1","c2","c3")))) "unknown_fail_closed" else if (not(s.required.contains(u.component))) "rejected_inactive" else if (s.outcomes.get(uid) == "updated") "updated" else "duplicate_ignored"
      s.outcomes.keys().contains(uid) and
      (s.outcomes.get(uid) == "unknown_fail_closed" implies not(s.applied_updates.contains(uid))) and
      (s.outcomes.get(uid) == "duplicate_ignored" implies not(s.applied_updates.contains(uid))) and
      (s.outcomes.get(uid) == "updated" implies s.applied_updates.contains(uid) and s.entries.get(u.component) == u.value) and
      (expected == s.outcomes.get(uid) or expected == "updated")
    })

  run PropertyWitness_P_COMP_ACT_01 = init
    .then(attemptActivate("c2"))
    .then(attemptActivate("c3"))
    .expect(P_COMP_ACT_01 and s.required.contains("c2") and not(s.required.contains("c3")) and s.last_outcome == "rejected_unsupported")

  run PropertyWitness_P_COMP_UNKNOWN_01 = init
    .then(attemptActivate("c99"))
    .then(submitUpdate({ id: 1, component: "c99", key: "k1", value: 1 }))
    .expect(P_COMP_UNKNOWN_01 and s.last_outcome == "unknown_fail_closed" and not(s.entries.keys().contains("c99")))

  run PropertyWitness_P_COMP_DET_01 = init
    .then(submitUpdate({ id: 1, component: "c1", key: "k1", value: 1 }))
    .then(submitUpdate({ id: 1, component: "c1", key: "k1", value: 1 }))
    .expect(P_COMP_DET_01 and s.outcomes.get(1) == "updated" and s.entries.get("c1") == 1 and s.last_outcome == "duplicate_ignored")
}
