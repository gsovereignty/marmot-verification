// Joining/Welcome properties: publish ordering, ratchet-tree source, delivery
// plans/content/wrong-device isolation, envelope neutrality, author
// authorization, retained-group-id protection, tentative atomicity/rollback,
// reference failure isolation, author authentication/unverified bootstrap,
// retry/refusal handling and Welcome rejection conditions.
// Upstream: protocol-core/joining.md. Expected behaviour is re-expressed
// independently over recorded events; properties never call model decision helpers.
module welcome_properties {
  import welcome.* from "../protocol/welcome"

  pure def jwContentOnlyNamed(entryPkgs: List[int], namedPkg: int): bool =
    entryPkgs.length() == 1 and entryPkgs.nth(0) == namedPkg

  pure def jwAuthorAuthorized(x: ReceiveInput): bool =
    x.author_is_admin or (x.author_is_own_account and x.requires_account_devices)

  pure def jwReceiveChecksOk(x: ReceiveInput): bool = all {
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
    jwAuthorAuthorized(x),
    not(x.group_id_retained),
    x.capability_supported,
    not(x.pin_hold),
    x.extra_check_ok
  }

  pure def jwSourceRejectAccepted(x: SourceRejectInput): bool =
    (x.inline_present != x.ref_present) and x.entries >= 1 and
    (not(x.ref_present) or x.entries == 1)

  pure def jwRejectReason(x: ReceiveInput): bool =
    not(x.transport_unwrap_ok) or not(x.addressed_local_account) or
    not(x.mls_is_welcome) or not(x.named_pkg_local) or
    (x.inline_present == x.ref_present) or x.entries < 1 or
    (x.ref_present and x.entries != 1) or
    (x.ref_present and (not(x.ref_fetch_ok) or not(x.ref_bytes_ok))) or
    not(x.member_proofs_ok) or not(x.author_identity_valid) or
    not(x.author_is_member_leaf) or not(x.group_state_valid) or
    not(jwAuthorAuthorized(x)) or x.group_id_retained or
    not(x.capability_supported) or x.pin_hold or not(x.extra_check_ok)

  // P-JOIN-PUBLISH-01 (protocol-core/joining.md L19-L20): the inviter waits for
  // the Commit publish obligation before sending the Welcome, except for founding
  // creation.
  val P_JOIN_PUBLISH_01 = s.publish_wait_events.indices().forall(i => {
    val e = s.publish_wait_events[i]
    val x = e.input
    e.sent == (x.attempted and (x.founding or x.commit_published))
  })
  val NV_P_JOIN_PUBLISH_01 = s.publish_wait_events.indices().exists(i => {
    val e = s.publish_wait_events[i]
    e.sent and not(e.input.founding) and e.input.commit_published
  })

  // P-JOIN-SOURCE-CHOICE-01 (L44-L45): the inviter uses the inline ratchet tree
  // source unless every added KeyPackage advertises the reference feature.
  val P_JOIN_SOURCE_CHOICE_01 = s.source_choice_events.indices().forall(i => {
    val e = s.source_choice_events[i]
    val x = e.input
    and {
      e.accepted == (not(x.choose_ref) or x.all_added_advertise_ref),
      e.inline_tree_included == not(x.choose_ref),
      e.ref_included == x.choose_ref,
      e.inline_tree_included != e.ref_included
    }
  })
  val NV_P_JOIN_SOURCE_CHOICE_01 = s.source_choice_events.indices().exists(i => {
    val e = s.source_choice_events[i]
    e.accepted and e.input.choose_ref and e.input.all_added_advertise_ref
  })

