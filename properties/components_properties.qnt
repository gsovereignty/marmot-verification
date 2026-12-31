// Component properties, stated over the recorded activation log, commit log and current
// leaf/required state. They do not call the model's isEligible/activationOutcome/
// updateOutcome; the id classes are enumerated here from upstream README.md L328-334.
module components_properties {
  import types.* from "../protocol/types"
  import components.* from "../protocol/components"

  // Explicit id table (README.md L333-334 mapped onto the model's ids):
  //   c1, c2 : owning document applies even when optional
  //   c3     : implemented, opaque while unrequired, owner rules once required
  //   c99    : not implemented, opaque while unrequired, can never be required
  pure val OwnerEvenWhenOptional = Set("c1", "c2")
  pure val Implemented = Set("c1", "c2", "c3")

  def logIdx: Set[int] = s.activation_log.indices()
  def commitIdx: Set[int] = s.commit_log.indices()

  // P-COMP-ACT-01. README.md L167-168, L171-173, L150-154, L352:
  //  - every required id is implemented and advertised by every non-blank leaf, now;
  //  - an activation succeeded only if every non-blank leaf advertised the id at that
  //    moment, and blank slots never blocked it;
  //  - requiring an id this client does not implement is rejected.
  val P_COMP_ACT_01 = and {
    s.required.subseteq(Implemented),
    s.ever_required.subseteq(s.required),
    s.leaves.forall(l => s.required.subseteq(s.support.get(l))),
    s.leaves.intersect(s.blank_leaves) == Set(),
    logIdx.forall(i => {
      val r = s.activation_log[i]
      val everyOccupiedLeafAdvertises = r.leaves.forall(l => r.support.get(l).contains(r.component))
      and {
        r.outcome == "activated" implies (everyOccupiedLeafAdvertises and Implemented.contains(r.component)),
        (everyOccupiedLeafAdvertises and Implemented.contains(r.component) and not(r.parent_required.contains(r.component)))
          implies r.outcome == "activated",
        not(Implemented.contains(r.component)) implies r.outcome == "unsupported_requirement"
      }
    })
  }

  // c3 activated although a blank slot did not advertise it (needs a leaf change first:
  // initially a0 does not advertise c3).
  val NV_P_COMP_ACT_01 =
    logIdx.exists(i => {
      val r = s.activation_log[i]
      r.outcome == "activated" and r.component == "c3" and
        r.blank.exists(b => not(r.support.get(b).contains("c3")))
    }) and s.leaf_rejections > 0

  // P-COMP-UNKNOWN-01. README.md L333-334, L352, L355-358, L377:
  //  - an unimplemented id is never required;
  //  - under the opaque rule an update stores exactly the supplied value whatever the
  //    owner-validity of the bytes and never changes the required list;
  //  - for ids whose owner applies even when optional, owner-invalid bytes invalidate the
  //    Commit and owner-valid bytes are accepted although the id is not required.
  val P_COMP_UNKNOWN_01 = and {
    not(s.required.contains("c99")),
    not(s.ever_required.contains("c99")),
    commitIdx.forall(i => {
      val r = s.commit_log[i]
      r.ops.forall(k => {
        val u = s.updates.get(k)
        val opaque = not(OwnerEvenWhenOptional.contains(u.component)) and not(r.parent_required.contains(u.component))
        and {
          (opaque and r.valid and u.op == "update") implies r.after.get(u.component) == u.value,
          (OwnerEvenWhenOptional.contains(u.component) and u.op == "update" and not(u.owner_valid)) implies not(r.valid),
          (r.ops.size() == 1 and u.op == "update" and (opaque or u.owner_valid)) implies r.valid
        }
      })
    })
  }

  // The withdrawn `rejected_inactive` case: an owner-valid update to c2 accepted while c2
  // is not required, and an owner-invalid opaque update stored.
  val NV_P_COMP_UNKNOWN_01 =
    commitIdx.exists(i => {
      val r = s.commit_log[i]
      r.valid and r.ops.exists(k => s.updates.get(k).component == "c2" and s.updates.get(k).op == "update") and
        not(r.parent_required.contains("c2"))
    }) and
    commitIdx.exists(i => {
      val r = s.commit_log[i]
      r.valid and r.ops.exists(k => s.updates.get(k).component == "c99" and not(s.updates.get(k).owner_valid))
    })

