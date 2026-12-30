// S1 publication/Welcome property module. Bounds and fairness are pinned in tla/cfg/ and bounds.yaml.
module publication_properties {
  import publication.* from "../protocol/publication"

  val PublicationSafety = AllInvariants
  val NoUnconfirmedCanonicalProperty = NoUnconfirmedCanonical
  val PublishBeforeApplyProperty = PublishBeforeApply
  val ObserverConsistencyProperty = ObserverConsistent
  val WelcomeObligationProperty = all { WelcomeAfterEpoch1, WelcomeDistinct, WelcomeDeliveriesTracked }

  // Liveness is conditional on delivery/fairness and is checked with a paired negative config; no unconditional liveness claim.
  temporal EventuallyEffectObserved = implies(effectPending != 0, eventually(effectPending == 0))
}
