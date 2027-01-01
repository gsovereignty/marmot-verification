# Independent review packet — protocol-core/group-setup.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `normative`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 44; out-of-scope: 5, tested: 1, verified: 38.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `protocol-core/group-setup.md#admin-policy@L152-L153/2` | DECLARATIVE | A settings update that would leave the group with no active admin (defined in [../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md)) is invalid. (`protocol-core/group-setup.md` L152-L153) | verified | P-SETUP-ADMIN-01 |  |
| `protocol-core/group-setup.md#admin-policy@L155-L155/1` | MUST | Admins who want to use SelfRemove MUST first leave the admin list through an admin-policy update. (`protocol-core/group-setup.md` L155-L155) | verified | P-SETUP-ADMIN-01 |  |
| `protocol-core/group-setup.md#behavior@L21-L22/1` | MUST NOT | That id is private group security state and MUST NOT be published through a transport envelope unless a future document explicitly changes that rule. (`protocol-core/group-setup.md` L21-L22) | tested |  | obligation-protocol-core_group-setup_md-behavior-L21-L22_1-1, obligation-protocol-core_group-setup_md-behavior-L21-L22_1-2 |
| `protocol-core/group-setup.md#behavior@L25-L25/2` | MUST NOT | A group MUST NOT be created with features that the initial members cannot process. (`protocol-core/group-setup.md` L25-L25) | verified | P-SETUP-FEATURES-01 |  |
| `protocol-core/group-setup.md#behavior@L27-L28/3` | MUST NOT | A client MUST NOT treat local UI preferences, locally observed delivery data, or cached transport data as group settings. (`protocol-core/group-setup.md` L27-L28) | verified | P-SETUP-AUTHSTATE-01 |  |
| `protocol-core/group-setup.md#behavior@L30-L30/4` | MUST | At creation, the GroupContext MUST include the `required_capabilities` and `app_data_dictionary` extensions. (`protocol-core/group-setup.md` L30-L30) | verified | P-SETUP-CONTEXT-01 |  |
| `protocol-core/group-setup.md#behavior@L30-L32/5` | MUST | The `app_data_dictionary` MUST contain `marmot.group.admin-policy.v1` and the other required GroupContext component entries selected by the feature set. (`protocol-core/group-setup.md` L30-L32) | verified | P-SETUP-CONTEXT-01 |  |
| `protocol-core/group-setup.md#behavior@L32-L35/6` | MUST | The GroupContext `app_components` list MUST require at least one account identity proof component — `marmot.member.account-identity-proof.v3` (`0x8011`), `marmot.member.account-identity-proof.v2` (`0x8009`), or both — together with `marmot.group.admin-policy.v1` and every other component required by the selected feature set, including any required component whose data appears only in member LeafNodes rather than in the GroupContext dictionary. (`protocol-core/group-setup.md` L32-L35) | verified | P-SETUP-CONTEXT-01 |  |
| `protocol-core/group-setup.md#behavior@L36-L38/7` | SHOULD | Subject to the [device group link profile](../features/device-group.md#link-profile), the creator SHOULD require `{0x8011}` (without `0x8009`) whenever the creator and every selected initial invitee advertise `0x8011` and carry valid `LeafNode[0x8011]` proofs, and otherwise falls back to `{0x8009}`. (`protocol-core/group-setup.md` L36-L38) | verified | P-SETUP-PROOF-PREF-01 |  |
| `protocol-core/group-setup.md#behavior@L40-L41/8` | MUST | Newly created groups MUST also require component id `0x800c` and contain `marmot.group.lifecycle.v1 = active`. (`protocol-core/group-setup.md` L40-L41) | verified | P-SETUP-LIFECYCLE-01 |  |
| `protocol-core/group-setup.md#behavior@L45-L46/9` | MUST | A creator whose client supports `marmot.group.account-devices.v1` (`0x800d`) MUST require it in a new group when the creator's own leaf, and every KeyPackage in the founding Add Commit if there is one, advertise it. (`protocol-core/group-setup.md` L45-L46) | verified | P-SETUP-DEVICES-01 |  |
| `protocol-core/group-setup.md#behavior@L49-L50/10` | MUST | For a confirmed `0x0020` [device link](../features/device-group.md#link-profile), the joiner MUST refuse a Welcome that omits this requirement. (`protocol-core/group-setup.md` L49-L50) | verified | P-SETUP-DEVICES-01 |  |
| `protocol-core/group-setup.md#behavior@L50-L51/11` | MUST NOT | Otherwise a joiner MUST NOT reject a Welcome solely because the group omits it. (`protocol-core/group-setup.md` L50-L51) | verified | P-SETUP-DEVICES-01 |  |
| `protocol-core/group-setup.md#behavior@L54-L57/12` | MUST | Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry. (`protocol-core/group-setup.md` L54-L57) | verified | P-SETUP-LIFETIME-01 |  |
| `protocol-core/group-setup.md#behavior@L54-L57/12.2` | MUST | Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry. (`protocol-core/group-setup.md` L54-L57) | verified | P-SETUP-LIFETIME-01 |  |
| `protocol-core/group-setup.md#behavior@L54-L57/12.3` | MUST | Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry. (`protocol-core/group-setup.md` L54-L57) | verified | P-SETUP-LIFETIME-01 |  |
| `protocol-core/group-setup.md#behavior@L58-L62/14` | DECLARATIVE | A Commit that violates any of those invariants, including a Commit that changes `app_components`, is invalid under [../app-components/account-identity-proof-v2.md](../app-components/account-identity-proof-v2.md), [../app-components/account-identity-proof-v3.md](../app-components/account-identity-proof-v3.md), and [../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md). (`protocol-core/group-setup.md` L58-L62) | verified | P-SETUP-LIFETIME-01 |  |
| `protocol-core/group-setup.md#behavior@L64-L65/13` | MUST | Every current-profile group MUST list the `app_data_update` proposal type (`0x0008`) in `required_capabilities.proposals`, and every member KeyPackage and LeafNode capability list MUST advertise it. (`protocol-core/group-setup.md` L64-L65) | verified | P-SETUP-CONTEXT-01 |  |
| `protocol-core/group-setup.md#behavior@L64-L65/13.2` | MUST | Every current-profile group MUST list the `app_data_update` proposal type (`0x0008`) in `required_capabilities.proposals`, and every member KeyPackage and LeafNode capability list MUST advertise it. (`protocol-core/group-setup.md` L64-L65) | verified | P-SETUP-CONTEXT-01 |  |
| `protocol-core/group-setup.md#creation-flow@L101-L101/8` | MUST | If the selected transport requires signed group routing state, creation MUST include that transport's routing component. (`protocol-core/group-setup.md` L101-L101) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L103-L103/9` | MUST | If the group has a human-visible profile, creation MUST include `marmot.group.profile.v1`. (`protocol-core/group-setup.md` L103-L103) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L105-L106/10` | MUST | If the group has a Blossom-backed group image, creation MUST include `marmot.group.blossom.image.v1`; a group that references an avatar by plain URL instead MUST include `marmot.group.avatar-url.v1`. (`protocol-core/group-setup.md` L105-L106) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L105-L106/10.2` | MUST | If the group has a Blossom-backed group image, creation MUST include `marmot.group.blossom.image.v1`; a group that references an avatar by plain URL instead MUST include `marmot.group.avatar-url.v1`. (`protocol-core/group-setup.md` L105-L106) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L108-L108/11` | MUST | If the group has disappearing messages, creation MUST include `marmot.group.message-retention.v1`. (`protocol-core/group-setup.md` L108-L108) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L110-L110/12` | MUST | If the application profile supports encrypted media, creation MUST include `marmot.group.encrypted-media.v2`. (`protocol-core/group-setup.md` L110-L110) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L110-L112/15` | DECLARATIVE | This is an application-profile choice: the encrypted-media component is required for new app groups created under a media-capable profile, not by the bare protocol. (`protocol-core/group-setup.md` L110-L112) | out-of-scope (Application-profile choice statement, not a bare-protocol requirement.) |  |  |
| `protocol-core/group-setup.md#creation-flow@L112-L112/13` | MAY | A non-media group MAY omit it. (`protocol-core/group-setup.md` L112-L112) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L114-L114/14` | MUST NOT | Creation MUST NOT include the retired `marmot.group.agent-text-stream.quic.v1`. (`protocol-core/group-setup.md` L114-L114) | verified | P-SETUP-COMPONENTS-01 |  |
| `protocol-core/group-setup.md#creation-flow@L114-L116/16` | DECLARATIVE | Its [Retirement](../app-components/agent-text-stream-quic-v1.md#retirement) section says how clients keep supporting it in existing groups that require it. (`protocol-core/group-setup.md` L114-L116) | out-of-scope (Cross-reference to retirement guidance.) |  |  |
| `protocol-core/group-setup.md#creation-flow@L75-L76/1` | MUST | The initial admin policy MUST contain the creator's Marmot account identity and MAY contain other initial members. (`protocol-core/group-setup.md` L75-L76) | verified | P-SETUP-ADMIN-01 |  |
| `protocol-core/group-setup.md#creation-flow@L75-L76/1.2` | MAY | The initial admin policy MUST contain the creator's Marmot account identity and MAY contain other initial members. (`protocol-core/group-setup.md` L75-L76) | verified | P-SETUP-ADMIN-01 |  |
| `protocol-core/group-setup.md#creation-flow@L84-L84/2` | MUST | - if a required feature pins the ciphersuite, the creator MUST use that suite. (`protocol-core/group-setup.md` L84-L84) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#creation-flow@L84-L85/3` | MUST | A device group (`0x800e`) MUST use the [link profile](../features/device-group.md#link-profile) and the exact confirmed KeyPackage. (`protocol-core/group-setup.md` L84-L85) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#creation-flow@L87-L89/4` | MUST | - for a one-member creation with no initial invitees that no required feature pins, the creator MUST select `0x0001` while KeyPackages are published and exchanged only for `0x0001` (otherwise neither other accounts nor the account's own devices could be added later); (`protocol-core/group-setup.md` L87-L89) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#creation-flow@L90-L93/5` | SHOULD | - for a founding creation with initial invitees that no required feature pins, the creator SHOULD select the highest-preference registered ciphersuite that the creator supports and for which every intended initial invitee (including every selected device when an account has multiple devices) has a valid, compatible KeyPackage using that ciphersuite, falling back to `0x0001` when no higher-preference suite covers all of them. (`protocol-core/group-setup.md` L90-L93) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#creation-flow@L93-L96/6` | MUST NOT | (Until multi-suite publication slots exist, devices keep publishing `0x0001` in their single slot.) If no single registered ciphersuite has valid compatible KeyPackages across all intended invitees, the creator MUST NOT mix ciphersuites; invitees lacking a compatible KeyPackage in the chosen suite are excluded or rejected per invite policy. (`protocol-core/group-setup.md` L93-L96) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#creation-flow@L98-L98/7` | MUST | Every KeyPackage in the founding Add Commit MUST use the group's selected ciphersuite. (`protocol-core/group-setup.md` L98-L98) | verified | P-SETUP-CIPHER-01 |  |
| `protocol-core/group-setup.md#group-construction-and-settings@L5-L5/1` | MUST | This document describes group creation and the signed settings every member MUST agree on. (`protocol-core/group-setup.md` L5-L5) | out-of-scope (Descriptive document-scope sentence.) |  |  |
| `protocol-core/group-setup.md#required-capability-changes@L135-L136/1` | MAY | Only an active admin MAY send that proposal as a standalone proposal, and only an active admin MAY commit the change. (`protocol-core/group-setup.md` L135-L136) | verified | P-SETUP-REQCAP-01 |  |
| `protocol-core/group-setup.md#required-capability-changes@L135-L136/1.2` | MAY | Only an active admin MAY send that proposal as a standalone proposal, and only an active admin MAY commit the change. (`protocol-core/group-setup.md` L135-L136) | verified | P-SETUP-REQCAP-01 |  |
| `protocol-core/group-setup.md#required-capability-changes@L144-L145/2` | MUST NOT | A client MUST NOT apply the changed GroupContext before the publication obligation succeeds. (`protocol-core/group-setup.md` L144-L145) | verified | P-SETUP-REQCAP-01 |  |
| `protocol-core/group-setup.md#updates@L126-L126/1` | MAY | A component MAY define a looser rule, but it MUST say so explicitly. (`protocol-core/group-setup.md` L126-L126) | out-of-scope (Requirement on component document authors to state a looser rule explicitly.) |  |  |
| `protocol-core/group-setup.md#updates@L126-L126/1.2` | MUST | A component MAY define a looser rule, but it MUST say so explicitly. (`protocol-core/group-setup.md` L126-L126) | out-of-scope (Requirement on component document authors to state a looser rule explicitly.) |  |  |
| `protocol-core/group-setup.md#updates@L128-L130/2` | DECLARATIVE | Self-update Commits, dedicated SelfRemove-only Commits, and same-account Commits in a group that requires `marmot.group.account-devices.v1` do not change group settings and do not require admin authorization ([group-messaging.md](./group-messaging.md), "Commit authorization"). (`protocol-core/group-setup.md` L128-L130) | verified | P-SETUP-ADMIN-01 |  |

## Properties and cited sentences side by side

### P-SETUP-ADMIN-01 — Initial and updated admin policy, admin-gated settings, SelfRemove step-down and device same-account exception

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_ADMIN_01`.
- Formal statement: Accepted creation admins contain the creator identity and only initial members; every group has nonempty admins drawn from members; component settings updates are admin-gated; self-update, SelfRemove-only and same-account device commits do not change group settings and, for same-account in a group requiring 0x800d, need no admin authority; a SelfRemove-only commit by a current admin is rejected; an admin-policy update leaving zero active admins is rejected (group-setup.md L75-L76, L128-L130, L152-L155).
- Expected falsification / finding: A non-admin changes group settings, an admin uses SelfRemove without leaving the admin list, or an admin set becomes empty.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Account-role and admin-event abstraction; admin key bytes and MLS leaf identity proofs are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#admin-policy@L152-L153/2` (protocol-core/group-setup.md L152-L153, disposition `verified`, status `normative`): "A settings update that would leave the group with no active admin (defined in [../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md)) is invalid."
  - `protocol-core/group-setup.md#admin-policy@L155-L155/1` (protocol-core/group-setup.md L155-L155, disposition `verified`, status `normative`): "Admins who want to use SelfRemove MUST first leave the admin list through an admin-policy update."
  - `protocol-core/group-setup.md#creation-flow@L75-L76/1` (protocol-core/group-setup.md L75-L76, disposition `verified`, status `normative`): "The initial admin policy MUST contain the creator's Marmot account identity and MAY contain other initial members."
  - `protocol-core/group-setup.md#creation-flow@L75-L76/1.2` (protocol-core/group-setup.md L75-L76, disposition `verified`, status `normative`): "The initial admin policy MUST contain the creator's Marmot account identity and MAY contain other initial members."
  - `protocol-core/group-setup.md#updates@L128-L130/2` (protocol-core/group-setup.md L128-L130, disposition `verified`, status `normative`): "Self-update Commits, dedicated SelfRemove-only Commits, and same-account Commits in a group that requires `marmot.group.account-devices.v1` do not change group settings and do not require admin authorization ([group-messaging.md](./group-messaging.md), "Commit authorization")."

### P-SETUP-AUTHSTATE-01 — Local preferences, observed delivery data and cached transport data are not group settings

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_AUTHSTATE_01`.
- Formal statement: A setting event is accepted exactly when its source is authenticated_group_state; local UI preference, observed delivery and cached transport sources are always rejected and never enter applied settings (group-setup.md L27-L28).
- Expected falsification / finding: A local preference, observed delivery value or cached transport value is accepted as a group setting.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Setting-source event abstraction; component state bytes are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L27-L28/3` (protocol-core/group-setup.md L27-L28, disposition `verified`, status `normative`): "A client MUST NOT treat local UI preferences, locally observed delivery data, or cached transport data as group settings."

### P-SETUP-CIPHER-01 — Ciphersuite selection follows pin, device-group, one-member and highest-preference covering rules without mixing

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_CIPHER_01`.
- Formal statement: Every accepted creation selects the pinned suite when a required feature pins it, the link-profile confirmed suite for device groups, 0x0001 for one-member groups with no pin, otherwise the highest-preference registered suite supported by the creator and covering every intended initial invitee with compatible KeyPackages, falling back to 0x0001; founding Add Commit KeyPackages use only the selected suite; invitees lacking a compatible KeyPackage are excluded or rejected per invite policy (group-setup.md L84-L98).
- Expected falsification / finding: Creation selects a non-preferred, pinned-violating or mixed ciphersuite or includes an incompatible invitee.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Finite ciphersuite-set abstraction; KeyPackage compatibility bytes and MLS encryption are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#creation-flow@L84-L84/2` (protocol-core/group-setup.md L84-L84, disposition `verified`, status `normative`): "- if a required feature pins the ciphersuite, the creator MUST use that suite."
  - `protocol-core/group-setup.md#creation-flow@L84-L85/3` (protocol-core/group-setup.md L84-L85, disposition `verified`, status `normative`): "A device group (`0x800e`) MUST use the [link profile](../features/device-group.md#link-profile) and the exact confirmed KeyPackage."
  - `protocol-core/group-setup.md#creation-flow@L87-L89/4` (protocol-core/group-setup.md L87-L89, disposition `verified`, status `normative`): "- for a one-member creation with no initial invitees that no required feature pins, the creator MUST select `0x0001` while KeyPackages are published and exchanged only for `0x0001` (otherwise neither other accounts nor the account's own devices could be added later);"
  - `protocol-core/group-setup.md#creation-flow@L90-L93/5` (protocol-core/group-setup.md L90-L93, disposition `verified`, status `normative`): "- for a founding creation with initial invitees that no required feature pins, the creator SHOULD select the highest-preference registered ciphersuite that the creator supports and for which every intended initial invitee (including every selected device when an account has multiple devices) has a valid, compatible KeyPackage using that ciphersuite, falling back to `0x0001` when no higher-preference suite covers all of them."
  - `protocol-core/group-setup.md#creation-flow@L93-L96/6` (protocol-core/group-setup.md L93-L96, disposition `verified`, status `normative`): "(Until multi-suite publication slots exist, devices keep publishing `0x0001` in their single slot.) If no single registered ciphersuite has valid compatible KeyPackages across all intended invitees, the creator MUST NOT mix ciphersuites; invitees lacking a compatible KeyPackage in the chosen suite are excluded or rejected per invite policy."
  - `protocol-core/group-setup.md#creation-flow@L98-L98/7` (protocol-core/group-setup.md L98-L98, disposition `verified`, status `normative`): "Every KeyPackage in the founding Add Commit MUST use the group's selected ciphersuite."

### P-SETUP-COMPONENTS-01 — Feature-selected components are required at creation and the retired agent-text-stream component is excluded

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_COMPONENTS_01`.
- Formal statement: Accepted creation includes lifecycle 0x800c and the routing, profile, blossom-image, avatar-url, message-retention or encrypted-media.v2 components selected by the feature set and profile (encrypted-media.v2 required when the media profile is supported and omittable by non-media groups); it never includes the retired agent-text-stream.quic component and attempts to include it are rejected (group-setup.md L101-L114).
- Expected falsification / finding: A selected feature's required component is absent or the retired component is included in creation.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Feature-flag and component-id abstraction; component payload bytes are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#creation-flow@L101-L101/8` (protocol-core/group-setup.md L101-L101, disposition `verified`, status `normative`): "If the selected transport requires signed group routing state, creation MUST include that transport's routing component."
  - `protocol-core/group-setup.md#creation-flow@L103-L103/9` (protocol-core/group-setup.md L103-L103, disposition `verified`, status `normative`): "If the group has a human-visible profile, creation MUST include `marmot.group.profile.v1`."
  - `protocol-core/group-setup.md#creation-flow@L105-L106/10` (protocol-core/group-setup.md L105-L106, disposition `verified`, status `normative`): "If the group has a Blossom-backed group image, creation MUST include `marmot.group.blossom.image.v1`; a group that references an avatar by plain URL instead MUST include `marmot.group.avatar-url.v1`."
  - `protocol-core/group-setup.md#creation-flow@L105-L106/10.2` (protocol-core/group-setup.md L105-L106, disposition `verified`, status `normative`): "If the group has a Blossom-backed group image, creation MUST include `marmot.group.blossom.image.v1`; a group that references an avatar by plain URL instead MUST include `marmot.group.avatar-url.v1`."
  - `protocol-core/group-setup.md#creation-flow@L108-L108/11` (protocol-core/group-setup.md L108-L108, disposition `verified`, status `normative`): "If the group has disappearing messages, creation MUST include `marmot.group.message-retention.v1`."
  - `protocol-core/group-setup.md#creation-flow@L110-L110/12` (protocol-core/group-setup.md L110-L110, disposition `verified`, status `normative`): "If the application profile supports encrypted media, creation MUST include `marmot.group.encrypted-media.v2`."
  - `protocol-core/group-setup.md#creation-flow@L112-L112/13` (protocol-core/group-setup.md L112-L112, disposition `verified`, status `normative`): "A non-media group MAY omit it."
  - `protocol-core/group-setup.md#creation-flow@L114-L114/14` (protocol-core/group-setup.md L114-L114, disposition `verified`, status `normative`): "Creation MUST NOT include the retired `marmot.group.agent-text-stream.quic.v1`."

### P-SETUP-CONTEXT-01 — Creation includes required extensions, admin policy and selected required components including leaf-only account proofs

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_CONTEXT_01`.
- Formal statement: Accepted creation has required_capabilities and app_data_dictionary extensions; the dictionary contains admin-policy and every selected GroupContext data component; app_components requires admin-policy, lifecycle and at least one account-proof component while account proofs stay out of the GroupContext dictionary; current-profile groups list app_data_update (0x0008) and member KP/LeafNode capabilities advertise it (group-setup.md L30-L35, L64-L65).
- Expected falsification / finding: A created GroupContext omits a required extension, dictionary entry, account-proof component or 0x0008 capability advertisement.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Component-id and dictionary-entry abstraction; exact bytes and MLS extensions draft encoding are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L30-L30/4` (protocol-core/group-setup.md L30-L30, disposition `verified`, status `normative`): "At creation, the GroupContext MUST include the `required_capabilities` and `app_data_dictionary` extensions."
  - `protocol-core/group-setup.md#behavior@L30-L32/5` (protocol-core/group-setup.md L30-L32, disposition `verified`, status `normative`): "The `app_data_dictionary` MUST contain `marmot.group.admin-policy.v1` and the other required GroupContext component entries selected by the feature set."
  - `protocol-core/group-setup.md#behavior@L32-L35/6` (protocol-core/group-setup.md L32-L35, disposition `verified`, status `normative`): "The GroupContext `app_components` list MUST require at least one account identity proof component — `marmot.member.account-identity-proof.v3` (`0x8011`), `marmot.member.account-identity-proof.v2` (`0x8009`), or both — together with `marmot.group.admin-policy.v1` and every other component required by the selected feature set, including any required component whose data appears only in member LeafNodes rather than in the GroupContext dictionary."
  - `protocol-core/group-setup.md#behavior@L64-L65/13` (protocol-core/group-setup.md L64-L65, disposition `verified`, status `normative`): "Every current-profile group MUST list the `app_data_update` proposal type (`0x0008`) in `required_capabilities.proposals`, and every member KeyPackage and LeafNode capability list MUST advertise it."
  - `protocol-core/group-setup.md#behavior@L64-L65/13.2` (protocol-core/group-setup.md L64-L65, disposition `verified`, status `normative`): "Every current-profile group MUST list the `app_data_update` proposal type (`0x0008`) in `required_capabilities.proposals`, and every member KeyPackage and LeafNode capability list MUST advertise it."

### P-SETUP-DEVICES-01 — Account-devices component is required when all founding members advertise it and device-link Welcome omissions are refused

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_DEVICES_01`.
- Formal statement: Accepted creation requires 0x800d when the creator supports it and its own leaf and all founding Add Commit KeyPackages advertise it, and may omit it otherwise; a confirmed 0x0020 device-link joiner rejects a Welcome omitting 0x800d, while an unconfirmed joiner does not reject solely because it is omitted (group-setup.md L45-L51).
- Expected falsification / finding: 0x800d is omitted despite universal founding support, or a confirmed device-link Welcome omission is accepted or an unconfirmed omission rejected.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Advertisement and Welcome-case booleans abstract capability bytes and Welcome encryption, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L45-L46/9` (protocol-core/group-setup.md L45-L46, disposition `verified`, status `normative`): "A creator whose client supports `marmot.group.account-devices.v1` (`0x800d`) MUST require it in a new group when the creator's own leaf, and every KeyPackage in the founding Add Commit if there is one, advertise it."
  - `protocol-core/group-setup.md#behavior@L49-L50/10` (protocol-core/group-setup.md L49-L50, disposition `verified`, status `normative`): "For a confirmed `0x0020` [device link](../features/device-group.md#link-profile), the joiner MUST refuse a Welcome that omits this requirement."
  - `protocol-core/group-setup.md#behavior@L50-L51/11` (protocol-core/group-setup.md L50-L51, disposition `verified`, status `normative`): "Otherwise a joiner MUST NOT reject a Welcome solely because the group omits it."

### P-SETUP-FEATURES-01 — A group is not created with features the initial members cannot process

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_FEATURES_01`.
- Formal statement: Every accepted creation request has required_features supported by the creator and by every included initial invitee (excluding invitees excluded for ciphersuite incompatibility); feature_unsupported rejections occur only when some initial member lacks a required feature (group-setup.md L25).
- Expected falsification / finding: A group is accepted with a required feature unsupported by an initial member.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Feature-name set abstraction over finite creation configs; KeyPackage capability bytes are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L25-L25/2` (protocol-core/group-setup.md L25-L25, disposition `verified`, status `normative`): "A group MUST NOT be created with features that the initial members cannot process."

### P-SETUP-LIFECYCLE-01 — New groups require lifecycle component 0x800c and contain lifecycle state active

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_LIFECYCLE_01`.
- Formal statement: Every accepted creation records lifecycle_component true, lifecycle state active in the dictionary, and includes lifecycle component 0x800c in app_components and the dictionary; every stored group keeps that state (group-setup.md L40-L41).
- Expected falsification / finding: A created group omits 0x800c or records a non-active lifecycle state.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Lifecycle state label abstraction; lifecycle byte encoding is dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L40-L41/8` (protocol-core/group-setup.md L40-L41, disposition `verified`, status `normative`): "Newly created groups MUST also require component id `0x800c` and contain `marmot.group.lifecycle.v1 = active`."

### P-SETUP-LIFETIME-01 — Account-proof, admin-policy and apply-update invariants hold in every resulting epoch

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_LIFETIME_01`.
- Formal statement: Every stored group epoch requires admin-policy 0x8003 in app_components and the dictionary, requires at least one of 0x8009/0x8011, never drops 0x8011 once required, has every member leaf advertise and carry a valid proof for each required account-proof component, and keeps a nonempty admin list; update attempts dropping v3, all account proofs, admin policy or a member proof are rejected and a valid update is accepted (group-setup.md L54-L62).
- Expected falsification / finding: A resulting epoch drops a required account-proof or admin-policy invariant or accepts a violating app_components change.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Epoch component and leaf-proof set abstraction; Commit bytes and MLS validation are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L54-L57/12` (protocol-core/group-setup.md L54-L57, disposition `verified`, status `normative`): "Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry."
  - `protocol-core/group-setup.md#behavior@L54-L57/12.2` (protocol-core/group-setup.md L54-L57, disposition `verified`, status `normative`): "Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry."
  - `protocol-core/group-setup.md#behavior@L54-L57/12.3` (protocol-core/group-setup.md L54-L57, disposition `verified`, status `normative`): "Every resulting epoch MUST require at least one of `{0x8009, 0x8011}` alongside `0x8003` in the GroupContext `app_components` list, every member leaf MUST advertise and carry a valid proof for every required account-proof component, and the GroupContext MUST retain the `marmot.group.admin-policy.v1` entry."
  - `protocol-core/group-setup.md#behavior@L58-L62/14` (protocol-core/group-setup.md L58-L62, disposition `verified`, status `normative`): "A Commit that violates any of those invariants, including a Commit that changes `app_components`, is invalid under [../app-components/account-identity-proof-v2.md](../app-components/account-identity-proof-v2.md), [../app-components/account-identity-proof-v3.md](../app-components/account-identity-proof-v3.md), and [../app-components/admin-policy-v1.md](../app-components/admin-policy-v1.md)."

### P-SETUP-PROOF-PREF-01 — Creator requires v3-only account proof when all support it and otherwise falls back to v2

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_PROOF_PREF_01`.
- Formal statement: Every accepted creation requires only account-identity-proof.v3 (0x8011) when the creator and every included initial invitee advertise 0x8011 and carry valid v3 proofs; otherwise it requires only account-identity-proof.v2 (0x8009) (group-setup.md L36-L38).
- Expected falsification / finding: A v3-capable founding group requires v2, or a v2 fallback group requires v3.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Proof-presence and validity booleans abstract LeafNode proof bytes and cryptography, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#behavior@L36-L38/7` (protocol-core/group-setup.md L36-L38, disposition `verified`, status `normative`): "Subject to the [device group link profile](../features/device-group.md#link-profile), the creator SHOULD require `{0x8011}` (without `0x8009`) whenever the creator and every selected initial invitee advertise `0x8011` and carry valid `LeafNode[0x8011]` proofs, and otherwise falls back to `{0x8009}`."

### P-SETUP-REQCAP-01 — Required-capability proposals and commits are active-admin only and changed GroupContext applies only after publication succeeds

- Status: `active`; claimed evidence class: `model-checked-bounded`; checker: `apalache`; scope: `bounded`; expected outcome: `passed`.
- Owner: `spec-model-author`; reviewer: `assurance-reviewer`; property registration reviewer_approved: `None`; obligation mappings in this packet: reviewed `false`.
- Model: `protocol/group_setup.qnt`; property module: `properties/group_setup_properties.qnt`; predicate: `P_SETUP_REQCAP_01`.
- Formal statement: A proven required-capability proposal or commit is accepted only when the actor is an active admin and non-admin attempts are rejected; applying the changed GroupContext is accepted only after a pending change exists and publication succeeded, and an unpublished apply is rejected without applying context (group-setup.md L135-L145).
- Expected falsification / finding: A non-admin proposes or commits a required-capability change, or changed GroupContext applies before publication succeeds.
- Bounds/abstraction: `{"constants":{"CipherSuites":3,"SettingSources":4},"nonvacuity_scope":"Each listed non-vacuity predicate is reached under bounded simulation on every declared seed.","soundness_note":"Authorization and publication-stage abstraction; MLS GroupContextExtensions bytes and transport publication are dropped, bounded simulation only."}`
- Cited sentences (owning obligations, side by side):
  - `protocol-core/group-setup.md#required-capability-changes@L135-L136/1` (protocol-core/group-setup.md L135-L136, disposition `verified`, status `normative`): "Only an active admin MAY send that proposal as a standalone proposal, and only an active admin MAY commit the change."
  - `protocol-core/group-setup.md#required-capability-changes@L135-L136/1.2` (protocol-core/group-setup.md L135-L136, disposition `verified`, status `normative`): "Only an active admin MAY send that proposal as a standalone proposal, and only an active admin MAY commit the change."
  - `protocol-core/group-setup.md#required-capability-changes@L144-L145/2` (protocol-core/group-setup.md L144-L145, disposition `verified`, status `normative`): "A client MUST NOT apply the changed GroupContext before the publication obligation succeeds."

## Models

- `protocol/group_setup.qnt` — properties: P-SETUP-ADMIN-01, P-SETUP-AUTHSTATE-01, P-SETUP-CIPHER-01, P-SETUP-COMPONENTS-01, P-SETUP-CONTEXT-01, P-SETUP-DEVICES-01, P-SETUP-FEATURES-01, P-SETUP-LIFECYCLE-01, P-SETUP-LIFETIME-01, P-SETUP-PROOF-PREF-01, P-SETUP-REQCAP-01; evidence classes: model-checked-bounded; model review: UNREVIEWED

## Claims and security claims

No claim or security claim cites this document.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
