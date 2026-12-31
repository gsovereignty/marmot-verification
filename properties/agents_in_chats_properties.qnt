// Agents in chats v1 properties over the recorded event-template slice.
// Each predicate is an independent restatement of the cited
// features/agents-in-chats.md clauses; it does not call the model's decision
// helpers.
module agents_in_chats_properties {
  import types.* from "../protocol/types"
  import agents_in_chats.* from "../protocol/agents_in_chats"

  // P-AGENTS-TAG-CARDINALITY-01. agents-in-chats.md L86-L88/3: a repeated
  // single tag that decides readability makes a kind 1201/1202/1009 item
  // unreadable; a repeated optional tag (native, left_out, subagent) is
  // ignored, both copies; on kind 9 a repeated turn or phase is ignored and
  // the message is still an ordinary chat message.
  val P_AGENTS_TAG_CARDINALITY_01 = s.tag_cardinality_events.indices().forall(i => {
    val e = s.tag_cardinality_events[i]
    val x = e.input
    and {
      e.event_unreadable == (x.kind != "9" and x.repeated_single_tag_decides_readability),
      e.optional_tag_ignored == x.repeated_optional_tag,
      e.kind9_ordinary_message == (x.kind == "9"),
      e.repeated_kind9_tag_ignored == (x.kind == "9" and x.repeated_turn_or_phase),
      (x.kind != "9" and x.repeated_single_tag_decides_readability) implies e.event_unreadable,
      x.kind == "9" implies (e.kind9_ordinary_message and not(e.event_unreadable)),
      x.repeated_optional_tag implies e.optional_tag_ignored
    }
  })

  val NV_P_AGENTS_TAG_CARDINALITY_01 = s.tag_cardinality_events.indices().exists(i => {
    val e = s.tag_cardinality_events[i]
    val x = e.input
    or {
      (x.kind != "9" and x.repeated_single_tag_decides_readability and
        e.event_unreadable),
      (x.kind == "9" and e.kind9_ordinary_message and
        e.repeated_kind9_tag_ignored and not(e.event_unreadable)),
      (x.repeated_optional_tag and e.optional_tag_ignored)
    }
  })

  // P-AGENTS-E-TAG-01. agents-in-chats.md L133-L134/2: a kind 1201 event MUST
  // NOT carry an e tag except as the NIP-22 parent beside its E tag, and a
  // sender MUST NOT send such an event; L134-L135/3: a receiver MUST NOT read
  // such an e as a thread parent, a reply or an edit target, and otherwise
  // reads the item as usual.
  val P_AGENTS_E_TAG_01 = s.e_tag_events.indices().forall(i => {
    val e = s.e_tag_events[i]
    val x = e.input
    and {
      e.send_permitted == (not(x.sender_includes_e) or x.nip22_parent_beside_E),
      not(e.read_as_thread_parent_reply_or_edit_target),
      e.read_as_usual_item,
      (x.sender_includes_e and not(x.nip22_parent_beside_E)) implies
        not(e.send_permitted),
      (not(x.sender_includes_e) or x.nip22_parent_beside_E) implies
        e.send_permitted,
      x.sender_includes_e implies not(e.read_as_thread_parent_reply_or_edit_target)
    }
  })

  val NV_P_AGENTS_E_TAG_01 = s.e_tag_events.indices().exists(i => {
    val e = s.e_tag_events[i]
    val x = e.input
    or {
      (x.sender_includes_e and not(x.nip22_parent_beside_E) and
        not(e.send_permitted) and e.read_as_usual_item),
      (x.sender_includes_e and x.nip22_parent_beside_E and
        e.send_permitted and e.read_as_usual_item and
        not(e.read_as_thread_parent_reply_or_edit_target)),
      (not(x.sender_includes_e) and e.send_permitted and e.read_as_usual_item)
    }
  })

  // P-AGENTS-ITEM-IDENTITY-01. agents-in-chats.md L158-L159/1: a closed item
  // MAY be opened again by a later version; L165-L168/1: item_id is the
  // harness's id, not the item's identity, two items MAY carry the same
  // item_id, and an expired first event is resent as a new kind 1201 with its
  // version going on rising; L168-L168/2: a client MUST NOT merge items by
  // item_id.
  val P_AGENTS_ITEM_IDENTITY_01 = s.item_identity_events.indices().forall(i => {
    val e = s.item_identity_events[i]
    val x = e.input
    and {
      e.reopen_by_later_version_permitted ==
        (x.item_was_closed and x.later_version_reopens),
      e.new_standalone_item_permitted ==
        (x.first_event_expired and x.sends_new_kind1201 and x.version_rising),
      e.duplicate_item_id_permitted == x.same_item_id_as_another_item,
      not(e.merged_by_item_id),
      (x.item_was_closed and x.later_version_reopens) implies
        e.reopen_by_later_version_permitted,
      (not(x.item_was_closed) or not(x.later_version_reopens)) implies
        not(e.reopen_by_later_version_permitted),
      x.same_item_id_as_another_item implies
        (e.duplicate_item_id_permitted and not(e.merged_by_item_id)),
      (x.first_event_expired and x.sends_new_kind1201 and x.version_rising) implies
        e.new_standalone_item_permitted
    }
  })

  val NV_P_AGENTS_ITEM_IDENTITY_01 = s.item_identity_events.indices().exists(i => {
    val e = s.item_identity_events[i]
    val x = e.input
    or {
      (x.item_was_closed and x.later_version_reopens and
        e.reopen_by_later_version_permitted),
      (x.same_item_id_as_another_item and e.duplicate_item_id_permitted and
        not(e.merged_by_item_id)),
      (x.first_event_expired and x.sends_new_kind1201 and x.version_rising and
        e.new_standalone_item_permitted)
    }
  })

