# Independent review packet — features/agents-in-chats.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 70; out-of-scope: 31, tested: 8, verified: 31.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L442-L442/1` | SHOULD | Since every version carries the whole item, a client SHOULD show such an item from its versions: (`features/agents-in-chats.md` L442-L442) | out-of-scope (Client display recommendation for items starting before join.) |  |  |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L446-L447/2` | MUST NOT | So a client MUST NOT let one author's versions change or replace another's: a row is built from one author's versions alone. (`features/agents-in-chats.md` L446-L447) | verified | P-AGENTS-VERSION-AUTHOR-01 |  |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L448-L449/3` | SHOULD | - A client SHOULD show one row, built from the **first** readable edit naming the target that its author has not deleted, in the order this client received them (not by `created_at`, which the sender chooses), then by event id. (`features/agents-in-chats.md` L448-L449) | out-of-scope (Client row-assembly display/order rule for items starting before join.) |  |  |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L450-L451/4` | MAY | A client MAY instead show each author's versions as a row of its own, built the same way. (`features/agents-in-chats.md` L450-L451) | out-of-scope (Client alternative display option for row assembly.) |  |  |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L453-L454/5` | SHOULD | - A client SHOULD say that the item started before the viewer could see it, and MAY show the row's author, so the reader can tell who sent it. (`features/agents-in-chats.md` L453-L454) | out-of-scope (Client display message/author option for pre-join items.) |  |  |
| `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L453-L454/5.2` | MAY | - A client SHOULD say that the item started before the viewer could see it, and MAY show the row's author, so the reader can tell who sent it. (`features/agents-in-chats.md` L453-L454) | out-of-scope (Client display message/author option for pre-join items.) |  |  |
| `features/agents-in-chats.md#a-version-that-arrives-before-its-item@L433-L435/1` | MUST | A client MUST keep such an edit whose target it has not received, and apply it when the target arrives, for as long as it keeps app events under the group's retention. (`features/agents-in-chats.md` L433-L435) | verified | P-AGENTS-ORPHAN-VERSION-01 |  |
| `features/agents-in-chats.md#a-version-that-arrives-before-its-item@L435-L435/2` | MUST NOT | It MUST NOT drop it merely because its target is missing. (`features/agents-in-chats.md` L435-L435) | verified | P-AGENTS-ORPHAN-VERSION-01 |  |
| `features/agents-in-chats.md#accepting-a-version@L405-L405/2` | DECLARATIVE | *E*'s `v` is greater than *F*'s `v`, counted as `0` when *F* is unreadable. (`features/agents-in-chats.md` L405-L405) | verified | P-AGENTS-VERSION-ACCEPT-01 |  |
| `features/agents-in-chats.md#accepting-a-version@L408-L408/1` | MUST NOT | A kind `1009` that names a kind `1201` and fails any of these MUST NOT change the item. (`features/agents-in-chats.md` L408-L408) | verified | P-AGENTS-VERSION-ACCEPT-01 |  |
| `features/agents-in-chats.md#attention@L617-L619/1` | SHOULD | Until the attention contract is adopted, a client SHOULD alert for a version that needs a person and for nothing else of kinds `1201` and `1202`, keyed by the item's first event so that a later version replaces an earlier alert, and SHOULD NOT alert for the other cases above. (`features/agents-in-chats.md` L617-L619) | out-of-scope (Client alerting/notification policy for agent items.) |  |  |
| `features/agents-in-chats.md#attention@L617-L619/1.2` | SHOULD NOT | Until the attention contract is adopted, a client SHOULD alert for a version that needs a person and for nothing else of kinds `1201` and `1202`, keyed by the item's first event so that a later version replaces an earlier alert, and SHOULD NOT alert for the other cases above. (`features/agents-in-chats.md` L617-L619) | out-of-scope (Client alerting/notification policy for agent items.) |  |  |
| `features/agents-in-chats.md#common-rules@L83-L84/2` | DECLARATIVE | Elements after the second are ignored, except where this document (`native`, `left_out`, `cut`) or NIP-22 ([Extension](#extension-items-in-subagent-threads)) gives them a meaning. (`features/agents-in-chats.md` L83-L84) | verified | P-AGENT-TAG-01 |  |
| `features/agents-in-chats.md#common-rules@L86-L88/3` | DECLARATIVE | On kinds `1201`, `1202` and an item's `1009`, a repeated single tag that decides readability ([items](#when-an-item-is-readable), [requests](#tags-1)) makes the event unreadable; a repeated optional one (`native`, `left_out`, `subagent`) is ignored, both copies. (`features/agents-in-chats.md` L86-L88) | verified | P-AGENTS-TAG-CARDINALITY-01 |  |
| `features/agents-in-chats.md#common-rules@L88-L89/4` | DECLARATIVE | On kind `9`, a repeated `turn` or `phase` is ignored and the message is still an ordinary chat message. (`features/agents-in-chats.md` L88-L89) | verified | P-AGENT-TAG-01 |  |
| `features/agents-in-chats.md#common-rules@L95-L95/5` | DECLARATIVE | Any other spelling is invalid, so one number has one spelling. (`features/agents-in-chats.md` L95-L95) | tested |  | obligation-features_agents-in-chats_md-common-rules-L95-L95_5-1, obligation-features_agents-in-chats_md-common-rules-L95-L95_5-2, obligation-features_agents-in-chats_md-common-rules-L95-L95_5-3, obligation-features_agents-in-chats_md-common-rules-L95-L95_5-4, obligation-features_agents-in-chats_md-common-rules-L95-L95_5-5 |
| `features/agents-in-chats.md#common-rules@L96-L97/1` | MUST NOT | A JSON object in it MUST NOT repeat a member name; a reader that finds one MAY treat the value as invalid. (`features/agents-in-chats.md` L96-L97) | tested |  | obligation-features_agents-in-chats_md-common-rules-L96-L97_1-1, obligation-features_agents-in-chats_md-common-rules-L96-L97_1-2 |
| `features/agents-in-chats.md#common-rules@L96-L97/1.2` | MAY | A JSON object in it MUST NOT repeat a member name; a reader that finds one MAY treat the value as invalid. (`features/agents-in-chats.md` L96-L97) | tested |  | obligation-features_agents-in-chats_md-common-rules-L96-L97_1_2-1 |
| `features/agents-in-chats.md#identity-and-ordering-numbers@L165-L168/1` | MAY | - **`item_id` is the harness's id, not the item's identity.** Two items MAY carry the same `item_id`: an agent that can no longer edit an item (its first event expired under the group's [retention](../app-components/message-retention-v1.md)) sends the next version as a new kind `1201` event, which is a new item from then on, with its version going on rising. (`features/agents-in-chats.md` L165-L168) | verified | P-AGENTS-ITEM-IDENTITY-01 |  |
| `features/agents-in-chats.md#identity-and-ordering-numbers@L168-L168/2` | MUST NOT | A client MUST NOT merge items by `item_id`. (`features/agents-in-chats.md` L168-L168) | verified | P-AGENTS-ITEM-IDENTITY-01 |  |
| `features/agents-in-chats.md#item-types-and-their-fields@L182-L182/1` | MUST | A member that is absent has no value; a sender MUST leave it out rather than write `null`. (`features/agents-in-chats.md` L182-L182) | tested |  | obligation-features_agents-in-chats_md-item-types-and-their-fields-L182-L182_1-1, obligation-features_agents-in-chats_md-item-types-and-their-fields-L182-L182_1-2 |
| `features/agents-in-chats.md#item-types-and-their-fields@L182-L184/2` | SHOULD | A reader SHOULD treat `null` as absent (the reference agent's own reader does for single values, and rejects `null` for a list). (`features/agents-in-chats.md` L182-L184) | tested |  | obligation-features_agents-in-chats_md-item-types-and-their-fields-L182-L184_2-1, obligation-features_agents-in-chats_md-item-types-and-their-fields-L182-L184_2-2 |
| `features/agents-in-chats.md#item-types-and-their-fields@L205-L205/3` | DECLARATIVE | A field marked "yes" is required. (`features/agents-in-chats.md` L205-L205) | verified | P-AGENTS-ITEM-SHAPE-01 |  |
| `features/agents-in-chats.md#message@L225-L226/1` | SHOULD NOT | An agent SHOULD NOT send a kind `1201` of type `message`; a client that receives one shows its `content`. (`features/agents-in-chats.md` L225-L226) | out-of-scope (Sender recommendation and receiver display behavior for message-type items.) |  |  |
| `features/agents-in-chats.md#native-left-out-and-cut@L328-L329/1` | MAY | A client MAY show it for a harness it knows and MUST NOT require it. (`features/agents-in-chats.md` L328-L329) | out-of-scope (Optional harness-specific display rule.) |  |  |
| `features/agents-in-chats.md#native-left-out-and-cut@L328-L329/1.2` | MUST NOT | A client MAY show it for a harness it knows and MUST NOT require it. (`features/agents-in-chats.md` L328-L329) | out-of-scope (Optional harness-specific display rule.) |  |  |
| `features/agents-in-chats.md#native-left-out-and-cut@L338-L338/2` | MAY | A client MAY say that an item was shortened; it MUST NOT depend on these. (`features/agents-in-chats.md` L338-L338) | out-of-scope (Client display option for shortened items.) |  |  |
| `features/agents-in-chats.md#native-left-out-and-cut@L338-L338/2.2` | MUST NOT | A client MAY say that an item was shortened; it MUST NOT depend on these. (`features/agents-in-chats.md` L338-L338) | verified | P-AGENTS-SHORTENING-01 |  |
| `features/agents-in-chats.md#question@L274-L274/1` | MUST | Ids in one item MUST differ \| (`features/agents-in-chats.md` L274-L274) | verified | P-AGENTS-ITEM-SHAPE-01 |  |
| `features/agents-in-chats.md#question@L285-L286/2` | SHOULD NOT | A client SHOULD NOT offer to answer a secret question in a chat of more than two members, and says to answer it at the agent instead. (`features/agents-in-chats.md` L285-L286) | out-of-scope (Client UI recommendation about answering secret questions in large groups.) |  |  |
| `features/agents-in-chats.md#rules-the-agent-applies@L584-L585/1` | MUST | - **A waiting approval keeps what an answer agrees to.** A later version of an approval that is still `waiting` MUST keep its `subject` and its choices' ids and effects; a different action is a new approval item. (`features/agents-in-chats.md` L584-L585) | verified | P-AGENTS-APPROVAL-STABILITY-01 |  |
| `features/agents-in-chats.md#rules-the-agent-applies@L594-L595/2` | DECLARATIVE | - **A request from another agent** (a member that has sent a session item) is refused as `not_allowed` unless the owner listed that agent. (`features/agents-in-chats.md` L594-L595) | verified | P-AGENTS-OTHER-AGENT-01 |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L747-L747/1` | MUST NOT | A client MUST NOT grant or deny anything on its strength. (`features/agents-in-chats.md` L747-L747) | verified | P-AGENTS-SESSION-RIGHTS-01 |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L755-L756/2` | SHOULD | A client SHOULD show an item's author as it shows a message's, MAY mark a member that sent a session item as an agent, and MUST NOT grant or deny anything on the strength of a session item. (`features/agents-in-chats.md` L755-L756) | out-of-scope (Client display/marking option for agent session items.) |  |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L755-L756/2.2` | MAY | A client SHOULD show an item's author as it shows a message's, MAY mark a member that sent a session item as an agent, and MUST NOT grant or deny anything on the strength of a session item. (`features/agents-in-chats.md` L755-L756) | out-of-scope (Client display/marking option for agent session items.) |  |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L755-L756/2.3` | MUST NOT | A client SHOULD show an item's author as it shows a message's, MAY mark a member that sent a session item as an agent, and MUST NOT grant or deny anything on the strength of a session item. (`features/agents-in-chats.md` L755-L756) | verified | P-AGENTS-SESSION-RIGHTS-01 |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L760-L762/3` | SHOULD NOT | A client SHOULD NOT offer to answer one in a chat of more than two members, and says to answer at the agent instead; the agent refuses such an answer whatever the client does. (`features/agents-in-chats.md` L760-L762) | out-of-scope (Client UI recommendation about answering secret questions in large groups.) |  |  |
| `features/agents-in-chats.md#security-and-privacy-considerations@L772-L773/4` | MAY | This is accepted, since it needs a hostile member already in the chat; a client MAY show the row's author. (`features/agents-in-chats.md` L772-L773) | out-of-scope (Optional display of an item's author.) |  |  |
| `features/agents-in-chats.md#states@L158-L159/1` | MAY | A closed item MAY be opened again by a later version, as a subagent's `task` item is for each of its turns. (`features/agents-in-chats.md` L158-L159) | verified | P-AGENTS-ITEM-IDENTITY-01 |  |
| `features/agents-in-chats.md#tags-2@L512-L514/1` | DECLARATIVE | An `action` this document does not define is readable and refused as `not_supported`; a known action whose fields are missing or of the wrong types is refused as `invalid`. (`features/agents-in-chats.md` L512-L514) | verified | P-AGENTS-REQUEST-ACTION-01 |  |
| `features/agents-in-chats.md#tags@L132-L133/1` | MUST NOT | A kind `1201` event MUST NOT carry an `e` tag except as the NIP-22 parent of an item in a subagent's thread, beside its `E` tag ([Extension](#extension-items-in-subagent-threads)). (`features/agents-in-chats.md` L132-L133) | tested |  | obligation-features_agents-in-chats_md-tags-L132-L133_1-1, obligation-features_agents-in-chats_md-tags-L132-L133_1-2 |
| `features/agents-in-chats.md#tags@L133-L134/2` | MUST NOT | A sender MUST NOT send such an event. (`features/agents-in-chats.md` L133-L134) | verified | P-AGENTS-E-TAG-01 |  |
| `features/agents-in-chats.md#tags@L134-L135/3` | MUST NOT | A receiver MUST NOT read such an `e` as a thread parent, a reply or an edit target, and otherwise reads the item as usual. (`features/agents-in-chats.md` L134-L135) | verified | P-AGENTS-E-TAG-01 |  |
| `features/agents-in-chats.md#terms@L59-L59/1` | MUST | The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are as in RFC 2119. (`features/agents-in-chats.md` L59-L59) | out-of-scope (RFC 2119 keyword-convention definition sentence.) |  |  |
| `features/agents-in-chats.md#terms@L59-L59/1.2` | MUST NOT | The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are as in RFC 2119. (`features/agents-in-chats.md` L59-L59) | out-of-scope (RFC 2119 keyword-convention definition sentence.) |  |  |
| `features/agents-in-chats.md#terms@L59-L59/1.3` | SHOULD | The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are as in RFC 2119. (`features/agents-in-chats.md` L59-L59) | out-of-scope (RFC 2119 keyword-convention definition sentence.) |  |  |
| `features/agents-in-chats.md#terms@L59-L59/1.4` | SHOULD NOT | The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are as in RFC 2119. (`features/agents-in-chats.md` L59-L59) | out-of-scope (RFC 2119 keyword-convention definition sentence.) |  |  |
| `features/agents-in-chats.md#terms@L59-L59/1.5` | MAY | The key words MUST, MUST NOT, SHOULD, SHOULD NOT and MAY are as in RFC 2119. (`features/agents-in-chats.md` L59-L59) | out-of-scope (RFC 2119 keyword-convention definition sentence.) |  |  |
| `features/agents-in-chats.md#the-agent-s-reply@L553-L553/1` | MUST NOT | A client MUST NOT treat a request as settled by anything else. (`features/agents-in-chats.md` L553-L553) | verified | P-AGENTS-SETTLE-01 |  |
| `features/agents-in-chats.md#the-agent-s-reply@L553-L553/2` | MAY | One event MAY settle several requests. (`features/agents-in-chats.md` L553-L553) | verified | P-AGENTS-SETTLE-01 |  |
| `features/agents-in-chats.md#the-agent-s-reply@L572-L572/3` | MUST | A reader MUST accept a reason it does not know and show the notice's `content`. (`features/agents-in-chats.md` L572-L572) | verified | P-AGENTS-TOLERANT-READING-01 |  |
| `features/agents-in-chats.md#the-current-version@L413-L414/3` | DECLARATIVE | The **current version** of an item is its accepted version with the highest `v`; the first event is a version too, at `v` 0 when it is unreadable. (`features/agents-in-chats.md` L413-L414) | verified | P-AGENTS-CURRENT-VERSION-01 |  |
| `features/agents-in-chats.md#the-current-version@L423-L424/1` | MUST NOT | - MUST NOT mark the item as edited, and SHOULD NOT offer an edit history for it: its versions are its states, not corrections; (`features/agents-in-chats.md` L423-L424) | out-of-scope (Client display rule that item versions are not edits/history.) |  |  |
| `features/agents-in-chats.md#the-current-version@L423-L424/1.2` | SHOULD NOT | - MUST NOT mark the item as edited, and SHOULD NOT offer an edit history for it: its versions are its states, not corrections; (`features/agents-in-chats.md` L423-L424) | out-of-scope (Client display rule that item versions are not edits/history.) |  |  |
| `features/agents-in-chats.md#the-current-version@L425-L426/2` | MUST NOT | - MUST NOT treat a version as new conversation activity, an unread message or a chat-list preview, except as [Attention](#attention) allows; (`features/agents-in-chats.md` L425-L426) | out-of-scope (Client unread/activity/preview display rule for item versions.) |  |  |
| `features/agents-in-chats.md#the-session-item@L371-L372/1` | MUST NOT | `rights` is the agent's statement of what it will enforce, for display: a client MUST NOT grant or deny anything on its strength ([Security](#security-and-privacy-considerations)). (`features/agents-in-chats.md` L371-L372) | verified | P-AGENTS-SESSION-RIGHTS-01 |  |
| `features/agents-in-chats.md#the-session-item@L372-L373/2` | MAY | A client MAY use it to grey out what the viewer may not do, and to show whom an approval waits for. (`features/agents-in-chats.md` L372-L373) | out-of-scope (Optional UI greying-out/approval display.) |  |  |
| `features/agents-in-chats.md#the-session-item@L383-L384/3` | MAY | A `set`, `own` or `new_session` request MAY name it. (`features/agents-in-chats.md` L383-L384) | tested |  | obligation-features_agents-in-chats_md-the-session-item-L383-L384_3-1, obligation-features_agents-in-chats_md-the-session-item-L383-L384_3-2, obligation-features_agents-in-chats_md-the-session-item-L383-L384_3-3, obligation-features_agents-in-chats_md-the-session-item-L383-L384_3-4 |
| `features/agents-in-chats.md#the-session-item@L385-L386/4` | MAY | - **An agent is a member that has sent a session item.** A client MAY mark such a member as an agent and offer its commands. (`features/agents-in-chats.md` L385-L386) | verified | P-AGENTS-SESSION-RIGHTS-01 |  |
| `features/agents-in-chats.md#the-size-limit@L628-L628/1` | MUST NOT | - A sender MUST NOT send a larger one. (`features/agents-in-chats.md` L628-L628) | tested |  | obligation-features_agents-in-chats_md-the-size-limit-L628-L628_1-1, obligation-features_agents-in-chats_md-the-size-limit-L628-L628_1-2, obligation-features_agents-in-chats_md-the-size-limit-L628-L628_1-3 |
| `features/agents-in-chats.md#the-size-limit@L630-L631/2` | MAY | Only after those two steps it MAY cut further (provisional; [native, left_out and cut](#native-left_out-and-cut)). (`features/agents-in-chats.md` L630-L631) | out-of-scope (Sender procedure permission for further cutting after size steps.) |  |  |
| `features/agents-in-chats.md#the-size-limit@L631-L633/3` | MAY | When what cannot be cut (ids, names, hints, the values an answer names) is over the limit alone, it MAY send a stand-in: a `notice` of kind `warning` with the reason `too_large`, keeping the item's ids, state, version, target and `settles`. (`features/agents-in-chats.md` L631-L633) | verified | P-AGENTS-SIZE-01 |  |
| `features/agents-in-chats.md#the-size-limit@L635-L635/5` | DECLARATIVE | - A receiver does not reject an otherwise valid event for its size. (`features/agents-in-chats.md` L635-L635) | verified | P-AGENTS-SIZE-01 |  |
| `features/agents-in-chats.md#the-size-limit@L635-L636/4` | MAY | It accepts a larger one and MAY decline to show it. (`features/agents-in-chats.md` L635-L636) | out-of-scope (Client display acceptance option for larger items.) |  |  |
| `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L648-L648/4` | DECLARATIVE | Unknown members of a body are ignored \| The same as above \| (`features/agents-in-chats.md` L648-L648) | verified | P-AGENTS-TOLERANT-READING-01 |  |
| `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L651-L651/1` | SHOULD NOT | \| A request (kind `1202`) \| No row; settles from the agent's reply \| As an unknown kind; SHOULD NOT show it as chat \| (`features/agents-in-chats.md` L651-L651) | out-of-scope (Client display rule for request events.) |  |  |
| `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L655-L656/2` | MUST NOT | A client MUST NOT reject an app payload for any of these: they are ordinary app events, delivered to the application layer, which decides what to show. (`features/agents-in-chats.md` L655-L656) | verified | P-AGENTS-TOLERANT-READING-01 |  |
| `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L660-L663/3` | MUST | A later version of this feature that changes what a tag means MUST take new kind numbers rather than reuse these, as [layout.md](../layout.md#features) requires an explicit versioning hook; adding a tag, an item type, a body member, a reason or an action is compatible and needs none. (`features/agents-in-chats.md` L660-L663) | out-of-scope (Future-version compatibility/versioning rule for tag meanings.) |  |  |
| `features/agents-in-chats.md#where-an-item-sits@L467-L468/1` | SHOULD | Where the chat's order would place rows by `created_at`, clients SHOULD order items of the same second by their first event's `seq`, then by event id. (`features/agents-in-chats.md` L467-L468) | out-of-scope (Client display ordering rule for same-second items.) |  |  |
| `features/agents-in-chats.md#where-an-item-sits@L471-L472/2` | SHOULD | A client without a thread view SHOULD show, above an item with a `started_by` tag, the chat message it names, as it shows a reply's target. (`features/agents-in-chats.md` L471-L472) | out-of-scope (Client thread-view display recommendation.) |  |  |

## Properties and cited sentences side by side

### P-AGENT-TAG-01 — Kind 9 commentary keys on a single phase tag; repeated turn or phase tags are ignored

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents.qnt`; property module: `properties/agents_properties.qnt`; predicate: `P_AGENT_TAG_01`.
- Formal statement: A kind 9 message is commentary exactly when it has one phase tag whose second element is commentary, whatever its turn tags and whatever follows the second element; a repeated phase tag is ignored (ordinary message); a repeated turn tag is ignored (no turn) and does not change the phase reading.
- Expected falsification / finding: A repeated phase tag reads as commentary, or a repeated turn tag changes the phase reading.
- Bounds/abstraction: `{"constants":{"tagCases":12},"soundness_note":"Bounded generated tag shapes covering repetition and extra elements."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#common-rules@L83-L84/2` (features/agents-in-chats.md L83-L84, disposition `verified`, status `normative`): "Elements after the second are ignored, except where this document (`native`, `left_out`, `cut`) or NIP-22 ([Extension](#extension-items-in-subagent-threads)) gives them a meaning."
  - `features/agents-in-chats.md#common-rules@L88-L89/4` (features/agents-in-chats.md L88-L89, disposition `verified`, status `normative`): "On kind `9`, a repeated `turn` or `phase` is ignored and the message is still an ordinary chat message."

### P-AGENTS-APPROVAL-STABILITY-01 — Waiting approval keeps subject, choice ids and effects

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_APPROVAL_STABILITY_01`.
- Formal statement: A later version of a still-waiting approval MUST keep its subject and its choices' ids and effects; a different action is a new approval item (agents-in-chats.md L584-L585/1).
- Expected falsification / finding: A still-waiting approval changes subject, choice ids or effects and continues as the same approval, or a different action is not a new approval item.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#rules-the-agent-applies@L584-L585/1` (features/agents-in-chats.md L584-L585, disposition `verified`, status `normative`): "- **A waiting approval keeps what an answer agrees to.** A later version of an approval that is still `waiting` MUST keep its `subject` and its choices' ids and effects; a different action is a new approval item."

### P-AGENTS-CURRENT-VERSION-01 — Current item version is highest accepted v with unreadable first event at zero

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_CURRENT_VERSION_01`.
- Formal statement: The current version of an item is its accepted version with the highest v; the first event is a version at v 0 when it is unreadable (agents-in-chats.md L413-L414/3).
- Expected falsification / finding: The current version is not the highest accepted v or an unreadable first event is treated as having a nonzero version.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#the-current-version@L413-L414/3` (features/agents-in-chats.md L413-L414, disposition `verified`, status `normative`): "The **current version** of an item is its accepted version with the highest `v`; the first event is a version too, at `v` 0 when it is unreadable."

### P-AGENTS-E-TAG-01 — Kind 1201 e-tag prohibition and receiver handling

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_E_TAG_01`.
- Formal statement: A kind 1201 event MUST NOT carry an e tag except as the NIP-22 parent beside an E tag and a sender MUST NOT send such an event; a receiver MUST NOT read such an e as a thread parent, a reply or an edit target and reads the item as usual (agents-in-chats.md L133-L134/2, L134-L135/3).
- Expected falsification / finding: A disallowed e-tag is sent, or a receiver reads such an e as a thread parent, reply or edit target instead of reading the item as usual.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#tags@L133-L134/2` (features/agents-in-chats.md L133-L134, disposition `verified`, status `normative`): "A sender MUST NOT send such an event."
  - `features/agents-in-chats.md#tags@L134-L135/3` (features/agents-in-chats.md L134-L135, disposition `verified`, status `normative`): "A receiver MUST NOT read such an `e` as a thread parent, a reply or an edit target, and otherwise reads the item as usual."

### P-AGENTS-ITEM-IDENTITY-01 — Agent item identity, reopen states and item_id non-merging

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_ITEM_IDENTITY_01`.
- Formal statement: A closed item MAY reopen by a later version; item_id is the harness id and not identity, duplicate item_ids are permitted and an expired first event resends as a new kind 1201 with rising version; a client MUST NOT merge items by item_id (agents-in-chats.md L158-L159/1, L165-L168/1, L168-L168/2).
- Expected falsification / finding: A closed item cannot reopen, an expired-item resend is not treated as a new item, or items are merged by item_id.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#identity-and-ordering-numbers@L165-L168/1` (features/agents-in-chats.md L165-L168, disposition `verified`, status `normative`): "- **`item_id` is the harness's id, not the item's identity.** Two items MAY carry the same `item_id`: an agent that can no longer edit an item (its first event expired under the group's [retention](../app-components/message-retention-v1.md)) sends the next version as a new kind `1201` event, which is a new item from then on, with its version going on rising."
  - `features/agents-in-chats.md#identity-and-ordering-numbers@L168-L168/2` (features/agents-in-chats.md L168-L168, disposition `verified`, status `normative`): "A client MUST NOT merge items by `item_id`."
  - `features/agents-in-chats.md#states@L158-L159/1` (features/agents-in-chats.md L158-L159, disposition `verified`, status `normative`): "A closed item MAY be opened again by a later version, as a subagent's `task` item is for each of its turns."

### P-AGENTS-ITEM-SHAPE-01 — Required item fields and distinct question ids

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_ITEM_SHAPE_01`.
- Formal statement: Fields marked required in the item-type tables are required and question ids within one item MUST differ (agents-in-chats.md L205-L205/3, L274-L274/1).
- Expected falsification / finding: A missing required field is accepted or duplicate question ids within one item are accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#item-types-and-their-fields@L205-L205/3` (features/agents-in-chats.md L205-L205, disposition `verified`, status `normative`): "A field marked "yes" is required."
  - `features/agents-in-chats.md#question@L274-L274/1` (features/agents-in-chats.md L274-L274, disposition `verified`, status `normative`): "Ids in one item MUST differ \|"

### P-AGENTS-ORPHAN-VERSION-01 — Orphan item versions are kept and applied when their target arrives

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_ORPHAN_VERSION_01`.
- Formal statement: A kind 1009 whose tags without its single e tag read as a readable item is a version of an agent item; a client MUST keep it when the target is missing, apply it when the target arrives within retention, and MUST NOT drop it merely because the target is missing (agents-in-chats.md L433-L435/1, L435-L435/2).
- Expected falsification / finding: An otherwise readable edit is dropped because its target is missing or is not applied when the target arrives within retention.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#a-version-that-arrives-before-its-item@L433-L435/1` (features/agents-in-chats.md L433-L435, disposition `verified`, status `normative`): "A client MUST keep such an edit whose target it has not received, and apply it when the target arrives, for as long as it keeps app events under the group's retention."
  - `features/agents-in-chats.md#a-version-that-arrives-before-its-item@L435-L435/2` (features/agents-in-chats.md L435-L435, disposition `verified`, status `normative`): "It MUST NOT drop it merely because its target is missing."

### P-AGENTS-OTHER-AGENT-01 — Requests from another agent are refused unless the owner listed it

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_OTHER_AGENT_01`.
- Formal statement: A request from another agent (a member that has sent a session item) is refused as not_allowed unless the owner listed that agent (agents-in-chats.md L594-L595/2).
- Expected falsification / finding: A request from an unlisted agent is not refused as not_allowed, or a listed agent or human request is refused.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#rules-the-agent-applies@L594-L595/2` (features/agents-in-chats.md L594-L595, disposition `verified`, status `normative`): "- **A request from another agent** (a member that has sent a session item) is refused as `not_allowed` unless the owner listed that agent."

### P-AGENTS-REQUEST-ACTION-01 — Request readability and refusal reasons for unknown actions and invalid fields

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_REQUEST_ACTION_01`.
- Formal statement: An unknown request action is readable and refused as not_supported; a known action with missing or mistyped fields is refused as invalid; an unreadable request for the agent is still settled (agents-in-chats.md L512-L514/1).
- Expected falsification / finding: An unknown action is refused as invalid or treated as unreadable, a known action with invalid fields is accepted, or an unreadable request is not settled.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#tags-2@L512-L514/1` (features/agents-in-chats.md L512-L514, disposition `verified`, status `normative`): "An `action` this document does not define is readable and refused as `not_supported`; a known action whose fields are missing or of the wrong types is refused as `invalid`."

### P-AGENTS-SESSION-RIGHTS-01 — Session item rights and agent mark are display-only

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_SESSION_RIGHTS_01`.
- Formal statement: Session rights are display-only and a client MUST NOT grant or deny anything on the strength of rights or a session item; a member that sent a session item MAY be marked as an agent and offered commands; a client SHOULD show an item's author (agents-in-chats.md L371-L372/1, L385-L386/4, L747-L747/1, L755-L756/2.3).
- Expected falsification / finding: A client grants or denies on the strength of rights or a session item, or does not permit marking a session-item sender as an agent.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#security-and-privacy-considerations@L747-L747/1` (features/agents-in-chats.md L747-L747, disposition `verified`, status `normative`): "A client MUST NOT grant or deny anything on its strength."
  - `features/agents-in-chats.md#security-and-privacy-considerations@L755-L756/2.3` (features/agents-in-chats.md L755-L756, disposition `verified`, status `normative`): "A client SHOULD show an item's author as it shows a message's, MAY mark a member that sent a session item as an agent, and MUST NOT grant or deny anything on the strength of a session item."
  - `features/agents-in-chats.md#the-session-item@L371-L372/1` (features/agents-in-chats.md L371-L372, disposition `verified`, status `normative`): "`rights` is the agent's statement of what it will enforce, for display: a client MUST NOT grant or deny anything on its strength ([Security](#security-and-privacy-considerations))."
  - `features/agents-in-chats.md#the-session-item@L385-L386/4` (features/agents-in-chats.md L385-L386, disposition `verified`, status `normative`): "- **An agent is a member that has sent a session item.** A client MAY mark such a member as an agent and offer its commands."

### P-AGENTS-SETTLE-01 — Request settlement only by the target agent's accepted settles event

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_SETTLE_01`.
- Formal statement: A request is settled by the first accepted event naming it in settles from the agent the request was for, MUST NOT be treated as settled by anything else, and one event MAY settle several requests (agents-in-chats.md L553-L553/1, L553-L553/2).
- Expected falsification / finding: A non-agent or non-naming event settles a request, or a multi-settles event fails to settle the requests it names.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#the-agent-s-reply@L553-L553/1` (features/agents-in-chats.md L553-L553, disposition `verified`, status `normative`): "A client MUST NOT treat a request as settled by anything else."
  - `features/agents-in-chats.md#the-agent-s-reply@L553-L553/2` (features/agents-in-chats.md L553-L553, disposition `verified`, status `normative`): "One event MAY settle several requests."

### P-AGENTS-SHORTENING-01 — Provisional shortening markers are advisory only

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_SHORTENING_01`.
- Formal statement: A client MAY report that an item was shortened and MUST NOT depend on provisional left_out or cut markers (agents-in-chats.md L338-L338/2.2).
- Expected falsification / finding: A client depends on provisional cut markers, drops or hides an item because of them, or reports shortening without the marker.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#native-left-out-and-cut@L338-L338/2.2` (features/agents-in-chats.md L338-L338, disposition `verified`, status `normative`): "A client MAY say that an item was shortened; it MUST NOT depend on these."

### P-AGENTS-SIZE-01 — Agent stand-in notice for oversized items and receiver size tolerance

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_SIZE_01`.
- Formal statement: When uncuttable content exceeds the size limit, a sender MAY send a stand-in notice of kind warning with reason too_large keeping the item's ids, state, version, target and settles; a receiver does not reject an otherwise valid event for its size (agents-in-chats.md L631-L633/3, L635-L635/5).
- Expected falsification / finding: A stand-in is sent without the warning too_large shape or kept fields, or a receiver rejects an otherwise valid event for its size.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#the-size-limit@L631-L633/3` (features/agents-in-chats.md L631-L633, disposition `verified`, status `normative`): "When what cannot be cut (ids, names, hints, the values an answer names) is over the limit alone, it MAY send a stand-in: a `notice` of kind `warning` with the reason `too_large`, keeping the item's ids, state, version, target and `settles`."
  - `features/agents-in-chats.md#the-size-limit@L635-L635/5` (features/agents-in-chats.md L635-L635, disposition `verified`, status `normative`): "- A receiver does not reject an otherwise valid event for its size."

### P-AGENTS-TAG-CARDINALITY-01 — Agent tag cardinality and repeated-tag readability

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_TAG_CARDINALITY_01`.
- Formal statement: A repeated single tag that decides readability makes kind 1201, 1202 and 1009 events unreadable; repeated optional tags (native, left_out, subagent) are ignored, both copies; on kind 9 a repeated turn or phase is ignored and the message remains an ordinary chat message (agents-in-chats.md L86-L88/3).
- Expected falsification / finding: A repeated readability-deciding single tag is accepted as readable, a repeated optional tag is not ignored, or a repeated kind-9 turn or phase makes the message unreadable.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#common-rules@L86-L88/3` (features/agents-in-chats.md L86-L88, disposition `verified`, status `normative`): "On kinds `1201`, `1202` and an item's `1009`, a repeated single tag that decides readability ([items](#when-an-item-is-readable), [requests](#tags-1)) makes the event unreadable; a repeated optional one (`native`, `left_out`, `subagent`) is ignored, both copies."

### P-AGENTS-TOLERANT-READING-01 — Unknown reasons, body members and shapes are accepted without payload rejection

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_TOLERANT_READING_01`.
- Formal statement: A reader MUST accept an unknown refused reason and show the notice's content, ignores unknown body members, and MUST NOT reject an app payload for any unknown, unreadable or retired shape (agents-in-chats.md L572-L572/3, L648-L648/4, L655-L656/2).
- Expected falsification / finding: An unknown reason is rejected or its content hidden, an unknown body member breaks the item, or an app payload is rejected for an unknown, unreadable or retired shape.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#the-agent-s-reply@L572-L572/3` (features/agents-in-chats.md L572-L572, disposition `verified`, status `normative`): "A reader MUST accept a reason it does not know and show the notice's `content`."
  - `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L648-L648/4` (features/agents-in-chats.md L648-L648, disposition `verified`, status `normative`): "Unknown members of a body are ignored \| The same as above \|"
  - `features/agents-in-chats.md#unknown-unreadable-and-retired-shapes@L655-L656/2` (features/agents-in-chats.md L655-L656, disposition `verified`, status `normative`): "A client MUST NOT reject an app payload for any of these: they are ordinary app events, delivered to the application layer, which decides what to show."

### P-AGENTS-VERSION-ACCEPT-01 — Kind 1009 item version acceptance and no-op on failure

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_VERSION_ACCEPT_01`.
- Formal statement: A kind 1009 version is accepted when its single e tag names the first event, tags read as a readable item, the author matches, v is greater than the target's v (counted as 0 when unreadable), and the author has not deleted it; a failing kind 1009 MUST NOT change the item (agents-in-chats.md L405-L405/2, L408-L408/1).
- Expected falsification / finding: A failing kind 1009 is accepted or changes the item, or an unreadable first event is counted as a nonzero version.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#accepting-a-version@L405-L405/2` (features/agents-in-chats.md L405-L405, disposition `verified`, status `normative`): "*E*'s `v` is greater than *F*'s `v`, counted as `0` when *F* is unreadable."
  - `features/agents-in-chats.md#accepting-a-version@L408-L408/1` (features/agents-in-chats.md L408-L408, disposition `verified`, status `normative`): "A kind `1009` that names a kind `1201` and fails any of these MUST NOT change the item."

### P-AGENTS-VERSION-AUTHOR-01 — Versions from one author only affect that author's item row

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/agents_in_chats.qnt`; property module: `properties/agents_in_chats_properties.qnt`; predicate: `P_AGENTS_VERSION_AUTHOR_01`.
- Formal statement: A client MUST NOT let one author's versions change or replace another's; a row is built from one author's versions alone (agents-in-chats.md L446-L447/2).
- Expected falsification / finding: A version from a different author changes or replaces a row built from another author's versions.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice; JSON parsing, byte encodings, MLS authentication, clocks, hash-based ids and UI rendering are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `features/agents-in-chats.md#a-member-who-joined-after-the-item-began@L446-L447/2` (features/agents-in-chats.md L446-L447, disposition `verified`, status `normative`): "So a client MUST NOT let one author's versions change or replace another's: a row is built from one author's versions alone."

## Models

- `protocol/agents.qnt` — properties: P-AGENT-TAG-01; evidence classes: model-checked-bounded; model review: UNREVIEWED
- `protocol/agents_in_chats.qnt` — properties: P-AGENTS-APPROVAL-STABILITY-01, P-AGENTS-CURRENT-VERSION-01, P-AGENTS-E-TAG-01, P-AGENTS-ITEM-IDENTITY-01, P-AGENTS-ITEM-SHAPE-01, P-AGENTS-ORPHAN-VERSION-01, P-AGENTS-OTHER-AGENT-01, P-AGENTS-REQUEST-ACTION-01, P-AGENTS-SESSION-RIGHTS-01, P-AGENTS-SETTLE-01, P-AGENTS-SHORTENING-01, P-AGENTS-SIZE-01, P-AGENTS-TAG-CARDINALITY-01, P-AGENTS-TOLERANT-READING-01, P-AGENTS-VERSION-ACCEPT-01, P-AGENTS-VERSION-AUTHOR-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-AGENTS` (status `draft`, relationship `all_hold`): Kind 9 repeated tag handling, rights-holder key validation and absent setting option semantics match agents-in-chats rules.
- Security claim `SEC-AGENTS-APPROVAL-RULES` (status `active`, disposition `out-of-scope`, citation `features/agents-in-chats.md L581-L593`): An answer counts only if it names the exact item, the item is waiting and no earlier answer reached it; ordinary text is never an approval; a waiting approval keeps its subject and choice ids/effects across versions; each request acts at most once; a request naming no item is dropped after five minutes.
- Security claim `SEC-AGENTS-DELEGATION` (status `active`, disposition `tamarin`, citation `features/agents-in-chats.md L369-L371`): A right may be passed on only by a holder of that exact owner-granted right, so delegation cannot exceed the delegator's rights; the symbolic model checks this local policy invariant for the owner/agent rule set.
- Security claim `SEC-AGENTS-GROUP-CONTENT` (status `active`, disposition `tamarin`, citation `features/agents-in-chats.md L740-L744`): Everything an agent sends (tool calls, output, file paths, diffs, native and other items) is group content delivered under MLS group encryption to every current member and retained in their history; it is not confidential from current group members.
- Security claim `SEC-AGENTS-LATE-JOINER` (status `active`, disposition `out-of-scope`, citation `features/agents-in-chats.md L766-L773`): A member who joined after an item began cannot tell its author from versions alone; clients build a row from one author's versions only and from the first edit received, so a forged edit can temporarily hide or falsify a displayed item until the first event arrives but cannot make the agent act.
- Security claim `SEC-AGENTS-NO-IDENTITY` (status `active`, disposition `out-of-scope`, citation `features/agents-in-chats.md L751-L758`): Nothing in this version proves that a member is an agent or whose it is: anyone can send kind 1201/1202 or session items, and owner/rights fields prove nothing; MLS authenticates only the author's account and only that author's versions change an item.
- Security claim `SEC-AGENTS-OTHER-AGENT` (status `active`, disposition `tamarin`, citation `features/agents-in-chats.md L594-L595`): A request from another member classified as an agent (a member that sent a session item) is refused as not_allowed unless the owner listed that agent, and listing alone does not grant a right.
- Security claim `SEC-AGENTS-REQUEST-AUTH` (status `active`, disposition `tamarin`, citation `features/agents-in-chats.md L774-L775`): Requests are authenticated only by MLS group membership of their author; an agent ignores requests naming another agent and acts on each request once.
- Security claim `SEC-AGENTS-RIGHTS` (status `active`, disposition `tamarin`, citation `features/agents-in-chats.md L745-L747`): Rights are the agent's rule kept on the owner's machine: the agent checks every prompt and request against owner-granted prompt/approve rights, and a client MUST NOT grant or deny anything on the strength of the rights shown in a session item.
- Security claim `SEC-AGENTS-SECRET-ANSWERS` (status `active`, disposition `out-of-scope`, citation `features/agents-in-chats.md L759-L763`): A secret question answer can be sent from the chat only in a two-person chat; the agent refuses secret answers in larger chats, never repeats a secret answer in its items, and stops carrying native once the question is no longer waiting.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
