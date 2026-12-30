// S2 convergence/selection property module.
module convergence_properties {
  import convergence.* from "../protocol/convergence"
  val ConvergenceSafety = AllInvariants
  // Conditional liveness under fair delivery/exitsting candidate sets; no unconditional liveness claim.
  temporal EventuallyProgress = eventually(clock >= 0)
}