  // P-AGENTS-ITEM-SHAPE-01. agents-in-chats.md L205-L205/3: a field marked
  // "yes" in the item-type tables is required; L274-L274/1: question ids in
  // one item MUST differ.
  val P_AGENTS_ITEM_SHAPE_01 = s.item_shape_events.indices().forall(i => {
    val e = s.item_shape_events[i]
    val x = e.input
    and {
      e.required_field_present == not(x.required_field_absent),
      e.question_ids_all_distinct ==
        (x.distinct_question_ids == x.question_id_count),
      e.body_matches_type ==
        (not(x.required_field_absent) and
          (not(x.question_item) or
            x.distinct_question_ids == x.question_id_count)),
      x.required_field_absent implies not(e.required_field_present),
      (x.question_item and x.distinct_question_ids != x.question_id_count) implies
        not(e.question_ids_all_distinct),
      not(x.required_field_absent) implies e.required_field_present
    }
  })

  val NV_P_AGENTS_ITEM_SHAPE_01 = s.item_shape_events.indices().exists(i => {
    val e = s.item_shape_events[i]
    val x = e.input
    or {
      (x.required_field_absent and not(e.required_field_present) and
        not(e.body_matches_type)),
      (x.question_item and x.distinct_question_ids != x.question_id_count and
        not(e.question_ids_all_distinct)),
      (not(x.required_field_absent) and e.required_field_present and
        e.body_matches_type)
    }
  })

  // P-AGENTS-SHORTENING-01. agents-in-chats.md L338-L338/2.2: a client MAY say
  // that an item was shortened; it MUST NOT depend on the provisional cut
  // markers (left_out, cut).
  val P_AGENTS_SHORTENING_01 = s.shortening_events.indices().forall(i => {
    val e = s.shortening_events[i]
    val x = e.input
    and {
      e.shortening_label_permitted == x.item_shortened_notice_available,
      not(e.depends_on_provisional_field),
      not(e.item_dropped_for_provisional_cut),
      e.shortened_item_readable,
      x.item_shortened_notice_available implies e.shortening_label_permitted,
      not(x.item_shortened_notice_available) implies
        not(e.shortening_label_permitted),
      x.client_depends_on_provisional_field implies
        not(e.depends_on_provisional_field)
    }
  })

  val NV_P_AGENTS_SHORTENING_01 = s.shortening_events.indices().exists(i => {
    val e = s.shortening_events[i]
    val x = e.input
    or {
      (x.item_shortened_notice_available and e.shortening_label_permitted and
        not(e.depends_on_provisional_field)),
      (x.client_depends_on_provisional_field and
        not(e.depends_on_provisional_field) and
        not(e.item_dropped_for_provisional_cut) and e.shortened_item_readable),
      (not(x.item_shortened_notice_available) and
        not(e.shortening_label_permitted))
    }
  })

  // P-AGENTS-SESSION-RIGHTS-01. agents-in-chats.md L371-L372/1: rights is
  // display only, a client MUST NOT grant or deny anything on its strength;
  // L385-L386/4: a member that sent a session item MAY be marked as an agent
  // and offered its commands; L747-L747/1 and L755-L756/2.3: a client MUST
  // NOT grant or deny anything on the strength of a session item, SHOULD show
  // an item's author, and MAY mark a member that sent a session item as an
  // agent.
  val P_AGENTS_SESSION_RIGHTS_01 = s.session_rights_events.indices().forall(i => {
    val e = s.session_rights_events[i]
    val x = e.input
    and {
      not(e.granted_on_rights_strength),
      not(e.denied_on_rights_strength),
      not(e.granted_on_session_item_strength),
      e.mark_member_as_agent_permitted == x.member_sent_session_item,
      e.offer_commands_permitted == x.member_sent_session_item,
      e.author_shown == x.client_shows_author,
      x.member_sent_session_item implies
        (e.mark_member_as_agent_permitted and e.offer_commands_permitted),
      not(x.member_sent_session_item) implies
        (not(e.mark_member_as_agent_permitted) and
          not(e.offer_commands_permitted)),
      (x.client_grants_on_rights or x.client_denies_on_rights or
        x.client_grants_on_session_item) implies
        (not(e.granted_on_rights_strength) and
          not(e.denied_on_rights_strength) and
          not(e.granted_on_session_item_strength))
    }
  })

  val NV_P_AGENTS_SESSION_RIGHTS_01 = s.session_rights_events.indices().exists(i => {
    val e = s.session_rights_events[i]
    val x = e.input
    or {
      (x.member_sent_session_item and e.mark_member_as_agent_permitted and
        e.offer_commands_permitted and e.author_shown),
      (x.client_grants_on_rights and not(e.granted_on_rights_strength)),
      (x.client_denies_on_rights and not(e.denied_on_rights_strength)),
      (x.client_grants_on_session_item and
        not(e.granted_on_session_item_strength) and
        not(x.member_sent_session_item) and
        not(e.mark_member_as_agent_permitted))
    }
  })

  // P-AGENTS-VERSION-ACCEPT-01. agents-in-chats.md L405-L405/2: E's v is
  // greater than F's v, counted as 0 when F is unreadable; L408-L408/1: a
  // kind 1009 naming a kind 1201 that fails any acceptance rule MUST NOT
  // change the item.
  val P_AGENTS_VERSION_ACCEPT_01 = s.version_accept_events.indices().forall(i => {
    val e = s.version_accept_events[i]
    val x = e.input
    val effective = (if (x.f_readable) x.f_v else 0)
    val accepted = x.e_has_single_e_tag and x.e_tags_readable_item and
      x.same_author and x.e_v > effective and x.author_not_deleted_e
    and {
      e.effective_target_version == effective,
      e.version_accepted == accepted,
      e.item_changed == accepted,
      (x.same_author and x.e_has_single_e_tag and x.e_tags_readable_item and
        x.e_v > effective and x.author_not_deleted_e) implies e.version_accepted,
      (not(x.same_author) or not(x.e_has_single_e_tag) or
        not(x.e_tags_readable_item) or not(x.e_v > effective) or
        not(x.author_not_deleted_e)) implies
        (not(e.version_accepted) and not(e.item_changed)),
      not(x.f_readable) implies e.effective_target_version == 0
    }
  })

