---------------------------- MODULE agents_in_chats ----------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Seq({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }));
*)
ItemIdentityChoices ==
  <<
    [item_was_closed |-> TRUE,
      later_version_reopens |-> TRUE,
      same_item_id_as_another_item |-> FALSE,
      first_event_expired |-> FALSE,
      sends_new_kind1201 |-> FALSE,
      version_rising |-> FALSE], [item_was_closed |-> TRUE,
      later_version_reopens |-> FALSE,
      same_item_id_as_another_item |-> FALSE,
      first_event_expired |-> FALSE,
      sends_new_kind1201 |-> FALSE,
      version_rising |-> FALSE], [item_was_closed |-> FALSE,
      later_version_reopens |-> FALSE,
      same_item_id_as_another_item |-> TRUE,
      first_event_expired |-> FALSE,
      sends_new_kind1201 |-> FALSE,
      version_rising |-> FALSE], [item_was_closed |-> FALSE,
      later_version_reopens |-> FALSE,
      same_item_id_as_another_item |-> FALSE,
      first_event_expired |-> TRUE,
      sends_new_kind1201 |-> TRUE,
      version_rising |-> TRUE], [item_was_closed |-> FALSE,
      later_version_reopens |-> FALSE,
      same_item_id_as_another_item |-> FALSE,
      first_event_expired |-> TRUE,
      sends_new_kind1201 |-> FALSE,
      version_rising |-> FALSE], [item_was_closed |-> FALSE,
      later_version_reopens |-> TRUE,
      same_item_id_as_another_item |-> FALSE,
      first_event_expired |-> FALSE,
      sends_new_kind1201 |-> FALSE,
      version_rising |-> FALSE]
  >>

(*
  @type: (() => Seq({ distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }));
*)
ItemShapeChoices ==
  <<
    [required_field_absent |-> FALSE,
      question_item |-> FALSE,
      question_id_count |-> 0,
      distinct_question_ids |-> 0], [required_field_absent |-> TRUE,
      question_item |-> FALSE,
      question_id_count |-> 0,
      distinct_question_ids |-> 0], [required_field_absent |-> FALSE,
      question_item |-> TRUE,
      question_id_count |-> 2,
      distinct_question_ids |-> 2], [required_field_absent |-> FALSE,
      question_item |-> TRUE,
      question_id_count |-> 2,
      distinct_question_ids |-> 1], [required_field_absent |-> TRUE,
      question_item |-> TRUE,
      question_id_count |-> 2,
      distinct_question_ids |-> 1]
  >>

(*
  @type: (() => Seq({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }));
*)
ShorteningChoices ==
  <<
    [cut_kind |-> "output",
      item_shortened_notice_available |-> TRUE,
      client_depends_on_provisional_field |-> FALSE], [cut_kind |->
        "unknown_provisional",
      item_shortened_notice_available |-> FALSE,
      client_depends_on_provisional_field |-> FALSE], [cut_kind |-> "output",
      item_shortened_notice_available |-> TRUE,
      client_depends_on_provisional_field |-> TRUE], [cut_kind |-> "text",
      item_shortened_notice_available |-> TRUE,
      client_depends_on_provisional_field |-> TRUE]
  >>

(*
  @type: (() => Seq({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }));
*)
SessionRightsChoices ==
  <<
    [rights_state |-> "everyone",
      requested_action |-> "prompt",
      client_grants_on_rights |-> FALSE,
      client_denies_on_rights |-> FALSE,
      client_grants_on_session_item |-> FALSE,
      member_sent_session_item |-> TRUE,
      client_shows_author |-> TRUE,
      client_marks_agent |-> TRUE], [rights_state |-> "everyone",
      requested_action |-> "approve",
      client_grants_on_rights |-> TRUE,
      client_denies_on_rights |-> FALSE,
      client_grants_on_session_item |-> FALSE,
      member_sent_session_item |-> TRUE,
      client_shows_author |-> TRUE,
      client_marks_agent |-> FALSE], [rights_state |-> "owner_only",
      requested_action |-> "prompt",
      client_grants_on_rights |-> FALSE,
      client_denies_on_rights |-> TRUE,
      client_grants_on_session_item |-> TRUE,
      member_sent_session_item |-> FALSE,
      client_shows_author |-> TRUE,
      client_marks_agent |-> FALSE], [rights_state |-> "owner_only",
      requested_action |-> "approve",
      client_grants_on_rights |-> FALSE,
      client_denies_on_rights |-> FALSE,
      client_grants_on_session_item |-> FALSE,
      member_sent_session_item |-> FALSE,
      client_shows_author |-> FALSE,
      client_marks_agent |-> FALSE], [rights_state |-> "everyone",
      requested_action |-> "prompt",
      client_grants_on_rights |-> FALSE,
      client_denies_on_rights |-> FALSE,
      client_grants_on_session_item |-> FALSE,
      member_sent_session_item |-> TRUE,
      client_shows_author |-> TRUE,
      client_marks_agent |-> TRUE]
  >>

(*
  @type: (() => Seq({ author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }));
*)
VersionAcceptChoices ==
  <<
    [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> TRUE,
      same_author |-> TRUE,
      e_v |-> 3,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> TRUE], [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> TRUE,
      same_author |-> TRUE,
      e_v |-> 1,
      f_v |-> 2,
      f_readable |-> FALSE,
      author_not_deleted_e |-> TRUE], [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> TRUE,
      same_author |-> TRUE,
      e_v |-> 2,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> TRUE], [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> TRUE,
      same_author |-> TRUE,
      e_v |-> 3,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> FALSE], [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> TRUE,
      same_author |-> FALSE,
      e_v |-> 3,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> TRUE], [e_has_single_e_tag |-> FALSE,
      e_tags_readable_item |-> TRUE,
      same_author |-> TRUE,
      e_v |-> 3,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> TRUE], [e_has_single_e_tag |-> TRUE,
      e_tags_readable_item |-> FALSE,
      same_author |-> TRUE,
      e_v |-> 3,
      f_v |-> 2,
      f_readable |-> TRUE,
      author_not_deleted_e |-> TRUE]
  >>

