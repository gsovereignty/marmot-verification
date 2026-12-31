------------------------------ MODULE ConvergenceLiveness ------------------------------
(* Thin hand-written TLA+ liveness wrapper for the generated convergence model.
   Extends tla/generated/convergence.tla (compiled from protocol/convergence.qnt)
   over a finite two-client, two-branch slice initialised by LivenessInit:
   branch CanonId (tip 6) and branch 100 = preparedChain(100, 6, 7, 21), empty
   commit/app-message pools, nextId 102, progressEnabled TRUE. Client c1 knows
   only CanonId at the initial state; client c2 knows both branches. Thus the
   initial quiescent input is not yet closed and deliverRandom can supply the
   missing branch to c1, closing input (InputClosed). LivenessInit is a declared
   finite-slice initial condition, like initPartition in the bounded partition
   finding; it is not claimed to enumerate all reachable states of the full
   model. LivenessApply mirrors the field updates of generated doApply for the
   selected frozen branch with empty pools and reaches phase 2 through generated
   fairAdvance. It selects branch 100 when a frozen branch 100 exists, otherwise
   CanonId; SelectionMatchesPolicy (checked as an invariant in both configs over
   every reachable state) asserts this equals generated modelWinner(cl) for
   every client at phase 2. LivenessApply omits generated classify's observer
   field updates (view_ids and empty-pool disposition maps), which do not guard
   any liveness-relevant transition; all canonical/phase/settled/full_pass
   fields follow generated doApply exactly.

   Fairness premise (assumption A-FAIR-CONVERGENCE): DeliverStep (generated
   deliverRandom), FairAdvance1/FairAdvance2 (generated fairAdvance) and
   Apply1/Apply2 are weakly fair. Upstream protocol-core/convergence.md L21-L27
   states the conditional liveness guarantee: once relevant input is closed,
   clients using the same policy that continue executing, retain required state,
   revisit deferred work and have sufficient resources eventually reach
   equivalent canonical state; L29-L31 lists non-applicability conditions and
   L37-L40 applies the same conditions after interruption. This is a finite-slice
   observation under explicit fairness, not an unbounded liveness proof. *)
EXTENDS convergence

vars == <<s>>
Stutter == UNCHANGED vars

InputClosed ==
  \A cl \in s["clients"]:
    \A bid \in DOMAIN s["branches"]: bid \in cl["known"]

Converged ==
  /\ s["clients"] # {}
  /\ \A cl \in s["clients"]:
       cl["phase"] = 0
       /\ cl["settled"]
       /\ cl["full_pass"]
       /\ (\A other \in s["clients"]: cl["canonical"] = other["canonical"])

LivenessInit ==
  s = [branches |->
         [bid \in {CanonId, 100} |->
            IF bid = CanonId THEN CanonChain
            ELSE preparedChain(100, 6, 7, 21)],
       commits |-> SetAsFun({}),
       appMsgs |-> SetAsFun({}),
       clients |-> {[mkInitialClient("c1") EXCEPT !["known"] = {CanonId}],
                    [mkInitialClient("c2") EXCEPT !["known"] = {CanonId, 100}]},
       nextId |-> 102,
       progressEnabled |-> TRUE]

DeliverStep == deliverRandom
FairAdvance1 == fairAdvance("c1")
FairAdvance2 == fairAdvance("c2")

(* Projection of generated resolveAndApply/doApply over this slice. Selection
   uses the frozen-branch predicate validated against generated modelWinner by
   SelectionMatchesPolicy; observer-only classify fields are omitted because
   commit/app-message pools are empty. *)
LivenessApply(cid) ==
  LET cl == clientById(s["clients"], cid)
      selected == IF 100 \in DOMAIN cl["frozen_branches"] THEN 100 ELSE CanonId
      b == cl["frozen_branches"][selected]
      changed == selected /= cl["frozen_canonical"]
      applied ==
        [cl EXCEPT
          !["selected"] = selected,
          !["canonical"] = selected,
          !["tip_epoch"] = b["tip_epoch"],
          !["members"] = b["result_members"],
          !["admins"] = b["result_admins"],
          !["lifecycle"] = IF changed THEN b["result_lifecycle"] ELSE Stable,
          !["phase"] = 0,
          !["settled"] = TRUE,
          !["full_pass"] =
            (~changed
              /\ cl["known"] \subseteq cl["frozen"] \union {cl["frozen_canonical"]})
            /\ (\A id \in DOMAIN cl["frozen_branches"]:
                  s["branches"][id] = cl["frozen_branches"][id]),
          !["passes"] = cl["passes"] + 1]
  IN cl["phase"] = 2
     /\ s' = [s EXCEPT !["clients"] = updateClient(s["clients"], applied)]
Apply1 == LivenessApply("c1")
Apply2 == LivenessApply("c2")

LivenessStep == DeliverStep \/ FairAdvance1 \/ FairAdvance2 \/ Apply1 \/ Apply2
StepOrStutter == LivenessStep \/ Stutter

FairSpec ==
  /\ LivenessInit
  /\ [][StepOrStutter]_vars
  /\ WF_vars(DeliverStep)
  /\ WF_vars(FairAdvance1)
  /\ WF_vars(FairAdvance2)
  /\ WF_vars(Apply1)
  /\ WF_vars(Apply2)

UnfairSpec ==
  /\ LivenessInit
  /\ [][StepOrStutter]_vars

(* Checked as an invariant in both paired configs: the fast selection predicate
   used by LivenessApply agrees with the generated convergence policy winner on
   every reachable slice state with a frozen batch. *)
SelectionMatchesPolicy ==
  \A cl \in s["clients"]:
    (cl["phase"] = 2) =>
      ((IF 100 \in DOMAIN cl["frozen_branches"] THEN 100 ELSE CanonId) = modelWinner(cl))

(* Conditional liveness observations (not owned obligations): under fair
   delivery input eventually closes; after input closes fair execution reaches
   convergence; and a fair run eventually reaches convergence. *)
EventuallyInputClosed == <>InputClosed
EventuallyConvergedAfterQuiescence == InputClosed ~> Converged
EventuallyConverged == <>Converged
================================================================================
