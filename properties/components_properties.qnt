// Component properties, stated over the recorded activation log, commit log and current
// leaf/required state. They do not call the model's isEligible/activationOutcome/
// updateOutcome/ownerRuleApplies. The upstream id-class table (app-components/README.md
// L328-L336) is kept in exactly one place here, with its citation; the model receives
// the class metadata through its configure setup action and computes results from it.
module components_properties {
  import types.* from "../protocol/types"
  import components.* from "../protocol/components"

  // Requirement table, app-components/README.md "Which rules apply" L328-L336 mapped
  // onto the model's ids:
  //   row 0x8001..0x8009, 0x800b, 0x800c, 0x8010: owning documents apply even when
  //     optional -> c1, c2.
  //   all other ids: opaque rule while unrequired -> c3 (implemented, so a client can
  //     require it; its owner rules then apply because it is required) and c99 (not
  //     implemented, never required).
  // Registered/implemented ids are a local client property: c1, c2, c3 implemented; c99
  // is not implemented and cannot be required (README.md L352).
  pure val OwnerEvenWhenOptional = Set("c1", "c2")
  pure val Implemented = Set("c1", "c2", "c3")

  // Outcome labels that mean the operation's rule accepted it; README.md L265-267: any
  // invalid operation makes the whole Commit invalid, and L257-260: at most one operation
  // per component id per Commit.
  pure val ApplyingOutcomes = Set("updated", "opaque_updated", "removed", "opaque_removed")

  // Simulation/witness setup: install the requirement table's metadata into the model.
  // Stated as a single initial-state predicate (the result of init then configure) so
  // Apalache can consume it as the model-checking initialization predicate.
  action configuredInit =
    s' = initialCore.with("registered", Implemented).with("always_owned", OwnerEvenWhenOptional)

  def logIdx: Set[int] = s.activation_log.indices()
  def commitIdx: Set[int] = s.commit_log.indices()

  // Requirement statement for activation, derived from README.md L167-168 ("every
  // non-blank leaf in the current canonical state advertises its id"), L171-173 (an
  // activation Commit needs the id advertised by every resulting non-blank leaf; checked
  // again before committing that it is not already required), and L352 (unsupported or
  // forbidden requirement rejected even with no entry). Blank slots are not consulted.
  pure def expectedActivationOutcome(r: ActivationRecord): str = {
    val implemented = Implemented.contains(r.component)
    val advertisedByEveryNonBlankLeaf =
      r.leaves.forall(l => r.support.keys().contains(l) and r.support.get(l).contains(r.component))
    if (not(implemented)) "unsupported_requirement"
    else if (r.parent_required.contains(r.component)) "duplicate_ignored"
    else if (advertisedByEveryNonBlankLeaf) "activated"
    else "rejected_unsupported"
  }

  // P-COMP-ACT-01.
  val P_COMP_ACT_01 = and {
    // only implemented components can be required, and advertising is maintained by
    // every non-blank leaf
    s.required.subseteq(Implemented),
    s.required == s.ever_required,
    s.leaves.forall(l => s.required.subseteq(s.support.get(l))),
    s.leaves.intersect(s.blank_leaves) == Set(),
    // every recorded attempt matches the requirement-derived statement
    logIdx.forall(i => s.activation_log[i].outcome == expectedActivationOutcome(s.activation_log[i]))
  }

  // c3 activated although a blank slot did not advertise it (needs a leaf change first:
  // initially a0 does not advertise c3).
  val NV_P_COMP_ACT_01 =
    logIdx.exists(i => {
      val r = s.activation_log[i]
      r.outcome == "activated" and r.component == "c3" and
        r.blank.exists(b => not(r.support.get(b).contains("c3")))
    }) and s.leaf_rejections > 0