(*
  @type: (() => Seq({ first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int }));
*)
CurrentVersionChoices ==
  <<
    [first_event_readable |-> TRUE,
      first_event_v |-> 2,
      has_other_accepted_version |-> TRUE,
      other_accepted_v |-> 1], [first_event_readable |-> FALSE,
      first_event_v |-> 5,
      has_other_accepted_version |-> TRUE,
      other_accepted_v |-> 1], [first_event_readable |-> TRUE,
      first_event_v |-> 1,
      has_other_accepted_version |-> TRUE,
      other_accepted_v |-> 4], [first_event_readable |-> TRUE,
      first_event_v |-> 3,
      has_other_accepted_version |-> FALSE,
      other_accepted_v |-> 0], [first_event_readable |-> FALSE,
      first_event_v |-> 5,
      has_other_accepted_version |-> FALSE,
      other_accepted_v |-> 0]
  >>

(*
  @type: (() => Seq({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }));
*)
OrphanVersionChoices ==
  <<
    [tags_read_as_readable_item |-> TRUE,
      target_received |-> FALSE,
      within_retention |-> TRUE,
      target_arrives_later_within_retention |-> TRUE], [tags_read_as_readable_item |->
        TRUE,
      target_received |-> FALSE,
      within_retention |-> TRUE,
      target_arrives_later_within_retention |-> FALSE], [tags_read_as_readable_item |->
        TRUE,
      target_received |-> TRUE,
      within_retention |-> TRUE,
      target_arrives_later_within_retention |-> FALSE], [tags_read_as_readable_item |->
        FALSE,
      target_received |-> FALSE,
      within_retention |-> TRUE,
      target_arrives_later_within_retention |-> FALSE], [tags_read_as_readable_item |->
        TRUE,
      target_received |-> FALSE,
      within_retention |-> FALSE,
      target_arrives_later_within_retention |-> FALSE]
  >>

(*
  @type: (() => Seq({ has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }));
*)
VersionAuthorChoices ==
  <<
    [has_first_event |-> TRUE,
      item_author |-> "a",
      version_author |-> "a",
      row_author_from_first_edit |-> "a"], [has_first_event |-> TRUE,
      item_author |-> "a",
      version_author |-> "b",
      row_author_from_first_edit |-> "b"], [has_first_event |-> FALSE,
      item_author |-> "a",
      version_author |-> "a",
      row_author_from_first_edit |-> "a"], [has_first_event |-> FALSE,
      item_author |-> "a",
      version_author |-> "b",
      row_author_from_first_edit |-> "a"], [has_first_event |-> FALSE,
      item_author |-> "a",
      version_author |-> "b",
      row_author_from_first_edit |-> "b"]
  >>

(*
  @type: (() => Seq({ action_known: Bool, details_readable: Bool, fields_valid: Bool }));
*)
RequestActionChoices ==
  <<
    [details_readable |-> TRUE, action_known |-> TRUE, fields_valid |-> TRUE], [details_readable |->
        TRUE,
      action_known |-> FALSE,
      fields_valid |-> TRUE], [details_readable |-> TRUE,
      action_known |-> TRUE,
      fields_valid |-> FALSE], [details_readable |-> FALSE,
      action_known |-> FALSE,
      fields_valid |-> TRUE], [details_readable |-> FALSE,
      action_known |-> TRUE,
      fields_valid |-> FALSE]
  >>

(*
  @type: (() => Seq({ already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }));
*)
SettleChoices ==
  <<
    [event_from_target_agent |-> TRUE,
      event_names_request_in_settles |-> TRUE,
      event_accepted_first |-> TRUE,
      already_settled |-> FALSE,
      settles_tag_count |-> 1], [event_from_target_agent |-> TRUE,
      event_names_request_in_settles |-> TRUE,
      event_accepted_first |-> TRUE,
      already_settled |-> FALSE,
      settles_tag_count |-> 3], [event_from_target_agent |-> FALSE,
      event_names_request_in_settles |-> TRUE,
      event_accepted_first |-> TRUE,
      already_settled |-> FALSE,
      settles_tag_count |-> 2], [event_from_target_agent |-> TRUE,
      event_names_request_in_settles |-> TRUE,
      event_accepted_first |-> TRUE,
      already_settled |-> TRUE,
      settles_tag_count |-> 1], [event_from_target_agent |-> TRUE,
      event_names_request_in_settles |-> FALSE,
      event_accepted_first |-> TRUE,
      already_settled |-> FALSE,
      settles_tag_count |-> 1], [event_from_target_agent |-> TRUE,
      event_names_request_in_settles |-> TRUE,
      event_accepted_first |-> FALSE,
      already_settled |-> FALSE,
      settles_tag_count |-> 1]
  >>

(*
  @type: (() => Seq({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }));
*)
TolerantReadingChoices ==
  <<
    [reason_unknown |-> TRUE,
      notice_content_present |-> TRUE,
      body_has_unknown_member |-> FALSE,
      payload_shape |-> "notice"], [reason_unknown |-> FALSE,
      notice_content_present |-> FALSE,
      body_has_unknown_member |-> FALSE,
      payload_shape |-> "readable_item"], [reason_unknown |-> FALSE,
      notice_content_present |-> TRUE,
      body_has_unknown_member |-> TRUE,
      payload_shape |-> "readable_item_unknown_member"], [reason_unknown |->
        FALSE,
      notice_content_present |-> TRUE,
      body_has_unknown_member |-> FALSE,
      payload_shape |-> "retired_kind1200"], [reason_unknown |-> FALSE,
      notice_content_present |-> TRUE,
      body_has_unknown_member |-> FALSE,
      payload_shape |-> "old_shape"], [reason_unknown |-> TRUE,
      notice_content_present |-> TRUE,
      body_has_unknown_member |-> TRUE,
      payload_shape |-> "unreadable_item"]
  >>