  // P-JOIN-SOURCE-REJECT-01 (L45-L46, L72): exactly one ratchet tree source is
  // required, a receiver accepts an inline Welcome with one or several entries,
  // and a by-reference delivery carries exactly one entry.
  val P_JOIN_SOURCE_REJECT_01 = s.source_reject_events.indices().forall(i => {
    val e = s.source_reject_events[i]
    val x = e.input
    and {
      e.accepted == jwSourceRejectAccepted(x),
      (x.inline_present and not(x.ref_present) and x.entries >= 1) implies e.accepted,
      (x.inline_present and x.ref_present) implies not(e.accepted),
      (not(x.inline_present) and not(x.ref_present)) implies not(e.accepted),
      (x.ref_present and x.entries != 1) implies not(e.accepted)
    }
  })
  val NV_P_JOIN_SOURCE_REJECT_01 = s.source_reject_events.indices().exists(i => {
    val e = s.source_reject_events[i]
    e.accepted and e.input.inline_present and not(e.input.ref_present) and
      e.input.entries >= 2
  })

  // P-JOIN-DELIVERIES-01 (L63-L66): an inviter makes one delivery naming each
  // added KeyPackage, including several added devices of one account.
  val P_JOIN_DELIVERIES_01 = s.delivery_plan_events.indices().forall(i => {
    val e = s.delivery_plan_events[i]
    val x = e.input
    val everyNamed = x.added.indices().forall(k =>
      x.deliveries.indices().exists(j =>
        x.deliveries.nth(j).named_pkg == x.added.nth(k).pkg))
    e.accepted == everyNamed
  })
  val NV_P_JOIN_DELIVERIES_01 = s.delivery_plan_events.indices().exists(i => {
    val e = s.delivery_plan_events[i]
    val x = e.input
    e.accepted and x.added.length() >= 2 and
      x.added.indices().exists(k =>
        x.added.indices().exists(m =>
          k != m and x.added.nth(k).account == x.added.nth(m).account and
            x.added.nth(k).device != x.added.nth(m).device and
            x.deliveries.indices().exists(j =>
              x.deliveries.nth(j).named_pkg == x.added.nth(k).pkg) and
            x.deliveries.indices().exists(j =>
              x.deliveries.nth(j).named_pkg == x.added.nth(m).pkg)))
  })

  // P-JOIN-CONTENT-01 (L68-L69): the Welcome in a delivery contains only the
  // EncryptedGroupSecrets entry for the KeyPackage the delivery names, required
  // when the delivery carries a ratchet tree reference. (Receiver acceptance of
  // multi-entry inline Welcomes is covered by P-JOIN-SOURCE-REJECT-01.)
  val P_JOIN_CONTENT_01 = s.content_events.indices().forall(i => {
    val e = s.content_events[i]
    val x = e.input
    val onlyNamed = jwContentOnlyNamed(x.entry_pkgs, x.named_pkg)
    and {
      e.only_named == onlyNamed,
      e.accepted == onlyNamed
    }
  })
  val NV_P_JOIN_CONTENT_01 = s.content_events.indices().exists(i => {
    val e = s.content_events[i]
    e.accepted and e.only_named and e.input.carries_ref
  })

  // P-JOIN-WRONGDEVICE-01 (L76-L77): a delivery naming another device of the
  // receiver's account is not a failed join, leaves KeyPackage state unchanged,
  // and does not prevent processing the delivery naming its own KeyPackage.
  val P_JOIN_WRONGDEVICE_01 = s.wrong_device_events.indices().forall(i => {
    val e = s.wrong_device_events[i]
    val x = e.input
    val wrong = x.named_account == x.local_account and
      x.named_device != x.local_device
    and {
      e.wrong_device == wrong,
      e.wrong_device implies (not(e.failed_invite_reported) and not(e.keypackage_state_changed)),
      (e.wrong_device and x.own_delivery_available) implies e.own_delivery_processed
    }
  })
  val NV_P_JOIN_WRONGDEVICE_01 = s.wrong_device_events.indices().exists(i => {
    val e = s.wrong_device_events[i]
    e.wrong_device and not(e.failed_invite_reported) and
      not(e.keypackage_state_changed) and e.input.own_delivery_available and
      e.own_delivery_processed
  })

