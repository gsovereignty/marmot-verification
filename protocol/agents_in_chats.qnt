// Agents in chats v1 feature: tag cardinality, e-tag handling, item identity
// and shape, shortening markers, session rights, version acceptance and
// current version, orphan versions, version authorship, request actions and
// settlement, tolerant reading, approval stability, other-agent requests and
// the size limit.
// Upstream: spec-source/features/agents-in-chats.md L86-656 and L747-756.
module agents_in_chats {
  import types.* from "./types"

  type TagCardinalityInput = {
    kind: str,
    repeated_single_tag_decides_readability: bool,
    repeated_optional_tag: bool,
    repeated_turn_or_phase: bool
  }
  type TagCardinalityEvent = {
    input: TagCardinalityInput,
    event_unreadable: bool,
    optional_tag_ignored: bool,
    kind9_ordinary_message: bool,
    repeated_kind9_tag_ignored: bool
  }

  type ETagInput = {
    nip22_parent_beside_E: bool,
    sender_includes_e: bool
  }
  type ETagEvent = {
    input: ETagInput,
    send_permitted: bool,
    read_as_thread_parent_reply_or_edit_target: bool,
    read_as_usual_item: bool
  }

  type ItemIdentityInput = {
    item_was_closed: bool,
    later_version_reopens: bool,
    same_item_id_as_another_item: bool,
    first_event_expired: bool,
    sends_new_kind1201: bool,
    version_rising: bool
  }
  type ItemIdentityEvent = {
    input: ItemIdentityInput,
    reopen_by_later_version_permitted: bool,
    new_standalone_item_permitted: bool,
    duplicate_item_id_permitted: bool,
    merged_by_item_id: bool
  }

  type ItemShapeInput = {
    required_field_absent: bool,
    question_item: bool,
    question_id_count: int,
    distinct_question_ids: int
  }
  type ItemShapeEvent = {
    input: ItemShapeInput,
    required_field_present: bool,
    question_ids_all_distinct: bool,
    body_matches_type: bool
  }

  type ShorteningInput = {
    cut_kind: str,
    item_shortened_notice_available: bool,
    client_depends_on_provisional_field: bool
  }
  type ShorteningEvent = {
    input: ShorteningInput,
    shortening_label_permitted: bool,
    depends_on_provisional_field: bool,
    item_dropped_for_provisional_cut: bool,
    shortened_item_readable: bool
  }

  type SessionRightsInput = {
    rights_state: str,
    requested_action: str,
    client_grants_on_rights: bool,
    client_denies_on_rights: bool,
    client_grants_on_session_item: bool,
    member_sent_session_item: bool,
    client_shows_author: bool,
    client_marks_agent: bool
  }
  type SessionRightsEvent = {
    input: SessionRightsInput,
    granted_on_rights_strength: bool,
    denied_on_rights_strength: bool,
    granted_on_session_item_strength: bool,
    mark_member_as_agent_permitted: bool,
    offer_commands_permitted: bool,
    author_shown: bool
  }

  type VersionAcceptInput = {
    e_has_single_e_tag: bool,
    e_tags_readable_item: bool,
    same_author: bool,
    e_v: int,
    f_v: int,
    f_readable: bool,
    author_not_deleted_e: bool
  }
  type VersionAcceptEvent = {
    input: VersionAcceptInput,
    effective_target_version: int,
    version_accepted: bool,
    item_changed: bool
  }

  type CurrentVersionInput = {
    first_event_readable: bool,
    first_event_v: int,
    has_other_accepted_version: bool,
    other_accepted_v: int
  }
  type CurrentVersionEvent = {
    input: CurrentVersionInput,
    first_event_effective_v: int,
    current_version_v: int
  }

  type OrphanVersionInput = {
    tags_read_as_readable_item: bool,
    target_received: bool,
    within_retention: bool,
    target_arrives_later_within_retention: bool
  }
  type OrphanVersionEvent = {
    input: OrphanVersionInput,
    is_agent_item_version: bool,
    kept_as_orphan: bool,
    dropped_because_target_missing: bool,
    applied_when_target_arrives: bool
  }

  type VersionAuthorInput = {
    has_first_event: bool,
    item_author: str,
    version_author: str,
    row_author_from_first_edit: str
  }
  type VersionAuthorEvent = {
    input: VersionAuthorInput,
    row_author: str,
    version_applies_to_row: bool
  }

  type RequestActionInput = {
    details_readable: bool,
    action_known: bool,
    fields_valid: bool
  }
  type RequestActionEvent = {
    input: RequestActionInput,
    request_readable: bool,
    refusal_reason: str,
    settled: bool
  }

