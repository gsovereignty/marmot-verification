---- MODULE ConvergencePartitionFinding ----
EXTENDS convergence

quiescent(c) ==
  /\ (c["phase"] = 0)
  /\ c["settled"]
  /\ c["full_pass"]
  /\ (c["lifecycle"] = Stable)

PartitionViolation ==
  \E c1 \in s["clients"]:
    \E c2 \in s["clients"]:
      /\ (c1["id"] /= c2["id"])
      /\ quiescent(c1) /\ quiescent(c2)
      /\ (c1["known"] = c2["known"])
      /\ (c1["retained_anchor"] = c2["retained_anchor"])
      /\ (\/ (c1["canonical"] /= c2["canonical"])
          \/ (c1["members"] /= c2["members"])
          \/ (c1["tip_epoch"] /= c2["tip_epoch"]))

NoFinding == ~PartitionViolation
====