  // P-JOIN-ENVELOPE-01 (L79): the Welcome delivery envelope does not choose group
  // state.
  val P_JOIN_ENVELOPE_01 = s.envelope_events.indices().forall(i => {
    val e = s.envelope_events[i]
    e.group_state_after == e.group_state_before
  })
  val NV_P_JOIN_ENVELOPE_01 = s.envelope_events.indices().exists(i => {
    val e = s.envelope_events[i]
    e.input.envelope_group_hint_used and e.group_state_after == e.group_state_before
  })

  // P-JOIN-AUTHOR-01 (L104-L108): the Welcome is rejected unless its author is
  // an active admin in the resulting state, or is the receiver's own account in
  // a state that requires marmot.group.account-devices.v1.
  val P_JOIN_AUTHOR_01 = s.receive_events.indices().forall(i => {
    val e = s.receive_events[i]
    val x = e.input
    val authorized = jwAuthorAuthorized(x)
    and {
      e.author_authorized == authorized,
      (not(authorized)) implies not(e.joined),
      e.joined implies authorized
    }
  })
  val NV_P_JOIN_AUTHOR_01 = s.receive_events.indices().exists(i => {
    val e = s.receive_events[i]
    e.joined and jwAuthorAuthorized(e.input)
  })

  // P-JOIN-RETAINEDID-01 (L109-L110, L144-L146, L146-L147): a Welcome whose
  // resulting MLS group id matches retained active state is rejected without
  // modifying group state or rotating/deleting referenced KeyPackage material.
  val P_JOIN_RETAINEDID_01 = s.receive_events.indices().forall(i => {
    val e = s.receive_events[i]
    val x = e.input
    x.group_id_retained implies and {
      e.rejected,
      not(e.joined),
      e.group_state_after == e.group_state_before,
      not(e.kp_rotated),
      not(e.init_key_deleted),
      not(e.psk_erased),
      e.kp_present_after == x.kp_present_before,
      e.init_key_present_after == x.init_key_present_before,
      e.psk_present_after == x.psk_present_before
    }
  })
  val NV_P_JOIN_RETAINEDID_01 = s.receive_events.indices().exists(i => {
    val e = s.receive_events[i]
    val x = e.input
    x.group_id_retained and e.rejected and not(e.joined) and
      e.group_state_after == e.group_state_before and
      not(e.kp_rotated) and not(e.init_key_deleted) and not(e.psk_erased) and
      e.kp_present_after == x.kp_present_before and
      e.init_key_present_after == x.init_key_present_before and
      e.psk_present_after == x.psk_present_before
  })

  // P-JOIN-ATOMIC-01 (L123-L125, L183-L185): tentative validation must not
  // durably change group state or KeyPackage/init_key/PSK material unless every
  // check succeeds; failure or pin hold preserves the exact pre-processing state.
  val P_JOIN_ATOMIC_01 = s.receive_events.indices().forall(i => {
    val e = s.receive_events[i]
    val x = e.input
    val checks = jwReceiveChecksOk(x)
    and {
      e.checks_ok == checks,
      e.joined == checks,
      e.rejected == not(checks),
      (not(checks)) implies and {
        e.group_state_after == e.group_state_before,
        not(e.kp_rotated),
        not(e.init_key_deleted),
        not(e.psk_erased),
        e.kp_present_after == x.kp_present_before,
        e.init_key_present_after == x.init_key_present_before,
        e.psk_present_after == x.psk_present_before
      }
    }
  })
  val NV_P_JOIN_ATOMIC_01 = s.receive_events.indices().exists(i => {
    val e = s.receive_events[i]
    val x = e.input
    e.rejected and (x.pin_hold or not(x.member_proofs_ok)) and
      e.group_state_after == e.group_state_before and
      not(e.kp_rotated) and not(e.init_key_deleted) and not(e.psk_erased) and
      e.kp_present_after == x.kp_present_before and
      e.init_key_present_after == x.init_key_present_before and
      e.psk_present_after == x.psk_present_before
  })