  type SettleInput = {
    event_from_target_agent: bool,
    event_names_request_in_settles: bool,
    event_accepted_first: bool,
    already_settled: bool,
    settles_tag_count: int
  }
  type SettleEvent = {
    input: SettleInput,
    request_settled: bool,
    settled_by_non_agent_event: bool,
    settled_count: int
  }

  type TolerantReadingInput = {
    reason_unknown: bool,
    notice_content_present: bool,
    body_has_unknown_member: bool,
    payload_shape: str
  }
  type TolerantReadingEvent = {
    input: TolerantReadingInput,
    unknown_reason_accepted: bool,
    notice_content_shown: bool,
    unknown_body_members_ignored: bool,
    app_payload_rejected: bool,
    payload_delivered_to_app: bool
  }

  type ApprovalStabilityInput = {
    still_waiting: bool,
    subject_same: bool,
    choice_ids_same: bool,
    choice_effects_same: bool,
    different_action: bool
  }
  type ApprovalStabilityEvent = {
    input: ApprovalStabilityInput,
    same_approval_continued: bool,
    changed_while_waiting: bool,
    new_approval_item_created: bool
  }

  type OtherAgentInput = {
    sender_is_agent: bool,
    owner_listed_sender_agent: bool
  }
  type OtherAgentEvent = {
    input: OtherAgentInput,
    request_refused: bool,
    refusal_reason: str
  }

  type SizeInput = {
    event_bytes: int,
    otherwise_valid: bool,
    needs_stand_in: bool,
    stand_in_has_notice_shape_and_kept_fields: bool
  }
  type SizeEvent = {
    input: SizeInput,
    event_within_limit: bool,
    stand_in_permitted: bool,
    receiver_accepts_otherwise_valid: bool,
    receiver_rejected_for_size: bool
  }

  type AgentsInChatsState = {
    tag_cardinality_events: List[TagCardinalityEvent],
    e_tag_events: List[ETagEvent],
    item_identity_events: List[ItemIdentityEvent],
    item_shape_events: List[ItemShapeEvent],
    shortening_events: List[ShorteningEvent],
    session_rights_events: List[SessionRightsEvent],
    version_accept_events: List[VersionAcceptEvent],
    current_version_events: List[CurrentVersionEvent],
    orphan_version_events: List[OrphanVersionEvent],
    version_author_events: List[VersionAuthorEvent],
    request_action_events: List[RequestActionEvent],
    settle_events: List[SettleEvent],
    tolerant_reading_events: List[TolerantReadingEvent],
    approval_stability_events: List[ApprovalStabilityEvent],
    other_agent_events: List[OtherAgentEvent],
    size_events: List[SizeEvent]
  }

  var s: AgentsInChatsState

  // ---- model decision helpers (properties do not call these) ----

  pure def eventUnreadableRule(x: TagCardinalityInput): bool =
    x.kind != "9" and x.repeated_single_tag_decides_readability
  pure def optionalTagIgnoredRule(x: TagCardinalityInput): bool =
    x.repeated_optional_tag
  pure def kind9OrdinaryMessageRule(x: TagCardinalityInput): bool =
    x.kind == "9"
  pure def repeatedKind9TagIgnoredRule(x: TagCardinalityInput): bool =
    x.kind == "9" and x.repeated_turn_or_phase

  pure def sendPermittedRule(x: ETagInput): bool =
    not(x.sender_includes_e) or x.nip22_parent_beside_E
  pure def readAsTargetRule(x: ETagInput): bool = false
  pure def readAsUsualItemRule(x: ETagInput): bool = true

  pure def reopenPermittedRule(x: ItemIdentityInput): bool =
    x.item_was_closed and x.later_version_reopens
  pure def newStandaloneItemRule(x: ItemIdentityInput): bool =
    x.first_event_expired and x.sends_new_kind1201 and x.version_rising
  pure def duplicateItemIdPermittedRule(x: ItemIdentityInput): bool =
    x.same_item_id_as_another_item
  pure def mergedByItemIdRule(x: ItemIdentityInput): bool = false

  pure def requiredFieldPresentRule(x: ItemShapeInput): bool =
    not(x.required_field_absent)
  pure def questionIdsDistinctRule(x: ItemShapeInput): bool =
    x.distinct_question_ids == x.question_id_count
  pure def bodyMatchesTypeRule(x: ItemShapeInput): bool =
    not(x.required_field_absent) and
      (not(x.question_item) or x.distinct_question_ids == x.question_id_count)

