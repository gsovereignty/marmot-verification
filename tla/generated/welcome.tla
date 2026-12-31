-------------------------------- MODULE welcome --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Int);
*)
MaxEntries == 2

(*
  @type: (() => Str);
*)
AccountDevicesComponent == "marmot.group.account-devices.v1"

(*
  @type: ((Bool) => Bool);
*)
refFailRejectsWelcome(failed_491) == FALSE

(*
  @type: (() => Seq({ other_delivery_available: Bool, ref_bytes_failed: Bool, ref_fetch_failed: Bool }));
*)
RefFailChoices ==
  <<
    [ref_fetch_failed |-> TRUE,
      ref_bytes_failed |-> FALSE,
      other_delivery_available |-> TRUE], [ref_fetch_failed |-> FALSE,
      ref_bytes_failed |-> TRUE,
      other_delivery_available |-> TRUE], [ref_fetch_failed |-> FALSE,
      ref_bytes_failed |-> FALSE,
      other_delivery_available |-> TRUE], [ref_fetch_failed |-> TRUE,
      ref_bytes_failed |-> FALSE,
      other_delivery_available |-> FALSE]
  >>

(*
  @type: (() => Seq({ author_identity_authenticated: Bool, identity_presented_to_user: Bool }));
*)
AuthTrustChoices ==
  <<
    [author_identity_authenticated |-> TRUE,
      identity_presented_to_user |-> TRUE], [author_identity_authenticated |->
        FALSE,
      identity_presented_to_user |-> TRUE], [author_identity_authenticated |->
        TRUE,
      identity_presented_to_user |-> FALSE]
  >>

(*
  @type: (() => Seq({ authenticates_on_branch: Bool, from_welcome_author: Bool }));
*)
TrustChoices ==
  <<
    [from_welcome_author |-> TRUE, authenticates_on_branch |-> TRUE], [from_welcome_author |->
        FALSE,
      authenticates_on_branch |-> TRUE], [from_welcome_author |-> FALSE,
      authenticates_on_branch |-> FALSE], [from_welcome_author |-> TRUE,
      authenticates_on_branch |-> FALSE]
  >>

(*
  @type: (() => Seq({ alternative_available: Bool, previous_failed: Bool, retry_same: Bool }));
*)
RetryChoices ==
  <<
    [previous_failed |-> FALSE,
      retry_same |-> TRUE,
      alternative_available |-> TRUE], [previous_failed |-> TRUE,
      retry_same |-> TRUE,
      alternative_available |-> FALSE], [previous_failed |-> TRUE,
      retry_same |-> FALSE,
      alternative_available |-> TRUE], [previous_failed |-> TRUE,
      retry_same |-> FALSE,
      alternative_available |-> FALSE]
  >>

(*
  @type: (() => Seq({ other_processed_choice: Bool, refusal_from_welcome_only: Bool, same_welcome: Bool }));
*)
RefusalChoices ==
  <<
    [same_welcome |-> TRUE,
      refusal_from_welcome_only |-> FALSE,
      other_processed_choice |-> FALSE], [same_welcome |-> TRUE,
      refusal_from_welcome_only |-> TRUE,
      other_processed_choice |-> FALSE], [same_welcome |-> TRUE,
      refusal_from_welcome_only |-> TRUE,
      other_processed_choice |-> TRUE], [same_welcome |-> FALSE,
      refusal_from_welcome_only |-> TRUE,
      other_processed_choice |-> FALSE]
  >>

(*
  @type: (({ attempted: Bool, commit_published: Bool, founding: Bool }) => Bool);
*)
publishWaitSent(x_223) ==
  x_223["attempted"] /\ (x_223["founding"] \/ x_223["commit_published"])

(*
  @type: (({ all_added_advertise_ref: Bool, choose_ref: Bool }) => Bool);
*)
sourceChoiceAccepted(x_236) ==
  ~(x_236["choose_ref"]) \/ x_236["all_added_advertise_ref"]

(*
  @type: (({ entries: Int, inline_present: Bool, ref_present: Bool }) => Bool);
*)
sourceDeliveryAccepted(x_265) ==
  (x_265["inline_present"] /= x_265["ref_present"] /\ x_265["entries"] >= 1)
    /\ (~(x_265["ref_present"]) \/ x_265["entries"] = 1)

(*
  @type: ((Seq(Int), Int) => Bool);
*)
contentOnlyNamed(entryPkgs_317, namedPkg_317) ==
  Len(entryPkgs_317) = 1 /\ entryPkgs_317[(0 + 1)] = namedPkg_317