  // Requirement statement for one component update operation, derived from README.md
  // L257-260 (choose one rule per id against the candidate parent), L333 (owning
  // documents apply to their ids even when optional), L334 (opaque rule for every other
  // id while unrequired), L239 (required GroupContext state MUST NOT be removed while
  // required) and L375-378 (opaque update sets the entire entry to exactly the supplied
  // bytes, including owner-invalid bytes; opaque remove deletes an existing entry and
  // MUST fail if absent).
  pure def ownerRuleRuled(r: CommitRecord, comp: str): bool =
    OwnerEvenWhenOptional.contains(comp) or r.parent_required.contains(comp)

  pure def expectedOpOutcome(r: CommitRecord, comp: str, op: str, ownerValid: bool): str = {
    val ownerRuled = ownerRuleRuled(r, comp)
    val present = r.before.keys().contains(comp)
    if (ownerRuled and op == "remove" and r.parent_required.contains(comp)) "rejected_required_removal"
    else if (op == "remove" and not(present)) "rejected_absent_remove"
    else if (op == "remove" and ownerRuled) "removed"
    else if (op == "remove") "opaque_removed"
    else if (not(ownerRuled)) "opaque_updated"
    else if (ownerValid) "updated"
    else "rejected_invalid"
  }

  // P-COMP-UNKNOWN-01.
  val P_COMP_UNKNOWN_01 = and {
    not(s.required.contains("c99")),
    not(s.ever_required.contains("c99")),
    commitIdx.forall(i => {
      val r = s.commit_log[i]
      val duplicate = r.ops.map(k => s.updates.get(k).component).size() < r.ops.size()
      and {
        duplicate implies not(r.valid),
        r.valid iff (not(duplicate) and r.ops.forall(k => ApplyingOutcomes.contains(s.outcomes.get(k)))),
        // operations only touch app_data_dictionary, never the required list
        r.parent_required == r.required_after,
        r.ops.forall(k => {
          val u = s.updates.get(k)
          val oc = s.outcomes.get(k)
          val expected = expectedOpOutcome(r, u.component, u.op, u.owner_valid)
          and {
            // the rule is selected against the candidate parent and recorded outcome
            not(duplicate) implies oc == expected,
            duplicate implies oc == "invalid_duplicate_operation",
            // an applied update replaces the entry with exactly the supplied value
            (r.valid and u.op == "update") implies
              (r.after.keys().contains(u.component) and r.after.get(u.component) == u.value),
            // an applied remove deletes the entry; an absent remove never deletes anything
            (r.valid and u.op == "remove") implies not(r.after.keys().contains(u.component))
          }
        })
      }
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

  // P-COMP-DET-01. README.md L257-267: at most one operation per component id in a
  // Commit, any invalid operation invalidates the whole Commit (no partial application, no
  // last-wins), and a valid Commit changes exactly the targeted entries.
  val P_COMP_DET_01 = and {
    commitIdx.forall(i => {
      val r = s.commit_log[i]
      val targets = r.ops.map(k => s.updates.get(k).component)
      val duplicate = targets.size() < r.ops.size()
      and {
        r.valid implies not(duplicate),
        not(r.valid) implies r.after == r.before,
        r.valid implies r.ops.forall(k => {
          val u = s.updates.get(k)
          if (u.op == "remove") r.before.keys().contains(u.component) and not(r.after.keys().contains(u.component))
          else r.after.keys().contains(u.component) and r.after.get(u.component) == u.value
        }),
        r.valid implies r.before.keys().union(r.after.keys()).exclude(targets).forall(c =>
          r.before.keys().contains(c) and r.after.keys().contains(c) and r.before.get(c) == r.after.get(c)),
        r.ops.forall(k => s.applied_updates.contains(k) == r.valid),
        // at most one operation per component id: a duplicate id makes the Commit invalid
        duplicate implies not(r.valid)
      }
    }),
    // every required component keeps an entry in the dictionary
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
    .then(configure(Implemented, OwnerEvenWhenOptional))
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
    .then(configure(Implemented, OwnerEvenWhenOptional))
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
    .then(configure(Implemented, OwnerEvenWhenOptional))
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