  pure def shorteningLabelPermittedRule(x: ShorteningInput): bool =
    x.item_shortened_notice_available
  pure def dependsOnProvisionalRule(x: ShorteningInput): bool = false
  pure def itemDroppedForProvisionalCutRule(x: ShorteningInput): bool = false
  pure def shortenedItemReadableRule(x: ShorteningInput): bool = true

  pure def grantedOnRightsRule(x: SessionRightsInput): bool = false
  pure def deniedOnRightsRule(x: SessionRightsInput): bool = false
  pure def grantedOnSessionItemRule(x: SessionRightsInput): bool = false
  pure def markAgentPermittedRule(x: SessionRightsInput): bool =
    x.member_sent_session_item
  pure def offerCommandsPermittedRule(x: SessionRightsInput): bool =
    x.member_sent_session_item
  pure def authorShownRule(x: SessionRightsInput): bool = x.client_shows_author

  pure def effectiveTargetVersionRule(x: VersionAcceptInput): int =
    if (x.f_readable) x.f_v else 0
  pure def versionAcceptedRule(x: VersionAcceptInput): bool =
    x.e_has_single_e_tag and x.e_tags_readable_item and x.same_author and
      x.e_v > (if (x.f_readable) x.f_v else 0) and x.author_not_deleted_e
  pure def itemChangedRule(x: VersionAcceptInput): bool =
    versionAcceptedRule(x)

  pure def firstEventEffectiveVRule(x: CurrentVersionInput): int =
    if (x.first_event_readable) x.first_event_v else 0
  pure def currentVersionVRule(x: CurrentVersionInput): int = {
    val first = (if (x.first_event_readable) x.first_event_v else 0)
    val other = (if (x.has_other_accepted_version) x.other_accepted_v else 0)
    if (first > other) first else other
  }

  pure def isAgentItemVersionRule(x: OrphanVersionInput): bool =
    x.tags_read_as_readable_item
  pure def keptAsOrphanRule(x: OrphanVersionInput): bool =
    x.tags_read_as_readable_item and not(x.target_received) and x.within_retention
  pure def droppedBecauseTargetMissingRule(x: OrphanVersionInput): bool = false
  pure def appliedWhenTargetArrivesRule(x: OrphanVersionInput): bool =
    x.tags_read_as_readable_item and x.target_arrives_later_within_retention

  pure def rowAuthorRule(x: VersionAuthorInput): str =
    if (x.has_first_event) x.item_author else x.row_author_from_first_edit
  pure def versionAppliesToRowRule(x: VersionAuthorInput): bool =
    x.version_author == (if (x.has_first_event) x.item_author else x.row_author_from_first_edit)

  pure def requestReadableRule(x: RequestActionInput): bool = x.details_readable
  pure def refusalReasonRule(x: RequestActionInput): str =
    if (not(x.details_readable)) "invalid"
    else if (not(x.action_known)) "not_supported"
    else if (not(x.fields_valid)) "invalid"
    else "none"
  pure def settledRule(x: RequestActionInput): bool = true

  pure def requestSettledRule(x: SettleInput): bool =
    x.event_from_target_agent and x.event_names_request_in_settles and
      x.event_accepted_first and not(x.already_settled)
  pure def settledByNonAgentEventRule(x: SettleInput): bool = false
  pure def settledCountRule(x: SettleInput): int =
    if (x.event_from_target_agent and x.event_accepted_first) x.settles_tag_count
    else 0

  pure def unknownReasonAcceptedRule(x: TolerantReadingInput): bool = true
  pure def noticeContentShownRule(x: TolerantReadingInput): bool =
    x.notice_content_present
  pure def unknownBodyMembersIgnoredRule(x: TolerantReadingInput): bool = true
  pure def appPayloadRejectedRule(x: TolerantReadingInput): bool = false
  pure def payloadDeliveredToAppRule(x: TolerantReadingInput): bool = true

  pure def sameApprovalContinuedRule(x: ApprovalStabilityInput): bool =
    x.still_waiting and x.subject_same and x.choice_ids_same and
      x.choice_effects_same and not(x.different_action)
  pure def changedWhileWaitingRule(x: ApprovalStabilityInput): bool = false
  pure def newApprovalItemCreatedRule(x: ApprovalStabilityInput): bool =
    x.different_action

  pure def otherAgentRequestRefusedRule(x: OtherAgentInput): bool =
    x.sender_is_agent and not(x.owner_listed_sender_agent)
  pure def otherAgentRefusalReasonRule(x: OtherAgentInput): str =
    if (x.sender_is_agent and not(x.owner_listed_sender_agent)) "not_allowed"
    else "none"