(*
  @type: (() => Seq({ choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }));
*)
ApprovalStabilityChoices ==
  <<
    [still_waiting |-> TRUE,
      subject_same |-> TRUE,
      choice_ids_same |-> TRUE,
      choice_effects_same |-> TRUE,
      different_action |-> FALSE], [still_waiting |-> TRUE,
      subject_same |-> FALSE,
      choice_ids_same |-> TRUE,
      choice_effects_same |-> TRUE,
      different_action |-> FALSE], [still_waiting |-> TRUE,
      subject_same |-> TRUE,
      choice_ids_same |-> FALSE,
      choice_effects_same |-> TRUE,
      different_action |-> FALSE], [still_waiting |-> TRUE,
      subject_same |-> TRUE,
      choice_ids_same |-> TRUE,
      choice_effects_same |-> FALSE,
      different_action |-> FALSE], [still_waiting |-> TRUE,
      subject_same |-> TRUE,
      choice_ids_same |-> TRUE,
      choice_effects_same |-> TRUE,
      different_action |-> TRUE], [still_waiting |-> FALSE,
      subject_same |-> TRUE,
      choice_ids_same |-> TRUE,
      choice_effects_same |-> TRUE,
      different_action |-> FALSE]
  >>

(*
  @type: (() => Seq({ owner_listed_sender_agent: Bool, sender_is_agent: Bool }));
*)
OtherAgentChoices ==
  <<
    [sender_is_agent |-> TRUE, owner_listed_sender_agent |-> FALSE], [sender_is_agent |->
        TRUE,
      owner_listed_sender_agent |-> TRUE], [sender_is_agent |-> FALSE,
      owner_listed_sender_agent |-> FALSE], [sender_is_agent |-> FALSE,
      owner_listed_sender_agent |-> TRUE]
  >>

(*
  @type: (() => Seq({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }));
*)
SizeChoices ==
  <<
    [event_bytes |-> 1024,
      otherwise_valid |-> TRUE,
      needs_stand_in |-> FALSE,
      stand_in_has_notice_shape_and_kept_fields |-> TRUE], [event_bytes |->
        70000,
      otherwise_valid |-> TRUE,
      needs_stand_in |-> TRUE,
      stand_in_has_notice_shape_and_kept_fields |-> TRUE], [event_bytes |->
        70000,
      otherwise_valid |-> TRUE,
      needs_stand_in |-> FALSE,
      stand_in_has_notice_shape_and_kept_fields |-> FALSE], [event_bytes |->
        70000,
      otherwise_valid |-> TRUE,
      needs_stand_in |-> TRUE,
      stand_in_has_notice_shape_and_kept_fields |-> FALSE], [event_bytes |->
        65536,
      otherwise_valid |-> TRUE,
      needs_stand_in |-> FALSE,
      stand_in_has_notice_shape_and_kept_fields |-> FALSE], [event_bytes |->
        1500,
      otherwise_valid |-> FALSE,
      needs_stand_in |-> FALSE,
      stand_in_has_notice_shape_and_kept_fields |-> FALSE]
  >>

(*
  @type: (({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }) => Bool);
*)
eventUnreadableRule(x_254) ==
  x_254["kind"] /= "9" /\ x_254["repeated_single_tag_decides_readability"]

(*
  @type: (({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }) => Bool);
*)
optionalTagIgnoredRule(x_262) == x_262["repeated_optional_tag"]

(*
  @type: (({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }) => Bool);
*)
kind9OrdinaryMessageRule(x_272) == x_272["kind"] = "9"

(*
  @type: (({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }) => Bool);
*)
repeatedKind9TagIgnoredRule(x_286) ==
  x_286["kind"] = "9" /\ x_286["repeated_turn_or_phase"]

(*
  @type: (({ nip22_parent_beside_E: Bool, sender_includes_e: Bool }) => Bool);
*)
sendPermittedRule(x_299) ==
  ~(x_299["sender_includes_e"]) \/ x_299["nip22_parent_beside_E"]

(*
  @type: (({ nip22_parent_beside_E: Bool, sender_includes_e: Bool }) => Bool);
*)
readAsTargetRule(x_305) == FALSE

(*
  @type: (({ nip22_parent_beside_E: Bool, sender_includes_e: Bool }) => Bool);
*)
readAsUsualItemRule(x_311) == TRUE

(*
  @type: (({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }) => Bool);
*)
reopenPermittedRule(x_323) ==
  x_323["item_was_closed"] /\ x_323["later_version_reopens"]

(*
  @type: (({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }) => Bool);
*)
newStandaloneItemRule(x_339) ==
  (x_339["first_event_expired"] /\ x_339["sends_new_kind1201"])
    /\ x_339["version_rising"]

(*
  @type: (({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }) => Bool);
*)
duplicateItemIdPermittedRule(x_347) == x_347["same_item_id_as_another_item"]

(*
  @type: (({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }) => Bool);
*)
mergedByItemIdRule(x_353) == FALSE

(*
  @type: (({ distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }) => Bool);
*)
requiredFieldPresentRule(x_362) == ~(x_362["required_field_absent"])

(*
  @type: (({ distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }) => Bool);
*)
questionIdsDistinctRule(x_374) ==
  x_374["distinct_question_ids"] = x_374["question_id_count"]