(*
  @type: (({ local_account: Int, local_device: Int, named_account: Int, named_device: Int, own_delivery_available: Bool }) => Bool);
*)
wrongDeviceIsWrong(x_349) ==
  x_349["named_account"] = x_349["local_account"]
    /\ x_349["named_device"] /= x_349["local_device"]

(*
  @type: ((Bool, Bool) => Bool);
*)
wrongDeviceOwnProcessed(wrong_357, available_357) == available_357

(*
  @type: ((Int, Bool) => Int);
*)
envelopeGroupAfter(before_365, hintUsed_365) == before_365

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
authorAllowed(x_381) ==
  x_381["author_is_admin"]
    \/ (x_381["author_is_own_account"] /\ x_381["requires_account_devices"])

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
restoreKp(x_469) == x_469["kp_present_before"]

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
restoreInit(x_477) == x_477["init_key_present_before"]

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
restorePsk(x_485) == x_485["psk_present_before"]

(*
  @type: (({ author_identity_authenticated: Bool, identity_presented_to_user: Bool }) => Bool);
*)
authTrustJoined(x_503) ==
  x_503["author_identity_authenticated"] /\ x_503["identity_presented_to_user"]

(*
  @type: ((Bool, Bool, Bool) => Bool);
*)
trustAfter(prior_519, fromAuthor_519, authenticates_519) ==
  prior_519 /\ ~(~fromAuthor_519 /\ authenticates_519)

(*
  @type: (({ alternative_available: Bool, previous_failed: Bool, retry_same: Bool }) => Bool);
*)
retryPermitted(x_535) ==
  x_535["previous_failed"]
    /\ (x_535["retry_same"] \/ x_535["alternative_available"])

(*
  @type: ((Bool, Bool) => Bool);
*)
refusalMustProcessOther(sameWelcome_546, welcomeOnly_546) ==
  ~(sameWelcome_546 /\ welcomeOnly_546)

(*
  @type: (() => Seq({ attempted: Bool, commit_published: Bool, founding: Bool }));
*)
PublishChoices ==
  <<
    [founding |-> FALSE, commit_published |-> TRUE, attempted |-> TRUE], [founding |->
        FALSE,
      commit_published |-> FALSE,
      attempted |-> TRUE], [founding |-> TRUE,
      commit_published |-> FALSE,
      attempted |-> TRUE], [founding |-> FALSE,
      commit_published |-> TRUE,
      attempted |-> FALSE]
  >>

(*
  @type: (() => Seq({ all_added_advertise_ref: Bool, choose_ref: Bool }));
*)
SourceChoiceChoices ==
  <<
    [all_added_advertise_ref |-> FALSE, choose_ref |-> FALSE], [all_added_advertise_ref |->
        TRUE,
      choose_ref |-> TRUE], [all_added_advertise_ref |-> FALSE,
      choose_ref |-> TRUE], [all_added_advertise_ref |-> TRUE,
      choose_ref |-> FALSE]
  >>

(*
  @type: (() => Seq({ entries: Int, inline_present: Bool, ref_present: Bool }));
*)
SourceRejectChoices ==
  <<
    [inline_present |-> TRUE, ref_present |-> FALSE, entries |-> 1], [inline_present |->
        TRUE,
      ref_present |-> FALSE,
      entries |-> 2], [inline_present |-> FALSE,
      ref_present |-> TRUE,
      entries |-> 1], [inline_present |-> FALSE,
      ref_present |-> TRUE,
      entries |-> 2], [inline_present |-> TRUE,
      ref_present |-> TRUE,
      entries |-> 1], [inline_present |-> FALSE,
      ref_present |-> FALSE,
      entries |-> 1], [inline_present |-> TRUE,
      ref_present |-> FALSE,
      entries |-> 0]
  >>

(*
  @type: (() => Seq({ carries_ref: Bool, entry_pkgs: Seq(Int), named_pkg: Int }));
*)
ContentChoices ==
  <<
    [entry_pkgs |-> <<1>>, named_pkg |-> 1, carries_ref |-> FALSE], [entry_pkgs |->
        <<1>>,
      named_pkg |-> 1,
      carries_ref |-> TRUE], [entry_pkgs |-> <<1, 2>>,
      named_pkg |-> 1,
      carries_ref |-> TRUE], [entry_pkgs |-> <<2>>,
      named_pkg |-> 1,
      carries_ref |-> FALSE], [entry_pkgs |-> <<1, 2>>,
      named_pkg |-> 1,
      carries_ref |-> FALSE]
  >>