  // P-JOIN-ROLLBACK-01 (L125-L127): if MLS Welcome processing consumes
  // KeyPackage material before exposing the result, rejection restores the exact
  // pre-processing KeyPackage state and retained resumption PSK.
  val P_JOIN_ROLLBACK_01 = s.receive_events.indices().forall(i => {
    val e = s.receive_events[i]
    val x = e.input
    (not(e.joined) and x.mls_consumes_early) implies and {
      e.group_state_after == e.group_state_before,
      e.kp_present_after == x.kp_present_before,
      e.init_key_present_after == x.init_key_present_before,
      e.psk_present_after == x.psk_present_before
    }
  })
  val NV_P_JOIN_ROLLBACK_01 = s.receive_events.indices().exists(i => {
    val e = s.receive_events[i]
    val x = e.input
    not(e.joined) and x.mls_consumes_early and
      e.kp_present_after == x.kp_present_before and
      e.init_key_present_after == x.init_key_present_before and
      e.psk_present_after == x.psk_present_before
  })

  // P-JOIN-REFFAIL-01 (L134-L136): a ratchet-tree reference fetch/bytes failure
  // rejects only that delivery, never the Welcome, and does not stop processing
  // an available alternate delivery.
  val P_JOIN_REFFAIL_01 = s.ref_fail_events.indices().forall(i => {
    val e = s.ref_fail_events[i]
    val x = e.input
    val failed = x.ref_fetch_failed or x.ref_bytes_failed
    and {
      e.ref_failed == failed,
      e.rejected_delivery == failed,
      not(e.rejected_welcome),
      x.other_delivery_available implies e.other_delivery_processed
    }
  })
  val NV_P_JOIN_REFFAIL_01 = s.ref_fail_events.indices().exists(i => {
    val e = s.ref_fail_events[i]
    e.ref_failed and e.rejected_delivery and not(e.rejected_welcome) and
      e.input.other_delivery_available and e.other_delivery_processed
  })

  // P-JOIN-AUTHENTICATE-01 (L164-L166): the joiner authenticates the Welcome
  // author's account identity, and join presentation requires that identity.
  val P_JOIN_AUTHENTICATE_01 = s.auth_trust_events.indices().forall(i => {
    val e = s.auth_trust_events[i]
    val x = e.input
    and {
      e.joined == (x.author_identity_authenticated and x.identity_presented_to_user),
      e.joined implies x.author_identity_authenticated,
      e.joined implies x.identity_presented_to_user
    }
  })
  val NV_P_JOIN_AUTHENTICATE_01 = s.auth_trust_events.indices().exists(i => {
    val e = s.auth_trust_events[i]
    e.joined and e.input.author_identity_authenticated and
      e.input.identity_presented_to_user
  })

  // P-JOIN-UNVERIFIED-01 (L175-L176): a newly joined group may remain unverified
  // until an MLS application message from an account other than the Welcome
  // author authenticates on the group's branch.
  val P_JOIN_UNVERIFIED_01 = s.trust_events.indices().forall(i => {
    val e = s.trust_events[i]
    val x = e.input
    val clears = not(x.from_welcome_author) and x.authenticates_on_branch
    e.after_unverified == (e.prior_unverified and not(clears))
  })
  val NV_P_JOIN_UNVERIFIED_01 = s.trust_events.indices().exists(i => {
    val e = s.trust_events[i]
    e.prior_unverified and not(e.input.from_welcome_author) and
      e.input.authenticates_on_branch and not(e.after_unverified)
  })