  val NV_P_AGENTS_VERSION_ACCEPT_01 = s.version_accept_events.indices().exists(i => {
    val e = s.version_accept_events[i]
    val x = e.input
    val effective = (if (x.f_readable) x.f_v else 0)
    or {
      (x.same_author and x.e_has_single_e_tag and x.e_tags_readable_item and
        x.e_v > effective and x.author_not_deleted_e and e.version_accepted and
        e.item_changed),
      (not(x.f_readable) and e.effective_target_version == 0 and
        e.version_accepted and e.item_changed),
      (not(x.same_author) and not(e.version_accepted) and not(e.item_changed) and
        e.effective_target_version == x.f_v),
      (not(x.author_not_deleted_e) and not(e.version_accepted) and
        not(e.item_changed))
    }
  })

  // P-AGENTS-CURRENT-VERSION-01. agents-in-chats.md L413-L414/3: the current
  // version of an item is its accepted version with the highest v, and the
  // first event is a version at v 0 when it is unreadable.
  val P_AGENTS_CURRENT_VERSION_01 = s.current_version_events.indices().forall(i => {
    val e = s.current_version_events[i]
    val x = e.input
    val effective = (if (x.first_event_readable) x.first_event_v else 0)
    val other = (if (x.has_other_accepted_version) x.other_accepted_v else 0)
    val current = (if (effective > other) effective else other)
    and {
      e.first_event_effective_v == effective,
      e.current_version_v == current,
      not(x.first_event_readable) implies e.first_event_effective_v == 0,
      x.first_event_readable implies e.first_event_effective_v == x.first_event_v,
      e.current_version_v >= e.first_event_effective_v,
      x.has_other_accepted_version implies e.current_version_v >= x.other_accepted_v
    }
  })

  val NV_P_AGENTS_CURRENT_VERSION_01 = s.current_version_events.indices().exists(i => {
    val e = s.current_version_events[i]
    val x = e.input
    or {
      (not(x.first_event_readable) and e.first_event_effective_v == 0 and
        e.current_version_v == (if (x.has_other_accepted_version) x.other_accepted_v else 0)),
      (x.first_event_readable and e.first_event_effective_v == x.first_event_v and
        e.current_version_v == x.first_event_v),
      (x.has_other_accepted_version and
        e.current_version_v == x.other_accepted_v and
        x.other_accepted_v > e.first_event_effective_v)
    }
  })

  // P-AGENTS-ORPHAN-VERSION-01. agents-in-chats.md L433-L435/1: a kind 1009
  // whose tags without its single e tag read as a readable item is a version
  // of an agent item; a client MUST keep such an edit whose target it has not
  // received and apply it when the target arrives, for as long as it keeps
  // app events under retention; L435-L435/2: it MUST NOT drop it merely
  // because its target is missing.
  val P_AGENTS_ORPHAN_VERSION_01 = s.orphan_version_events.indices().forall(i => {
    val e = s.orphan_version_events[i]
    val x = e.input
    and {
      e.is_agent_item_version == x.tags_read_as_readable_item,
      e.kept_as_orphan ==
        (x.tags_read_as_readable_item and not(x.target_received) and
          x.within_retention),
      not(e.dropped_because_target_missing),
      e.applied_when_target_arrives ==
        (x.tags_read_as_readable_item and
          x.target_arrives_later_within_retention),
      (x.tags_read_as_readable_item and not(x.target_received) and
        x.within_retention) implies e.kept_as_orphan,
      (not(x.target_received) and e.kept_as_orphan) implies
        not(e.dropped_because_target_missing),
      (x.tags_read_as_readable_item and
        x.target_arrives_later_within_retention) implies
        e.applied_when_target_arrives
    }
  })

  val NV_P_AGENTS_ORPHAN_VERSION_01 = s.orphan_version_events.indices().exists(i => {
    val e = s.orphan_version_events[i]
    val x = e.input
    or {
      (x.tags_read_as_readable_item and not(x.target_received) and
        x.within_retention and e.kept_as_orphan and
        not(e.dropped_because_target_missing)),
      (x.tags_read_as_readable_item and
        x.target_arrives_later_within_retention and
        e.applied_when_target_arrives),
      (not(x.tags_read_as_readable_item) and not(e.is_agent_item_version) and
        not(e.kept_as_orphan)),
      (not(x.within_retention) and not(e.kept_as_orphan))
    }
  })

  // P-AGENTS-VERSION-AUTHOR-01. agents-in-chats.md L446-L447/2: a client MUST
  // NOT let one author's versions change or replace another's; a row is built
  // from one author's versions alone.
  val P_AGENTS_VERSION_AUTHOR_01 = s.version_author_events.indices().forall(i => {
    val e = s.version_author_events[i]
    val x = e.input
    val effective_author =
      (if (x.has_first_event) x.item_author else x.row_author_from_first_edit)
    and {
      e.row_author == effective_author,
      e.version_applies_to_row == (x.version_author == effective_author),
      (x.version_author == effective_author) implies e.version_applies_to_row,
      (x.version_author != effective_author) implies not(e.version_applies_to_row),
      (x.has_first_event and x.version_author == x.item_author) implies
        e.version_applies_to_row,
      (not(x.has_first_event) and
        x.version_author == x.row_author_from_first_edit) implies
        e.version_applies_to_row
    }
  })