(*
  @type: (() => Seq({ local_account: Int, local_device: Int, named_account: Int, named_device: Int, own_delivery_available: Bool }));
*)
WrongDeviceChoices ==
  <<
    [local_account |-> 1,
      local_device |-> 1,
      named_account |-> 1,
      named_device |-> 2,
      own_delivery_available |-> TRUE], [local_account |-> 1,
      local_device |-> 1,
      named_account |-> 1,
      named_device |-> 1,
      own_delivery_available |-> TRUE], [local_account |-> 1,
      local_device |-> 1,
      named_account |-> 1,
      named_device |-> 2,
      own_delivery_available |-> FALSE]
  >>

(*
  @type: (() => Seq({ envelope_group_hint_used: Bool }));
*)
EnvelopeChoices ==
  <<[envelope_group_hint_used |-> TRUE], [envelope_group_hint_used |-> FALSE]>>

(*
  @type: (() => { addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool });
*)
RecvBase ==
  [transport_unwrap_ok |-> TRUE,
    addressed_local_account |-> TRUE,
    mls_is_welcome |-> TRUE,
    named_pkg_local |-> TRUE,
    inline_present |-> TRUE,
    ref_present |-> FALSE,
    entries |-> 1,
    ref_fetch_ok |-> TRUE,
    ref_bytes_ok |-> TRUE,
    member_proofs_ok |-> TRUE,
    author_identity_valid |-> TRUE,
    author_is_member_leaf |-> TRUE,
    group_state_valid |-> TRUE,
    author_is_admin |-> TRUE,
    author_is_own_account |-> FALSE,
    requires_account_devices |-> FALSE,
    group_id_retained |-> FALSE,
    capability_supported |-> TRUE,
    pin_hold |-> FALSE,
    extra_check_ok |-> TRUE,
    mls_consumes_early |-> FALSE,
    rotate_kp |-> TRUE,
    delete_init |-> TRUE,
    erase_psk |-> FALSE,
    kp_present_before |-> TRUE,
    init_key_present_before |-> TRUE,
    psk_present_before |-> TRUE]

(*
  @type: (({ added: Seq({ account: Int, device: Int, pkg: Int }), deliveries: Seq({ delivery_id: Int, named_pkg: Int }) }) => Bool);
*)
deliveryPlanAccepted(x_299) ==
  \A i_297 \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var0 == DOMAIN (x_299["added"])
  IN
  IF __quint_var0 = {}
  THEN {}
  ELSE (__quint_var0 \union {0}) \ {(Len(x_299["added"]))}:
    \E j_295 \in LET (*
      @type: (() => Set(Int));
    *)
    __quint_var1 == DOMAIN (x_299["deliveries"])
    IN
    IF __quint_var1 = {}
    THEN {}
    ELSE (__quint_var1 \union {0}) \ {(Len(x_299["deliveries"]))}:
      x_299["deliveries"][(j_295 + 1)]["named_pkg"]
        = x_299["added"][(i_297 + 1)]["pkg"]

(*
  @type: (() => Seq({ added: Seq({ account: Int, device: Int, pkg: Int }), deliveries: Seq({ delivery_id: Int, named_pkg: Int }) }));
*)
DeliveryPlanChoices ==
  <<
    [added |->
        <<
          [pkg |-> 1, account |-> 1, device |-> 1], [pkg |-> 2,
            account |-> 1,
            device |-> 2], [pkg |-> 3, account |-> 2, device |-> 1]
        >>,
      deliveries |->
        <<
          [delivery_id |-> 1, named_pkg |-> 1], [delivery_id |-> 2,
            named_pkg |-> 2], [delivery_id |-> 3, named_pkg |-> 3]
        >>], [added |->
        <<
          [pkg |-> 1, account |-> 1, device |-> 1], [pkg |-> 2,
            account |-> 1,
            device |-> 2], [pkg |-> 3, account |-> 2, device |-> 1]
        >>,
      deliveries |->
        <<
          [delivery_id |-> 1, named_pkg |-> 1], [delivery_id |-> 3,
            named_pkg |-> 3]
        >>], [added |-> <<[pkg |-> 1, account |-> 1, device |-> 1]>>,
      deliveries |-> <<[delivery_id |-> 1, named_pkg |-> 1]>>]
  >>