  // P-JOIN-RETRY-01 (L185-L186): after a failed or held join the inviter may
  // retry the same KeyPackage or choose another KeyPackage.
  val P_JOIN_RETRY_01 = s.retry_events.indices().forall(i => {
    val e = s.retry_events[i]
    val x = e.input
    e.permitted == (x.previous_failed and (x.retry_same or x.alternative_available))
  })
  val NV_P_JOIN_RETRY_01 = s.retry_events.indices().exists(i => {
    val e = s.retry_events[i]
    e.permitted and e.input.previous_failed and not(e.input.retry_same) and
      e.input.alternative_available
  })

  // P-JOIN-REFUSAL-01 (L188-L189, L190-L191): refusal of one delivery does not
  // stop processing another delivery of the same Welcome unless the refusal
  // follows from the Welcome alone; refusals depending on anything else reject
  // only that delivery.
  val P_JOIN_REFUSAL_01 = s.refusal_events.indices().forall(i => {
    val e = s.refusal_events[i]
    val x = e.input
    val mustProcess = not(x.same_welcome and x.refusal_from_welcome_only)
    and {
      e.must_process == mustProcess,
      e.must_process implies e.other_processed
    }
  })
  val NV_P_JOIN_REFUSAL_01 = s.refusal_events.indices().exists(i => {
    val e = s.refusal_events[i]
    val x = e.input
    x.same_welcome and not(x.refusal_from_welcome_only) and
      not(x.other_processed_choice) and e.must_process and e.other_processed
  })

  // P-JOIN-REJECT-01 (L196): a receiver rejects the Welcome when transport
  // unwrapping, addressing, Welcome wire format, local KeyPackage, tree source,
  // entries/reference checks, member proofs, author identity/membership, group
  // state, author authorization, retained group id, capabilities, pin hold or
  // any feature-required check fails.
  val P_JOIN_REJECT_01 = s.receive_events.indices().forall(i => {
    val e = s.receive_events[i]
    val x = e.input
    and {
      jwRejectReason(x) implies e.rejected,
      (not(jwRejectReason(x))) implies e.joined
    }
  })
  val NV_P_JOIN_REJECT_01 = s.receive_events.indices().exists(i => {
    val e = s.receive_events[i]
    e.rejected and not(e.input.capability_supported)
  })

  run PropertyWitness_P_JOIN_PUBLISH_01 = init
    .then(attemptPublishWait({ founding: false, commit_published: true, attempted: true }))
    .then(attemptPublishWait({ founding: false, commit_published: false, attempted: true }))
    .then(attemptPublishWait({ founding: true, commit_published: false, attempted: true }))
    .then(attemptPublishWait({ founding: false, commit_published: true, attempted: false }))
    .expect(P_JOIN_PUBLISH_01 and NV_P_JOIN_PUBLISH_01 and
      s.publish_wait_events[0].sent and
      not(s.publish_wait_events[1].sent) and
      s.publish_wait_events[2].sent and
      not(s.publish_wait_events[3].sent))

  run PropertyWitness_P_JOIN_SOURCE_CHOICE_01 = init
    .then(attemptSourceChoice(SourceChoiceChoices.nth(0)))
    .then(attemptSourceChoice(SourceChoiceChoices.nth(1)))
    .then(attemptSourceChoice(SourceChoiceChoices.nth(2)))
    .then(attemptSourceChoice(SourceChoiceChoices.nth(3)))
    .expect(P_JOIN_SOURCE_CHOICE_01 and NV_P_JOIN_SOURCE_CHOICE_01 and
      s.source_choice_events[0].accepted and
      s.source_choice_events[0].inline_tree_included and
      not(s.source_choice_events[0].ref_included) and
      s.source_choice_events[1].accepted and
      s.source_choice_events[1].ref_included and
      not(s.source_choice_events[2].accepted) and
      s.source_choice_events[3].accepted)

