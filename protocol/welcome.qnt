// Marmot welcome/joining model: inviter delivery planning, ratchet-tree source,
// Welcome content, receiving-flow checks, tentative atomicity/rollback, author
// trust, failure isolation/refusals and retained-group-id protection.
// Upstream: protocol-core/joining.md.
module welcome {
  pure val MaxEntries = 2
  pure val AccountDevicesComponent = "marmot.group.account-devices.v1"

  type AddedPkg = { pkg: int, account: int, device: int }
  type DeliveryName = { delivery_id: int, named_pkg: int }

  type PublishWaitInput = { founding: bool, commit_published: bool, attempted: bool }
  type PublishWaitEvent = { input: PublishWaitInput, sent: bool }

  type SourceChoiceInput = { all_added_advertise_ref: bool, choose_ref: bool }
  type SourceChoiceEvent = {
    input: SourceChoiceInput, inline_tree_included: bool, ref_included: bool, accepted: bool
  }

  type SourceRejectInput = { inline_present: bool, ref_present: bool, entries: int }
  type SourceRejectEvent = { input: SourceRejectInput, accepted: bool }

  type DeliveryPlanInput = { added: List[AddedPkg], deliveries: List[DeliveryName] }
  type DeliveryPlanEvent = { input: DeliveryPlanInput, accepted: bool }

  type ContentInput = { entry_pkgs: List[int], named_pkg: int, carries_ref: bool }
  type ContentEvent = { input: ContentInput, only_named: bool, accepted: bool }

  type WrongDeviceInput = {
    local_account: int, local_device: int,
    named_account: int, named_device: int, own_delivery_available: bool
  }
  type WrongDeviceEvent = {
    input: WrongDeviceInput, wrong_device: bool, failed_invite_reported: bool,
    keypackage_state_changed: bool, own_delivery_processed: bool
  }

  type EnvelopeInput = { envelope_group_hint_used: bool }
  type EnvelopeEvent = {
    input: EnvelopeInput, group_state_before: int, group_state_after: int
  }

  type ReceiveInput = {
    transport_unwrap_ok: bool,
    addressed_local_account: bool,
    mls_is_welcome: bool,
    named_pkg_local: bool,
    inline_present: bool,
    ref_present: bool,
    entries: int,
    ref_fetch_ok: bool,
    ref_bytes_ok: bool,
    member_proofs_ok: bool,
    author_identity_valid: bool,
    author_is_member_leaf: bool,
    group_state_valid: bool,
    author_is_admin: bool,
    author_is_own_account: bool,
    requires_account_devices: bool,
    group_id_retained: bool,
    capability_supported: bool,
    pin_hold: bool,
    extra_check_ok: bool,
    mls_consumes_early: bool,
    rotate_kp: bool,
    delete_init: bool,
    erase_psk: bool,
    kp_present_before: bool,
    init_key_present_before: bool,
    psk_present_before: bool
  }
  type ReceiveEvent = {
    input: ReceiveInput,
    checks_ok: bool,
    joined: bool,
    rejected: bool,
    group_state_before: int,
    group_state_after: int,
    kp_present_after: bool,
    init_key_present_after: bool,
    psk_present_after: bool,
    kp_rotated: bool,
    init_key_deleted: bool,
    psk_erased: bool,
    author_authorized: bool
  }

  type RefFailInput = {
    ref_fetch_failed: bool, ref_bytes_failed: bool, other_delivery_available: bool
  }
  type RefFailEvent = {
    input: RefFailInput, ref_failed: bool, rejected_delivery: bool,
    rejected_welcome: bool, other_delivery_processed: bool
  }

  type AuthTrustInput = {
    author_identity_authenticated: bool, identity_presented_to_user: bool
  }
  type AuthTrustEvent = { input: AuthTrustInput, joined: bool }