  val NV_P_AGENTS_VERSION_AUTHOR_01 = s.version_author_events.indices().exists(i => {
    val e = s.version_author_events[i]
    val x = e.input
    val effective_author =
      (if (x.has_first_event) x.item_author else x.row_author_from_first_edit)
    or {
      (x.version_author == effective_author and e.version_applies_to_row and
        e.row_author == effective_author),
      (x.version_author != effective_author and not(e.version_applies_to_row) and
        e.row_author == effective_author)
    }
  })

  // P-AGENTS-REQUEST-ACTION-01. agents-in-chats.md L512-L514/1: an unknown
  // action is readable and refused as not_supported; a known action whose
  // fields are missing or of the wrong types is refused as invalid; an
  // unreadable request for the agent is still settled.
  val P_AGENTS_REQUEST_ACTION_01 = s.request_action_events.indices().forall(i => {
    val e = s.request_action_events[i]
    val x = e.input
    val reason =
      if (not(x.details_readable)) "invalid"
      else if (not(x.action_known)) "not_supported"
      else if (not(x.fields_valid)) "invalid"
      else "none"
    and {
      e.request_readable == x.details_readable,
      e.refusal_reason == reason,
      e.settled,
      not(x.details_readable) implies
        (not(e.request_readable) and e.refusal_reason == "invalid" and e.settled),
      (x.details_readable and not(x.action_known)) implies
        (e.request_readable and e.refusal_reason == "not_supported"),
      (x.details_readable and x.action_known and not(x.fields_valid)) implies
        (e.request_readable and e.refusal_reason == "invalid"),
      (x.details_readable and x.action_known and x.fields_valid) implies
        (e.request_readable and e.refusal_reason == "none")
    }
  })

  val NV_P_AGENTS_REQUEST_ACTION_01 = s.request_action_events.indices().exists(i => {
    val e = s.request_action_events[i]
    val x = e.input
    or {
      (x.details_readable and not(x.action_known) and e.request_readable and
        e.refusal_reason == "not_supported"),
      (x.details_readable and x.action_known and not(x.fields_valid) and
        e.refusal_reason == "invalid"),
      (not(x.details_readable) and not(e.request_readable) and
        e.refusal_reason == "invalid" and e.settled),
      (x.details_readable and x.action_known and x.fields_valid and
        e.refusal_reason == "none")
    }
  })

  // P-AGENTS-SETTLE-01. agents-in-chats.md L553-L553/1: a request is settled
  // by the first accepted event that names it in settles from the agent the
  // request was for, and a client MUST NOT treat it as settled by anything
  // else; L553-L553/2: one event MAY settle several requests.
  val P_AGENTS_SETTLE_01 = s.settle_events.indices().forall(i => {
    val e = s.settle_events[i]
    val x = e.input
    and {
      e.request_settled ==
        (x.event_from_target_agent and x.event_names_request_in_settles and
          x.event_accepted_first and not(x.already_settled)),
      not(e.settled_by_non_agent_event),
      e.settled_count ==
        (if (x.event_from_target_agent and x.event_accepted_first)
          x.settles_tag_count
        else 0),
      (x.event_from_target_agent and x.event_names_request_in_settles and
        x.event_accepted_first and not(x.already_settled)) implies
        e.request_settled,
      (not(x.event_from_target_agent) or not(x.event_names_request_in_settles) or
        not(x.event_accepted_first) or x.already_settled) implies
        not(e.request_settled),
      (x.event_from_target_agent and x.event_accepted_first and
        x.settles_tag_count >= 2) implies e.settled_count >= 2,
      not(x.event_from_target_agent) implies
        (not(e.request_settled) and e.settled_count == 0)
    }
  })

  val NV_P_AGENTS_SETTLE_01 = s.settle_events.indices().exists(i => {
    val e = s.settle_events[i]
    val x = e.input
    or {
      (x.event_from_target_agent and x.event_names_request_in_settles and
        x.event_accepted_first and not(x.already_settled) and
        e.request_settled),
      (x.event_from_target_agent and x.event_accepted_first and
        x.settles_tag_count >= 2 and e.settled_count >= 2 and
        not(e.settled_by_non_agent_event)),
      (not(x.event_from_target_agent) and not(e.request_settled) and
        e.settled_count == 0 and not(e.settled_by_non_agent_event)),
      (x.event_names_request_in_settles and x.already_settled and
        not(e.request_settled))
    }
  })

  // P-AGENTS-TOLERANT-READING-01. agents-in-chats.md L572-L572/3: a reader
  // MUST accept a refused reason it does not know and show the notice's
  // content; L648-L648/4: unknown body members are ignored; L655-L656/2: a
  // client MUST NOT reject an app payload for any unknown, unreadable or
  // retired shape.
  val P_AGENTS_TOLERANT_READING_01 = s.tolerant_reading_events.indices().forall(i => {
    val e = s.tolerant_reading_events[i]
    val x = e.input
    and {
      e.unknown_reason_accepted,
      e.notice_content_shown == x.notice_content_present,
      e.unknown_body_members_ignored,
      not(e.app_payload_rejected),
      e.payload_delivered_to_app,
      (x.reason_unknown and x.notice_content_present) implies
        (e.unknown_reason_accepted and e.notice_content_shown),
      x.body_has_unknown_member implies e.unknown_body_members_ignored,
      x.payload_shape != "readable_item" implies
        (not(e.app_payload_rejected) and e.payload_delivered_to_app)
    }
  })

  val NV_P_AGENTS_TOLERANT_READING_01 = s.tolerant_reading_events.indices().exists(i => {
    val e = s.tolerant_reading_events[i]
    val x = e.input
    or {
      (x.reason_unknown and x.notice_content_present and
        e.unknown_reason_accepted and e.notice_content_shown),
      (x.body_has_unknown_member and e.unknown_body_members_ignored and
        not(e.app_payload_rejected)),
      (x.payload_shape == "old_shape" and not(e.app_payload_rejected) and
        e.payload_delivered_to_app),
      (x.payload_shape == "retired_kind1200" and
        not(e.app_payload_rejected) and e.payload_delivered_to_app)
    }
  })