  run PropertyWitness_P_JOIN_SOURCE_REJECT_01 = init
    .then(attemptSourceReject(SourceRejectChoices.nth(0)))
    .then(attemptSourceReject(SourceRejectChoices.nth(1)))
    .then(attemptSourceReject(SourceRejectChoices.nth(2)))
    .then(attemptSourceReject(SourceRejectChoices.nth(3)))
    .then(attemptSourceReject(SourceRejectChoices.nth(4)))
    .then(attemptSourceReject(SourceRejectChoices.nth(5)))
    .then(attemptSourceReject(SourceRejectChoices.nth(6)))
    .expect(P_JOIN_SOURCE_REJECT_01 and NV_P_JOIN_SOURCE_REJECT_01 and
      s.source_reject_events[0].accepted and
      s.source_reject_events[1].accepted and
      s.source_reject_events[2].accepted and
      not(s.source_reject_events[3].accepted) and
      not(s.source_reject_events[4].accepted) and
      not(s.source_reject_events[5].accepted) and
      not(s.source_reject_events[6].accepted))

  run PropertyWitness_P_JOIN_DELIVERIES_01 = init
    .then(attemptDeliveryPlan(DeliveryPlanChoices.nth(0)))
    .then(attemptDeliveryPlan(DeliveryPlanChoices.nth(1)))
    .then(attemptDeliveryPlan(DeliveryPlanChoices.nth(2)))
    .expect(P_JOIN_DELIVERIES_01 and NV_P_JOIN_DELIVERIES_01 and
      s.delivery_plan_events[0].accepted and
      not(s.delivery_plan_events[1].accepted) and
      s.delivery_plan_events[2].accepted)

  run PropertyWitness_P_JOIN_CONTENT_01 = init
    .then(attemptContent(ContentChoices.nth(0)))
    .then(attemptContent(ContentChoices.nth(1)))
    .then(attemptContent(ContentChoices.nth(2)))
    .then(attemptContent(ContentChoices.nth(3)))
    .then(attemptContent(ContentChoices.nth(4)))
    .expect(P_JOIN_CONTENT_01 and NV_P_JOIN_CONTENT_01 and
      s.content_events[0].accepted and
      s.content_events[1].accepted and
      not(s.content_events[2].accepted) and
      not(s.content_events[3].accepted) and
      not(s.content_events[4].accepted) and
      s.content_events[1].input.carries_ref)

  run PropertyWitness_P_JOIN_WRONGDEVICE_01 = init
    .then(attemptWrongDevice(WrongDeviceChoices.nth(0)))
    .then(attemptWrongDevice(WrongDeviceChoices.nth(1)))
    .then(attemptWrongDevice(WrongDeviceChoices.nth(2)))
    .expect(P_JOIN_WRONGDEVICE_01 and NV_P_JOIN_WRONGDEVICE_01 and
      s.wrong_device_events[0].wrong_device and
      not(s.wrong_device_events[0].failed_invite_reported) and
      not(s.wrong_device_events[0].keypackage_state_changed) and
      s.wrong_device_events[0].own_delivery_processed and
      not(s.wrong_device_events[1].wrong_device) and
      not(s.wrong_device_events[2].own_delivery_processed))

  run PropertyWitness_P_JOIN_ENVELOPE_01 = init
    .then(attemptEnvelope(EnvelopeChoices.nth(0)))
    .then(attemptEnvelope(EnvelopeChoices.nth(1)))
    .expect(P_JOIN_ENVELOPE_01 and NV_P_JOIN_ENVELOPE_01 and
      s.envelope_events[0].input.envelope_group_hint_used and
      s.envelope_events[0].group_state_after == s.envelope_events[0].group_state_before and
      s.envelope_events[1].group_state_after == s.envelope_events[1].group_state_before)

  run PropertyWitness_P_JOIN_AUTHOR_01 = init
    .then(attemptReceive(ReceiveChoices.nth(0)))
    .then(attemptReceive(ReceiveChoices.nth(1)))
    .then(attemptReceive(ReceiveChoices.nth(2)))
    .expect(P_JOIN_AUTHOR_01 and NV_P_JOIN_AUTHOR_01 and
      s.receive_events[0].joined and s.receive_events[0].author_authorized and
      s.receive_events[1].joined and s.receive_events[1].author_authorized and
      not(s.receive_events[2].joined) and not(s.receive_events[2].author_authorized) and
      s.receive_events[2].rejected)