(*
  @type: (({ distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }) => Bool);
*)
bodyMatchesTypeRule(x_396) ==
  ~(x_396["required_field_absent"])
    /\ (~(x_396["question_item"])
      \/ x_396["distinct_question_ids"] = x_396["question_id_count"])

(*
  @type: (({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }) => Bool);
*)
shorteningLabelPermittedRule(x_404) == x_404["item_shortened_notice_available"]

(*
  @type: (({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }) => Bool);
*)
dependsOnProvisionalRule(x_410) == FALSE

(*
  @type: (({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }) => Bool);
*)
itemDroppedForProvisionalCutRule(x_416) == FALSE

(*
  @type: (({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }) => Bool);
*)
shortenedItemReadableRule(x_422) == TRUE

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
grantedOnRightsRule(x_428) == FALSE

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
deniedOnRightsRule(x_434) == FALSE

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
grantedOnSessionItemRule(x_440) == FALSE

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
markAgentPermittedRule(x_448) == x_448["member_sent_session_item"]

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
offerCommandsPermittedRule(x_456) == x_456["member_sent_session_item"]

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
authorShownRule(x_464) == x_464["client_shows_author"]

(*
  @type: (({ author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }) => Int);
*)
effectiveTargetVersionRule(x_477) ==
  IF x_477["f_readable"] THEN x_477["f_v"] ELSE 0

(*
  @type: (({ author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }) => Bool);
*)
versionAcceptedRule(x_510) ==
  (((x_510["e_has_single_e_tag"] /\ x_510["e_tags_readable_item"])
        /\ x_510["same_author"])
      /\ x_510["e_v"] > (IF x_510["f_readable"] THEN x_510["f_v"] ELSE 0))
    /\ x_510["author_not_deleted_e"]

(*
  @type: (({ first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int }) => Int);
*)
firstEventEffectiveVRule(x_530) ==
  IF x_530["first_event_readable"] THEN x_530["first_event_v"] ELSE 0

(*
  @type: (({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }) => Bool);
*)
isAgentItemVersionRule(x_569) == x_569["tags_read_as_readable_item"]

(*
  @type: (({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }) => Bool);
*)
keptAsOrphanRule(x_586) ==
  (x_586["tags_read_as_readable_item"] /\ ~(x_586["target_received"]))
    /\ x_586["within_retention"]

(*
  @type: (({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }) => Bool);
*)
droppedBecauseTargetMissingRule(x_592) == FALSE

(*
  @type: (({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }) => Bool);
*)
appliedWhenTargetArrivesRule(x_604) ==
  x_604["tags_read_as_readable_item"]
    /\ x_604["target_arrives_later_within_retention"]

(*
  @type: (({ has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }) => Str);
*)
rowAuthorRule(x_619) ==
  IF x_619["has_first_event"]
  THEN x_619["item_author"]
  ELSE x_619["row_author_from_first_edit"]

(*
  @type: (({ has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }) => Bool);
*)
versionAppliesToRowRule(x_638) ==
  x_638["version_author"]
    = (IF x_638["has_first_event"]
    THEN x_638["item_author"]
    ELSE x_638["row_author_from_first_edit"])

(*
  @type: (({ action_known: Bool, details_readable: Bool, fields_valid: Bool }) => Bool);
*)
requestReadableRule(x_646) == x_646["details_readable"]

(*
  @type: (({ action_known: Bool, details_readable: Bool, fields_valid: Bool }) => Str);
*)
refusalReasonRule(x_670) ==
  IF ~(x_670["details_readable"])
  THEN "invalid"
  ELSE IF ~(x_670["action_known"])
  THEN "not_supported"
  ELSE IF ~(x_670["fields_valid"]) THEN "invalid" ELSE "none"

(*
  @type: (({ action_known: Bool, details_readable: Bool, fields_valid: Bool }) => Bool);
*)
settledRule(x_676) == TRUE

(*
  @type: (({ already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }) => Bool);
*)
requestSettledRule(x_697) ==
  ((x_697["event_from_target_agent"] /\ x_697["event_names_request_in_settles"])
      /\ x_697["event_accepted_first"])
    /\ ~(x_697["already_settled"])

(*
  @type: (({ already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }) => Bool);
*)
settledByNonAgentEventRule(x_703) == FALSE

(*
  @type: (({ already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }) => Int);
*)
settledCountRule(x_720) ==
  IF x_720["event_from_target_agent"] /\ x_720["event_accepted_first"]
  THEN x_720["settles_tag_count"]
  ELSE 0

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
unknownReasonAcceptedRule(x_726) == TRUE

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
noticeContentShownRule(x_734) == x_734["notice_content_present"]

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
unknownBodyMembersIgnoredRule(x_740) == TRUE

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
appPayloadRejectedRule(x_746) == FALSE

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
payloadDeliveredToAppRule(x_752) == TRUE

(*
  @type: (({ choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }) => Bool);
*)
sameApprovalContinuedRule(x_777) ==
  (((x_777["still_waiting"] /\ x_777["subject_same"])
        /\ x_777["choice_ids_same"])
      /\ x_777["choice_effects_same"])
    /\ ~(x_777["different_action"])

(*
  @type: (({ choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }) => Bool);
*)
changedWhileWaitingRule(x_783) == FALSE

(*
  @type: (({ choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }) => Bool);
*)
newApprovalItemCreatedRule(x_791) == x_791["different_action"]

(*
  @type: (({ owner_listed_sender_agent: Bool, sender_is_agent: Bool }) => Bool);
*)
otherAgentRequestRefusedRule(x_804) ==
  x_804["sender_is_agent"] /\ ~(x_804["owner_listed_sender_agent"])

(*
  @type: (({ owner_listed_sender_agent: Bool, sender_is_agent: Bool }) => Str);
*)
otherAgentRefusalReasonRule(x_820) ==
  IF x_820["sender_is_agent"] /\ ~(x_820["owner_listed_sender_agent"])
  THEN "not_allowed"
  ELSE "none"