  // P-AGENTS-APPROVAL-STABILITY-01. agents-in-chats.md L584-L585/1: a later
  // version of an approval that is still waiting MUST keep its subject and
  // its choices' ids and effects; a different action is a new approval item.
  val P_AGENTS_APPROVAL_STABILITY_01 = s.approval_stability_events.indices().forall(i => {
    val e = s.approval_stability_events[i]
    val x = e.input
    and {
      e.same_approval_continued ==
        (x.still_waiting and x.subject_same and x.choice_ids_same and
          x.choice_effects_same and not(x.different_action)),
      not(e.changed_while_waiting),
      e.new_approval_item_created == x.different_action,
      (x.still_waiting and x.subject_same and x.choice_ids_same and
        x.choice_effects_same and not(x.different_action)) implies
        e.same_approval_continued,
      (x.still_waiting and
        (not(x.subject_same) or not(x.choice_ids_same) or
          not(x.choice_effects_same))) implies
        not(e.same_approval_continued),
      x.different_action implies
        (e.new_approval_item_created and not(e.same_approval_continued))
    }
  })

  val NV_P_AGENTS_APPROVAL_STABILITY_01 = s.approval_stability_events.indices().exists(i => {
    val e = s.approval_stability_events[i]
    val x = e.input
    or {
      (x.still_waiting and x.subject_same and x.choice_ids_same and
        x.choice_effects_same and not(x.different_action) and
        e.same_approval_continued),
      (x.still_waiting and not(x.choice_effects_same) and
        not(e.same_approval_continued) and not(e.changed_while_waiting)),
      (x.different_action and e.new_approval_item_created and
        not(e.same_approval_continued))
    }
  })

  // P-AGENTS-OTHER-AGENT-01. agents-in-chats.md L594-L595/2: a request from
  // another agent (a member that has sent a session item) is refused as
  // not_allowed unless the owner listed that agent.
  val P_AGENTS_OTHER_AGENT_01 = s.other_agent_events.indices().forall(i => {
    val e = s.other_agent_events[i]
    val x = e.input
    val refused = x.sender_is_agent and not(x.owner_listed_sender_agent)
    val reason = (if (refused) "not_allowed" else "none")
    and {
      e.request_refused == refused,
      e.refusal_reason == reason,
      refused implies (e.request_refused and e.refusal_reason == "not_allowed"),
      (x.sender_is_agent and x.owner_listed_sender_agent) implies
        (not(e.request_refused) and e.refusal_reason == "none"),
      not(x.sender_is_agent) implies
        (not(e.request_refused) and e.refusal_reason == "none")
    }
  })

  val NV_P_AGENTS_OTHER_AGENT_01 = s.other_agent_events.indices().exists(i => {
    val e = s.other_agent_events[i]
    val x = e.input
    or {
      (x.sender_is_agent and not(x.owner_listed_sender_agent) and
        e.request_refused and e.refusal_reason == "not_allowed"),
      (x.sender_is_agent and x.owner_listed_sender_agent and
        not(e.request_refused) and e.refusal_reason == "none"),
      (not(x.sender_is_agent) and not(e.request_refused) and
        e.refusal_reason == "none")
    }
  })

  // P-AGENTS-SIZE-01. agents-in-chats.md L631-L633/3: when what cannot be cut
  // is over the limit alone, a sender MAY send a stand-in notice of kind
  // warning with reason too_large, keeping the item's ids, state, version,
  // target and settles; L635-L635/5: a receiver does not reject an otherwise
  // valid event for its size.
  val P_AGENTS_SIZE_01 = s.size_events.indices().forall(i => {
    val e = s.size_events[i]
    val x = e.input
    val within = x.event_bytes <= 65536
    val standin =
      x.needs_stand_in and x.stand_in_has_notice_shape_and_kept_fields
    and {
      e.event_within_limit == within,
      e.stand_in_permitted == standin,
      e.receiver_accepts_otherwise_valid == x.otherwise_valid,
      not(e.receiver_rejected_for_size),
      standin implies e.stand_in_permitted,
      (not(x.needs_stand_in) or
        not(x.stand_in_has_notice_shape_and_kept_fields)) implies
        not(e.stand_in_permitted),
      x.otherwise_valid implies
        (e.receiver_accepts_otherwise_valid and not(e.receiver_rejected_for_size)),
      (x.event_bytes > 65536 and x.otherwise_valid) implies
        e.receiver_accepts_otherwise_valid
    }
  })

  val NV_P_AGENTS_SIZE_01 = s.size_events.indices().exists(i => {
    val e = s.size_events[i]
    val x = e.input
    or {
      (x.event_bytes > 65536 and x.otherwise_valid and
        e.receiver_accepts_otherwise_valid and not(e.receiver_rejected_for_size)),
      (x.needs_stand_in and x.stand_in_has_notice_shape_and_kept_fields and
        e.stand_in_permitted),
      (not(e.event_within_limit) and not(e.receiver_rejected_for_size)),
      (x.event_bytes <= 65536 and e.event_within_limit)
    }
  })