  pure def eventWithinLimitRule(x: SizeInput): bool = x.event_bytes <= 65536
  pure def standInPermittedRule(x: SizeInput): bool =
    x.needs_stand_in and x.stand_in_has_notice_shape_and_kept_fields
  pure def receiverAcceptsOtherwiseValidRule(x: SizeInput): bool =
    x.otherwise_valid
  pure def receiverRejectedForSizeRule(x: SizeInput): bool = false

  // ---- finite choice templates ----

  pure val TagCardinalityChoices: List[TagCardinalityInput] = List(
    { kind: "1201", repeated_single_tag_decides_readability: true, repeated_optional_tag: false, repeated_turn_or_phase: false },
    { kind: "1201", repeated_single_tag_decides_readability: false, repeated_optional_tag: true, repeated_turn_or_phase: false },
    { kind: "1202", repeated_single_tag_decides_readability: true, repeated_optional_tag: false, repeated_turn_or_phase: false },
    { kind: "1009_item", repeated_single_tag_decides_readability: true, repeated_optional_tag: false, repeated_turn_or_phase: false },
    { kind: "9", repeated_single_tag_decides_readability: false, repeated_optional_tag: false, repeated_turn_or_phase: true },
    { kind: "1201", repeated_single_tag_decides_readability: false, repeated_optional_tag: false, repeated_turn_or_phase: false }
  )

  pure val ETagChoices: List[ETagInput] = List(
    { nip22_parent_beside_E: false, sender_includes_e: true },
    { nip22_parent_beside_E: true, sender_includes_e: true },
    { nip22_parent_beside_E: false, sender_includes_e: false }
  )

  pure val ItemIdentityChoices: List[ItemIdentityInput] = List(
    { item_was_closed: true, later_version_reopens: true, same_item_id_as_another_item: false, first_event_expired: false, sends_new_kind1201: false, version_rising: false },
    { item_was_closed: true, later_version_reopens: false, same_item_id_as_another_item: false, first_event_expired: false, sends_new_kind1201: false, version_rising: false },
    { item_was_closed: false, later_version_reopens: false, same_item_id_as_another_item: true, first_event_expired: false, sends_new_kind1201: false, version_rising: false },
    { item_was_closed: false, later_version_reopens: false, same_item_id_as_another_item: false, first_event_expired: true, sends_new_kind1201: true, version_rising: true },
    { item_was_closed: false, later_version_reopens: false, same_item_id_as_another_item: false, first_event_expired: true, sends_new_kind1201: false, version_rising: false },
    { item_was_closed: false, later_version_reopens: true, same_item_id_as_another_item: false, first_event_expired: false, sends_new_kind1201: false, version_rising: false }
  )

  pure val ItemShapeChoices: List[ItemShapeInput] = List(
    { required_field_absent: false, question_item: false, question_id_count: 0, distinct_question_ids: 0 },
    { required_field_absent: true, question_item: false, question_id_count: 0, distinct_question_ids: 0 },
    { required_field_absent: false, question_item: true, question_id_count: 2, distinct_question_ids: 2 },
    { required_field_absent: false, question_item: true, question_id_count: 2, distinct_question_ids: 1 },
    { required_field_absent: true, question_item: true, question_id_count: 2, distinct_question_ids: 1 }
  )

  pure val ShorteningChoices: List[ShorteningInput] = List(
    { cut_kind: "output", item_shortened_notice_available: true, client_depends_on_provisional_field: false },
    { cut_kind: "unknown_provisional", item_shortened_notice_available: false, client_depends_on_provisional_field: false },
    { cut_kind: "output", item_shortened_notice_available: true, client_depends_on_provisional_field: true },
    { cut_kind: "text", item_shortened_notice_available: true, client_depends_on_provisional_field: true }
  )

  pure val SessionRightsChoices: List[SessionRightsInput] = List(
    { rights_state: "everyone", requested_action: "prompt", client_grants_on_rights: false, client_denies_on_rights: false, client_grants_on_session_item: false, member_sent_session_item: true, client_shows_author: true, client_marks_agent: true },
    { rights_state: "everyone", requested_action: "approve", client_grants_on_rights: true, client_denies_on_rights: false, client_grants_on_session_item: false, member_sent_session_item: true, client_shows_author: true, client_marks_agent: false },
    { rights_state: "owner_only", requested_action: "prompt", client_grants_on_rights: false, client_denies_on_rights: true, client_grants_on_session_item: true, member_sent_session_item: false, client_shows_author: true, client_marks_agent: false },
    { rights_state: "owner_only", requested_action: "approve", client_grants_on_rights: false, client_denies_on_rights: false, client_grants_on_session_item: false, member_sent_session_item: false, client_shows_author: false, client_marks_agent: false },
    { rights_state: "everyone", requested_action: "prompt", client_grants_on_rights: false, client_denies_on_rights: false, client_grants_on_session_item: false, member_sent_session_item: true, client_shows_author: true, client_marks_agent: true }
  )