VARIABLE
  (*
    @type: { auth_trust_events: Seq({ input: { author_identity_authenticated: Bool, identity_presented_to_user: Bool }, joined: Bool }), content_events: Seq({ accepted: Bool, input: { carries_ref: Bool, entry_pkgs: Seq(Int), named_pkg: Int }, only_named: Bool }), delivery_plan_events: Seq({ accepted: Bool, input: { added: Seq({ account: Int, device: Int, pkg: Int }), deliveries: Seq({ delivery_id: Int, named_pkg: Int }) } }), envelope_events: Seq({ group_state_after: Int, group_state_before: Int, input: { envelope_group_hint_used: Bool } }), group_state: Int, publish_wait_events: Seq({ input: { attempted: Bool, commit_published: Bool, founding: Bool }, sent: Bool }), receive_events: Seq({ author_authorized: Bool, checks_ok: Bool, group_state_after: Int, group_state_before: Int, init_key_deleted: Bool, init_key_present_after: Bool, input: { addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }, joined: Bool, kp_present_after: Bool, kp_rotated: Bool, psk_erased: Bool, psk_present_after: Bool, rejected: Bool }), ref_fail_events: Seq({ input: { other_delivery_available: Bool, ref_bytes_failed: Bool, ref_fetch_failed: Bool }, other_delivery_processed: Bool, ref_failed: Bool, rejected_delivery: Bool, rejected_welcome: Bool }), refusal_events: Seq({ input: { other_processed_choice: Bool, refusal_from_welcome_only: Bool, same_welcome: Bool }, must_process: Bool, other_processed: Bool }), retry_events: Seq({ input: { alternative_available: Bool, previous_failed: Bool, retry_same: Bool }, permitted: Bool }), source_choice_events: Seq({ accepted: Bool, inline_tree_included: Bool, input: { all_added_advertise_ref: Bool, choose_ref: Bool }, ref_included: Bool }), source_reject_events: Seq({ accepted: Bool, input: { entries: Int, inline_present: Bool, ref_present: Bool } }), trust_events: Seq({ after_unverified: Bool, input: { authenticates_on_branch: Bool, from_welcome_author: Bool }, prior_unverified: Bool }), unverified: Bool, wrong_device_events: Seq({ failed_invite_reported: Bool, input: { local_account: Int, local_device: Int, named_account: Int, named_device: Int, own_delivery_available: Bool }, keypackage_state_changed: Bool, own_delivery_processed: Bool, wrong_device: Bool }) };
  *)
  s

(*
  @type: (({ carries_ref: Bool, entry_pkgs: Seq(Int), named_pkg: Int }) => Bool);
*)
contentAccepted(x_329) ==
  contentOnlyNamed(x_329["entry_pkgs"], x_329["named_pkg"])

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
receiveChecksOk(x_461) ==
  x_461["transport_unwrap_ok"]
    /\ x_461["addressed_local_account"]
    /\ x_461["mls_is_welcome"]
    /\ x_461["named_pkg_local"]
    /\ x_461["inline_present"] /= x_461["ref_present"]
    /\ x_461["entries"] >= 1
    /\ (~(x_461["ref_present"]) \/ x_461["entries"] = 1)
    /\ (~(x_461["ref_present"])
      \/ (x_461["ref_fetch_ok"] /\ x_461["ref_bytes_ok"]))
    /\ x_461["member_proofs_ok"]
    /\ x_461["author_identity_valid"]
    /\ x_461["author_is_member_leaf"]
    /\ x_461["group_state_valid"]
    /\ authorAllowed(x_461)
    /\ ~(x_461["group_id_retained"])
    /\ x_461["capability_supported"]
    /\ ~(x_461["pin_hold"])
    /\ x_461["extra_check_ok"]

(*
  @type: (({ other_processed_choice: Bool, refusal_from_welcome_only: Bool, same_welcome: Bool }) => Bool);
*)
refusalOtherProcessed(x_563) ==
  IF refusalMustProcessOther(x_563["same_welcome"], x_563[
    "refusal_from_welcome_only"
  ])
  THEN TRUE
  ELSE x_563["other_processed_choice"]

