module components_properties {
  import types.* from "../protocol/types"
  import components.* from "../protocol/components"

  pure def allNonBlank(st: CState, id: str): bool =
    nonBlankLeaves(st).forall(l => st.support.keys().contains(l) and st.support.get(l).contains(id))

  pure def latestAppliedFor(st: CState, comp: str): int =
    st.applied_updates.filter(uid => st.updates.get(uid).component == comp).fold(0, (acc, uid) => if (uid > acc) uid else acc)

  // Activation eligibility requires every non-blank (occupied) leaf in the
  // current state to advertise the component id; blank leaves are ignored.
  val P_COMP_ACT_01 =
    s.required.subseteq(Set("c1","c2","c3")) and
    s.required.forall(id => allNonBlank(s, id)) and
    s.ever_required.subseteq(s.required) and
    s.rejected_unknown >= 0

  // Unsupported requirements fail closed, while unknown unrequired entries are
  // preserved opaquely by deterministic updates without enabling a feature.
  val P_COMP_UNKNOWN_01 =
    not(s.required.contains("c99")) and
    not(s.ever_required.contains("c99")) and
    s.required.subseteq(Set("c1","c2","c3")) and
    s.updates.keys().forall(uid => {
      val u = s.updates.get(uid)
      if (not(u.component.in(Set("c1","c2","c3"))))
        s.outcomes.get(uid) == "opaque_updated" and not(s.required.contains(u.component))
      else true
    }) and
    (s.last_outcome == "unsupported_requirement" implies s.rejected_unknown > 0)

  // Updates apply at most once, only to active registered components (or opaque
  // unrequired unknown entries); a duplicate component operation in one Commit
  // is invalid and does not mutate entries or applied state. The stored entry
  // for a component equals its latest applied update's value.
  val P_COMP_DET_01 =
    s.applied_updates.subseteq(s.updates.keys()) and
    s.applied_updates.forall(uid => {
      val outcome = s.outcomes.get(uid)
      outcome == "updated" or outcome == "opaque_updated"
    }) and
    s.updates.keys().forall(uid => {
      val outcome = s.outcomes.get(uid)
      (outcome == "rejected_inactive" or outcome == "unsupported_requirement") implies not(s.applied_updates.contains(uid))
    }) and
    s.applied_updates.forall(uid => {
      val u = s.updates.get(uid)
      val latest = latestAppliedFor(s, u.component)
      s.entries.get(u.component) == s.updates.get(latest).value
    }) and
    s.rejected_duplicates >= 0 and
    (s.last_outcome == "invalid_duplicate_operation" implies s.rejected_duplicates > 0)

  run PropertyWitness_P_COMP_ACT_01 = init
    .then(attemptActivate("c2"))
    .then(attemptActivate("c3"))
    .expect(P_COMP_ACT_01 and s.required.contains("c2") and not(s.required.contains("c3")) and s.last_outcome == "rejected_unsupported")

  run PropertyWitness_P_COMP_UNKNOWN_01 = init
    .then(attemptActivate("c99"))
    .then(submitCommit(Map(1 -> { id: 1, component: "c99", key: "k1", value: 1 })))
    .expect(P_COMP_UNKNOWN_01 and s.last_outcome == "opaque_updated" and not(s.required.contains("c99")) and s.entries.get("c99") == 1)

  run PropertyWitness_P_COMP_DET_01 = init
    .then(submitCommit(Map(1 -> { id: 1, component: "c1", key: "k1", value: 1 })))
    .then(submitCommit(Map(2 -> { id: 2, component: "c1", key: "k2", value: 2 })))
    .then(submitCommit(Map(
      3 -> { id: 3, component: "c2", key: "k1", value: 1 },
      4 -> { id: 4, component: "c2", key: "k2", value: 2 }
    )))
    .expect(P_COMP_DET_01 and s.outcomes.get(1) == "updated" and s.outcomes.get(2) == "updated" and s.entries.get("c1") == 2 and s.rejected_duplicates == 1 and not(s.outcomes.keys().contains(3)))
}
