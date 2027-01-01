# Independent review packet — features/device-pairing.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 25; uncovered: 25.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/device-pairing.md#appendix-a-emoji-table@L446-L446/1` | SHOULD | Clients that translate the descriptions SHOULD take them from that file. (`features/device-pairing.md` L446-L446) | uncovered |  |  |
| `features/device-pairing.md#cancel@L143-L144/1` | MUST | A reader MUST accept any other reason in that format, and treats it as an unknown reason. (`features/device-pairing.md` L143-L144) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L306-L307/1` | MUST NOT | While more than one request is live, an existing device MUST NOT answer any of them and MUST NOT send a Confirm in any session. (`features/device-pairing.md` L306-L307) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L306-L307/1.2` | MUST NOT | While more than one request is live, an existing device MUST NOT answer any of them and MUST NOT send a Confirm in any session. (`features/device-pairing.md` L306-L307) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L309-L309/2` | MAY | A device MAY send Cancel `competing_requests` in sessions it answered. (`features/device-pairing.md` L309-L309) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L311-L311/3` | MAY | A device MAY bound how many requests it tracks. (`features/device-pairing.md` L311-L311) | uncovered |  |  |
| `features/device-pairing.md#confirmations@L228-L228/1` | MUST | A receiver MUST compare MACs in constant time. (`features/device-pairing.md` L228-L228) | uncovered |  |  |
| `features/device-pairing.md#every-session@L341-L341/1` | MUST NOT | It MUST NOT write any of them to persistent storage or logs. (`features/device-pairing.md` L341-L341) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L262-L263/1` | MUST | The publication MUST be the account's, and its decoded `KeyPackageRef` MUST equal the request's `key_package_ref`. (`features/device-pairing.md` L262-L263) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L262-L263/1.2` | MUST | The publication MUST be the account's, and its decoded `KeyPackageRef` MUST equal the request's `key_package_ref`. (`features/device-pairing.md` L262-L263) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L265-L266/2` | MAY | It sends Cancel `cannot_link` where the device group requires it, and MAY send it otherwise. (`features/device-pairing.md` L265-L266) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L272-L272/5` | DECLARATIVE | - if the shared secret is invalid, it sends Cancel `unexpected_message` and ends the session; (`features/device-pairing.md` L272-L272) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L282-L284/3` | MAY | The device MAY then add the KeyPackage with exactly the confirmed `KeyPackageRef`, and no other, to the group its Confirm named, from the leaf whose signature key its Confirm named, so that leaf signs the Welcome's `GroupInfo`. (`features/device-pairing.md` L282-L284) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L284-L284/4` | MUST NOT | It MUST NOT add it before then. (`features/device-pairing.md` L284-L284) | uncovered |  |  |
| `features/device-pairing.md#keys@L156-L157/1` | MUST | A side MUST end the session if the shared secret is 32 zero bytes, which a low-order public key produces (RFC 7748, section 6.1). (`features/device-pairing.md` L156-L157) | uncovered |  |  |
| `features/device-pairing.md#messages@L84-L85/1` | MUST | A reader MUST reject content longer than 10,240 bytes (`10 KiB`); content that is not a JSON object; an unknown, duplicate or missing member; a member of the wrong type; and hex that is not lowercase or not of the exact length. (`features/device-pairing.md` L84-L85) | uncovered |  |  |
| `features/device-pairing.md#messages@L85-L86/2` | MUST | It MUST ignore a message whose `v` is not `1`, before reading any other member. (`features/device-pairing.md` L85-L86) | uncovered |  |  |
| `features/device-pairing.md#new-device@L234-L235/1` | MUST | For `0x0020` it MUST publish both the qualifying primary and the derived suite package before starting. (`features/device-pairing.md` L234-L235) | uncovered |  |  |
| `features/device-pairing.md#new-device@L238-L239/4` | DECLARATIVE | If the shared secret is invalid ("Keys"), it sends Cancel `unexpected_message` and ends the session. (`features/device-pairing.md` L238-L239) | uncovered |  |  |
| `features/device-pairing.md#new-device@L247-L247/2` | MUST NOT | It MUST NOT send its Confirm before then. (`features/device-pairing.md` L247-L247) | uncovered |  |  |
| `features/device-pairing.md#new-device@L247-L251/3` | MUST NOT | Until the link ends ([device-group.md](./device-group.md), "Joining"), the new device MUST NOT join any Welcome into the group the existing device's Confirm named, or any Welcome that adds the KeyPackage the link confirmed, except the link's Welcome: one into that group, whose sender has the signature key that Confirm named, that adds that KeyPackage, and that passes the [device group join checks](./device-group.md#joining). (`features/device-pairing.md` L247-L251) | uncovered |  |  |
| `features/device-pairing.md#rate-limit@L317-L318/1` | MAY | A device MAY send Cancel `rate_limited` for a request it does not answer for this reason. (`features/device-pairing.md` L317-L318) | uncovered |  |  |
| `features/device-pairing.md#rate-limit@L318-L318/2` | DECLARATIVE | Only Answers count; requests that are ignored or never answered do not. (`features/device-pairing.md` L318-L318) | uncovered |  |  |
| `features/device-pairing.md#security-considerations@L351-L352/1` | SHOULD | Clients SHOULD make the comparison the main thing on screen, and MUST NOT ask the user to type the code or read it to anyone. (`features/device-pairing.md` L351-L352) | uncovered |  |  |
| `features/device-pairing.md#security-considerations@L351-L352/1.2` | MUST NOT | Clients SHOULD make the comparison the main thing on screen, and MUST NOT ask the user to type the code or read it to anyone. (`features/device-pairing.md` L351-L352) | uncovered |  |  |

## Properties and cited sentences side by side

No property owns an obligation in this document.

## Models

No model is bound to obligations in this document.

## Claims and security claims

- Security claim `SEC-PAIR-DOS` (status `draft`, disposition `out-of-scope`, citation `features/device-pairing.md L354-L362`): Competing requests and forged Cancels holding the account key can block linking or end a session before its Welcome, but cannot cause a link or add a member of the attacker's own; these are accepted denial-of-service limits.
- Security claim `SEC-PAIR-EXISTING-AUTH` (status `draft`, disposition `tamarin`, citation `features/device-pairing.md L278-L284`): The existing device accepts the new device's confirmation only if it was MACed under the SAS secret by a new device that first verified the existing device's confirmation, and may then add only the exact confirmed KeyPackageRef from the named leaf.
- Security claim `SEC-PAIR-GUESS` (status `draft`, disposition `out-of-scope`, citation `features/device-pairing.md L38-L55`): An active attacker that takes either role fixes its key before learning the other side's key, so it can match the code only by blind chance with probability 1 in 2^42; users who confirm without comparing codes are outside cryptographic protection.
- Security claim `SEC-PAIR-METADATA` (status `draft`, disposition `out-of-scope`, citation `features/device-pairing.md L366-L368`): Relays see NIP-59 gift wraps addressed to the account and their padded sizes during pairing, which can reveal that a pairing session is running and possibly which message kind each wrap carries.
- Security claim `SEC-PAIR-NEUTRAL` (status `draft`, disposition `tamarin`, citation `features/device-pairing.md L156-L157`): A side MUST end the session if the X25519 shared secret is 32 zero bytes (low-order public key), and the model rejects any neutral shared secret before deriving the SAS code.
- Security claim `SEC-PAIR-NEW-AUTH` (status `draft`, disposition `tamarin`, citation `features/device-pairing.md L247-L255`): The new device accepts the existing device's confirmation only after verifying a MAC under the SAS shared secret, binding the confirmed link to the exact KeyPackageRef, device_group and leaf signature_key of the existing device; a forged Welcome from another leaf or any other sender is refused before joining.
- Security claim `SEC-PAIR-SECRECY` (status `draft`, disposition `tamarin`, citation `features/device-pairing.md L153-L157`): Each pairing side generates a fresh X25519 key pair per session; the shared secret and the SAS code/MAC keys derived from it are not known to the network/account attacker observing the exchange.
- Security claim `SEC-PAIR-SESSION-SECRETS` (status `draft`, disposition `out-of-scope`, citation `features/device-pairing.md L340-L342`): A device keeps its pairing private key, shared secret, code and MAC keys in memory only for the life of the session and erases them when the session ends; it MUST NOT write any of them to persistent storage or logs.

## Review sign-off (to be completed by a reviewer other than the author)

- Reviewer name: ____________________
- Review date: ____________________
- Decision: [ ] accept as documented  [ ] request revision  [ ] reject
- Notes: 
- `reviewed: true` must only be set after this sign-off is recorded in the
  registries by the maintainer process; it is intentionally left false here.