(*
  @type: (() => Seq({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }));
*)
ReceiveChoices ==
  <<
    (RecvBase), [
      [
        [ (RecvBase) EXCEPT !["author_is_admin"] = FALSE ] EXCEPT
          !["author_is_own_account"] = TRUE
      ] EXCEPT
        !["requires_account_devices"] = TRUE
    ], [ (RecvBase) EXCEPT !["author_is_admin"] = FALSE ], [
      (RecvBase) EXCEPT
        !["group_id_retained"] = TRUE
    ], [ (RecvBase) EXCEPT !["pin_hold"] = TRUE ], [
      (RecvBase) EXCEPT
        !["member_proofs_ok"] = FALSE
    ], [
      [ (RecvBase) EXCEPT !["group_state_valid"] = FALSE ] EXCEPT
        !["mls_consumes_early"] = TRUE
    ], [ (RecvBase) EXCEPT !["capability_supported"] = FALSE ], [
      (RecvBase) EXCEPT
        !["transport_unwrap_ok"] = FALSE
    ], [
      [
        [ (RecvBase) EXCEPT !["inline_present"] = FALSE ] EXCEPT
          !["ref_present"] = TRUE
      ] EXCEPT
        !["ref_fetch_ok"] = FALSE
    ], [ (RecvBase) EXCEPT !["mls_is_welcome"] = FALSE ], [
      (RecvBase) EXCEPT
        !["author_identity_valid"] = FALSE
    ], [ (RecvBase) EXCEPT !["author_is_member_leaf"] = FALSE ], [
      (RecvBase) EXCEPT
        !["extra_check_ok"] = FALSE
    ]
  >>

(*
  @type: (() => Bool);
*)
init ==
  s
      = [group_state |-> 0,
        unverified |-> FALSE,
        publish_wait_events |-> <<>>,
        source_choice_events |-> <<>>,
        source_reject_events |-> <<>>,
        delivery_plan_events |-> <<>>,
        content_events |-> <<>>,
        wrong_device_events |-> <<>>,
        envelope_events |-> <<>>,
        receive_events |-> <<>>,
        ref_fail_events |-> <<>>,
        auth_trust_events |-> <<>>,
        trust_events |-> <<>>,
        retry_events |-> <<>>,
        refusal_events |-> <<>>]

(*
  @type: (({ attempted: Bool, commit_published: Bool, founding: Bool }) => Bool);
*)
attemptPublishWait(x_1191) ==
  LET (*
    @type: (() => { input: { attempted: Bool, commit_published: Bool, founding: Bool }, sent: Bool });
  *)
  ev == [input |-> x_1191, sent |-> publishWaitSent(x_1191)]
  IN
  s'
      := [
        s EXCEPT
          !["publish_wait_events"] = Append(s["publish_wait_events"], (ev))
      ]

(*
  @type: (({ all_added_advertise_ref: Bool, choose_ref: Bool }) => Bool);
*)
attemptSourceChoice(x_1225) ==
  LET (*
    @type: (() => { accepted: Bool, inline_tree_included: Bool, input: { all_added_advertise_ref: Bool, choose_ref: Bool }, ref_included: Bool });
  *)
  ev ==
    [input |-> x_1225,
      inline_tree_included |-> ~(x_1225["choose_ref"]),
      ref_included |-> x_1225["choose_ref"],
      accepted |-> sourceChoiceAccepted(x_1225)]
  IN
  s'
      := [
        s EXCEPT
          !["source_choice_events"] = Append(s["source_choice_events"], (ev))
      ]

(*
  @type: (({ entries: Int, inline_present: Bool, ref_present: Bool }) => Bool);
*)
attemptSourceReject(x_1250) ==
  LET (*
    @type: (() => { accepted: Bool, input: { entries: Int, inline_present: Bool, ref_present: Bool } });
  *)
  ev == [input |-> x_1250, accepted |-> sourceDeliveryAccepted(x_1250)]
  IN
  s'
      := [
        s EXCEPT
          !["source_reject_events"] = Append(s["source_reject_events"], (ev))
      ]

(*
  @type: (({ added: Seq({ account: Int, device: Int, pkg: Int }), deliveries: Seq({ delivery_id: Int, named_pkg: Int }) }) => Bool);
*)
attemptDeliveryPlan(x_1275) ==
  LET (*
    @type: (() => { accepted: Bool, input: { added: Seq({ account: Int, device: Int, pkg: Int }), deliveries: Seq({ delivery_id: Int, named_pkg: Int }) } });
  *)
  ev == [input |-> x_1275, accepted |-> deliveryPlanAccepted(x_1275)]
  IN
  s'
      := [
        s EXCEPT
          !["delivery_plan_events"] = Append(s["delivery_plan_events"], (ev))
      ]