  run PropertyWitness_P_AGENTS_TAG_CARDINALITY_01 = init
    .then(attemptTagCardinality(TagCardinalityChoices.nth(0)))
    .then(attemptTagCardinality(TagCardinalityChoices.nth(1)))
    .then(attemptTagCardinality(TagCardinalityChoices.nth(2)))
    .then(attemptTagCardinality(TagCardinalityChoices.nth(3)))
    .then(attemptTagCardinality(TagCardinalityChoices.nth(4)))
    .then(attemptTagCardinality(TagCardinalityChoices.nth(5)))
    .expect(P_AGENTS_TAG_CARDINALITY_01 and NV_P_AGENTS_TAG_CARDINALITY_01 and
      s.tag_cardinality_events[0].event_unreadable and
      s.tag_cardinality_events[1].optional_tag_ignored and
      not(s.tag_cardinality_events[1].event_unreadable) and
      s.tag_cardinality_events[2].event_unreadable and
      s.tag_cardinality_events[3].event_unreadable and
      s.tag_cardinality_events[4].kind9_ordinary_message and
      s.tag_cardinality_events[4].repeated_kind9_tag_ignored and
      not(s.tag_cardinality_events[4].event_unreadable) and
      not(s.tag_cardinality_events[5].event_unreadable) and
      s.tag_cardinality_events[4].kind9_ordinary_message)

  run PropertyWitness_P_AGENTS_E_TAG_01 = init
    .then(attemptETag(ETagChoices.nth(0)))
    .then(attemptETag(ETagChoices.nth(1)))
    .then(attemptETag(ETagChoices.nth(2)))
    .expect(P_AGENTS_E_TAG_01 and NV_P_AGENTS_E_TAG_01 and
      not(s.e_tag_events[0].send_permitted) and
      not(s.e_tag_events[0].read_as_thread_parent_reply_or_edit_target) and
      s.e_tag_events[0].read_as_usual_item and
      s.e_tag_events[1].send_permitted and
      s.e_tag_events[2].send_permitted and
      s.e_tag_events[1].read_as_usual_item)

  run PropertyWitness_P_AGENTS_ITEM_IDENTITY_01 = init
    .then(attemptItemIdentity(ItemIdentityChoices.nth(0)))
    .then(attemptItemIdentity(ItemIdentityChoices.nth(1)))
    .then(attemptItemIdentity(ItemIdentityChoices.nth(2)))
    .then(attemptItemIdentity(ItemIdentityChoices.nth(3)))
    .then(attemptItemIdentity(ItemIdentityChoices.nth(4)))
    .then(attemptItemIdentity(ItemIdentityChoices.nth(5)))
    .expect(P_AGENTS_ITEM_IDENTITY_01 and NV_P_AGENTS_ITEM_IDENTITY_01 and
      s.item_identity_events[0].reopen_by_later_version_permitted and
      not(s.item_identity_events[1].reopen_by_later_version_permitted) and
      s.item_identity_events[2].duplicate_item_id_permitted and
      not(s.item_identity_events[2].merged_by_item_id) and
      s.item_identity_events[3].new_standalone_item_permitted and
      not(s.item_identity_events[4].new_standalone_item_permitted) and
      not(s.item_identity_events[5].reopen_by_later_version_permitted) and
      s.item_identity_events[2].duplicate_item_id_permitted)

  run PropertyWitness_P_AGENTS_ITEM_SHAPE_01 = init
    .then(attemptItemShape(ItemShapeChoices.nth(0)))
    .then(attemptItemShape(ItemShapeChoices.nth(1)))
    .then(attemptItemShape(ItemShapeChoices.nth(2)))
    .then(attemptItemShape(ItemShapeChoices.nth(3)))
    .then(attemptItemShape(ItemShapeChoices.nth(4)))
    .expect(P_AGENTS_ITEM_SHAPE_01 and NV_P_AGENTS_ITEM_SHAPE_01 and
      s.item_shape_events[0].required_field_present and
      s.item_shape_events[0].question_ids_all_distinct and
      s.item_shape_events[0].body_matches_type and
      not(s.item_shape_events[1].required_field_present) and
      not(s.item_shape_events[1].body_matches_type) and
      s.item_shape_events[2].question_ids_all_distinct and
      s.item_shape_events[2].body_matches_type and
      not(s.item_shape_events[3].question_ids_all_distinct) and
      not(s.item_shape_events[3].body_matches_type) and
      not(s.item_shape_events[4].required_field_present) and
      s.item_shape_events[2].body_matches_type)

  run PropertyWitness_P_AGENTS_SHORTENING_01 = init
    .then(attemptShortening(ShorteningChoices.nth(0)))
    .then(attemptShortening(ShorteningChoices.nth(1)))
    .then(attemptShortening(ShorteningChoices.nth(2)))
    .then(attemptShortening(ShorteningChoices.nth(3)))
    .expect(P_AGENTS_SHORTENING_01 and NV_P_AGENTS_SHORTENING_01 and
      s.shortening_events[0].shortening_label_permitted and
      not(s.shortening_events[1].shortening_label_permitted) and
      not(s.shortening_events[2].depends_on_provisional_field) and
      not(s.shortening_events[3].depends_on_provisional_field) and
      not(s.shortening_events[2].item_dropped_for_provisional_cut) and
      s.shortening_events[2].shortened_item_readable and
      s.shortening_events[0].shortening_label_permitted)

  run PropertyWitness_P_AGENTS_SESSION_RIGHTS_01 = init
    .then(attemptSessionRights(SessionRightsChoices.nth(0)))
    .then(attemptSessionRights(SessionRightsChoices.nth(1)))
    .then(attemptSessionRights(SessionRightsChoices.nth(2)))
    .then(attemptSessionRights(SessionRightsChoices.nth(3)))
    .then(attemptSessionRights(SessionRightsChoices.nth(4)))
    .expect(P_AGENTS_SESSION_RIGHTS_01 and NV_P_AGENTS_SESSION_RIGHTS_01 and
      s.session_rights_events[0].mark_member_as_agent_permitted and
      s.session_rights_events[0].offer_commands_permitted and
      s.session_rights_events[0].author_shown and
      not(s.session_rights_events[1].granted_on_rights_strength) and
      not(s.session_rights_events[2].denied_on_rights_strength) and
      not(s.session_rights_events[2].granted_on_session_item_strength) and
      not(s.session_rights_events[2].mark_member_as_agent_permitted) and
      not(s.session_rights_events[3].author_shown) and
      s.session_rights_events[0].mark_member_as_agent_permitted)