  pure val VersionAcceptChoices: List[VersionAcceptInput] = List(
    { e_has_single_e_tag: true, e_tags_readable_item: true, same_author: true, e_v: 3, f_v: 2, f_readable: true, author_not_deleted_e: true },
    { e_has_single_e_tag: true, e_tags_readable_item: true, same_author: true, e_v: 1, f_v: 2, f_readable: false, author_not_deleted_e: true },
    { e_has_single_e_tag: true, e_tags_readable_item: true, same_author: true, e_v: 2, f_v: 2, f_readable: true, author_not_deleted_e: true },
    { e_has_single_e_tag: true, e_tags_readable_item: true, same_author: true, e_v: 3, f_v: 2, f_readable: true, author_not_deleted_e: false },
    { e_has_single_e_tag: true, e_tags_readable_item: true, same_author: false, e_v: 3, f_v: 2, f_readable: true, author_not_deleted_e: true },
    { e_has_single_e_tag: false, e_tags_readable_item: true, same_author: true, e_v: 3, f_v: 2, f_readable: true, author_not_deleted_e: true },
    { e_has_single_e_tag: true, e_tags_readable_item: false, same_author: true, e_v: 3, f_v: 2, f_readable: true, author_not_deleted_e: true }
  )

  pure val CurrentVersionChoices: List[CurrentVersionInput] = List(
    { first_event_readable: true, first_event_v: 2, has_other_accepted_version: true, other_accepted_v: 1 },
    { first_event_readable: false, first_event_v: 5, has_other_accepted_version: true, other_accepted_v: 1 },
    { first_event_readable: true, first_event_v: 1, has_other_accepted_version: true, other_accepted_v: 4 },
    { first_event_readable: true, first_event_v: 3, has_other_accepted_version: false, other_accepted_v: 0 },
    { first_event_readable: false, first_event_v: 5, has_other_accepted_version: false, other_accepted_v: 0 }
  )

  pure val OrphanVersionChoices: List[OrphanVersionInput] = List(
    { tags_read_as_readable_item: true, target_received: false, within_retention: true, target_arrives_later_within_retention: true },
    { tags_read_as_readable_item: true, target_received: false, within_retention: true, target_arrives_later_within_retention: false },
    { tags_read_as_readable_item: true, target_received: true, within_retention: true, target_arrives_later_within_retention: false },
    { tags_read_as_readable_item: false, target_received: false, within_retention: true, target_arrives_later_within_retention: false },
    { tags_read_as_readable_item: true, target_received: false, within_retention: false, target_arrives_later_within_retention: false }
  )

  pure val VersionAuthorChoices: List[VersionAuthorInput] = List(
    { has_first_event: true, item_author: "a", version_author: "a", row_author_from_first_edit: "a" },
    { has_first_event: true, item_author: "a", version_author: "b", row_author_from_first_edit: "b" },
    { has_first_event: false, item_author: "a", version_author: "a", row_author_from_first_edit: "a" },
    { has_first_event: false, item_author: "a", version_author: "b", row_author_from_first_edit: "a" },
    { has_first_event: false, item_author: "a", version_author: "b", row_author_from_first_edit: "b" }
  )

  pure val RequestActionChoices: List[RequestActionInput] = List(
    { details_readable: true, action_known: true, fields_valid: true },
    { details_readable: true, action_known: false, fields_valid: true },
    { details_readable: true, action_known: true, fields_valid: false },
    { details_readable: false, action_known: false, fields_valid: true },
    { details_readable: false, action_known: true, fields_valid: false }
  )

  pure val SettleChoices: List[SettleInput] = List(
    { event_from_target_agent: true, event_names_request_in_settles: true, event_accepted_first: true, already_settled: false, settles_tag_count: 1 },
    { event_from_target_agent: true, event_names_request_in_settles: true, event_accepted_first: true, already_settled: false, settles_tag_count: 3 },
    { event_from_target_agent: false, event_names_request_in_settles: true, event_accepted_first: true, already_settled: false, settles_tag_count: 2 },
    { event_from_target_agent: true, event_names_request_in_settles: true, event_accepted_first: true, already_settled: true, settles_tag_count: 1 },
    { event_from_target_agent: true, event_names_request_in_settles: false, event_accepted_first: true, already_settled: false, settles_tag_count: 1 },
    { event_from_target_agent: true, event_names_request_in_settles: true, event_accepted_first: false, already_settled: false, settles_tag_count: 1 }
  )