  // P-COMP-DET-01. README.md L253-262: at most one operation per component id in a Commit,
  // any invalid operation invalidates the whole Commit (no partial application, no
  // last-wins), and a valid Commit changes exactly the targeted entries.
  val P_COMP_DET_01 = and {
    commitIdx.forall(i => {
      val r = s.commit_log[i]
      val targets = r.ops.map(k => s.updates.get(k).component)
      and {
        r.valid implies targets.size() == r.ops.size(),
        not(r.valid) implies r.after == r.before,
        r.valid implies r.ops.forall(k => {
          val u = s.updates.get(k)
          if (u.op == "remove") r.before.keys().contains(u.component) and not(r.after.keys().contains(u.component))
          else r.after.keys().contains(u.component) and r.after.get(u.component) == u.value
        }),
        r.valid implies r.before.keys().union(r.after.keys()).exclude(targets).forall(c =>
          r.before.keys().contains(c) and r.after.keys().contains(c) and r.before.get(c) == r.after.get(c)),
        r.ops.forall(k => s.applied_updates.contains(k) == r.valid)
      }
    }),
    s.required.forall(c => s.entries.keys().contains(c))
  }

  // Atomicity case: an invalid two-operation Commit on two different components.
  val NV_P_COMP_DET_01 =
    commitIdx.exists(i => {
      val r = s.commit_log[i]
      not(r.valid) and r.ops.size() == 2 and r.ops.map(k => s.updates.get(k).component).size() == 2 and
        r.ops.exists(k => s.outcomes.get(k) == "opaque_updated" or s.outcomes.get(k) == "updated")
    }) and
    commitIdx.exists(i => s.commit_log[i].ops.exists(k => s.outcomes.get(k) == "invalid_duplicate_operation"))

  pure def upd(id: int, comp: str, value: int, ownerValid: bool): CUpdate =
    { id: id, component: comp, op: "update", value: value, owner_valid: ownerValid }

  // c2 activates (both leaves advertise it); c3 is refused until a0 replaces its leaf;
  // dropping required c1 is refused; blank slot b0 never blocks; c99 cannot be required.
  run PropertyWitness_P_COMP_ACT_01 = init
    .then(attemptActivate("c2"))
    .then(attemptActivate("c3"))
    .then(all { assert(s.last_outcome == "rejected_unsupported" and not(s.required.contains("c3"))), s' = s })
    .then(setSupport("a0", Set("c2", "c3")))
    .then(all { assert(s.last_outcome == "rejected_leaf_support" and s.support.get("a0") == Set("c1", "c2")), s' = s })
    .then(setSupport("a0", Set("c1", "c2", "c3")))
    .then(attemptActivate("c3"))
    .then(attemptActivate("c99"))
    .then(addLeaf("b0", Set("c1", "c2")))
    .expect(P_COMP_ACT_01 and NV_P_COMP_ACT_01 and s.required == Set("c1", "c2", "c3") and
      s.activation_log[3].outcome == "unsupported_requirement" and
      s.last_outcome == "rejected_leaf_support" and s.leaves == Set("a0", "a1") and
      isEligible(s, "c3") and not(isEligible(s, "c99")))

  run PropertyWitness_P_COMP_UNKNOWN_01 = init
    .then(attemptActivate("c99"))
    .then(submitCommit(Map(1 -> upd(1, "c99", 7, false))))
    .then(submitCommit(Map(2 -> upd(2, "c2", 5, true))))
    .then(submitCommit(Map(3 -> upd(3, "c2", 6, false))))
    .then(submitCommit(Map(4 -> upd(4, "c3", 9, false))))
    .expect(P_COMP_UNKNOWN_01 and NV_P_COMP_UNKNOWN_01 and
      s.activation_log[0].outcome == "unsupported_requirement" and not(s.required.contains("c99")) and
      s.outcomes.get(1) == "opaque_updated" and s.entries.get("c99") == 7 and
      s.outcomes.get(2) == "updated" and s.entries.get("c2") == 5 and not(s.required.contains("c2")) and
      s.outcomes.get(3) == "rejected_invalid" and
      s.outcomes.get(4) == "opaque_updated" and s.entries.get("c3") == 9 and
      updateOutcome(s, upd(9, "c1", 1, false)) == "rejected_invalid")

  run PropertyWitness_P_COMP_DET_01 = init
    .then(submitCommit(Map(1 -> upd(1, "c1", 1, true))))
    .then(submitCommit(Map(2 -> upd(2, "c1", 2, true))))
    .then(submitCommit(Map(3 -> upd(3, "c2", 1, true), 4 -> upd(4, "c2", 2, true))))
    .then(submitCommit(Map(5 -> upd(5, "c99", 4, true), 6 -> upd(6, "c1", 8, false))))
    .then(submitCommit(Map(7 -> upd(7, "c99", 3, true), 8 -> upd(8, "c1", 6, true))))
    .expect(P_COMP_DET_01 and NV_P_COMP_DET_01 and
      s.outcomes.get(1) == "updated" and s.outcomes.get(2) == "updated" and
      s.outcomes.get(3) == "invalid_duplicate_operation" and not(s.commit_log[2].valid) and
      not(s.commit_log[3].valid) and s.outcomes.get(5) == "opaque_updated" and not(s.applied_updates.contains(5)) and
      s.commit_log[4].valid and s.entries == Map("c1" -> 6, "c99" -> 3) and
      s.applied_updates == Set(1, 2, 7, 8))
}