  type TrustInput = { from_welcome_author: bool, authenticates_on_branch: bool }
  type TrustEvent = {
    input: TrustInput, prior_unverified: bool, after_unverified: bool
  }

  type RetryInput = {
    previous_failed: bool, retry_same: bool, alternative_available: bool
  }
  type RetryEvent = { input: RetryInput, permitted: bool }

  type RefusalInput = {
    same_welcome: bool, refusal_from_welcome_only: bool, other_processed_choice: bool
  }
  type RefusalEvent = { input: RefusalInput, must_process: bool, other_processed: bool }

  type WState = {
    group_state: int,
    unverified: bool,
    publish_wait_events: List[PublishWaitEvent],
    source_choice_events: List[SourceChoiceEvent],
    source_reject_events: List[SourceRejectEvent],
    delivery_plan_events: List[DeliveryPlanEvent],
    content_events: List[ContentEvent],
    wrong_device_events: List[WrongDeviceEvent],
    envelope_events: List[EnvelopeEvent],
    receive_events: List[ReceiveEvent],
    ref_fail_events: List[RefFailEvent],
    auth_trust_events: List[AuthTrustEvent],
    trust_events: List[TrustEvent],
    retry_events: List[RetryEvent],
    refusal_events: List[RefusalEvent]
  }

  var s: WState

  pure def publishWaitSent(x: PublishWaitInput): bool =
    x.attempted and (x.founding or x.commit_published)

  pure def sourceChoiceAccepted(x: SourceChoiceInput): bool =
    not(x.choose_ref) or x.all_added_advertise_ref

  pure def sourceDeliveryAccepted(x: SourceRejectInput): bool =
    (x.inline_present != x.ref_present) and x.entries >= 1 and
    (not(x.ref_present) or x.entries == 1)

  pure def deliveryPlanAccepted(x: DeliveryPlanInput): bool =
    x.added.indices().forall(i => x.deliveries.indices().exists(j =>
      x.deliveries.nth(j).named_pkg == x.added.nth(i).pkg))

  pure def contentOnlyNamed(entryPkgs: List[int], namedPkg: int): bool =
    entryPkgs.length() == 1 and entryPkgs.nth(0) == namedPkg

  pure def contentAccepted(x: ContentInput): bool =
    contentOnlyNamed(x.entry_pkgs, x.named_pkg)

  pure def wrongDeviceIsWrong(x: WrongDeviceInput): bool =
    x.named_account == x.local_account and x.named_device != x.local_device

  pure def wrongDeviceOwnProcessed(wrong: bool, available: bool): bool =
    available

  pure def envelopeGroupAfter(before: int, hintUsed: bool): int =
    before

  pure def authorAllowed(x: ReceiveInput): bool =
    x.author_is_admin or (x.author_is_own_account and x.requires_account_devices)

  pure def receiveChecksOk(x: ReceiveInput): bool = all {
    x.transport_unwrap_ok,
    x.addressed_local_account,
    x.mls_is_welcome,
    x.named_pkg_local,
    (x.inline_present != x.ref_present),
    x.entries >= 1,
    (not(x.ref_present) or x.entries == 1),
    (not(x.ref_present) or (x.ref_fetch_ok and x.ref_bytes_ok)),
    x.member_proofs_ok,
    x.author_identity_valid,
    x.author_is_member_leaf,
    x.group_state_valid,
    authorAllowed(x),
    not(x.group_id_retained),
    x.capability_supported,
    not(x.pin_hold),
    x.extra_check_ok
  }

  pure def restoreKp(x: ReceiveInput): bool = x.kp_present_before
  pure def restoreInit(x: ReceiveInput): bool = x.init_key_present_before
  pure def restorePsk(x: ReceiveInput): bool = x.psk_present_before

  pure def refFailRejectsWelcome(failed: bool): bool = false

  pure def authTrustJoined(x: AuthTrustInput): bool =
    x.author_identity_authenticated and x.identity_presented_to_user