  pure val TolerantReadingChoices: List[TolerantReadingInput] = List(
    { reason_unknown: true, notice_content_present: true, body_has_unknown_member: false, payload_shape: "notice" },
    { reason_unknown: false, notice_content_present: false, body_has_unknown_member: false, payload_shape: "readable_item" },
    { reason_unknown: false, notice_content_present: true, body_has_unknown_member: true, payload_shape: "readable_item_unknown_member" },
    { reason_unknown: false, notice_content_present: true, body_has_unknown_member: false, payload_shape: "retired_kind1200" },
    { reason_unknown: false, notice_content_present: true, body_has_unknown_member: false, payload_shape: "old_shape" },
    { reason_unknown: true, notice_content_present: true, body_has_unknown_member: true, payload_shape: "unreadable_item" }
  )

  pure val ApprovalStabilityChoices: List[ApprovalStabilityInput] = List(
    { still_waiting: true, subject_same: true, choice_ids_same: true, choice_effects_same: true, different_action: false },
    { still_waiting: true, subject_same: false, choice_ids_same: true, choice_effects_same: true, different_action: false },
    { still_waiting: true, subject_same: true, choice_ids_same: false, choice_effects_same: true, different_action: false },
    { still_waiting: true, subject_same: true, choice_ids_same: true, choice_effects_same: false, different_action: false },
    { still_waiting: true, subject_same: true, choice_ids_same: true, choice_effects_same: true, different_action: true },
    { still_waiting: false, subject_same: true, choice_ids_same: true, choice_effects_same: true, different_action: false }
  )

  pure val OtherAgentChoices: List[OtherAgentInput] = List(
    { sender_is_agent: true, owner_listed_sender_agent: false },
    { sender_is_agent: true, owner_listed_sender_agent: true },
    { sender_is_agent: false, owner_listed_sender_agent: false },
    { sender_is_agent: false, owner_listed_sender_agent: true }
  )

  pure val SizeChoices: List[SizeInput] = List(
    { event_bytes: 1024, otherwise_valid: true, needs_stand_in: false, stand_in_has_notice_shape_and_kept_fields: true },
    { event_bytes: 70000, otherwise_valid: true, needs_stand_in: true, stand_in_has_notice_shape_and_kept_fields: true },
    { event_bytes: 70000, otherwise_valid: true, needs_stand_in: false, stand_in_has_notice_shape_and_kept_fields: false },
    { event_bytes: 70000, otherwise_valid: true, needs_stand_in: true, stand_in_has_notice_shape_and_kept_fields: false },
    { event_bytes: 65536, otherwise_valid: true, needs_stand_in: false, stand_in_has_notice_shape_and_kept_fields: false },
    { event_bytes: 1500, otherwise_valid: false, needs_stand_in: false, stand_in_has_notice_shape_and_kept_fields: false }
  )