  run PropertyWitness_P_AGENTS_VERSION_ACCEPT_01 = init
    .then(attemptVersionAccept(VersionAcceptChoices.nth(0)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(1)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(2)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(3)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(4)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(5)))
    .then(attemptVersionAccept(VersionAcceptChoices.nth(6)))
    .expect(P_AGENTS_VERSION_ACCEPT_01 and NV_P_AGENTS_VERSION_ACCEPT_01 and
      s.version_accept_events[0].effective_target_version == 2 and
      s.version_accept_events[0].version_accepted and
      s.version_accept_events[0].item_changed and
      s.version_accept_events[1].effective_target_version == 0 and
      s.version_accept_events[1].version_accepted and
      not(s.version_accept_events[2].version_accepted) and
      not(s.version_accept_events[2].item_changed) and
      not(s.version_accept_events[3].version_accepted) and
      not(s.version_accept_events[4].version_accepted) and
      not(s.version_accept_events[4].item_changed) and
      not(s.version_accept_events[5].version_accepted) and
      not(s.version_accept_events[6].version_accepted) and
      s.version_accept_events[1].version_accepted)

  run PropertyWitness_P_AGENTS_CURRENT_VERSION_01 = init
    .then(attemptCurrentVersion(CurrentVersionChoices.nth(0)))
    .then(attemptCurrentVersion(CurrentVersionChoices.nth(1)))
    .then(attemptCurrentVersion(CurrentVersionChoices.nth(2)))
    .then(attemptCurrentVersion(CurrentVersionChoices.nth(3)))
    .then(attemptCurrentVersion(CurrentVersionChoices.nth(4)))
    .expect(P_AGENTS_CURRENT_VERSION_01 and NV_P_AGENTS_CURRENT_VERSION_01 and
      s.current_version_events[0].first_event_effective_v == 2 and
      s.current_version_events[0].current_version_v == 2 and
      s.current_version_events[1].first_event_effective_v == 0 and
      s.current_version_events[1].current_version_v == 1 and
      s.current_version_events[2].first_event_effective_v == 1 and
      s.current_version_events[2].current_version_v == 4 and
      s.current_version_events[3].current_version_v == 3 and
      s.current_version_events[4].first_event_effective_v == 0 and
      s.current_version_events[4].current_version_v == 0 and
      s.current_version_events[1].current_version_v == 1)

  run PropertyWitness_P_AGENTS_ORPHAN_VERSION_01 = init
    .then(attemptOrphanVersion(OrphanVersionChoices.nth(0)))
    .then(attemptOrphanVersion(OrphanVersionChoices.nth(1)))
    .then(attemptOrphanVersion(OrphanVersionChoices.nth(2)))
    .then(attemptOrphanVersion(OrphanVersionChoices.nth(3)))
    .then(attemptOrphanVersion(OrphanVersionChoices.nth(4)))
    .expect(P_AGENTS_ORPHAN_VERSION_01 and NV_P_AGENTS_ORPHAN_VERSION_01 and
      s.orphan_version_events[0].is_agent_item_version and
      s.orphan_version_events[0].kept_as_orphan and
      not(s.orphan_version_events[0].dropped_because_target_missing) and
      s.orphan_version_events[0].applied_when_target_arrives and
      s.orphan_version_events[1].kept_as_orphan and
      not(s.orphan_version_events[1].applied_when_target_arrives) and
      not(s.orphan_version_events[2].kept_as_orphan) and
      not(s.orphan_version_events[3].is_agent_item_version) and
      not(s.orphan_version_events[4].kept_as_orphan) and
      s.orphan_version_events[0].kept_as_orphan)

  run PropertyWitness_P_AGENTS_VERSION_AUTHOR_01 = init
    .then(attemptVersionAuthor(VersionAuthorChoices.nth(0)))
    .then(attemptVersionAuthor(VersionAuthorChoices.nth(1)))
    .then(attemptVersionAuthor(VersionAuthorChoices.nth(2)))
    .then(attemptVersionAuthor(VersionAuthorChoices.nth(3)))
    .then(attemptVersionAuthor(VersionAuthorChoices.nth(4)))
    .expect(P_AGENTS_VERSION_AUTHOR_01 and NV_P_AGENTS_VERSION_AUTHOR_01 and
      s.version_author_events[0].row_author == "a" and
      s.version_author_events[0].version_applies_to_row and
      s.version_author_events[1].row_author == "a" and
      not(s.version_author_events[1].version_applies_to_row) and
      s.version_author_events[2].version_applies_to_row and
      not(s.version_author_events[3].version_applies_to_row) and
      s.version_author_events[4].row_author == "b" and
      s.version_author_events[4].version_applies_to_row and
      s.version_author_events[0].version_applies_to_row)

  run PropertyWitness_P_AGENTS_REQUEST_ACTION_01 = init
    .then(attemptRequestAction(RequestActionChoices.nth(0)))
    .then(attemptRequestAction(RequestActionChoices.nth(1)))
    .then(attemptRequestAction(RequestActionChoices.nth(2)))
    .then(attemptRequestAction(RequestActionChoices.nth(3)))
    .then(attemptRequestAction(RequestActionChoices.nth(4)))
    .expect(P_AGENTS_REQUEST_ACTION_01 and NV_P_AGENTS_REQUEST_ACTION_01 and
      s.request_action_events[0].request_readable and
      s.request_action_events[0].refusal_reason == "none" and
      s.request_action_events[1].request_readable and
      s.request_action_events[1].refusal_reason == "not_supported" and
      s.request_action_events[2].request_readable and
      s.request_action_events[2].refusal_reason == "invalid" and
      not(s.request_action_events[3].request_readable) and
      s.request_action_events[3].refusal_reason == "invalid" and
      s.request_action_events[3].settled and
      s.request_action_events[1].request_readable)