(*
  @type: (({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }) => Bool);
*)
eventWithinLimitRule(x_830) == x_830["event_bytes"] <= 65536

(*
  @type: (({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }) => Bool);
*)
standInPermittedRule(x_842) ==
  x_842["needs_stand_in"] /\ x_842["stand_in_has_notice_shape_and_kept_fields"]

(*
  @type: (({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }) => Bool);
*)
receiverAcceptsOtherwiseValidRule(x_850) == x_850["otherwise_valid"]

(*
  @type: (({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }) => Bool);
*)
receiverRejectedForSizeRule(x_856) == FALSE

(*
  @type: (() => Seq({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }));
*)
TagCardinalityChoices ==
  <<
    [kind |-> "1201",
      repeated_single_tag_decides_readability |-> TRUE,
      repeated_optional_tag |-> FALSE,
      repeated_turn_or_phase |-> FALSE], [kind |-> "1201",
      repeated_single_tag_decides_readability |-> FALSE,
      repeated_optional_tag |-> TRUE,
      repeated_turn_or_phase |-> FALSE], [kind |-> "1202",
      repeated_single_tag_decides_readability |-> TRUE,
      repeated_optional_tag |-> FALSE,
      repeated_turn_or_phase |-> FALSE], [kind |-> "1009_item",
      repeated_single_tag_decides_readability |-> TRUE,
      repeated_optional_tag |-> FALSE,
      repeated_turn_or_phase |-> FALSE], [kind |-> "9",
      repeated_single_tag_decides_readability |-> FALSE,
      repeated_optional_tag |-> FALSE,
      repeated_turn_or_phase |-> TRUE], [kind |-> "1201",
      repeated_single_tag_decides_readability |-> FALSE,
      repeated_optional_tag |-> FALSE,
      repeated_turn_or_phase |-> FALSE]
  >>

(*
  @type: (() => Seq({ nip22_parent_beside_E: Bool, sender_includes_e: Bool }));
*)
ETagChoices ==
  <<
    [nip22_parent_beside_E |-> FALSE, sender_includes_e |-> TRUE], [nip22_parent_beside_E |->
        TRUE,
      sender_includes_e |-> TRUE], [nip22_parent_beside_E |-> FALSE,
      sender_includes_e |-> FALSE]
  >>

(*
  @type: (({ first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int }) => Int);
*)
currentVersionVRule(x_561) ==
  LET (*
    @type: (() => Int);
  *)
  first == IF x_561["first_event_readable"] THEN x_561["first_event_v"] ELSE 0
  IN
  LET (*
    @type: (() => Int);
  *)
  other ==
    IF x_561["has_other_accepted_version"] THEN x_561["other_accepted_v"] ELSE 0
  IN
  IF first > other THEN first ELSE other

VARIABLE
  (*
    @type: { approval_stability_events: Seq({ changed_while_waiting: Bool, input: { choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }, new_approval_item_created: Bool, same_approval_continued: Bool }), current_version_events: Seq({ current_version_v: Int, first_event_effective_v: Int, input: { first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int } }), e_tag_events: Seq({ input: { nip22_parent_beside_E: Bool, sender_includes_e: Bool }, read_as_thread_parent_reply_or_edit_target: Bool, read_as_usual_item: Bool, send_permitted: Bool }), item_identity_events: Seq({ duplicate_item_id_permitted: Bool, input: { first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }, merged_by_item_id: Bool, new_standalone_item_permitted: Bool, reopen_by_later_version_permitted: Bool }), item_shape_events: Seq({ body_matches_type: Bool, input: { distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }, question_ids_all_distinct: Bool, required_field_present: Bool }), orphan_version_events: Seq({ applied_when_target_arrives: Bool, dropped_because_target_missing: Bool, input: { tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }, is_agent_item_version: Bool, kept_as_orphan: Bool }), other_agent_events: Seq({ input: { owner_listed_sender_agent: Bool, sender_is_agent: Bool }, refusal_reason: Str, request_refused: Bool }), request_action_events: Seq({ input: { action_known: Bool, details_readable: Bool, fields_valid: Bool }, refusal_reason: Str, request_readable: Bool, settled: Bool }), session_rights_events: Seq({ author_shown: Bool, denied_on_rights_strength: Bool, granted_on_rights_strength: Bool, granted_on_session_item_strength: Bool, input: { client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }, mark_member_as_agent_permitted: Bool, offer_commands_permitted: Bool }), settle_events: Seq({ input: { already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }, request_settled: Bool, settled_by_non_agent_event: Bool, settled_count: Int }), shortening_events: Seq({ depends_on_provisional_field: Bool, input: { client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }, item_dropped_for_provisional_cut: Bool, shortened_item_readable: Bool, shortening_label_permitted: Bool }), size_events: Seq({ event_within_limit: Bool, input: { event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }, receiver_accepts_otherwise_valid: Bool, receiver_rejected_for_size: Bool, stand_in_permitted: Bool }), tag_cardinality_events: Seq({ event_unreadable: Bool, input: { kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }, kind9_ordinary_message: Bool, optional_tag_ignored: Bool, repeated_kind9_tag_ignored: Bool }), tolerant_reading_events: Seq({ app_payload_rejected: Bool, input: { body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }, notice_content_shown: Bool, payload_delivered_to_app: Bool, unknown_body_members_ignored: Bool, unknown_reason_accepted: Bool }), version_accept_events: Seq({ effective_target_version: Int, input: { author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }, item_changed: Bool, version_accepted: Bool }), version_author_events: Seq({ input: { has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }, row_author: Str, version_applies_to_row: Bool }) };
  *)
  s