(*
  @type: (({ local_account: Int, local_device: Int, named_account: Int, named_device: Int, own_delivery_available: Bool }) => Bool);
*)
attemptWrongDevice(x_1346) ==
  LET (*@type: (() => Bool); *) wrong == wrongDeviceIsWrong(x_1346) IN
  LET (*
    @type: (() => { failed_invite_reported: Bool, input: { local_account: Int, local_device: Int, named_account: Int, named_device: Int, own_delivery_available: Bool }, keypackage_state_changed: Bool, own_delivery_processed: Bool, wrong_device: Bool });
  *)
  ev ==
    [input |-> x_1346,
      wrong_device |-> wrong,
      failed_invite_reported |-> FALSE,
      keypackage_state_changed |-> FALSE,
      own_delivery_processed |->
        wrongDeviceOwnProcessed((wrong), x_1346["own_delivery_available"])]
  IN
  s'
      := [
        s EXCEPT
          !["wrong_device_events"] = Append(s["wrong_device_events"], (ev))
      ]

(*
  @type: (({ other_delivery_available: Bool, ref_bytes_failed: Bool, ref_fetch_failed: Bool }) => Bool);
*)
attemptRefFail(x_1548) ==
  LET (*
    @type: (() => Bool);
  *)
  failed == x_1548["ref_fetch_failed"] \/ x_1548["ref_bytes_failed"]
  IN
  LET (*
    @type: (() => { input: { other_delivery_available: Bool, ref_bytes_failed: Bool, ref_fetch_failed: Bool }, other_delivery_processed: Bool, ref_failed: Bool, rejected_delivery: Bool, rejected_welcome: Bool });
  *)
  ev ==
    [input |-> x_1548,
      ref_failed |-> failed,
      rejected_delivery |-> failed,
      rejected_welcome |-> refFailRejectsWelcome((failed)),
      other_delivery_processed |-> x_1548["other_delivery_available"]]
  IN
  s' := [ s EXCEPT !["ref_fail_events"] = Append(s["ref_fail_events"], (ev)) ]