  run PropertyWitness_P_JOIN_RETAINEDID_01 = init
    .then(attemptReceive(ReceiveChoices.nth(3)))
    .expect(P_JOIN_RETAINEDID_01 and NV_P_JOIN_RETAINEDID_01 and
      s.receive_events[0].input.group_id_retained and
      s.receive_events[0].rejected and not(s.receive_events[0].joined) and
      s.receive_events[0].group_state_after == s.receive_events[0].group_state_before and
      not(s.receive_events[0].kp_rotated) and
      not(s.receive_events[0].init_key_deleted) and
      s.receive_events[0].kp_present_after and
      s.receive_events[0].init_key_present_after and
      s.receive_events[0].psk_present_after)

  run PropertyWitness_P_JOIN_ATOMIC_01 = init
    .then(attemptReceive(ReceiveChoices.nth(0)))
    .then(attemptReceive(ReceiveChoices.nth(4)))
    .then(attemptReceive(ReceiveChoices.nth(5)))
    .expect(P_JOIN_ATOMIC_01 and NV_P_JOIN_ATOMIC_01 and
      s.receive_events[0].joined and s.receive_events[0].checks_ok and
      not(s.receive_events[0].kp_present_after) and
      not(s.receive_events[0].init_key_present_after) and
      s.receive_events[1].input.pin_hold and s.receive_events[1].rejected and
      not(s.receive_events[1].joined) and
      s.receive_events[1].kp_present_after and
      s.receive_events[1].init_key_present_after and
      s.receive_events[1].psk_present_after and
      not(s.receive_events[1].kp_rotated) and
      not(s.receive_events[1].init_key_deleted) and
      not(s.receive_events[1].psk_erased) and
      not(s.receive_events[2].joined) and s.receive_events[2].rejected and
      s.receive_events[2].kp_present_after and
      s.receive_events[2].init_key_present_after and
      s.receive_events[2].psk_present_after)

  run PropertyWitness_P_JOIN_ROLLBACK_01 = init
    .then(attemptReceive(ReceiveChoices.nth(6)))
    .expect(P_JOIN_ROLLBACK_01 and NV_P_JOIN_ROLLBACK_01 and
      not(s.receive_events[0].joined) and s.receive_events[0].rejected and
      s.receive_events[0].input.mls_consumes_early and
      s.receive_events[0].group_state_after == s.receive_events[0].group_state_before and
      s.receive_events[0].kp_present_after and
      s.receive_events[0].init_key_present_after and
      s.receive_events[0].psk_present_after)

  run PropertyWitness_P_JOIN_REFFAIL_01 = init
    .then(attemptRefFail(RefFailChoices.nth(0)))
    .then(attemptRefFail(RefFailChoices.nth(1)))
    .then(attemptRefFail(RefFailChoices.nth(2)))
    .then(attemptRefFail(RefFailChoices.nth(3)))
    .expect(P_JOIN_REFFAIL_01 and NV_P_JOIN_REFFAIL_01 and
      s.ref_fail_events[0].ref_failed and s.ref_fail_events[0].rejected_delivery and
      not(s.ref_fail_events[0].rejected_welcome) and
      s.ref_fail_events[0].other_delivery_processed and
      s.ref_fail_events[1].ref_failed and not(s.ref_fail_events[1].rejected_welcome) and
      not(s.ref_fail_events[2].ref_failed) and not(s.ref_fail_events[2].rejected_delivery) and
      s.ref_fail_events[3].ref_failed and not(s.ref_fail_events[3].other_delivery_processed))