  run PropertyWitness_P_AGENTS_SETTLE_01 = init
    .then(attemptSettle(SettleChoices.nth(0)))
    .then(attemptSettle(SettleChoices.nth(1)))
    .then(attemptSettle(SettleChoices.nth(2)))
    .then(attemptSettle(SettleChoices.nth(3)))
    .then(attemptSettle(SettleChoices.nth(4)))
    .then(attemptSettle(SettleChoices.nth(5)))
    .expect(P_AGENTS_SETTLE_01 and NV_P_AGENTS_SETTLE_01 and
      s.settle_events[0].request_settled and
      s.settle_events[0].settled_count == 1 and
      s.settle_events[1].request_settled and
      s.settle_events[1].settled_count == 3 and
      not(s.settle_events[2].request_settled) and
      not(s.settle_events[2].settled_by_non_agent_event) and
      s.settle_events[2].settled_count == 0 and
      not(s.settle_events[3].request_settled) and
      not(s.settle_events[4].request_settled) and
      not(s.settle_events[5].request_settled) and
      s.settle_events[1].request_settled)

  run PropertyWitness_P_AGENTS_TOLERANT_READING_01 = init
    .then(attemptTolerantReading(TolerantReadingChoices.nth(0)))
    .then(attemptTolerantReading(TolerantReadingChoices.nth(1)))
    .then(attemptTolerantReading(TolerantReadingChoices.nth(2)))
    .then(attemptTolerantReading(TolerantReadingChoices.nth(3)))
    .then(attemptTolerantReading(TolerantReadingChoices.nth(4)))
    .then(attemptTolerantReading(TolerantReadingChoices.nth(5)))
    .expect(P_AGENTS_TOLERANT_READING_01 and NV_P_AGENTS_TOLERANT_READING_01 and
      s.tolerant_reading_events[0].unknown_reason_accepted and
      s.tolerant_reading_events[0].notice_content_shown and
      not(s.tolerant_reading_events[1].notice_content_shown) and
      s.tolerant_reading_events[2].unknown_body_members_ignored and
      not(s.tolerant_reading_events[3].app_payload_rejected) and
      s.tolerant_reading_events[3].payload_delivered_to_app and
      not(s.tolerant_reading_events[4].app_payload_rejected) and
      s.tolerant_reading_events[4].payload_delivered_to_app and
      not(s.tolerant_reading_events[5].app_payload_rejected) and
      s.tolerant_reading_events[3].payload_delivered_to_app)

  run PropertyWitness_P_AGENTS_APPROVAL_STABILITY_01 = init
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(0)))
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(1)))
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(2)))
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(3)))
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(4)))
    .then(attemptApprovalStability(ApprovalStabilityChoices.nth(5)))
    .expect(P_AGENTS_APPROVAL_STABILITY_01 and
      NV_P_AGENTS_APPROVAL_STABILITY_01 and
      s.approval_stability_events[0].same_approval_continued and
      not(s.approval_stability_events[0].changed_while_waiting) and
      not(s.approval_stability_events[0].new_approval_item_created) and
      not(s.approval_stability_events[1].same_approval_continued) and
      not(s.approval_stability_events[2].same_approval_continued) and
      not(s.approval_stability_events[3].same_approval_continued) and
      not(s.approval_stability_events[4].same_approval_continued) and
      s.approval_stability_events[4].new_approval_item_created and
      not(s.approval_stability_events[5].same_approval_continued) and
      s.approval_stability_events[4].new_approval_item_created)

  run PropertyWitness_P_AGENTS_OTHER_AGENT_01 = init
    .then(attemptOtherAgent(OtherAgentChoices.nth(0)))
    .then(attemptOtherAgent(OtherAgentChoices.nth(1)))
    .then(attemptOtherAgent(OtherAgentChoices.nth(2)))
    .then(attemptOtherAgent(OtherAgentChoices.nth(3)))
    .expect(P_AGENTS_OTHER_AGENT_01 and NV_P_AGENTS_OTHER_AGENT_01 and
      s.other_agent_events[0].request_refused and
      s.other_agent_events[0].refusal_reason == "not_allowed" and
      not(s.other_agent_events[1].request_refused) and
      s.other_agent_events[1].refusal_reason == "none" and
      not(s.other_agent_events[2].request_refused) and
      not(s.other_agent_events[3].request_refused) and
      s.other_agent_events[0].request_refused)

  run PropertyWitness_P_AGENTS_SIZE_01 = init
    .then(attemptSize(SizeChoices.nth(0)))
    .then(attemptSize(SizeChoices.nth(1)))
    .then(attemptSize(SizeChoices.nth(2)))
    .then(attemptSize(SizeChoices.nth(3)))
    .then(attemptSize(SizeChoices.nth(4)))
    .then(attemptSize(SizeChoices.nth(5)))
    .expect(P_AGENTS_SIZE_01 and NV_P_AGENTS_SIZE_01 and
      s.size_events[0].event_within_limit and
      not(s.size_events[0].stand_in_permitted) and
      s.size_events[0].receiver_accepts_otherwise_valid and
      not(s.size_events[1].event_within_limit) and
      s.size_events[1].stand_in_permitted and
      s.size_events[1].receiver_accepts_otherwise_valid and
      not(s.size_events[1].receiver_rejected_for_size) and
      not(s.size_events[2].stand_in_permitted) and
      not(s.size_events[3].stand_in_permitted) and
      s.size_events[3].receiver_accepts_otherwise_valid and
      s.size_events[4].event_within_limit and
      not(s.size_events[5].receiver_accepts_otherwise_valid) and
      s.size_events[1].stand_in_permitted)
}