(*
  @type: (({ author_identity_authenticated: Bool, identity_presented_to_user: Bool }) => Bool);
*)
attemptAuthTrust(x_1573) ==
  LET (*
    @type: (() => { input: { author_identity_authenticated: Bool, identity_presented_to_user: Bool }, joined: Bool });
  *)
  ev == [input |-> x_1573, joined |-> authTrustJoined(x_1573)]
  IN
  s'
      := [
        s EXCEPT
          !["auth_trust_events"] = Append(s["auth_trust_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
joinUnverified == s' := [ s EXCEPT !["unverified"] = TRUE ]

(*
  @type: (({ alternative_available: Bool, previous_failed: Bool, retry_same: Bool }) => Bool);
*)
attemptRetry(x_1650) ==
  LET (*
    @type: (() => { input: { alternative_available: Bool, previous_failed: Bool, retry_same: Bool }, permitted: Bool });
  *)
  ev == [input |-> x_1650, permitted |-> retryPermitted(x_1650)]
  IN
  s' := [ s EXCEPT !["retry_events"] = Append(s["retry_events"], (ev)) ]

(*
  @type: (({ envelope_group_hint_used: Bool }) => Bool);
*)
attemptEnvelope(x_1384) ==
  LET (*@type: (() => Int); *) before == s["group_state"] IN
  LET (*
    @type: (() => Int);
  *)
  after == envelopeGroupAfter((before), x_1384["envelope_group_hint_used"])
  IN
  LET (*
    @type: (() => { group_state_after: Int, group_state_before: Int, input: { envelope_group_hint_used: Bool } });
  *)
  ev ==
    [input |-> x_1384,
      group_state_before |-> before,
      group_state_after |-> after]
  IN
  s' := [ s EXCEPT !["envelope_events"] = Append(s["envelope_events"], (ev)) ]

(*
  @type: (({ authenticates_on_branch: Bool, from_welcome_author: Bool }) => Bool);
*)
observeTrustMessage(x_1625) ==
  LET (*@type: (() => Bool); *) prior == s["unverified"] IN
  LET (*
    @type: (() => Bool);
  *)
  after ==
    trustAfter((prior), x_1625["from_welcome_author"], x_1625[
      "authenticates_on_branch"
    ])
  IN
  LET (*
    @type: (() => { after_unverified: Bool, input: { authenticates_on_branch: Bool, from_welcome_author: Bool }, prior_unverified: Bool });
  *)
  ev ==
    [input |-> x_1625, prior_unverified |-> prior, after_unverified |-> after]
  IN
  s'
      := [
        [ s EXCEPT !["unverified"] = after ] EXCEPT
          !["trust_events"] = Append(s["trust_events"], (ev))
      ]

(*
  @type: (({ carries_ref: Bool, entry_pkgs: Seq(Int), named_pkg: Int }) => Bool);
*)
attemptContent(x_1308) ==
  LET (*
    @type: (() => { accepted: Bool, input: { carries_ref: Bool, entry_pkgs: Seq(Int), named_pkg: Int }, only_named: Bool });
  *)
  ev ==
    [input |-> x_1308,
      only_named |-> contentOnlyNamed(x_1308["entry_pkgs"], x_1308["named_pkg"]),
      accepted |-> contentAccepted(x_1308)]
  IN
  s' := [ s EXCEPT !["content_events"] = Append(s["content_events"], (ev)) ]

(*
  @type: (({ other_processed_choice: Bool, refusal_from_welcome_only: Bool, same_welcome: Bool }) => Bool);
*)
attemptRefusalEffect(x_1683) ==
  LET (*
    @type: (() => { input: { other_processed_choice: Bool, refusal_from_welcome_only: Bool, same_welcome: Bool }, must_process: Bool, other_processed: Bool });
  *)
  ev ==
    [input |-> x_1683,
      must_process |->
        refusalMustProcessOther(x_1683["same_welcome"], x_1683[
          "refusal_from_welcome_only"
        ]),
      other_processed |-> refusalOtherProcessed(x_1683)]
  IN
  s' := [ s EXCEPT !["refusal_events"] = Append(s["refusal_events"], (ev)) ]

(*
  @type: (() => Bool);
*)
randomPublishWait ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var2 == DOMAIN PublishChoices
  IN
  IF __quint_var2 = {}
  THEN {}
  ELSE (__quint_var2 \union {0}) \ {(Len((PublishChoices)))}:
    attemptPublishWait((PublishChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSourceChoice ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var3 == DOMAIN SourceChoiceChoices
  IN
  IF __quint_var3 = {}
  THEN {}
  ELSE (__quint_var3 \union {0}) \ {(Len((SourceChoiceChoices)))}:
    attemptSourceChoice((SourceChoiceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomSourceReject ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var4 == DOMAIN SourceRejectChoices
  IN
  IF __quint_var4 = {}
  THEN {}
  ELSE (__quint_var4 \union {0}) \ {(Len((SourceRejectChoices)))}:
    attemptSourceReject((SourceRejectChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomDeliveryPlan ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var5 == DOMAIN DeliveryPlanChoices
  IN
  IF __quint_var5 = {}
  THEN {}
  ELSE (__quint_var5 \union {0}) \ {(Len((DeliveryPlanChoices)))}:
    attemptDeliveryPlan((DeliveryPlanChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomWrongDevice ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var7 == DOMAIN WrongDeviceChoices
  IN
  IF __quint_var7 = {}
  THEN {}
  ELSE (__quint_var7 \union {0}) \ {(Len((WrongDeviceChoices)))}:
    attemptWrongDevice((WrongDeviceChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRefFail ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var8 == DOMAIN RefFailChoices
  IN
  IF __quint_var8 = {}
  THEN {}
  ELSE (__quint_var8 \union {0}) \ {(Len((RefFailChoices)))}:
    attemptRefFail((RefFailChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomAuthTrust ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var9 == DOMAIN AuthTrustChoices
  IN
  IF __quint_var9 = {}
  THEN {}
  ELSE (__quint_var9 \union {0}) \ {(Len((AuthTrustChoices)))}:
    attemptAuthTrust((AuthTrustChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRetry ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var10 == DOMAIN RetryChoices
  IN
  IF __quint_var10 = {}
  THEN {}
  ELSE (__quint_var10 \union {0}) \ {(Len((RetryChoices)))}:
    attemptRetry((RetryChoices)[(idx + 1)])

(*
  @type: (({ addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }) => Bool);
*)
attemptReceive(x_1506) ==
  LET (*@type: (() => Bool); *) joined == receiveChecksOk(x_1506) IN
  LET (*@type: (() => Int); *) beforeState == s["group_state"] IN
  LET (*
    @type: (() => Int);
  *)
  afterState == IF joined THEN beforeState + 1 ELSE beforeState
  IN
  LET (*
    @type: (() => Bool);
  *)
  kpAfter ==
    IF joined
    THEN IF x_1506["rotate_kp"] THEN FALSE ELSE x_1506["kp_present_before"]
    ELSE restoreKp(x_1506)
  IN
  LET (*
    @type: (() => Bool);
  *)
  initAfter ==
    IF joined
    THEN IF x_1506["delete_init"]
    THEN FALSE
    ELSE x_1506["init_key_present_before"]
    ELSE restoreInit(x_1506)
  IN
  LET (*
    @type: (() => Bool);
  *)
  pskAfter ==
    IF joined
    THEN IF x_1506["erase_psk"] THEN FALSE ELSE x_1506["psk_present_before"]
    ELSE restorePsk(x_1506)
  IN
  LET (*
    @type: (() => { author_authorized: Bool, checks_ok: Bool, group_state_after: Int, group_state_before: Int, init_key_deleted: Bool, init_key_present_after: Bool, input: { addressed_local_account: Bool, author_identity_valid: Bool, author_is_admin: Bool, author_is_member_leaf: Bool, author_is_own_account: Bool, capability_supported: Bool, delete_init: Bool, entries: Int, erase_psk: Bool, extra_check_ok: Bool, group_id_retained: Bool, group_state_valid: Bool, init_key_present_before: Bool, inline_present: Bool, kp_present_before: Bool, member_proofs_ok: Bool, mls_consumes_early: Bool, mls_is_welcome: Bool, named_pkg_local: Bool, pin_hold: Bool, psk_present_before: Bool, ref_bytes_ok: Bool, ref_fetch_ok: Bool, ref_present: Bool, requires_account_devices: Bool, rotate_kp: Bool, transport_unwrap_ok: Bool }, joined: Bool, kp_present_after: Bool, kp_rotated: Bool, psk_erased: Bool, psk_present_after: Bool, rejected: Bool });
  *)
  ev ==
    [input |-> x_1506,
      checks_ok |-> joined,
      joined |-> joined,
      rejected |-> ~joined,
      group_state_before |-> beforeState,
      group_state_after |-> afterState,
      kp_present_after |-> kpAfter,
      init_key_present_after |-> initAfter,
      psk_present_after |-> pskAfter,
      kp_rotated |-> joined /\ x_1506["rotate_kp"],
      init_key_deleted |-> joined /\ x_1506["delete_init"],
      psk_erased |-> joined /\ x_1506["erase_psk"],
      author_authorized |-> authorAllowed(x_1506)]
  IN
  s'
      := [
        [ s EXCEPT !["group_state"] = afterState ] EXCEPT
          !["receive_events"] = Append(s["receive_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomEnvelope ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var12 == DOMAIN EnvelopeChoices
  IN
  IF __quint_var12 = {}
  THEN {}
  ELSE (__quint_var12 \union {0}) \ {(Len((EnvelopeChoices)))}:
    attemptEnvelope((EnvelopeChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomTrustObserve ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var14 == DOMAIN TrustChoices
  IN
  IF __quint_var14 = {}
  THEN {}
  ELSE (__quint_var14 \union {0}) \ {(Len((TrustChoices)))}:
    observeTrustMessage((TrustChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomContent ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var6 == DOMAIN ContentChoices
  IN
  IF __quint_var6 = {}
  THEN {}
  ELSE (__quint_var6 \union {0}) \ {(Len((ContentChoices)))}:
    attemptContent((ContentChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomRefusal ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var11 == DOMAIN RefusalChoices
  IN
  IF __quint_var11 = {}
  THEN {}
  ELSE (__quint_var11 \union {0}) \ {(Len((RefusalChoices)))}:
    attemptRefusalEffect((RefusalChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
randomReceive ==
  \E idx \in LET (*
    @type: (() => Set(Int));
  *)
  __quint_var13 == DOMAIN ReceiveChoices
  IN
  IF __quint_var13 = {}
  THEN {}
  ELSE (__quint_var13 \union {0}) \ {(Len((ReceiveChoices)))}:
    attemptReceive((ReceiveChoices)[(idx + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomPublishWait
    \/ randomSourceChoice
    \/ randomSourceReject
    \/ randomDeliveryPlan
    \/ randomContent
    \/ randomWrongDevice
    \/ randomEnvelope
    \/ randomReceive
    \/ randomRefFail
    \/ randomAuthTrust
    \/ joinUnverified
    \/ randomTrustObserve
    \/ randomRetry
    \/ randomRefusal

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