(*
  @type: (({ author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }) => Bool);
*)
itemChangedRule(x_517) == versionAcceptedRule(x_517)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [tag_cardinality_events |-> <<>>,
        e_tag_events |-> <<>>,
        item_identity_events |-> <<>>,
        item_shape_events |-> <<>>,
        shortening_events |-> <<>>,
        session_rights_events |-> <<>>,
        version_accept_events |-> <<>>,
        current_version_events |-> <<>>,
        orphan_version_events |-> <<>>,
        version_author_events |-> <<>>,
        request_action_events |-> <<>>,
        settle_events |-> <<>>,
        tolerant_reading_events |-> <<>>,
        approval_stability_events |-> <<>>,
        other_agent_events |-> <<>>,
        size_events |-> <<>>]

(*
  @type: (({ kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }) => Bool);
*)
attemptTagCardinality(x_1831) ==
  LET (*
    @type: (() => { event_unreadable: Bool, input: { kind: Str, repeated_optional_tag: Bool, repeated_single_tag_decides_readability: Bool, repeated_turn_or_phase: Bool }, kind9_ordinary_message: Bool, optional_tag_ignored: Bool, repeated_kind9_tag_ignored: Bool });
  *)
  ev ==
    [input |-> x_1831,
      event_unreadable |-> eventUnreadableRule(x_1831),
      optional_tag_ignored |-> optionalTagIgnoredRule(x_1831),
      kind9_ordinary_message |-> kind9OrdinaryMessageRule(x_1831),
      repeated_kind9_tag_ignored |-> repeatedKind9TagIgnoredRule(x_1831)]
  IN
  s'
      := [
        s EXCEPT
          !["tag_cardinality_events"] =
            Append(s["tag_cardinality_events"], (ev))
      ]

(*
  @type: (({ nip22_parent_beside_E: Bool, sender_includes_e: Bool }) => Bool);
*)
attemptETag(x_1862) ==
  LET (*
    @type: (() => { input: { nip22_parent_beside_E: Bool, sender_includes_e: Bool }, read_as_thread_parent_reply_or_edit_target: Bool, read_as_usual_item: Bool, send_permitted: Bool });
  *)
  ev ==
    [input |-> x_1862,
      send_permitted |-> sendPermittedRule(x_1862),
      read_as_thread_parent_reply_or_edit_target |-> readAsTargetRule(x_1862),
      read_as_usual_item |-> readAsUsualItemRule(x_1862)]
  IN
  s' := [ s EXCEPT !["e_tag_events"] = Append(s["e_tag_events"], (ev)) ]

(*
  @type: (({ first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }) => Bool);
*)
attemptItemIdentity(x_1896) ==
  LET (*
    @type: (() => { duplicate_item_id_permitted: Bool, input: { first_event_expired: Bool, item_was_closed: Bool, later_version_reopens: Bool, same_item_id_as_another_item: Bool, sends_new_kind1201: Bool, version_rising: Bool }, merged_by_item_id: Bool, new_standalone_item_permitted: Bool, reopen_by_later_version_permitted: Bool });
  *)
  ev ==
    [input |-> x_1896,
      reopen_by_later_version_permitted |-> reopenPermittedRule(x_1896),
      new_standalone_item_permitted |-> newStandaloneItemRule(x_1896),
      duplicate_item_id_permitted |-> duplicateItemIdPermittedRule(x_1896),
      merged_by_item_id |-> mergedByItemIdRule(x_1896)]
  IN
  s'
      := [
        s EXCEPT
          !["item_identity_events"] = Append(s["item_identity_events"], (ev))
      ]

(*
  @type: (({ distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }) => Bool);
*)
attemptItemShape(x_1927) ==
  LET (*
    @type: (() => { body_matches_type: Bool, input: { distinct_question_ids: Int, question_id_count: Int, question_item: Bool, required_field_absent: Bool }, question_ids_all_distinct: Bool, required_field_present: Bool });
  *)
  ev ==
    [input |-> x_1927,
      required_field_present |-> requiredFieldPresentRule(x_1927),
      question_ids_all_distinct |-> questionIdsDistinctRule(x_1927),
      body_matches_type |-> bodyMatchesTypeRule(x_1927)]
  IN
  s'
      := [
        s EXCEPT
          !["item_shape_events"] = Append(s["item_shape_events"], (ev))
      ]

(*
  @type: (({ client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }) => Bool);
*)
attemptShortening(x_1961) ==
  LET (*
    @type: (() => { depends_on_provisional_field: Bool, input: { client_depends_on_provisional_field: Bool, cut_kind: Str, item_shortened_notice_available: Bool }, item_dropped_for_provisional_cut: Bool, shortened_item_readable: Bool, shortening_label_permitted: Bool });
  *)
  ev ==
    [input |-> x_1961,
      shortening_label_permitted |-> shorteningLabelPermittedRule(x_1961),
      depends_on_provisional_field |-> dependsOnProvisionalRule(x_1961),
      item_dropped_for_provisional_cut |->
        itemDroppedForProvisionalCutRule(x_1961),
      shortened_item_readable |-> shortenedItemReadableRule(x_1961)]
  IN
  s'
      := [
        s EXCEPT
          !["shortening_events"] = Append(s["shortening_events"], (ev))
      ]