  run PropertyWitness_P_JOIN_AUTHENTICATE_01 = init
    .then(attemptAuthTrust(AuthTrustChoices.nth(0)))
    .then(attemptAuthTrust(AuthTrustChoices.nth(1)))
    .then(attemptAuthTrust(AuthTrustChoices.nth(2)))
    .expect(P_JOIN_AUTHENTICATE_01 and NV_P_JOIN_AUTHENTICATE_01 and
      s.auth_trust_events[0].joined and
      not(s.auth_trust_events[1].joined) and
      not(s.auth_trust_events[2].joined))

  run PropertyWitness_P_JOIN_UNVERIFIED_01 = init
    .then(joinUnverified)
    .then(observeTrustMessage(TrustChoices.nth(0)))
    .then(observeTrustMessage(TrustChoices.nth(1)))
    .then(observeTrustMessage(TrustChoices.nth(2)))
    .expect(P_JOIN_UNVERIFIED_01 and NV_P_JOIN_UNVERIFIED_01 and
      s.trust_events[0].prior_unverified and s.trust_events[0].after_unverified and
      s.trust_events[1].prior_unverified and not(s.trust_events[1].after_unverified) and
      not(s.unverified) and
      not(s.trust_events[2].prior_unverified) and
      not(s.trust_events[2].after_unverified))

  run PropertyWitness_P_JOIN_RETRY_01 = init
    .then(attemptRetry(RetryChoices.nth(0)))
    .then(attemptRetry(RetryChoices.nth(1)))
    .then(attemptRetry(RetryChoices.nth(2)))
    .then(attemptRetry(RetryChoices.nth(3)))
    .expect(P_JOIN_RETRY_01 and NV_P_JOIN_RETRY_01 and
      not(s.retry_events[0].permitted) and
      s.retry_events[1].permitted and
      s.retry_events[2].permitted and
      not(s.retry_events[3].permitted))

  run PropertyWitness_P_JOIN_REFUSAL_01 = init
    .then(attemptRefusalEffect(RefusalChoices.nth(0)))
    .then(attemptRefusalEffect(RefusalChoices.nth(1)))
    .then(attemptRefusalEffect(RefusalChoices.nth(2)))
    .then(attemptRefusalEffect(RefusalChoices.nth(3)))
    .expect(P_JOIN_REFUSAL_01 and NV_P_JOIN_REFUSAL_01 and
      s.refusal_events[0].must_process and s.refusal_events[0].other_processed and
      not(s.refusal_events[1].must_process) and not(s.refusal_events[1].other_processed) and
      not(s.refusal_events[2].must_process) and s.refusal_events[2].other_processed and
      s.refusal_events[3].must_process and s.refusal_events[3].other_processed)

  run PropertyWitness_P_JOIN_REJECT_01 = init
    .then(attemptReceive(ReceiveChoices.nth(0)))
    .then(attemptReceive(ReceiveChoices.nth(7)))
    .then(attemptReceive(ReceiveChoices.nth(8)))
    .then(attemptReceive(ReceiveChoices.nth(9)))
    .then(attemptReceive(ReceiveChoices.nth(10)))
    .then(attemptReceive(ReceiveChoices.nth(11)))
    .then(attemptReceive(ReceiveChoices.nth(12)))
    .then(attemptReceive(ReceiveChoices.nth(13)))
    .expect(P_JOIN_REJECT_01 and NV_P_JOIN_REJECT_01 and
      s.receive_events[0].joined and
      not(s.receive_events[1].joined) and s.receive_events[1].rejected and
      not(s.receive_events[2].joined) and s.receive_events[2].rejected and
      not(s.receive_events[3].joined) and s.receive_events[3].rejected and
      not(s.receive_events[4].joined) and s.receive_events[4].rejected and
      not(s.receive_events[5].joined) and s.receive_events[5].rejected and
      not(s.receive_events[6].joined) and s.receive_events[6].rejected and
      not(s.receive_events[7].joined) and s.receive_events[7].rejected)
}
