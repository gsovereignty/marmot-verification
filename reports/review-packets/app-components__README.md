# Independent review packet — app-components/README.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 96; out-of-scope: 28, tested: 11, uncovered: 1, verified: 56.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `app-components/README.md#activation@L172-L173/1` | MUST | Every non-blank resulting leaf, including each unchanged leaf, MUST advertise the id and satisfy the component's member requirements. (`app-components/README.md` L172-L173) | verified | P-COMP-ACT-01 |  |
| `app-components/README.md#activation@L173-L174/2` | MUST | A Commit activating a component with no GroupContext data MUST remove any pre-existing opaque entry for it in that same Commit. (`app-components/README.md` L173-L174) | verified | P-COMP-ACTIVATION-01 |  |
| `app-components/README.md#activation@L178-L179/3` | MUST NOT | A client MUST NOT activate a component unless its user, or the component's own document, asks it to. (`app-components/README.md` L178-L179) | verified | P-COMP-ACTIVATION-01 |  |
| `app-components/README.md#activation@L193-L194/4` | SHOULD | A client SHOULD tell an inviter when an invitee's KeyPackages are refused for this reason, so the invitee can update. (`app-components/README.md` L193-L194) | out-of-scope (Recommendation to notify an inviter about refused KeyPackages.) |  |  |
| `app-components/README.md#activation@L196-L197/5` | MUST | A component that supports activation in an existing group MUST say so in its own document and define the initial state its activation Commit installs. (`app-components/README.md` L196-L197) | out-of-scope (Requirement on component documents to define supported activation.) |  |  |
| `app-components/README.md#activation@L197-L199/6` | MUST | A component whose required status changes how clients validate or select group state MUST forbid removing it, and MUST say which state's GroupContext decides its effect, so that branches that diverged across the activating Commit are resolved the same way by every client. (`app-components/README.md` L197-L199) | verified | P-COMP-ACTIVATION-01 |  |
| `app-components/README.md#activation@L197-L199/6.2` | MUST | A component whose required status changes how clients validate or select group state MUST forbid removing it, and MUST say which state's GroupContext decides its effect, so that branches that diverged across the activating Commit are resolved the same way by every client. (`app-components/README.md` L197-L199) | verified | P-COMP-ACTIVATION-01 |  |
| `app-components/README.md#advertising-support@L146-L147/1` | SHOULD | When a client creates a replacement LeafNode for its own leaf, it SHOULD advertise every component id it currently supports. (`app-components/README.md` L146-L147) | verified | P-COMP-SUPPORT-01 |  |
| `app-components/README.md#advertising-support@L147-L147/2` | MUST | The replacement MUST still advertise every component id the group requires. (`app-components/README.md` L147-L147) | verified | P-COMP-ACT-01 |  |
| `app-components/README.md#advertising-support@L149-L149/3` | MUST NOT | A client MUST NOT advertise a component id it does not support. (`app-components/README.md` L149-L149) | verified | P-COMP-SUPPORT-01 |  |
| `app-components/README.md#advertising-support@L149-L151/4` | SHOULD | A client that drops support for a component id stops advertising it in new KeyPackages, and SHOULD stop advertising it in its next replacement LeafNode in each group that does not require it. (`app-components/README.md` L149-L151) | verified | P-COMP-SUPPORT-01 |  |
| `app-components/README.md#advertising-support@L151-L153/5` | MUST NOT | A client MUST NOT drop support for a component id that a group it belongs to requires: it keeps supporting that component while it remains a member, or leaves the group first ([../protocol-core/member-departure.md](../protocol-core/member-departure.md)). (`app-components/README.md` L151-L153) | verified | P-COMP-SUPPORT-01 |  |
| `app-components/README.md#advertising-support@L156-L157/6` | SHOULD | A client whose own leaf in a group advertises fewer component ids than it supports SHOULD replace that leaf, for example with a self-update Commit. (`app-components/README.md` L156-L157) | verified | P-COMP-SUPPORT-01 |  |
| `app-components/README.md#advertising-support@L157-L159/7` | SHOULD | It SHOULD first wait for a delay chosen uniformly at random from a window that starts when the client notices the stale leaf, so that installing a new release does not make every member of a group commit at once. (`app-components/README.md` L157-L159) | out-of-scope (Operational randomized-delay recommendation to avoid synchronized commits.) |  |  |
| `app-components/README.md#advertising-support@L159-L159/8` | SHOULD | The window's length is implementation-defined and SHOULD be at least several hours. (`app-components/README.md` L159-L159) | out-of-scope (Implementation-defined delay-window length recommendation.) |  |  |
| `app-components/README.md#common-rules@L222-L222/1` | MUST | Each component document MUST define: (`app-components/README.md` L222-L222) | out-of-scope (Requirement on component documents to define common rules.) |  |  |
| `app-components/README.md#common-rules@L235-L236/2` | MUST | GroupContext component documents additionally MUST define state bytes, update bytes, proposal authorization, commit authorization, and removal rules. (`app-components/README.md` L235-L236) | out-of-scope (Requirement on GroupContext component documents to define state/update/auth rules.) |  |  |
| `app-components/README.md#common-rules@L236-L238/3` | MUST NOT | LeafNode, KeyPackage, and GroupInfo component documents MUST NOT invent `AppDataUpdate` bytes; they instead define validation and the rules for creating or replacing the containing MLS object. (`app-components/README.md` L236-L238) | out-of-scope (Requirement on leaf/KeyPackage/GroupInfo component documents.) |  |  |
| `app-components/README.md#common-rules@L245-L246/4` | MUST | For admin-gated components, the sender MUST be an active admin (defined in [admin-policy-v1.md](./admin-policy-v1.md)). (`app-components/README.md` L245-L246) | verified | P-COMP-COMMON-AUTH-01 |  |
| `app-components/README.md#common-rules@L247-L247/5` | MUST NOT | - Required GroupContext state MUST NOT be removed while its component remains required. (`app-components/README.md` L247-L247) | verified | P-COMP-COMMON-AUTH-01 |  |
| `app-components/README.md#common-rules@L249-L251/6` | MUST NOT | Component state and update decoders follow the canonical decoding rule in [../foundation/canonical-encoding.md](../foundation/canonical-encoding.md): bytes that are not canonical are invalid, and a decoder MUST NOT trim, case-fold, normalize, deduplicate, or reorder values while decoding. (`app-components/README.md` L249-L251) | tested |  | obligation-app-components_README_md-common-rules-L249-L251_6-1, obligation-app-components_README_md-common-rules-L249-L251_6-2 |
| `app-components/README.md#component-ids@L70-L71/1` | MUST NOT | A component-specific format constant retained as part of an inherited byte schema is not version negotiation and MUST NOT replace the component-id rule. (`app-components/README.md` L70-L71) | tested |  | obligation-app-components_README_md-component-ids-L70-L71_1-1, obligation-app-components_README_md-component-ids-L70-L71_1-2 |
| `app-components/README.md#conformance-cases@L396-L396/1` | DECLARATIVE | Accept an empty value as the marker and reject a one-byte value `00` there. (`app-components/README.md` L396-L396) | tested |  | obligation-app-components_README_md-conformance-cases-L396-L396_1-1, obligation-app-components_README_md-conformance-cases-L396-L396_1-2 |
| `app-components/README.md#conformance-cases@L398-L398/2` | DECLARATIVE | Reject that value as GroupContext `0x0002`. (`app-components/README.md` L398-L398) | tested |  | obligation-app-components_README_md-conformance-cases-L398-L398_2-1, obligation-app-components_README_md-conformance-cases-L398-L398_2-2 |
| `app-components/README.md#conformance-cases@L399-L401/3` | DECLARATIVE | - For `0x800f` and `0x8013`, reject a non-admin proposal even if an admin references it, a non-admin Commit of an admin proposal, two operations on the same id, removal of an absent entry, or a dictionary change via GroupContextExtensions where AppDataUpdate is required. (`app-components/README.md` L399-L401) | verified | P-COMP-OPAQUE-UPDATE-01 |  |
| `app-components/README.md#conformance-cases@L402-L402/4` | DECLARATIVE | - In a device group reject `00 ff 80` as a roster diff. (`app-components/README.md` L402-L402) | tested |  | obligation-app-components_README_md-conformance-cases-L402-L402_4-1, obligation-app-components_README_md-conformance-cases-L402-L402_4-2 |
| `app-components/README.md#conformance-cases@L403-L403/5` | DECLARATIVE | - Reject duplicate dictionary ids and unsupported requirements even when their data would otherwise be opaque. (`app-components/README.md` L403-L403) | tested |  | obligation-app-components_README_md-conformance-cases-L403-L403_5-1, obligation-app-components_README_md-conformance-cases-L403-L403_5-2 |
| `app-components/README.md#conformance-cases@L404-L405/6` | DECLARATIVE | - Reject malformed optional group profile data (`0x8001`, empty payload), an `AppEphemeral` proposal or a GroupContext `safe_aad` entry even with an empty list. (`app-components/README.md` L404-L405) | tested |  | obligation-app-components_README_md-conformance-cases-L404-L405_6-1, obligation-app-components_README_md-conformance-cases-L404-L405_6-2, obligation-app-components_README_md-conformance-cases-L404-L405_6-3 |
| `app-components/README.md#conformance-cases@L405-L405/7` | DECLARATIVE | Reject requiring `0x8013` or `0x8014`. (`app-components/README.md` L405-L405) | verified | P-COMP-SPECIAL-ID-01 |  |
| `app-components/README.md#conformance-cases@L407-L407/8` | DECLARATIVE | Reject in either case. (`app-components/README.md` L407-L407) | verified | P-COMP-CONF-ACTIVATION-01 |  |
| `app-components/README.md#conformance-cases@L408-L408/9` | DECLARATIVE | Reject a subsequent update under that id. (`app-components/README.md` L408-L408) | verified | P-COMP-CONF-ACTIVATION-01 |  |
| `app-components/README.md#conformance-cases@L409-L410/10` | DECLARATIVE | A supporting inviter rejects the candidate. (`app-components/README.md` L409-L410) | verified | P-COMP-CONF-WRAPKEY-01 |  |
| `app-components/README.md#current-marmot-components@L446-L447/1` | DECLARATIVE | New groups do not include it, but many existing groups require it, so clients keep supporting it as its Retirement section says: (`app-components/README.md` L446-L447) | out-of-scope (Deployment/compatibility rationale for keeping support.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L415-L416/1` | MAY | OpenMLS validates the MLS message shape; Marmot validates whether the sender MAY make the requested semantic change. (`app-components/README.md` L415-L416) | out-of-scope (Description of responsibility split between OpenMLS and Marmot.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L418-L418/2` | MAY | Each component document defines who MAY propose an update and who MAY commit an update. (`app-components/README.md` L418-L418) | out-of-scope (Requirement on component documents to define proposal/commit roles.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L418-L418/2.2` | MAY | Each component document defines who MAY propose an update and who MAY commit an update. (`app-components/README.md` L418-L418) | out-of-scope (Requirement on component documents to define proposal/commit roles.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L418-L419/3` | MAY | These MAY be different roles only when the component explicitly defines a separate proposal role. (`app-components/README.md` L418-L419) | out-of-scope (Requirement on component documents to define proposal/commit roles.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L423-L423/4` | MAY | A component MAY define a looser rule, but it MUST do so explicitly. (`app-components/README.md` L423-L423) | out-of-scope (Requirement on component documents to state a looser authorization rule explicitly.) |  |  |
| `app-components/README.md#default-groupcontext-authorization@L423-L423/4.2` | MUST | A component MAY define a looser rule, but it MUST do so explicitly. (`app-components/README.md` L423-L423) | out-of-scope (Requirement on component documents to state a looser authorization rule explicitly.) |  |  |
| `app-components/README.md#groupcontext-removal@L309-L309/1` | MUST | Removal of required GroupContext state MUST leave its component out of the resulting required list. (`app-components/README.md` L309-L309) | verified | P-COMP-REMOVE-01 |  |
| `app-components/README.md#groupcontext-removal@L310-L312/2` | MAY | One authorized Commit MAY atomically update `app_components` to stop requiring a component and remove that component from the dictionary unless the owning component freezes stricter legacy sequencing. (`app-components/README.md` L310-L312) | verified | P-COMP-REMOVE-01 |  |
| `app-components/README.md#groupcontext-update-processing@L261-L262/1` | MUST | A Commit MUST contain at most one operation for a given component id, whether that operation adds, updates, or removes the component. (`app-components/README.md` L261-L262) | verified | P-COMP-DET-01 |  |
| `app-components/README.md#groupcontext-update-processing@L274-L275/2` | MAY | A component MAY define a diff-style update rule, but it MUST say so explicitly in its own document, define how the update applies to the candidate parent's state, and make the result independent of the order of its operations. (`app-components/README.md` L274-L275) | out-of-scope (Permissive diff-style update rule for component documents.) |  |  |
| `app-components/README.md#groupcontext-update-processing@L274-L275/2.2` | MUST | A component MAY define a diff-style update rule, but it MUST say so explicitly in its own document, define how the update applies to the candidate parent's state, and make the result independent of the order of its operations. (`app-components/README.md` L274-L275) | verified | P-COMP-DIFF-01 |  |
| `app-components/README.md#groupcontext-update-processing@L278-L278/3` | MUST | Update rules MUST be deterministic. (`app-components/README.md` L278-L278) | verified | P-COMP-DET-01 |  |
| `app-components/README.md#groupcontext-update-processing@L278-L279/4` | MUST NOT | They MUST NOT read local wall-clock time, transport state, random numbers, local UI state, or local storage order. (`app-components/README.md` L278-L279) | verified | P-COMP-INDEP-01 |  |
| `app-components/README.md#groupcontext-update-processing@L281-L281/5` | MAY | AppDataUpdate proposals MAY appear inline in a Commit or as standalone MLS proposals later referenced by a Commit. (`app-components/README.md` L281-L281) | verified | P-COMP-UPDATE-FORM-01 |  |
| `app-components/README.md#negotiation@L113-L114/1` | MUST | Every implementation that advertises support for `app_data_dictionary` MUST understand and advertise the registered upstream `app_components` component, and MUST understand the registered upstream `safe_aad` component. (`app-components/README.md` L113-L114) | verified | P-COMP-NEGOTIATION-01 |  |
| `app-components/README.md#negotiation@L113-L114/1.2` | MUST | Every implementation that advertises support for `app_data_dictionary` MUST understand and advertise the registered upstream `app_components` component, and MUST understand the registered upstream `safe_aad` component. (`app-components/README.md` L113-L114) | verified | P-COMP-NEGOTIATION-01 |  |
| `app-components/README.md#negotiation@L118-L119/2` | MUST | If a Marmot component requires an entry in each member LeafNode, the owning component document MUST require and validate that entry separately. (`app-components/README.md` L118-L119) | out-of-scope (Requirement on owning component documents to require/validate leaf entries.) |  |  |
| `app-components/README.md#negotiation@L121-L121/3` | MUST NOT | A member that does not support every required component id MUST NOT join the group. (`app-components/README.md` L121-L121) | verified | P-COMP-ACT-01 |  |
| `app-components/README.md#negotiation@L123-L124/4` | MUST | Every current-profile Marmot KeyPackage MUST advertise the registered `app_data_update` proposal (`0x0008`), and every new Marmot group MUST list it among the group's required proposal capabilities. (`app-components/README.md` L123-L124) | verified | P-COMP-NEGOTIATION-01 |  |
| `app-components/README.md#negotiation@L123-L124/4.2` | MUST | Every current-profile Marmot KeyPackage MUST advertise the registered `app_data_update` proposal (`0x0008`), and every new Marmot group MUST list it among the group's required proposal capabilities. (`app-components/README.md` L123-L124) | verified | P-COMP-NEGOTIATION-01 |  |
| `app-components/README.md#negotiation@L128-L129/5` | DECLARATIVE | New groups also require `marmot.group.lifecycle.v1` (`0x800c`) with `active` state. (`app-components/README.md` L128-L129) | verified | P-COMP-NEGOTIATION-01 |  |
| `app-components/README.md#opaque-groupcontext-updates@L374-L374/1` | MUST | - The proposal sender and committer MUST each be an active admin. (`app-components/README.md` L374-L374) | verified | P-COMP-COMMON-AUTH-01 |  |
| `app-components/README.md#opaque-groupcontext-updates@L376-L377/2` | MUST | A `remove` deletes an existing entry and MUST fail if the entry is absent. (`app-components/README.md` L376-L377) | verified | P-COMP-OPAQUE-UPDATE-01 |  |
| `app-components/README.md#opaque-groupcontext-updates@L378-L379/3` | MUST NOT | - If the current or proposed GroupContext requires `app_data_update`, a GroupContextExtensions proposal MUST NOT add, remove or change the dictionary. (`app-components/README.md` L378-L379) | verified | P-COMP-OPAQUE-UPDATE-01 |  |
| `app-components/README.md#opaque-groupcontext-updates@L382-L382/4` | MUST NOT | Clients MUST NOT send and MUST reject all `AppEphemeral` proposals. (`app-components/README.md` L382-L382) | verified | P-COMP-OPAQUE-UPDATE-01 |  |
| `app-components/README.md#opaque-groupcontext-updates@L382-L382/4.2` | MUST | Clients MUST NOT send and MUST reject all `AppEphemeral` proposals. (`app-components/README.md` L382-L382) | verified | P-COMP-OPAQUE-UPDATE-01 |  |
| `app-components/README.md#placement@L104-L105/4` | MUST NOT | It MUST NOT be used or reinterpreted as an update mechanism for a LeafNode, KeyPackage, or GroupInfo component. (`app-components/README.md` L104-L105) | verified | P-COMP-PLACEMENT-01 |  |
| `app-components/README.md#placement@L83-L83/1` | SHOULD | Application data SHOULD use a component at the MLS location whose existing lifecycle matches the data. (`app-components/README.md` L83-L83) | out-of-scope (Component-placement design guidance.) |  |  |
| `app-components/README.md#placement@L89-L90/2` | MUST | A component document MUST state every valid location and define the bytes and validation rules for each location. (`app-components/README.md` L89-L90) | out-of-scope (Requirement on component documents to define locations/bytes/validation.) |  |  |
| `app-components/README.md#placement@L92-L92/3` | MAY | A component MAY have no valid location. (`app-components/README.md` L92-L92) | out-of-scope (Documentation permission for a component to have no valid location.) |  |  |
| `app-components/README.md#resolved-direction@L496-L498/4` | DECLARATIVE | - `marmot.group.admin-policy.v1` and at least one account identity proof component (`0x8009` `marmot.member.account-identity-proof.v2` or `0x8011` `marmot.member.account-identity-proof.v3`) are required for every Marmot group. (`app-components/README.md` L496-L498) | verified | P-COMP-REQUIRED-SET-01 |  |
| `app-components/README.md#resolved-direction@L500-L500/1` | SHOULD | Other image-reference models SHOULD use separate components. (`app-components/README.md` L500-L500) | out-of-scope (Design guidance for other image-reference models.) |  |  |
| `app-components/README.md#resolved-direction@L501-L501/5` | DECLARATIVE | - `marmot.transport.nostr.routing.v1` is required for Nostr-routed Marmot groups. (`app-components/README.md` L501-L501) | verified | P-COMP-REQUIRED-SET-01 |  |
| `app-components/README.md#resolved-direction@L503-L503/2` | MUST NOT | New groups MUST NOT include it. (`app-components/README.md` L503-L503) | verified | P-COMP-REQUIRED-SET-01 |  |
| `app-components/README.md#resolved-direction@L503-L504/6` | DECLARATIVE | Clients keep supporting it, and its `receive` role, for existing groups that require it; that support needs no QUIC code. (`app-components/README.md` L503-L504) | out-of-scope (Compatibility rationale for supporting a retired component.) |  |  |
| `app-components/README.md#resolved-direction@L505-L505/3` | MAY | - AppDataUpdate proposals MAY be inline or standalone. (`app-components/README.md` L505-L505) | verified | P-COMP-UPDATE-FORM-01 |  |
| `app-components/README.md#telling-users-what-activation-waits-on@L204-L204/1` | MAY | A client MAY tell its user whether a group can activate a component now and, if not, what it waits on. (`app-components/README.md` L204-L204) | out-of-scope (Permissive user-interface message about activation blockers.) |  |  |
| `app-components/README.md#telling-users-what-activation-waits-on@L207-L208/2` | MAY | - Any member MAY be told the reason for the group as a whole: the component is already required, a leaf does not advertise it, a reason the component's own document adds, or that the group waits only on an active admin. (`app-components/README.md` L207-L208) | out-of-scope (Permissive user-interface message about activation blockers.) |  |  |
| `app-components/README.md#telling-users-what-activation-waits-on@L210-L211/3` | MAY | - A member whose own account holds activation back MAY be told so, with its reason, so that the user can update or replace their own devices. (`app-components/README.md` L210-L211) | out-of-scope (Permissive user-interface message about activation blockers.) |  |  |
| `app-components/README.md#telling-users-what-activation-waits-on@L212-L213/4` | MAY | - An active admin MAY also be told which accounts hold activation back, each with one reason for that account, so that the admin knows whom to ask. (`app-components/README.md` L212-L213) | out-of-scope (Permissive user-interface message to admins about activation blockers.) |  |  |
| `app-components/README.md#upstream-basis@L48-L49/1` | MUST | Where OpenMLS's draft-08 implementation emits a different code point or wire layout than draft-10, that gap MUST be reconciled before interop rather than papered over locally. (`app-components/README.md` L48-L49) | out-of-scope (Interoperability reconciliation process requirement for OpenMLS draft gaps.) |  |  |
| `app-components/README.md#upstream-basis@L52-L53/2` | DECLARATIVE | Applying them to this profile would reject existing optional state. (`app-components/README.md` L52-L53) | out-of-scope (Explanatory consequence for existing deployment profiles; no new protocol rule.) |  |  |
| `app-components/README.md#which-rules-apply@L319-L319/1` | MUST | For a given authenticated state, component checks MUST agree on receipt, replay and reopening stored state. (`app-components/README.md` L319-L319) | verified | P-COMP-DETERM-01 |  |
| `app-components/README.md#which-rules-apply@L325-L326/2` | MUST NOT | The choice MUST NOT depend on locally installed features, trust decisions or which client produced the bytes. (`app-components/README.md` L325-L326) | verified | P-COMP-DETERM-01 |  |
| `app-components/README.md#which-rules-apply@L330-L330/12` | DECLARATIVE | \| `0x0001` \| Require a valid draft-10 `ComponentsList` and apply [negotiation](#negotiation) to the LeafNode support list and GroupContext required list. (`app-components/README.md` L330-L330) | verified | P-COMP-SPECIAL-ID-01 |  |
| `app-components/README.md#which-rules-apply@L330-L330/13` | DECLARATIVE | Reject its removal. (`app-components/README.md` L330-L330) | verified | P-COMP-REMOVE-01 |  |
| `app-components/README.md#which-rules-apply@L331-L331/14` | DECLARATIVE | Reject GroupContext `safe_aad`, including an empty list, and every AppDataUpdate targeting it. (`app-components/README.md` L331-L331) | verified | P-COMP-SPECIAL-ID-01 |  |
| `app-components/README.md#which-rules-apply@L332-L332/15` | DECLARATIVE | Reject a nonempty entry there. (`app-components/README.md` L332-L332) | verified | P-COMP-SPECIAL-ID-01 |  |
| `app-components/README.md#which-rules-apply@L333-L333/18` | STRUCTURAL | \| `0x0000`, `0x0003`, `0x0005` \| Reserved, content media types and AppAck respectively. Use the opaque rule in every dictionary and for updates. \| (`app-components/README.md` L333-L333) | uncovered |  |  |
| `app-components/README.md#which-rules-apply@L334-L334/19` | STRUCTURAL | \| `0x8001..0x8009`, `0x800b`, `0x800c`, `0x8010` \| Apply the [owning documents](../foundation/registries.md) even when optional. This preserves existing validation of group metadata, v2 proofs, lifecycle and ReInit. \| (`app-components/README.md` L334-L334) | verified | P-COMP-UNKNOWN-01 |  |
| `app-components/README.md#which-rules-apply@L335-L335/20` | STRUCTURAL | \| All other ids \| Use the opaque rule below while unrequired. This includes [v3 proofs](./account-identity-proof-v3.md#deterministic-mls-validation) (`0x8011`), unassigned ids, GREASE values, withdrawn `0x800a`, and never-required `0x800f`, `0x8013` and `0x8014`. \| (`app-components/README.md` L335-L335) | verified | P-COMP-UNKNOWN-01 |  |
| `app-components/README.md#which-rules-apply@L343-L343/3` | MUST | A producer including LeafNode `safe_aad` MUST encode the [draft-10 ComponentsList](https://www.ietf.org/archive/id/draft-ietf-mls-extensions-10.html#section-5). (`app-components/README.md` L343-L343) | tested |  | obligation-app-components_README_md-which-rules-apply-L343-L343_3-1, obligation-app-components_README_md-which-rules-apply-L343-L343_3-2 |
| `app-components/README.md#which-rules-apply@L344-L344/4` | MUST NOT | A receiver MUST NOT infer support from a malformed list. (`app-components/README.md` L344-L344) | tested |  | obligation-app-components_README_md-which-rules-apply-L344-L344_4-1, obligation-app-components_README_md-which-rules-apply-L344-L344_4-2 |
| `app-components/README.md#which-rules-apply@L344-L346/5` | MUST | Producers MUST respect [draft-10 locations](https://www.ietf.org/archive/id/draft-ietf-mls-extensions-10.html#section-7) and MUST NOT originate entries or updates under `0x0000`, `0x0003`, `0x0005` or withdrawn [`0x800a`](../foundation/registries.md). (`app-components/README.md` L344-L346) | tested |  | obligation-app-components_README_md-which-rules-apply-L344-L346_5-1, obligation-app-components_README_md-which-rules-apply-L344-L346_5-2 |
| `app-components/README.md#which-rules-apply@L344-L346/5.2` | MUST NOT | Producers MUST respect [draft-10 locations](https://www.ietf.org/archive/id/draft-ietf-mls-extensions-10.html#section-7) and MUST NOT originate entries or updates under `0x0000`, `0x0003`, `0x0005` or withdrawn [`0x800a`](../foundation/registries.md). (`app-components/README.md` L344-L346) | tested |  | obligation-app-components_README_md-which-rules-apply-L344-L346_5_2-1, obligation-app-components_README_md-which-rules-apply-L344-L346_5_2-2 |
| `app-components/README.md#which-rules-apply@L346-L346/16` | DECLARATIVE | Reject requirements for those ids or `0x0004`. (`app-components/README.md` L346-L346) | verified | P-COMP-SPECIAL-ID-01 |  |
| `app-components/README.md#which-rules-apply@L352-L352/17` | DECLARATIVE | The owning document still controls whether the component can be required, activated or dropped. (`app-components/README.md` L352-L352) | out-of-scope (Responsibility split statement about which document owns the rule.) |  |  |
| `app-components/README.md#which-rules-apply@L352-L353/6` | MUST | A client MUST reject an unsupported or forbidden requirement even if no entry exists. (`app-components/README.md` L352-L353) | verified | P-COMP-UNKNOWN-01 |  |
| `app-components/README.md#which-rules-apply@L353-L354/7` | MUST | New optional components MUST preserve the opaque rule until negotiated. (`app-components/README.md` L353-L354) | verified | P-COMP-OPAQUE-01 |  |
| `app-components/README.md#which-rules-apply@L356-L357/8` | MUST NOT | An opaque entry's presence, absence, placement, contents or mismatch with an advertisement MUST NOT by itself invalidate a KeyPackage in an Add, LeafNode, proposal, Commit or Welcome. (`app-components/README.md` L356-L357) | verified | P-COMP-OPAQUE-01 |  |
| `app-components/README.md#which-rules-apply@L358-L359/9` | MUST NOT | When rewriting a dictionary, a client MUST NOT parse, normalize, sort inside, partially copy or re-encode opaque data. (`app-components/README.md` L358-L359) | verified | P-COMP-OPAQUE-01 |  |
| `app-components/README.md#which-rules-apply@L362-L363/10` | MUST | A client MUST validate optional data under its owning rules before using it, including for invitation selection, pinning or key transfer. (`app-components/README.md` L362-L363) | verified | P-COMP-OPAQUE-USE-01 |  |
| `app-components/README.md#which-rules-apply@L364-L364/11` | MUST NOT | A local refusal to use it MUST NOT veto an otherwise valid shared transition. (`app-components/README.md` L364-L364) | verified | P-COMP-OPAQUE-01 |  |

## Properties and cited sentences side by side

### P-COMP-ACT-01 — Component activation requires support from every non-blank leaf

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/components.qnt`; property module: `properties/components_properties.qnt`; predicate: `P_COMP_ACT_01`.
- Formal statement: Every required component is implemented and advertised by every non-blank leaf; an activation succeeds exactly when every non-blank leaf advertised the id at that moment, blank slots being ignored; a leaf replacement or Add that lacks a required id is refused; an unimplemented id can never be required.
- Expected falsification / finding: A component is activated although a non-blank leaf does not advertise it.
- Bounds/abstraction: `{"constants":{"components":4,"leaves":2},"soundness_note":"Bounded component support matrix."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#activation@L172-L173/1` (app-components/README.md L172-L173, disposition `verified`, status `normative`): "Every non-blank resulting leaf, including each unchanged leaf, MUST advertise the id and satisfy the component's member requirements."
  - `app-components/README.md#advertising-support@L147-L147/2` (app-components/README.md L147-L147, disposition `verified`, status `normative`): "The replacement MUST still advertise every component id the group requires."
  - `app-components/README.md#negotiation@L121-L121/3` (app-components/README.md L121-L121, disposition `verified`, status `normative`): "A member that does not support every required component id MUST NOT join the group."
  - `app-components/account-devices-v1.md#support-invariant@L109-L110/1` (app-components/account-devices-v1.md L109-L110, disposition `verified`, status `normative`): "While the resulting state requires `0x800d`, every current leaf in it MUST advertise `0x800d` in its `app_components` support list."

### P-COMP-ACTIVATION-01 — Activation cleanup, user or document request, and policy compliance fields

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_ACTIVATION_01`.
- Formal statement: A Commit activating a component with no GroupContext data MUST remove any pre-existing opaque entry in the same Commit; a client MUST NOT activate a component unless its user or the component's own document asks it to; a component whose required status changes validation or state selection MUST forbid removing it and MUST say which state's GroupContext decides its effect (app-components/README.md L173-L174/2, L178-L179/3, L197-L199/6,/6.2).
- Expected falsification / finding: Activation leaves a pre-existing opaque entry, activates without user/document request, or a validation-affecting required component does not forbid removal and declare its deciding state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#activation@L173-L174/2` (app-components/README.md L173-L174, disposition `verified`, status `normative`): "A Commit activating a component with no GroupContext data MUST remove any pre-existing opaque entry for it in that same Commit."
  - `app-components/README.md#activation@L178-L179/3` (app-components/README.md L178-L179, disposition `verified`, status `normative`): "A client MUST NOT activate a component unless its user, or the component's own document, asks it to."
  - `app-components/README.md#activation@L197-L199/6` (app-components/README.md L197-L199, disposition `verified`, status `normative`): "A component whose required status changes how clients validate or select group state MUST forbid removing it, and MUST say which state's GroupContext decides its effect, so that branches that diverged across the activating Commit are resolved the same way by every client."
  - `app-components/README.md#activation@L197-L199/6.2` (app-components/README.md L197-L199, disposition `verified`, status `normative`): "A component whose required status changes how clients validate or select group state MUST forbid removing it, and MUST say which state's GroupContext decides its effect, so that branches that diverged across the activating Commit are resolved the same way by every client."

### P-COMP-COMMON-AUTH-01 — Common component authorization and required-state removal rules

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_COMMON_AUTH_01`.
- Formal statement: For admin-gated components an inline AppDataUpdate sender MUST be an active admin; required GroupContext state MUST NOT be removed while its component remains required; for opaque GroupContext updates the proposal sender and committer MUST each be an active admin (app-components/README.md L245-L246/4, L247/5, L374/1).
- Expected falsification / finding: An inline admin-gated update lacks an active-admin sender, required state is removed while the component remains required, or an opaque update lacks an active-admin sender or committer.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#common-rules@L245-L246/4` (app-components/README.md L245-L246, disposition `verified`, status `normative`): "For admin-gated components, the sender MUST be an active admin (defined in [admin-policy-v1.md](./admin-policy-v1.md))."
  - `app-components/README.md#common-rules@L247-L247/5` (app-components/README.md L247-L247, disposition `verified`, status `normative`): "- Required GroupContext state MUST NOT be removed while its component remains required."
  - `app-components/README.md#opaque-groupcontext-updates@L374-L374/1` (app-components/README.md L374-L374, disposition `verified`, status `normative`): "- The proposal sender and committer MUST each be an active admin."

### P-COMP-CONF-ACTIVATION-01 — 0x800d activation stray-entry handling and subsequent-update rejection conformance

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_CONF_ACTIVATION_01`.
- Formal statement: For 0x800d activation with every leaf advertising support, a stray entry left in GroupContext or on one unchanged leaf is rejected; with clean leaves and the stray GroupContext entry present, activation with its removal is accepted in either proposal order; a subsequent update under that id is rejected (app-components/README.md L407/8, L408/9).
- Expected falsification / finding: Activation with stray entry left in GroupContext or on an unchanged leaf is accepted, removal-in-either-order is rejected, or a subsequent update under the id is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#conformance-cases@L407-L407/8` (app-components/README.md L407-L407, disposition `verified`, status `normative`): "Reject in either case."
  - `app-components/README.md#conformance-cases@L408-L408/9` (app-components/README.md L408-L408, disposition `verified`, status `normative`): "Reject a subsequent update under that id."

### P-COMP-CONF-WRAPKEY-01 — 0x8014 stray wrap-key conformance: supporting inviter rejects candidate, receivers accept Add and Welcome, bytes never used as key

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_CONF_WRAPKEY_01`.
- Formal statement: A KeyPackage advertising 0x8014 but carrying one byte 00 as its wrap key is rejected as a candidate by a supporting inviter; both receivers accept an otherwise valid Add of that package and an otherwise valid Welcome with the same stray entry in GroupInfo; neither may use those bytes as a key (app-components/README.md L409-L410/10).
- Expected falsification / finding: A supporting inviter accepts the malformed candidate, a receiver rejects the otherwise valid Add or stray-GroupInfo Welcome, or the stray bytes are used as a key.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#conformance-cases@L409-L410/10` (app-components/README.md L409-L410, disposition `verified`, status `normative`): "A supporting inviter rejects the candidate."

### P-COMP-DET-01 — At most one operation per component per Commit; an invalid operation invalidates the whole Commit

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/components.qnt`; property module: `properties/components_properties.qnt`; predicate: `P_COMP_DET_01`.
- Formal statement: A Commit with two operations for one component id is invalid; any invalid operation invalidates the whole Commit and leaves every entry unchanged; a valid Commit changes exactly the targeted entries (app-components/README.md L253-262).
- Expected falsification / finding: A Commit with a repeated component id or one invalid operation is applied, wholly or partially.
- Bounds/abstraction: `{"constants":{"components":4,"updates":200},"soundness_note":"Bounded deterministic update id scenarios."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-update-processing@L261-L262/1` (app-components/README.md L261-L262, disposition `verified`, status `normative`): "A Commit MUST contain at most one operation for a given component id, whether that operation adds, updates, or removes the component."
  - `app-components/README.md#groupcontext-update-processing@L278-L278/3` (app-components/README.md L278-L278, disposition `verified`, status `normative`): "Update rules MUST be deterministic."
  - `app-components/group-lifecycle-v1.md#enablement-for-existing-groups@L52-L53/3` (app-components/group-lifecycle-v1.md L52-L53, disposition `verified`, status `normative`): "Once required, this component MUST remain present and required for the remainder of the group's lifetime."

### P-COMP-DETERM-01 — Component checks agree across receipt, replay and reopening and depend only on authenticated state

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_DETERM_01`.
- Formal statement: For a given authenticated state, component checks MUST agree on receipt, replay and reopening stored state, and the rule choice MUST NOT depend on locally installed features, trust decisions or which client produced the bytes (app-components/README.md L319/1, L325-L326/2).
- Expected falsification / finding: Component checks produce different outcomes for the same authenticated state across receipt, replay or reopen, or depend on locally installed features, trust decisions or producing client.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#which-rules-apply@L319-L319/1` (app-components/README.md L319-L319, disposition `verified`, status `normative`): "For a given authenticated state, component checks MUST agree on receipt, replay and reopening stored state."
  - `app-components/README.md#which-rules-apply@L325-L326/2` (app-components/README.md L325-L326, disposition `verified`, status `normative`): "The choice MUST NOT depend on locally installed features, trust decisions or which client produced the bytes."

### P-COMP-DIFF-01 — Diff-style update rules are explicit, parent-defined and order-independent

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_DIFF_01`.
- Formal statement: A component MAY define a diff-style update rule only if it says so explicitly in its own document, defines how the update applies to the candidate parent's state, and makes the result independent of the order of its operations (app-components/README.md L274-L275/2.2).
- Expected falsification / finding: A component uses a diff-style rule that is undocumented, does not apply to the candidate parent state, or yields order-dependent results.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-update-processing@L274-L275/2.2` (app-components/README.md L274-L275, disposition `verified`, status `normative`): "A component MAY define a diff-style update rule, but it MUST say so explicitly in its own document, define how the update applies to the candidate parent's state, and make the result independent of the order of its operations."

### P-COMP-INDEP-01 — Update rules do not read wall clock, transport, randomness, local UI or storage order

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_INDEP_01`.
- Formal statement: Update rules MUST be deterministic and MUST NOT read local wall-clock time, transport state, random numbers, local UI state, or local storage order (app-components/README.md L278-L279/4).
- Expected falsification / finding: An update rule reads local wall-clock time, transport state, random numbers, local UI state or local storage order.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-update-processing@L278-L279/4` (app-components/README.md L278-L279, disposition `verified`, status `normative`): "They MUST NOT read local wall-clock time, transport state, random numbers, local UI state, or local storage order."

### P-COMP-NEGOTIATION-01 — Negotiation requires app_components, safe_aad, app_data_update proposal and lifecycle 0x800c

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_NEGOTIATION_01`.
- Formal statement: Implementations advertising app_data_dictionary MUST understand and advertise app_components and understand safe_aad; every current-profile KeyPackage MUST advertise the app_data_update proposal (0x0008); every new group MUST require app_data_update and marmot.group.lifecycle.v1 (0x800c) with active state (app-components/README.md L113-L114/1,/1.2, L123-L124/4,/4.2, L128-L129/5).
- Expected falsification / finding: An implementation advertises app_data_dictionary without app_components/safe_aad, a current-profile KeyPackage omits the app_data_update proposal, or a new group omits 0x800c active state.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#negotiation@L113-L114/1` (app-components/README.md L113-L114, disposition `verified`, status `normative`): "Every implementation that advertises support for `app_data_dictionary` MUST understand and advertise the registered upstream `app_components` component, and MUST understand the registered upstream `safe_aad` component."
  - `app-components/README.md#negotiation@L113-L114/1.2` (app-components/README.md L113-L114, disposition `verified`, status `normative`): "Every implementation that advertises support for `app_data_dictionary` MUST understand and advertise the registered upstream `app_components` component, and MUST understand the registered upstream `safe_aad` component."
  - `app-components/README.md#negotiation@L123-L124/4` (app-components/README.md L123-L124, disposition `verified`, status `normative`): "Every current-profile Marmot KeyPackage MUST advertise the registered `app_data_update` proposal (`0x0008`), and every new Marmot group MUST list it among the group's required proposal capabilities."
  - `app-components/README.md#negotiation@L123-L124/4.2` (app-components/README.md L123-L124, disposition `verified`, status `normative`): "Every current-profile Marmot KeyPackage MUST advertise the registered `app_data_update` proposal (`0x0008`), and every new Marmot group MUST list it among the group's required proposal capabilities."
  - `app-components/README.md#negotiation@L128-L129/5` (app-components/README.md L128-L129, disposition `verified`, status `normative`): "New groups also require `marmot.group.lifecycle.v1` (`0x800c`) with `active` state."

### P-COMP-OPAQUE-01 — Opaque entry preservation, mismatch tolerance and local refusal non-veto

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_OPAQUE_01`.
- Formal statement: New optional components MUST preserve the opaque rule until negotiated; an opaque entry's presence, absence, placement, contents or advertisement mismatch MUST NOT by itself invalidate a KeyPackage in Add, LeafNode, proposal, Commit or Welcome and authenticated bytes are preserved exactly; rewriting MUST NOT parse, normalize, sort inside, partially copy or re-encode opaque data; a local refusal to use it MUST NOT veto an otherwise valid shared transition (app-components/README.md L353-L354/7, L356-L357/8, L358-L359/9, L364/11).
- Expected falsification / finding: A new optional component does not preserve the opaque rule, opaque placement/contents mismatch alone invalidates an object, bytes are not preserved exactly during rewrite, or local refusal vetoes an otherwise valid transition.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#which-rules-apply@L353-L354/7` (app-components/README.md L353-L354, disposition `verified`, status `normative`): "New optional components MUST preserve the opaque rule until negotiated."
  - `app-components/README.md#which-rules-apply@L356-L357/8` (app-components/README.md L356-L357, disposition `verified`, status `normative`): "An opaque entry's presence, absence, placement, contents or mismatch with an advertisement MUST NOT by itself invalidate a KeyPackage in an Add, LeafNode, proposal, Commit or Welcome."
  - `app-components/README.md#which-rules-apply@L358-L359/9` (app-components/README.md L358-L359, disposition `verified`, status `normative`): "When rewriting a dictionary, a client MUST NOT parse, normalize, sort inside, partially copy or re-encode opaque data."
  - `app-components/README.md#which-rules-apply@L364-L364/11` (app-components/README.md L364-L364, disposition `verified`, status `normative`): "A local refusal to use it MUST NOT veto an otherwise valid shared transition."

### P-COMP-OPAQUE-UPDATE-01 — Opaque update/remove semantics, GroupContextExtensions dictionary prohibition, AppEphemeral rejection and conformance rejections

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_OPAQUE_UPDATE_01`.
- Formal statement: An update sets the entire entry to exactly the supplied bytes including empty values, a remove deletes an existing entry and MUST fail if absent, and untargeted entries stay unchanged; a GroupContextExtensions proposal MUST NOT add, remove or change the dictionary if current or proposed GroupContext requires app_data_update; clients MUST NOT send and MUST reject all AppEphemeral proposals; for 0x800f and 0x8013 a non-admin proposal even when referenced by an admin, a non-admin Commit, two operations on the same id, removal of an absent entry and a dictionary change via GroupContextExtensions while AppDataUpdate is required are rejected (app-components/README.md L376-L377/2, L378-L379/3, L382/4,/4.2, L399-L401/3).
- Expected falsification / finding: An update fails to set supplied bytes, an absent-entry remove succeeds, a required-dictionary GroupContextExtensions changes the dictionary, an AppEphemeral proposal is sent or accepted, or a listed non-admin/duplicate/absent/dictionary conformance case is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#conformance-cases@L399-L401/3` (app-components/README.md L399-L401, disposition `verified`, status `normative`): "- For `0x800f` and `0x8013`, reject a non-admin proposal even if an admin references it, a non-admin Commit of an admin proposal, two operations on the same id, removal of an absent entry, or a dictionary change via GroupContextExtensions where AppDataUpdate is required."
  - `app-components/README.md#opaque-groupcontext-updates@L376-L377/2` (app-components/README.md L376-L377, disposition `verified`, status `normative`): "A `remove` deletes an existing entry and MUST fail if the entry is absent."
  - `app-components/README.md#opaque-groupcontext-updates@L378-L379/3` (app-components/README.md L378-L379, disposition `verified`, status `normative`): "- If the current or proposed GroupContext requires `app_data_update`, a GroupContextExtensions proposal MUST NOT add, remove or change the dictionary."
  - `app-components/README.md#opaque-groupcontext-updates@L382-L382/4` (app-components/README.md L382-L382, disposition `verified`, status `normative`): "Clients MUST NOT send and MUST reject all `AppEphemeral` proposals."
  - `app-components/README.md#opaque-groupcontext-updates@L382-L382/4.2` (app-components/README.md L382-L382, disposition `verified`, status `normative`): "Clients MUST NOT send and MUST reject all `AppEphemeral` proposals."

### P-COMP-OPAQUE-USE-01 — Optional data validated under owning rules before use and invalid data supplies no verified value

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_OPAQUE_USE_01`.
- Formal statement: A client MUST validate optional data under its owning rules before using it, including for invitation selection, pinning or key transfer; invalid data supplies no verified value (app-components/README.md L362-L363/10).
- Expected falsification / finding: Optional data is used without owning-rule validation or invalid data supplies a verified value or is permitted for use.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#which-rules-apply@L362-L363/10` (app-components/README.md L362-L363, disposition `verified`, status `normative`): "A client MUST validate optional data under its owning rules before using it, including for invitation selection, pinning or key transfer."

### P-COMP-PLACEMENT-01 — AppDataUpdate targets only the GroupContext dictionary

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_PLACEMENT_01`.
- Formal statement: An AppDataUpdate targets only the GroupContext dictionary and MUST NOT be used or reinterpreted as an update mechanism for a LeafNode, KeyPackage, or GroupInfo component (app-components/README.md L104-L105/4).
- Expected falsification / finding: An AppDataUpdate targeting LeafNode, KeyPackage or GroupInfo is accepted or reinterpreted as an update for that component.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#placement@L104-L105/4` (app-components/README.md L104-L105, disposition `verified`, status `normative`): "It MUST NOT be used or reinterpreted as an update mechanism for a LeafNode, KeyPackage, or GroupInfo component."

### P-COMP-REMOVE-01 — Required-state removal list clearing, atomic unrequire/remove and 0x0001 removal rejection

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_REMOVE_01`.
- Formal statement: Removal of required GroupContext state MUST leave its component out of the resulting required list; one authorized Commit MAY atomically update app_components to stop requiring a component and remove it unless the owning component freezes stricter sequencing; removal of 0x0001 is rejected (app-components/README.md L309/1, L310-L312/2, L330/13).
- Expected falsification / finding: Required state is removed while its component remains required, atomic unrequire/remove is allowed despite frozen sequencing, or removal of 0x0001 is not rejected.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-removal@L309-L309/1` (app-components/README.md L309-L309, disposition `verified`, status `normative`): "Removal of required GroupContext state MUST leave its component out of the resulting required list."
  - `app-components/README.md#groupcontext-removal@L310-L312/2` (app-components/README.md L310-L312, disposition `verified`, status `normative`): "One authorized Commit MAY atomically update `app_components` to stop requiring a component and remove that component from the dictionary unless the owning component freezes stricter legacy sequencing."
  - `app-components/README.md#which-rules-apply@L330-L330/13` (app-components/README.md L330-L330, disposition `verified`, status `normative`): "Reject its removal."

### P-COMP-REQUIRED-SET-01 — Required component set for Marmot groups, Nostr-routed groups and new groups

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_REQUIRED_SET_01`.
- Formal statement: marmot.group.admin-policy.v1 and at least one account identity proof component (0x8009 or 0x8011) are required for every Marmot group; marmot.transport.nostr.routing.v1 is required for Nostr-routed groups; the retired agent-text-stream.quic component must not be included in new groups (app-components/README.md L496-L498/4, L501/5, L503/2).
- Expected falsification / finding: A Marmot group omits admin-policy or both account identity proof components, a Nostr-routed group omits nostr routing, or a new group includes retired agent-text-stream.quic.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#resolved-direction@L496-L498/4` (app-components/README.md L496-L498, disposition `verified`, status `normative`): "- `marmot.group.admin-policy.v1` and at least one account identity proof component (`0x8009` `marmot.member.account-identity-proof.v2` or `0x8011` `marmot.member.account-identity-proof.v3`) are required for every Marmot group."
  - `app-components/README.md#resolved-direction@L501-L501/5` (app-components/README.md L501-L501, disposition `verified`, status `normative`): "- `marmot.transport.nostr.routing.v1` is required for Nostr-routed Marmot groups."
  - `app-components/README.md#resolved-direction@L503-L503/2` (app-components/README.md L503-L503, disposition `verified`, status `normative`): "New groups MUST NOT include it."

### P-COMP-SPECIAL-ID-01 — Special component-id acceptance rules for 0x0001, 0x0002, 0x0004, forbidden requirements and 0x8013/0x8014

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_SPECIAL_ID_01`.
- Formal statement: 0x0001 requires a valid draft-10 ComponentsList and rejects removal; 0x0002 rejects GroupContext safe_aad including an empty list; 0x0004 accepts an empty KeyPackage entry as last-resort marker and rejects a nonempty one while other locations stay opaque; requirements for 0x0000, 0x0003, 0x0005, 0x800a, 0x0004, 0x8013 and 0x8014 are rejected (app-components/README.md L330/12, L331/14, L332/15, L346/16, L405/7).
- Expected falsification / finding: A malformed ComponentsList, 0x0001 removal, GroupContext safe_aad entry, nonempty KeyPackage 0x0004 entry or requirement for a forbidden/never-required id is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#conformance-cases@L405-L405/7` (app-components/README.md L405-L405, disposition `verified`, status `normative`): "Reject requiring `0x8013` or `0x8014`."
  - `app-components/README.md#which-rules-apply@L330-L330/12` (app-components/README.md L330-L330, disposition `verified`, status `normative`): "\| `0x0001` \| Require a valid draft-10 `ComponentsList` and apply [negotiation](#negotiation) to the LeafNode support list and GroupContext required list."
  - `app-components/README.md#which-rules-apply@L331-L331/14` (app-components/README.md L331-L331, disposition `verified`, status `normative`): "Reject GroupContext `safe_aad`, including an empty list, and every AppDataUpdate targeting it."
  - `app-components/README.md#which-rules-apply@L332-L332/15` (app-components/README.md L332-L332, disposition `verified`, status `normative`): "Reject a nonempty entry there."
  - `app-components/README.md#which-rules-apply@L346-L346/16` (app-components/README.md L346-L346, disposition `verified`, status `normative`): "Reject requirements for those ids or `0x0004`."

### P-COMP-SUPPORT-01 — Component support advertising, dropping, required retention and stale-leaf replacement

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_SUPPORT_01`.
- Formal statement: Replacement LeafNodes SHOULD advertise every supported component id and MUST advertise every required id; clients MUST NOT advertise unsupported ids; a client dropping support stops advertising it in new KeyPackages and SHOULD stop advertising it in the next replacement LeafNode where not required; a client MUST NOT drop a component required by a group it belongs to; a client with a stale own leaf SHOULD replace it (app-components/README.md L146-L147/1, L149/3, L149-L151/4, L151-L153/5, L156-L157/6).
- Expected falsification / finding: A client advertises an unsupported id, fails to advertise supported/required ids on replacement, keeps advertising a dropped id where unrequired, drops a required id while a member, or leaves a stale own leaf unreplaced.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#advertising-support@L146-L147/1` (app-components/README.md L146-L147, disposition `verified`, status `normative`): "When a client creates a replacement LeafNode for its own leaf, it SHOULD advertise every component id it currently supports."
  - `app-components/README.md#advertising-support@L149-L149/3` (app-components/README.md L149-L149, disposition `verified`, status `normative`): "A client MUST NOT advertise a component id it does not support."
  - `app-components/README.md#advertising-support@L149-L151/4` (app-components/README.md L149-L151, disposition `verified`, status `normative`): "A client that drops support for a component id stops advertising it in new KeyPackages, and SHOULD stop advertising it in its next replacement LeafNode in each group that does not require it."
  - `app-components/README.md#advertising-support@L151-L153/5` (app-components/README.md L151-L153, disposition `verified`, status `normative`): "A client MUST NOT drop support for a component id that a group it belongs to requires: it keeps supporting that component while it remains a member, or leaves the group first ([../protocol-core/member-departure.md](../protocol-core/member-departure.md))."
  - `app-components/README.md#advertising-support@L156-L157/6` (app-components/README.md L156-L157, disposition `verified`, status `normative`): "A client whose own leaf in a group advertises fewer component ids than it supports SHOULD replace that leaf, for example with a self-update Commit."

### P-COMP-UNKNOWN-01 — Opaque rule for unrequired ids; owning-document rules apply even when optional where upstream says so

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/components.qnt`; property module: `properties/components_properties.qnt`; predicate: `P_COMP_UNKNOWN_01`.
- Formal statement: An unimplemented id is never required. Under the opaque rule an update stores exactly the supplied value and never changes the required list. For ids whose owning document applies even when optional, owner-invalid bytes invalidate the Commit and owner-valid bytes are accepted although the id is not required (app-components/README.md L333-334, L352, L377).
- Expected falsification / finding: An update to a registered but unrequired component is rejected as inactive or handled as opaque where the owning document applies, or opaque data is interpreted.
- Bounds/abstraction: `{"constants":{"components":4,"unknownComponent":"c99"},"soundness_note":"Bounded unknown/registered component scenarios."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#which-rules-apply@L334-L334/19` (app-components/README.md L334-L334, disposition `verified`, status `normative`): "\| `0x8001..0x8009`, `0x800b`, `0x800c`, `0x8010` \| Apply the [owning documents](../foundation/registries.md) even when optional. This preserves existing validation of group metadata, v2 proofs, lifecycle and ReInit. \|"
  - `app-components/README.md#which-rules-apply@L335-L335/20` (app-components/README.md L335-L335, disposition `verified`, status `normative`): "\| All other ids \| Use the opaque rule below while unrequired. This includes [v3 proofs](./account-identity-proof-v3.md#deterministic-mls-validation) (`0x8011`), unassigned ids, GREASE values, withdrawn `0x800a`, and never-required `0x800f`, `0x8013` and `0x8014`. \|"
  - `app-components/README.md#which-rules-apply@L352-L353/6` (app-components/README.md L352-L353, disposition `verified`, status `normative`): "A client MUST reject an unsupported or forbidden requirement even if no entry exists."

### P-COMP-UPDATE-FORM-01 — AppDataUpdate proposals may be inline or standalone referenced by a Commit

- Status: `active`; claimed evidence class: `decision-table-check`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/component_rules.qnt`; property module: `properties/component_rules_properties.qnt`; predicate: `P_COMP_UPDATE_FORM_01`.
- Formal statement: AppDataUpdate proposals MAY appear inline in a Commit or as standalone MLS proposals later referenced by a Commit (app-components/README.md L281/5, L505/3).
- Expected falsification / finding: A valid inline update or a valid standalone update referenced by the Commit is rejected, or an unreferenced/invalid update is accepted.
- Bounds/abstraction: `{"constants":{},"soundness_note":"Finite symbolic event-template slice over 23 recorded event branches; MLS byte encodings, cryptography, transports, storage and UI presentation are abstracted."}`
- Cited sentences (owning obligations, side by side):
  - `app-components/README.md#groupcontext-update-processing@L281-L281/5` (app-components/README.md L281-L281, disposition `verified`, status `normative`): "AppDataUpdate proposals MAY appear inline in a Commit or as standalone MLS proposals later referenced by a Commit."
  - `app-components/README.md#resolved-direction@L505-L505/3` (app-components/README.md L505-L505, disposition `verified`, status `normative`): "- AppDataUpdate proposals MAY be inline or standalone."

## Models

- `protocol/component_rules.qnt` — properties: P-COMP-ACTIVATION-01, P-COMP-COMMON-AUTH-01, P-COMP-CONF-ACTIVATION-01, P-COMP-CONF-WRAPKEY-01, P-COMP-DETERM-01, P-COMP-DIFF-01, P-COMP-INDEP-01, P-COMP-NEGOTIATION-01, P-COMP-OPAQUE-01, P-COMP-OPAQUE-UPDATE-01, P-COMP-OPAQUE-USE-01, P-COMP-PLACEMENT-01, P-COMP-REMOVE-01, P-COMP-REQUIRED-SET-01, P-COMP-SPECIAL-ID-01, P-COMP-SUPPORT-01, P-COMP-UPDATE-FORM-01; evidence classes: decision-table-check; model review: UNREVIEWED
- `protocol/components.qnt` — properties: P-COMP-ACT-01, P-COMP-DET-01, P-COMP-UNKNOWN-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

- Claim `C-COMPONENTS` (status `active`, relationship `all_hold`): Component activation requires support from every non-blank leaf, unknown required ids fail closed while unknown unrequired entries are preserved opaquely without enabling a feature, and updates apply deterministically once.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