(*
  @type: (({ client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }) => Bool);
*)
attemptSessionRights(x_2001) ==
  LET (*
    @type: (() => { author_shown: Bool, denied_on_rights_strength: Bool, granted_on_rights_strength: Bool, granted_on_session_item_strength: Bool, input: { client_denies_on_rights: Bool, client_grants_on_rights: Bool, client_grants_on_session_item: Bool, client_marks_agent: Bool, client_shows_author: Bool, member_sent_session_item: Bool, requested_action: Str, rights_state: Str }, mark_member_as_agent_permitted: Bool, offer_commands_permitted: Bool });
  *)
  ev ==
    [input |-> x_2001,
      granted_on_rights_strength |-> grantedOnRightsRule(x_2001),
      denied_on_rights_strength |-> deniedOnRightsRule(x_2001),
      granted_on_session_item_strength |-> grantedOnSessionItemRule(x_2001),
      mark_member_as_agent_permitted |-> markAgentPermittedRule(x_2001),
      offer_commands_permitted |-> offerCommandsPermittedRule(x_2001),
      author_shown |-> authorShownRule(x_2001)]
  IN
  s'
      := [
        s EXCEPT
          !["session_rights_events"] = Append(s["session_rights_events"], (ev))
      ]

(*
  @type: (({ first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int }) => Bool);
*)
attemptCurrentVersion(x_2060) ==
  LET (*
    @type: (() => { current_version_v: Int, first_event_effective_v: Int, input: { first_event_readable: Bool, first_event_v: Int, has_other_accepted_version: Bool, other_accepted_v: Int } });
  *)
  ev ==
    [input |-> x_2060,
      first_event_effective_v |-> firstEventEffectiveVRule(x_2060),
      current_version_v |-> currentVersionVRule(x_2060)]
  IN
  s'
      := [
        s EXCEPT
          !["current_version_events"] =
            Append(s["current_version_events"], (ev))
      ]

(*
  @type: (({ tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }) => Bool);
*)
attemptOrphanVersion(x_2094) ==
  LET (*
    @type: (() => { applied_when_target_arrives: Bool, dropped_because_target_missing: Bool, input: { tags_read_as_readable_item: Bool, target_arrives_later_within_retention: Bool, target_received: Bool, within_retention: Bool }, is_agent_item_version: Bool, kept_as_orphan: Bool });
  *)
  ev ==
    [input |-> x_2094,
      is_agent_item_version |-> isAgentItemVersionRule(x_2094),
      kept_as_orphan |-> keptAsOrphanRule(x_2094),
      dropped_because_target_missing |-> droppedBecauseTargetMissingRule(x_2094),
      applied_when_target_arrives |-> appliedWhenTargetArrivesRule(x_2094)]
  IN
  s'
      := [
        s EXCEPT
          !["orphan_version_events"] = Append(s["orphan_version_events"], (ev))
      ]

(*
  @type: (({ has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }) => Bool);
*)
attemptVersionAuthor(x_2122) ==
  LET (*
    @type: (() => { input: { has_first_event: Bool, item_author: Str, row_author_from_first_edit: Str, version_author: Str }, row_author: Str, version_applies_to_row: Bool });
  *)
  ev ==
    [input |-> x_2122,
      row_author |-> rowAuthorRule(x_2122),
      version_applies_to_row |-> versionAppliesToRowRule(x_2122)]
  IN
  s'
      := [
        s EXCEPT
          !["version_author_events"] = Append(s["version_author_events"], (ev))
      ]

(*
  @type: (({ action_known: Bool, details_readable: Bool, fields_valid: Bool }) => Bool);
*)
attemptRequestAction(x_2153) ==
  LET (*
    @type: (() => { input: { action_known: Bool, details_readable: Bool, fields_valid: Bool }, refusal_reason: Str, request_readable: Bool, settled: Bool });
  *)
  ev ==
    [input |-> x_2153,
      request_readable |-> requestReadableRule(x_2153),
      refusal_reason |-> refusalReasonRule(x_2153),
      settled |-> settledRule(x_2153)]
  IN
  s'
      := [
        s EXCEPT
          !["request_action_events"] = Append(s["request_action_events"], (ev))
      ]

(*
  @type: (({ already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }) => Bool);
*)
attemptSettle(x_2184) ==
  LET (*
    @type: (() => { input: { already_settled: Bool, event_accepted_first: Bool, event_from_target_agent: Bool, event_names_request_in_settles: Bool, settles_tag_count: Int }, request_settled: Bool, settled_by_non_agent_event: Bool, settled_count: Int });
  *)
  ev ==
    [input |-> x_2184,
      request_settled |-> requestSettledRule(x_2184),
      settled_by_non_agent_event |-> settledByNonAgentEventRule(x_2184),
      settled_count |-> settledCountRule(x_2184)]
  IN
  s' := [ s EXCEPT !["settle_events"] = Append(s["settle_events"], (ev)) ]

(*
  @type: (({ body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }) => Bool);
*)
attemptTolerantReading(x_2221) ==
  LET (*
    @type: (() => { app_payload_rejected: Bool, input: { body_has_unknown_member: Bool, notice_content_present: Bool, payload_shape: Str, reason_unknown: Bool }, notice_content_shown: Bool, payload_delivered_to_app: Bool, unknown_body_members_ignored: Bool, unknown_reason_accepted: Bool });
  *)
  ev ==
    [input |-> x_2221,
      unknown_reason_accepted |-> unknownReasonAcceptedRule(x_2221),
      notice_content_shown |-> noticeContentShownRule(x_2221),
      unknown_body_members_ignored |-> unknownBodyMembersIgnoredRule(x_2221),
      app_payload_rejected |-> appPayloadRejectedRule(x_2221),
      payload_delivered_to_app |-> payloadDeliveredToAppRule(x_2221)]
  IN
  s'
      := [
        s EXCEPT
          !["tolerant_reading_events"] =
            Append(s["tolerant_reading_events"], (ev))
      ]

