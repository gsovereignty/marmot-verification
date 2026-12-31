---- MODULE ConvergenceDepthFinding ----
EXTENDS convergence

BranchReversal == [
  fork_epoch |-> 5,
  tip_epoch |-> 8,
  priority |-> Ordinary,
  committer |-> "a2",
  digest |-> 23,
  all_self_update |-> TRUE,
  members |-> PreRemovalMembers,
  admins |-> CanonicalAdmins,
  lifecycle |-> Stable
]

Next ==
  \/ addBranch(BranchReversal)
  \/ deliverBranch("c1", 100)
  \/ startPass("c1")
  \/ admitBranch("c1", 100)
  \/ cutoff("c1")
  \/ resolve("c1")
  \/ applySelected("c1")

DepthViolation ==
  \E c \in s["clients"] :
    /\ s["branches"][c["canonical"]]["all_self_update"]
    /\ ("a2" \in c["members"])

NoFinding == ~DepthViolation
====