  pure def trustAfter(prior: bool, fromAuthor: bool, authenticates: bool): bool =
    prior and not(not(fromAuthor) and authenticates)

  pure def retryPermitted(x: RetryInput): bool =
    x.previous_failed and (x.retry_same or x.alternative_available)

  pure def refusalMustProcessOther(sameWelcome: bool, welcomeOnly: bool): bool =
    not(sameWelcome and welcomeOnly)

  pure def refusalOtherProcessed(x: RefusalInput): bool =
    if (refusalMustProcessOther(x.same_welcome, x.refusal_from_welcome_only))
      true
    else x.other_processed_choice

  pure val PublishChoices: List[PublishWaitInput] = List(
    { founding: false, commit_published: true, attempted: true },
    { founding: false, commit_published: false, attempted: true },
    { founding: true, commit_published: false, attempted: true },
    { founding: false, commit_published: true, attempted: false }
  )

  pure val SourceChoiceChoices: List[SourceChoiceInput] = List(
    { all_added_advertise_ref: false, choose_ref: false },
    { all_added_advertise_ref: true, choose_ref: true },
    { all_added_advertise_ref: false, choose_ref: true },
    { all_added_advertise_ref: true, choose_ref: false }
  )

  pure val SourceRejectChoices: List[SourceRejectInput] = List(
    { inline_present: true, ref_present: false, entries: 1 },
    { inline_present: true, ref_present: false, entries: 2 },
    { inline_present: false, ref_present: true, entries: 1 },
    { inline_present: false, ref_present: true, entries: 2 },
    { inline_present: true, ref_present: true, entries: 1 },
    { inline_present: false, ref_present: false, entries: 1 },
    { inline_present: true, ref_present: false, entries: 0 }
  )

  pure val DeliveryPlanChoices: List[DeliveryPlanInput] = List(
    {
      added: List(
        { pkg: 1, account: 1, device: 1 },
        { pkg: 2, account: 1, device: 2 },
        { pkg: 3, account: 2, device: 1 }
      ),
      deliveries: List(
        { delivery_id: 1, named_pkg: 1 },
        { delivery_id: 2, named_pkg: 2 },
        { delivery_id: 3, named_pkg: 3 }
      )
    },
    {
      added: List(
        { pkg: 1, account: 1, device: 1 },
        { pkg: 2, account: 1, device: 2 },
        { pkg: 3, account: 2, device: 1 }
      ),
      deliveries: List(
        { delivery_id: 1, named_pkg: 1 },
        { delivery_id: 3, named_pkg: 3 }
      )
    },
    {
      added: List({ pkg: 1, account: 1, device: 1 }),
      deliveries: List({ delivery_id: 1, named_pkg: 1 })
    }
  )

  pure val ContentChoices: List[ContentInput] = List(
    { entry_pkgs: List(1), named_pkg: 1, carries_ref: false },
    { entry_pkgs: List(1), named_pkg: 1, carries_ref: true },
    { entry_pkgs: List(1, 2), named_pkg: 1, carries_ref: true },
    { entry_pkgs: List(2), named_pkg: 1, carries_ref: false },
    { entry_pkgs: List(1, 2), named_pkg: 1, carries_ref: false }
  )

  pure val WrongDeviceChoices: List[WrongDeviceInput] = List(
    { local_account: 1, local_device: 1, named_account: 1, named_device: 2,
      own_delivery_available: true },
    { local_account: 1, local_device: 1, named_account: 1, named_device: 1,
      own_delivery_available: true },
    { local_account: 1, local_device: 1, named_account: 1, named_device: 2,
      own_delivery_available: false }
  )

  pure val EnvelopeChoices: List[EnvelopeInput] = List(
    { envelope_group_hint_used: true },
    { envelope_group_hint_used: false }
  )