  action init = all {
    s' = {
      tag_cardinality_events: List(), e_tag_events: List(),
      item_identity_events: List(), item_shape_events: List(),
      shortening_events: List(), session_rights_events: List(),
      version_accept_events: List(), current_version_events: List(),
      orphan_version_events: List(), version_author_events: List(),
      request_action_events: List(), settle_events: List(),
      tolerant_reading_events: List(), approval_stability_events: List(),
      other_agent_events: List(), size_events: List()
    }
  }

  action attemptTagCardinality(x: TagCardinalityInput): bool = {
    val ev: TagCardinalityEvent = {
      input: x,
      event_unreadable: eventUnreadableRule(x),
      optional_tag_ignored: optionalTagIgnoredRule(x),
      kind9_ordinary_message: kind9OrdinaryMessageRule(x),
      repeated_kind9_tag_ignored: repeatedKind9TagIgnoredRule(x)
    }
    all { s' = s.with("tag_cardinality_events", s.tag_cardinality_events.append(ev)) }
  }

  action attemptETag(x: ETagInput): bool = {
    val ev: ETagEvent = {
      input: x,
      send_permitted: sendPermittedRule(x),
      read_as_thread_parent_reply_or_edit_target: readAsTargetRule(x),
      read_as_usual_item: readAsUsualItemRule(x)
    }
    all { s' = s.with("e_tag_events", s.e_tag_events.append(ev)) }
  }

  action attemptItemIdentity(x: ItemIdentityInput): bool = {
    val ev: ItemIdentityEvent = {
      input: x,
      reopen_by_later_version_permitted: reopenPermittedRule(x),
      new_standalone_item_permitted: newStandaloneItemRule(x),
      duplicate_item_id_permitted: duplicateItemIdPermittedRule(x),
      merged_by_item_id: mergedByItemIdRule(x)
    }
    all { s' = s.with("item_identity_events", s.item_identity_events.append(ev)) }
  }

  action attemptItemShape(x: ItemShapeInput): bool = {
    val ev: ItemShapeEvent = {
      input: x,
      required_field_present: requiredFieldPresentRule(x),
      question_ids_all_distinct: questionIdsDistinctRule(x),
      body_matches_type: bodyMatchesTypeRule(x)
    }
    all { s' = s.with("item_shape_events", s.item_shape_events.append(ev)) }
  }

  action attemptShortening(x: ShorteningInput): bool = {
    val ev: ShorteningEvent = {
      input: x,
      shortening_label_permitted: shorteningLabelPermittedRule(x),
      depends_on_provisional_field: dependsOnProvisionalRule(x),
      item_dropped_for_provisional_cut: itemDroppedForProvisionalCutRule(x),
      shortened_item_readable: shortenedItemReadableRule(x)
    }
    all { s' = s.with("shortening_events", s.shortening_events.append(ev)) }
  }

  action attemptSessionRights(x: SessionRightsInput): bool = {
    val ev: SessionRightsEvent = {
      input: x,
      granted_on_rights_strength: grantedOnRightsRule(x),
      denied_on_rights_strength: deniedOnRightsRule(x),
      granted_on_session_item_strength: grantedOnSessionItemRule(x),
      mark_member_as_agent_permitted: markAgentPermittedRule(x),
      offer_commands_permitted: offerCommandsPermittedRule(x),
      author_shown: authorShownRule(x)
    }
    all { s' = s.with("session_rights_events", s.session_rights_events.append(ev)) }
  }

  action attemptVersionAccept(x: VersionAcceptInput): bool = {
    val ev: VersionAcceptEvent = {
      input: x,
      effective_target_version: effectiveTargetVersionRule(x),
      version_accepted: versionAcceptedRule(x),
      item_changed: itemChangedRule(x)
    }
    all { s' = s.with("version_accept_events", s.version_accept_events.append(ev)) }
  }

  action attemptCurrentVersion(x: CurrentVersionInput): bool = {
    val ev: CurrentVersionEvent = {
      input: x,
      first_event_effective_v: firstEventEffectiveVRule(x),
      current_version_v: currentVersionVRule(x)
    }
    all { s' = s.with("current_version_events", s.current_version_events.append(ev)) }
  }

  action attemptOrphanVersion(x: OrphanVersionInput): bool = {
    val ev: OrphanVersionEvent = {
      input: x,
      is_agent_item_version: isAgentItemVersionRule(x),
      kept_as_orphan: keptAsOrphanRule(x),
      dropped_because_target_missing: droppedBecauseTargetMissingRule(x),
      applied_when_target_arrives: appliedWhenTargetArrivesRule(x)
    }
    all { s' = s.with("orphan_version_events", s.orphan_version_events.append(ev)) }
  }

  action attemptVersionAuthor(x: VersionAuthorInput): bool = {
    val ev: VersionAuthorEvent = {
      input: x,
      row_author: rowAuthorRule(x),
      version_applies_to_row: versionAppliesToRowRule(x)
    }
    all { s' = s.with("version_author_events", s.version_author_events.append(ev)) }
  }

  action attemptRequestAction(x: RequestActionInput): bool = {
    val ev: RequestActionEvent = {
      input: x,
      request_readable: requestReadableRule(x),
      refusal_reason: refusalReasonRule(x),
      settled: settledRule(x)
    }
    all { s' = s.with("request_action_events", s.request_action_events.append(ev)) }
  }

  action attemptSettle(x: SettleInput): bool = {
    val ev: SettleEvent = {
      input: x,
      request_settled: requestSettledRule(x),
      settled_by_non_agent_event: settledByNonAgentEventRule(x),
      settled_count: settledCountRule(x)
    }
    all { s' = s.with("settle_events", s.settle_events.append(ev)) }
  }

  action attemptTolerantReading(x: TolerantReadingInput): bool = {
    val ev: TolerantReadingEvent = {
      input: x,
      unknown_reason_accepted: unknownReasonAcceptedRule(x),
      notice_content_shown: noticeContentShownRule(x),
      unknown_body_members_ignored: unknownBodyMembersIgnoredRule(x),
      app_payload_rejected: appPayloadRejectedRule(x),
      payload_delivered_to_app: payloadDeliveredToAppRule(x)
    }
    all { s' = s.with("tolerant_reading_events", s.tolerant_reading_events.append(ev)) }
  }

  action attemptApprovalStability(x: ApprovalStabilityInput): bool = {
    val ev: ApprovalStabilityEvent = {
      input: x,
      same_approval_continued: sameApprovalContinuedRule(x),
      changed_while_waiting: changedWhileWaitingRule(x),
      new_approval_item_created: newApprovalItemCreatedRule(x)
    }
    all { s' = s.with("approval_stability_events", s.approval_stability_events.append(ev)) }
  }

  action attemptOtherAgent(x: OtherAgentInput): bool = {
    val ev: OtherAgentEvent = {
      input: x,
      request_refused: otherAgentRequestRefusedRule(x),
      refusal_reason: otherAgentRefusalReasonRule(x)
    }
    all { s' = s.with("other_agent_events", s.other_agent_events.append(ev)) }
  }

  action attemptSize(x: SizeInput): bool = {
    val ev: SizeEvent = {
      input: x,
      event_within_limit: eventWithinLimitRule(x),
      stand_in_permitted: standInPermittedRule(x),
      receiver_accepts_otherwise_valid: receiverAcceptsOtherwiseValidRule(x),
      receiver_rejected_for_size: receiverRejectedForSizeRule(x)
    }
    all { s' = s.with("size_events", s.size_events.append(ev)) }
  }

  action randomTagCardinality = {
    nondet i = 0.to(TagCardinalityChoices.length() - 1).oneOf()
    all { attemptTagCardinality(TagCardinalityChoices.nth(i)) }
  }
  action randomETag = {
    nondet i = 0.to(ETagChoices.length() - 1).oneOf()
    all { attemptETag(ETagChoices.nth(i)) }
  }
  action randomItemIdentity = {
    nondet i = 0.to(ItemIdentityChoices.length() - 1).oneOf()
    all { attemptItemIdentity(ItemIdentityChoices.nth(i)) }
  }
  action randomItemShape = {
    nondet i = 0.to(ItemShapeChoices.length() - 1).oneOf()
    all { attemptItemShape(ItemShapeChoices.nth(i)) }
  }
  action randomShortening = {
    nondet i = 0.to(ShorteningChoices.length() - 1).oneOf()
    all { attemptShortening(ShorteningChoices.nth(i)) }
  }
  action randomSessionRights = {
    nondet i = 0.to(SessionRightsChoices.length() - 1).oneOf()
    all { attemptSessionRights(SessionRightsChoices.nth(i)) }
  }
  action randomVersionAccept = {
    nondet i = 0.to(VersionAcceptChoices.length() - 1).oneOf()
    all { attemptVersionAccept(VersionAcceptChoices.nth(i)) }
  }
  action randomCurrentVersion = {
    nondet i = 0.to(CurrentVersionChoices.length() - 1).oneOf()
    all { attemptCurrentVersion(CurrentVersionChoices.nth(i)) }
  }
  action randomOrphanVersion = {
    nondet i = 0.to(OrphanVersionChoices.length() - 1).oneOf()
    all { attemptOrphanVersion(OrphanVersionChoices.nth(i)) }
  }
  action randomVersionAuthor = {
    nondet i = 0.to(VersionAuthorChoices.length() - 1).oneOf()
    all { attemptVersionAuthor(VersionAuthorChoices.nth(i)) }
  }
  action randomRequestAction = {
    nondet i = 0.to(RequestActionChoices.length() - 1).oneOf()
    all { attemptRequestAction(RequestActionChoices.nth(i)) }
  }
  action randomSettle = {
    nondet i = 0.to(SettleChoices.length() - 1).oneOf()
    all { attemptSettle(SettleChoices.nth(i)) }
  }
  action randomTolerantReading = {
    nondet i = 0.to(TolerantReadingChoices.length() - 1).oneOf()
    all { attemptTolerantReading(TolerantReadingChoices.nth(i)) }
  }
  action randomApprovalStability = {
    nondet i = 0.to(ApprovalStabilityChoices.length() - 1).oneOf()
    all { attemptApprovalStability(ApprovalStabilityChoices.nth(i)) }
  }
  action randomOtherAgent = {
    nondet i = 0.to(OtherAgentChoices.length() - 1).oneOf()
    all { attemptOtherAgent(OtherAgentChoices.nth(i)) }
  }
  action randomSize = {
    nondet i = 0.to(SizeChoices.length() - 1).oneOf()
    all { attemptSize(SizeChoices.nth(i)) }
  }

  action step = any {
    randomTagCardinality, randomETag, randomItemIdentity, randomItemShape,
    randomShortening, randomSessionRights, randomVersionAccept,
    randomCurrentVersion, randomOrphanVersion, randomVersionAuthor,
    randomRequestAction, randomSettle, randomTolerantReading,
    randomApprovalStability, randomOtherAgent, randomSize
  }
}