(*
  @type: (({ choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }) => Bool);
*)
attemptApprovalStability(x_2252) ==
  LET (*
    @type: (() => { changed_while_waiting: Bool, input: { choice_effects_same: Bool, choice_ids_same: Bool, different_action: Bool, still_waiting: Bool, subject_same: Bool }, new_approval_item_created: Bool, same_approval_continued: Bool });
  *)
  ev ==
    [input |-> x_2252,
      same_approval_continued |-> sameApprovalContinuedRule(x_2252),
      changed_while_waiting |-> changedWhileWaitingRule(x_2252),
      new_approval_item_created |-> newApprovalItemCreatedRule(x_2252)]
  IN
  s'
      := [
        s EXCEPT
          !["approval_stability_events"] =
            Append(s["approval_stability_events"], (ev))
      ]

(*
  @type: (({ owner_listed_sender_agent: Bool, sender_is_agent: Bool }) => Bool);
*)
attemptOtherAgent(x_2280) ==
  LET (*
    @type: (() => { input: { owner_listed_sender_agent: Bool, sender_is_agent: Bool }, refusal_reason: Str, request_refused: Bool });
  *)
  ev ==
    [input |-> x_2280,
      request_refused |-> otherAgentRequestRefusedRule(x_2280),
      refusal_reason |-> otherAgentRefusalReasonRule(x_2280)]
  IN
  s'
      := [
        s EXCEPT
          !["other_agent_events"] = Append(s["other_agent_events"], (ev))
      ]

(*
  @type: (({ event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }) => Bool);
*)
attemptSize(x_2314) ==
  LET (*
    @type: (() => { event_within_limit: Bool, input: { event_bytes: Int, needs_stand_in: Bool, otherwise_valid: Bool, stand_in_has_notice_shape_and_kept_fields: Bool }, receiver_accepts_otherwise_valid: Bool, receiver_rejected_for_size: Bool, stand_in_permitted: Bool });
  *)
  ev ==
    [input |-> x_2314,
      event_within_limit |-> eventWithinLimitRule(x_2314),
      stand_in_permitted |-> standInPermittedRule(x_2314),
      receiver_accepts_otherwise_valid |->
        receiverAcceptsOtherwiseValidRule(x_2314),
      receiver_rejected_for_size |-> receiverRejectedForSizeRule(x_2314)]
  IN
  s' := [ s EXCEPT !["size_events"] = Append(s["size_events"], (ev)) ]

(*
  @type: (({ author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }) => Bool);
*)
attemptVersionAccept(x_2032) ==
  LET (*
    @type: (() => { effective_target_version: Int, input: { author_not_deleted_e: Bool, e_has_single_e_tag: Bool, e_tags_readable_item: Bool, e_v: Int, f_readable: Bool, f_v: Int, same_author: Bool }, item_changed: Bool, version_accepted: Bool });
  *)
  ev ==
    [input |-> x_2032,
      effective_target_version |-> effectiveTargetVersionRule(x_2032),
      version_accepted |-> versionAcceptedRule(x_2032),
      item_changed |-> itemChangedRule(x_2032)]
  IN
  s'
      := [
        s EXCEPT
          !["version_accept_events"] = Append(s["version_accept_events"], (ev))
      ]

(*
  @type: (() => Bool);
*)
randomTagCardinality ==
  \E i \in 0 .. Len((TagCardinalityChoices)) - 1:
    attemptTagCardinality((TagCardinalityChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomETag ==
  \E i \in 0 .. Len((ETagChoices)) - 1: attemptETag((ETagChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomItemIdentity ==
  \E i \in 0 .. Len((ItemIdentityChoices)) - 1:
    attemptItemIdentity((ItemIdentityChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomItemShape ==
  \E i \in 0 .. Len((ItemShapeChoices)) - 1:
    attemptItemShape((ItemShapeChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomShortening ==
  \E i \in 0 .. Len((ShorteningChoices)) - 1:
    attemptShortening((ShorteningChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSessionRights ==
  \E i \in 0 .. Len((SessionRightsChoices)) - 1:
    attemptSessionRights((SessionRightsChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomCurrentVersion ==
  \E i \in 0 .. Len((CurrentVersionChoices)) - 1:
    attemptCurrentVersion((CurrentVersionChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOrphanVersion ==
  \E i \in 0 .. Len((OrphanVersionChoices)) - 1:
    attemptOrphanVersion((OrphanVersionChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomVersionAuthor ==
  \E i \in 0 .. Len((VersionAuthorChoices)) - 1:
    attemptVersionAuthor((VersionAuthorChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomRequestAction ==
  \E i \in 0 .. Len((RequestActionChoices)) - 1:
    attemptRequestAction((RequestActionChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSettle ==
  \E i \in 0 .. Len((SettleChoices)) - 1:
    attemptSettle((SettleChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomTolerantReading ==
  \E i \in 0 .. Len((TolerantReadingChoices)) - 1:
    attemptTolerantReading((TolerantReadingChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomApprovalStability ==
  \E i \in 0 .. Len((ApprovalStabilityChoices)) - 1:
    attemptApprovalStability((ApprovalStabilityChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomOtherAgent ==
  \E i \in 0 .. Len((OtherAgentChoices)) - 1:
    attemptOtherAgent((OtherAgentChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
randomSize ==
  \E i \in 0 .. Len((SizeChoices)) - 1: attemptSize((SizeChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomVersionAccept ==
  \E i \in 0 .. Len((VersionAcceptChoices)) - 1:
    attemptVersionAccept((VersionAcceptChoices)[(i + 1)])

(*
  @type: (() => Bool);
*)
step ==
  randomTagCardinality
    \/ randomETag
    \/ randomItemIdentity
    \/ randomItemShape
    \/ randomShortening
    \/ randomSessionRights
    \/ randomVersionAccept
    \/ randomCurrentVersion
    \/ randomOrphanVersion
    \/ randomVersionAuthor
    \/ randomRequestAction
    \/ randomSettle
    \/ randomTolerantReading
    \/ randomApprovalStability
    \/ randomOtherAgent
    \/ randomSize

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