  pure val RecvBase: ReceiveInput = {
    transport_unwrap_ok: true,
    addressed_local_account: true,
    mls_is_welcome: true,
    named_pkg_local: true,
    inline_present: true,
    ref_present: false,
    entries: 1,
    ref_fetch_ok: true,
    ref_bytes_ok: true,
    member_proofs_ok: true,
    author_identity_valid: true,
    author_is_member_leaf: true,
    group_state_valid: true,
    author_is_admin: true,
    author_is_own_account: false,
    requires_account_devices: false,
    group_id_retained: false,
    capability_supported: true,
    pin_hold: false,
    extra_check_ok: true,
    mls_consumes_early: false,
    rotate_kp: true,
    delete_init: true,
    erase_psk: false,
    kp_present_before: true,
    init_key_present_before: true,
    psk_present_before: true
  }

  pure val ReceiveChoices: List[ReceiveInput] = List(
    RecvBase,
    RecvBase.with("author_is_admin", false)
      .with("author_is_own_account", true).with("requires_account_devices", true),
    RecvBase.with("author_is_admin", false),
    RecvBase.with("group_id_retained", true),
    RecvBase.with("pin_hold", true),
    RecvBase.with("member_proofs_ok", false),
    RecvBase.with("group_state_valid", false).with("mls_consumes_early", true),
    RecvBase.with("capability_supported", false),
    RecvBase.with("transport_unwrap_ok", false),
    RecvBase.with("inline_present", false).with("ref_present", true)
      .with("ref_fetch_ok", false),
    RecvBase.with("mls_is_welcome", false),
    RecvBase.with("author_identity_valid", false),
    RecvBase.with("author_is_member_leaf", false),
    RecvBase.with("extra_check_ok", false)
  )

  pure val RefFailChoices: List[RefFailInput] = List(
    { ref_fetch_failed: true, ref_bytes_failed: false, other_delivery_available: true },
    { ref_fetch_failed: false, ref_bytes_failed: true, other_delivery_available: true },
    { ref_fetch_failed: false, ref_bytes_failed: false, other_delivery_available: true },
    { ref_fetch_failed: true, ref_bytes_failed: false, other_delivery_available: false }
  )

  pure val AuthTrustChoices: List[AuthTrustInput] = List(
    { author_identity_authenticated: true, identity_presented_to_user: true },
    { author_identity_authenticated: false, identity_presented_to_user: true },
    { author_identity_authenticated: true, identity_presented_to_user: false }
  )

  pure val TrustChoices: List[TrustInput] = List(
    { from_welcome_author: true, authenticates_on_branch: true },
    { from_welcome_author: false, authenticates_on_branch: true },
    { from_welcome_author: false, authenticates_on_branch: false },
    { from_welcome_author: true, authenticates_on_branch: false }
  )

  pure val RetryChoices: List[RetryInput] = List(
    { previous_failed: false, retry_same: true, alternative_available: true },
    { previous_failed: true, retry_same: true, alternative_available: false },
    { previous_failed: true, retry_same: false, alternative_available: true },
    { previous_failed: true, retry_same: false, alternative_available: false }
  )

  pure val RefusalChoices: List[RefusalInput] = List(
    { same_welcome: true, refusal_from_welcome_only: false, other_processed_choice: false },
    { same_welcome: true, refusal_from_welcome_only: true, other_processed_choice: false },
    { same_welcome: true, refusal_from_welcome_only: true, other_processed_choice: true },
    { same_welcome: false, refusal_from_welcome_only: true, other_processed_choice: false }
  )

  action init = all {
    s' = {
      group_state: 0,
      unverified: false,
      publish_wait_events: List(),
      source_choice_events: List(),
      source_reject_events: List(),
      delivery_plan_events: List(),
      content_events: List(),
      wrong_device_events: List(),
      envelope_events: List(),
      receive_events: List(),
      ref_fail_events: List(),
      auth_trust_events: List(),
      trust_events: List(),
      retry_events: List(),
      refusal_events: List()
    }
  }

  action attemptPublishWait(x: PublishWaitInput): bool = {
    val ev: PublishWaitEvent = { input: x, sent: publishWaitSent(x) }
    all { s' = s.with("publish_wait_events", s.publish_wait_events.append(ev)) }
  }

  action attemptSourceChoice(x: SourceChoiceInput): bool = {
    val ev: SourceChoiceEvent = {
      input: x, inline_tree_included: not(x.choose_ref), ref_included: x.choose_ref,
      accepted: sourceChoiceAccepted(x)
    }
    all { s' = s.with("source_choice_events", s.source_choice_events.append(ev)) }
  }

  action attemptSourceReject(x: SourceRejectInput): bool = {
    val ev: SourceRejectEvent = { input: x, accepted: sourceDeliveryAccepted(x) }
    all { s' = s.with("source_reject_events", s.source_reject_events.append(ev)) }
  }

  action attemptDeliveryPlan(x: DeliveryPlanInput): bool = {
    val ev: DeliveryPlanEvent = { input: x, accepted: deliveryPlanAccepted(x) }
    all { s' = s.with("delivery_plan_events", s.delivery_plan_events.append(ev)) }
  }

  action attemptContent(x: ContentInput): bool = {
    val ev: ContentEvent = {
      input: x, only_named: contentOnlyNamed(x.entry_pkgs, x.named_pkg),
      accepted: contentAccepted(x)
    }
    all { s' = s.with("content_events", s.content_events.append(ev)) }
  }

  action attemptWrongDevice(x: WrongDeviceInput): bool = {
    val wrong = wrongDeviceIsWrong(x)
    val ev: WrongDeviceEvent = {
      input: x, wrong_device: wrong, failed_invite_reported: false,
      keypackage_state_changed: false,
      own_delivery_processed: wrongDeviceOwnProcessed(wrong, x.own_delivery_available)
    }
    all { s' = s.with("wrong_device_events", s.wrong_device_events.append(ev)) }
  }

  action attemptEnvelope(x: EnvelopeInput): bool = {
    val before = s.group_state
    val after = envelopeGroupAfter(before, x.envelope_group_hint_used)
    val ev: EnvelopeEvent = {
      input: x, group_state_before: before, group_state_after: after
    }
    all { s' = s.with("envelope_events", s.envelope_events.append(ev)) }
  }

  action attemptReceive(x: ReceiveInput): bool = {
    val joined = receiveChecksOk(x)
    val beforeState = s.group_state
    val afterState = if (joined) beforeState + 1 else beforeState
    val kpAfter = if (joined) (if (x.rotate_kp) false else x.kp_present_before) else restoreKp(x)
    val initAfter = if (joined) (if (x.delete_init) false else x.init_key_present_before) else restoreInit(x)
    val pskAfter = if (joined) (if (x.erase_psk) false else x.psk_present_before) else restorePsk(x)
    val ev: ReceiveEvent = {
      input: x,
      checks_ok: joined,
      joined: joined,
      rejected: not(joined),
      group_state_before: beforeState,
      group_state_after: afterState,
      kp_present_after: kpAfter,
      init_key_present_after: initAfter,
      psk_present_after: pskAfter,
      kp_rotated: joined and x.rotate_kp,
      init_key_deleted: joined and x.delete_init,
      psk_erased: joined and x.erase_psk,
      author_authorized: authorAllowed(x)
    }
    all {
      s' = s
        .with("group_state", afterState)
        .with("receive_events", s.receive_events.append(ev))
    }
  }

  action attemptRefFail(x: RefFailInput): bool = {
    val failed = x.ref_fetch_failed or x.ref_bytes_failed
    val ev: RefFailEvent = {
      input: x,
      ref_failed: failed,
      rejected_delivery: failed,
      rejected_welcome: refFailRejectsWelcome(failed),
      other_delivery_processed: x.other_delivery_available
    }
    all { s' = s.with("ref_fail_events", s.ref_fail_events.append(ev)) }
  }

  action attemptAuthTrust(x: AuthTrustInput): bool = {
    val ev: AuthTrustEvent = { input: x, joined: authTrustJoined(x) }
    all { s' = s.with("auth_trust_events", s.auth_trust_events.append(ev)) }
  }

  action joinUnverified = all {
    s' = s.with("unverified", true)
  }

  action observeTrustMessage(x: TrustInput): bool = {
    val prior = s.unverified
    val after = trustAfter(prior, x.from_welcome_author, x.authenticates_on_branch)
    val ev: TrustEvent = {
      input: x, prior_unverified: prior, after_unverified: after
    }
    all {
      s' = s
        .with("unverified", after)
        .with("trust_events", s.trust_events.append(ev))
    }
  }

  action attemptRetry(x: RetryInput): bool = {
    val ev: RetryEvent = { input: x, permitted: retryPermitted(x) }
    all { s' = s.with("retry_events", s.retry_events.append(ev)) }
  }

  action attemptRefusalEffect(x: RefusalInput): bool = {
    val ev: RefusalEvent = {
      input: x,
      must_process: refusalMustProcessOther(x.same_welcome, x.refusal_from_welcome_only),
      other_processed: refusalOtherProcessed(x)
    }
    all { s' = s.with("refusal_events", s.refusal_events.append(ev)) }
  }

  action randomPublishWait = {
    nondet idx = PublishChoices.indices().oneOf()
    attemptPublishWait(PublishChoices.nth(idx))
  }
  action randomSourceChoice = {
    nondet idx = SourceChoiceChoices.indices().oneOf()
    attemptSourceChoice(SourceChoiceChoices.nth(idx))
  }
  action randomSourceReject = {
    nondet idx = SourceRejectChoices.indices().oneOf()
    attemptSourceReject(SourceRejectChoices.nth(idx))
  }
  action randomDeliveryPlan = {
    nondet idx = DeliveryPlanChoices.indices().oneOf()
    attemptDeliveryPlan(DeliveryPlanChoices.nth(idx))
  }
  action randomContent = {
    nondet idx = ContentChoices.indices().oneOf()
    attemptContent(ContentChoices.nth(idx))
  }
  action randomWrongDevice = {
    nondet idx = WrongDeviceChoices.indices().oneOf()
    attemptWrongDevice(WrongDeviceChoices.nth(idx))
  }
  action randomEnvelope = {
    nondet idx = EnvelopeChoices.indices().oneOf()
    attemptEnvelope(EnvelopeChoices.nth(idx))
  }
  action randomReceive = {
    nondet idx = ReceiveChoices.indices().oneOf()
    attemptReceive(ReceiveChoices.nth(idx))
  }
  action randomRefFail = {
    nondet idx = RefFailChoices.indices().oneOf()
    attemptRefFail(RefFailChoices.nth(idx))
  }
  action randomAuthTrust = {
    nondet idx = AuthTrustChoices.indices().oneOf()
    attemptAuthTrust(AuthTrustChoices.nth(idx))
  }
  action randomTrustObserve = {
    nondet idx = TrustChoices.indices().oneOf()
    observeTrustMessage(TrustChoices.nth(idx))
  }
  action randomRetry = {
    nondet idx = RetryChoices.indices().oneOf()
    attemptRetry(RetryChoices.nth(idx))
  }
  action randomRefusal = {
    nondet idx = RefusalChoices.indices().oneOf()
    attemptRefusalEffect(RefusalChoices.nth(idx))
  }

  action step = any {
    randomPublishWait, randomSourceChoice, randomSourceReject, randomDeliveryPlan,
    randomContent, randomWrongDevice, randomEnvelope, randomReceive, randomRefFail,
    randomAuthTrust, joinUnverified, randomTrustObserve, randomRetry, randomRefusal
  }
}
