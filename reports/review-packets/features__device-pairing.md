# Independent review packet — features/device-pairing.md

Pinned specification: `spec-source/` at `2f213a42850c67d60b731e7b6a6c2161bdc13956`.

Document status: `draft`.
Review status: **UNREVIEWED**. No mapping in this packet is marked
`reviewed: true`; every entry records a human review decision that has
not yet been made. This packet is generated from the registries and does
not itself constitute sign-off.

Obligation summary: total 151; uncovered: 151.

## Obligations

| Obligation id | Modality | Requirement (cited sentence) | Disposition | Property ids | Conformance cases |
| --- | --- | --- | --- | --- | --- |
| `features/device-pairing.md#answer@L103-L103/1` | STRUCTURAL | \| `v`    \| `1` \| (`features/device-pairing.md` L103-L103) | uncovered |  |  |
| `features/device-pairing.md#answer@L104-L104/2` | STRUCTURAL | \| `session` \| 32 bytes: the request's session \| (`features/device-pairing.md` L104-L104) | uncovered |  |  |
| `features/device-pairing.md#answer@L105-L105/3` | STRUCTURAL | \| `slot` \| 32 bytes: the answering device's primary publication slot id \| (`features/device-pairing.md` L105-L105) | uncovered |  |  |
| `features/device-pairing.md#answer@L106-L106/4` | STRUCTURAL | \| `key`  \| 32 bytes: the answering device's X25519 public key for this session \| (`features/device-pairing.md` L106-L106) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L446-L446/1` | SHOULD | Clients that translate the descriptions SHOULD take them from that file. (`features/device-pairing.md` L446-L446) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L453-L453/2` | STRUCTURAL | \| 0 \| 🐶 \| Dog \| U+1F436 \| (`features/device-pairing.md` L453-L453) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L454-L454/3` | STRUCTURAL | \| 1 \| 🐱 \| Cat \| U+1F431 \| (`features/device-pairing.md` L454-L454) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L455-L455/4` | STRUCTURAL | \| 2 \| 🦁 \| Lion \| U+1F981 \| (`features/device-pairing.md` L455-L455) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L456-L456/5` | STRUCTURAL | \| 3 \| 🐎 \| Horse \| U+1F40E \| (`features/device-pairing.md` L456-L456) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L457-L457/6` | STRUCTURAL | \| 4 \| 🦄 \| Unicorn \| U+1F984 \| (`features/device-pairing.md` L457-L457) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L458-L458/7` | STRUCTURAL | \| 5 \| 🐷 \| Pig \| U+1F437 \| (`features/device-pairing.md` L458-L458) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L459-L459/8` | STRUCTURAL | \| 6 \| 🐘 \| Elephant \| U+1F418 \| (`features/device-pairing.md` L459-L459) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L460-L460/9` | STRUCTURAL | \| 7 \| 🐰 \| Rabbit \| U+1F430 \| (`features/device-pairing.md` L460-L460) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L461-L461/10` | STRUCTURAL | \| 8 \| 🐼 \| Panda \| U+1F43C \| (`features/device-pairing.md` L461-L461) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L462-L462/11` | STRUCTURAL | \| 9 \| 🐓 \| Rooster \| U+1F413 \| (`features/device-pairing.md` L462-L462) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L463-L463/12` | STRUCTURAL | \| 10 \| 🐧 \| Penguin \| U+1F427 \| (`features/device-pairing.md` L463-L463) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L464-L464/13` | STRUCTURAL | \| 11 \| 🐢 \| Turtle \| U+1F422 \| (`features/device-pairing.md` L464-L464) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L465-L465/14` | STRUCTURAL | \| 12 \| 🐟 \| Fish \| U+1F41F \| (`features/device-pairing.md` L465-L465) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L466-L466/15` | STRUCTURAL | \| 13 \| 🐙 \| Octopus \| U+1F419 \| (`features/device-pairing.md` L466-L466) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L467-L467/16` | STRUCTURAL | \| 14 \| 🦋 \| Butterfly \| U+1F98B \| (`features/device-pairing.md` L467-L467) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L468-L468/17` | STRUCTURAL | \| 15 \| 🌷 \| Flower \| U+1F337 \| (`features/device-pairing.md` L468-L468) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L469-L469/18` | STRUCTURAL | \| 16 \| 🌳 \| Tree \| U+1F333 \| (`features/device-pairing.md` L469-L469) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L470-L470/19` | STRUCTURAL | \| 17 \| 🌵 \| Cactus \| U+1F335 \| (`features/device-pairing.md` L470-L470) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L471-L471/20` | STRUCTURAL | \| 18 \| 🍄 \| Mushroom \| U+1F344 \| (`features/device-pairing.md` L471-L471) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L472-L472/21` | STRUCTURAL | \| 19 \| 🌏 \| Globe \| U+1F30F \| (`features/device-pairing.md` L472-L472) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L473-L473/22` | STRUCTURAL | \| 20 \| 🌙 \| Moon \| U+1F319 \| (`features/device-pairing.md` L473-L473) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L474-L474/23` | STRUCTURAL | \| 21 \| ☁️ \| Cloud \| U+2601U+FE0F \| (`features/device-pairing.md` L474-L474) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L475-L475/24` | STRUCTURAL | \| 22 \| 🔥 \| Fire \| U+1F525 \| (`features/device-pairing.md` L475-L475) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L476-L476/25` | STRUCTURAL | \| 23 \| 🍌 \| Banana \| U+1F34C \| (`features/device-pairing.md` L476-L476) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L477-L477/26` | STRUCTURAL | \| 24 \| 🍎 \| Apple \| U+1F34E \| (`features/device-pairing.md` L477-L477) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L478-L478/27` | STRUCTURAL | \| 25 \| 🍓 \| Strawberry \| U+1F353 \| (`features/device-pairing.md` L478-L478) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L479-L479/28` | STRUCTURAL | \| 26 \| 🌽 \| Corn \| U+1F33D \| (`features/device-pairing.md` L479-L479) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L480-L480/29` | STRUCTURAL | \| 27 \| 🍕 \| Pizza \| U+1F355 \| (`features/device-pairing.md` L480-L480) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L481-L481/30` | STRUCTURAL | \| 28 \| 🎂 \| Cake \| U+1F382 \| (`features/device-pairing.md` L481-L481) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L482-L482/31` | STRUCTURAL | \| 29 \| ❤️ \| Heart \| U+2764U+FE0F \| (`features/device-pairing.md` L482-L482) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L483-L483/32` | STRUCTURAL | \| 30 \| 😀 \| Smiley \| U+1F600 \| (`features/device-pairing.md` L483-L483) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L484-L484/33` | STRUCTURAL | \| 31 \| 🤖 \| Robot \| U+1F916 \| (`features/device-pairing.md` L484-L484) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L485-L485/34` | STRUCTURAL | \| 32 \| 🎩 \| Hat \| U+1F3A9 \| (`features/device-pairing.md` L485-L485) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L486-L486/35` | STRUCTURAL | \| 33 \| 👓 \| Glasses \| U+1F453 \| (`features/device-pairing.md` L486-L486) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L487-L487/36` | STRUCTURAL | \| 34 \| 🔧 \| Spanner \| U+1F527 \| (`features/device-pairing.md` L487-L487) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L488-L488/37` | STRUCTURAL | \| 35 \| 🎅 \| Santa \| U+1F385 \| (`features/device-pairing.md` L488-L488) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L489-L489/38` | STRUCTURAL | \| 36 \| 👍 \| Thumbs Up \| U+1F44D \| (`features/device-pairing.md` L489-L489) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L490-L490/39` | STRUCTURAL | \| 37 \| ☂️ \| Umbrella \| U+2602U+FE0F \| (`features/device-pairing.md` L490-L490) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L491-L491/40` | STRUCTURAL | \| 38 \| ⌛ \| Hourglass \| U+231B \| (`features/device-pairing.md` L491-L491) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L492-L492/41` | STRUCTURAL | \| 39 \| ⏰ \| Clock \| U+23F0 \| (`features/device-pairing.md` L492-L492) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L493-L493/42` | STRUCTURAL | \| 40 \| 🎁 \| Gift \| U+1F381 \| (`features/device-pairing.md` L493-L493) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L494-L494/43` | STRUCTURAL | \| 41 \| 💡 \| Light Bulb \| U+1F4A1 \| (`features/device-pairing.md` L494-L494) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L495-L495/44` | STRUCTURAL | \| 42 \| 📕 \| Book \| U+1F4D5 \| (`features/device-pairing.md` L495-L495) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L496-L496/45` | STRUCTURAL | \| 43 \| ✏️ \| Pencil \| U+270FU+FE0F \| (`features/device-pairing.md` L496-L496) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L497-L497/46` | STRUCTURAL | \| 44 \| 📎 \| Paperclip \| U+1F4CE \| (`features/device-pairing.md` L497-L497) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L498-L498/47` | STRUCTURAL | \| 45 \| ✂️ \| Scissors \| U+2702U+FE0F \| (`features/device-pairing.md` L498-L498) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L499-L499/48` | STRUCTURAL | \| 46 \| 🔒 \| Lock \| U+1F512 \| (`features/device-pairing.md` L499-L499) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L500-L500/49` | STRUCTURAL | \| 47 \| 🔑 \| Key \| U+1F511 \| (`features/device-pairing.md` L500-L500) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L501-L501/50` | STRUCTURAL | \| 48 \| 🔨 \| Hammer \| U+1F528 \| (`features/device-pairing.md` L501-L501) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L502-L502/51` | STRUCTURAL | \| 49 \| ☎️ \| Telephone \| U+260EU+FE0F \| (`features/device-pairing.md` L502-L502) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L503-L503/52` | STRUCTURAL | \| 50 \| 🏁 \| Flag \| U+1F3C1 \| (`features/device-pairing.md` L503-L503) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L504-L504/53` | STRUCTURAL | \| 51 \| 🚂 \| Train \| U+1F682 \| (`features/device-pairing.md` L504-L504) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L505-L505/54` | STRUCTURAL | \| 52 \| 🚲 \| Bicycle \| U+1F6B2 \| (`features/device-pairing.md` L505-L505) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L506-L506/55` | STRUCTURAL | \| 53 \| ✈️ \| Aeroplane \| U+2708U+FE0F \| (`features/device-pairing.md` L506-L506) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L507-L507/56` | STRUCTURAL | \| 54 \| 🚀 \| Rocket \| U+1F680 \| (`features/device-pairing.md` L507-L507) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L508-L508/57` | STRUCTURAL | \| 55 \| 🏆 \| Trophy \| U+1F3C6 \| (`features/device-pairing.md` L508-L508) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L509-L509/58` | STRUCTURAL | \| 56 \| ⚽ \| Ball \| U+26BD \| (`features/device-pairing.md` L509-L509) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L510-L510/59` | STRUCTURAL | \| 57 \| 🎸 \| Guitar \| U+1F3B8 \| (`features/device-pairing.md` L510-L510) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L511-L511/60` | STRUCTURAL | \| 58 \| 🎺 \| Trumpet \| U+1F3BA \| (`features/device-pairing.md` L511-L511) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L512-L512/61` | STRUCTURAL | \| 59 \| 🔔 \| Bell \| U+1F514 \| (`features/device-pairing.md` L512-L512) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L513-L513/62` | STRUCTURAL | \| 60 \| ⚓ \| Anchor \| U+2693 \| (`features/device-pairing.md` L513-L513) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L514-L514/63` | STRUCTURAL | \| 61 \| 🎧 \| Headphones \| U+1F3A7 \| (`features/device-pairing.md` L514-L514) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L515-L515/64` | STRUCTURAL | \| 62 \| 📁 \| Folder \| U+1F4C1 \| (`features/device-pairing.md` L515-L515) | uncovered |  |  |
| `features/device-pairing.md#appendix-a-emoji-table@L516-L516/65` | STRUCTURAL | \| 63 \| 📌 \| Pin \| U+1F4CC \| (`features/device-pairing.md` L516-L516) | uncovered |  |  |
| `features/device-pairing.md#cancel@L138-L138/2` | STRUCTURAL | \| `v`       \| `1` \| (`features/device-pairing.md` L138-L138) | uncovered |  |  |
| `features/device-pairing.md#cancel@L139-L139/3` | STRUCTURAL | \| `session` \| 32 bytes \| (`features/device-pairing.md` L139-L139) | uncovered |  |  |
| `features/device-pairing.md#cancel@L140-L140/4` | STRUCTURAL | \| `reason`  \| 1 to 32 bytes of lowercase ASCII letters, digits and `_` \| (`features/device-pairing.md` L140-L140) | uncovered |  |  |
| `features/device-pairing.md#cancel@L143-L144/1` | MUST | A reader MUST accept any other reason in that format, and treats it as an unknown reason. (`features/device-pairing.md` L143-L144) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L306-L307/1` | MUST NOT | While more than one request is live, an existing device MUST NOT answer any of them and MUST NOT send a Confirm in any session. (`features/device-pairing.md` L306-L307) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L306-L307/1.2` | MUST NOT | While more than one request is live, an existing device MUST NOT answer any of them and MUST NOT send a Confirm in any session. (`features/device-pairing.md` L306-L307) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L309-L309/2` | MAY | A device MAY send Cancel `competing_requests` in sessions it answered. (`features/device-pairing.md` L309-L309) | uncovered |  |  |
| `features/device-pairing.md#competing-requests@L311-L311/3` | MAY | A device MAY bound how many requests it tracks. (`features/device-pairing.md` L311-L311) | uncovered |  |  |
| `features/device-pairing.md#confirm@L121-L121/1` | STRUCTURAL | \| `v`             \| `1` \| (`features/device-pairing.md` L121-L121) | uncovered |  |  |
| `features/device-pairing.md#confirm@L122-L122/2` | STRUCTURAL | \| `session`       \| 32 bytes \| (`features/device-pairing.md` L122-L122) | uncovered |  |  |
| `features/device-pairing.md#confirm@L123-L123/3` | STRUCTURAL | \| `from`          \| `"new_device"` or `"existing_device"` \| (`features/device-pairing.md` L123-L123) | uncovered |  |  |
| `features/device-pairing.md#confirm@L124-L124/4` | STRUCTURAL | \| `device_group`  \| 1 to 255 bytes: the MLS group id of the group the existing device adds the new device to. Present if and only if `from` is `"existing_device"`; never `null` \| (`features/device-pairing.md` L124-L124) | uncovered |  |  |
| `features/device-pairing.md#confirm@L125-L125/5` | STRUCTURAL | \| `signature_key` \| 1 to 4,096 bytes: the MLS signature public key of the existing device's own leaf in that group, which is the key it creates the group with if the group does not exist yet. Present if and only if `from` is `"existing_device"`; never `null` \| (`features/device-pairing.md` L125-L125) | uncovered |  |  |
| `features/device-pairing.md#confirm@L126-L126/6` | STRUCTURAL | \| `mac`           \| 32 bytes: the sender's confirmation ("Confirmations") \| (`features/device-pairing.md` L126-L126) | uncovered |  |  |
| `features/device-pairing.md#confirmations@L228-L228/1` | MUST | A receiver MUST compare MACs in constant time. (`features/device-pairing.md` L228-L228) | uncovered |  |  |
| `features/device-pairing.md#every-session@L341-L341/1` | MUST NOT | It MUST NOT write any of them to persistent storage or logs. (`features/device-pairing.md` L341-L341) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L259-L260/6` | STRUCTURAL | It ignores a Request whose timestamp is 600 seconds or more in the past, or more than 300 seconds in the future, as Matrix's request rule does. (`features/device-pairing.md` L259-L260) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L260-L260/7` | STRUCTURAL | In the Nostr binding the timestamp is the rumor's `created_at`. (`features/device-pairing.md` L260-L260) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L261-L262/8` | STRUCTURAL | Before it answers, it fetches the KeyPackage publication the request names and validates it under [../foundation/key-packages.md](../foundation/key-packages.md) and the transport binding. (`features/device-pairing.md` L261-L262) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L262-L263/1` | MUST | The publication MUST be the account's, and its decoded `KeyPackageRef` MUST equal the request's `key_package_ref`. (`features/device-pairing.md` L262-L263) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L262-L263/1.2` | MUST | The publication MUST be the account's, and its decoded `KeyPackageRef` MUST equal the request's `key_package_ref`. (`features/device-pairing.md` L262-L263) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L263-L265/9` | STRUCTURAL | A device that would not link that KeyPackage or cannot resolve its primary slot under [Before answering](./device-group.md#before-answering) does not answer. (`features/device-pairing.md` L263-L265) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L265-L266/2` | MAY | It sends Cancel `cannot_link` where the device group requires it, and MAY send it otherwise. (`features/device-pairing.md` L265-L266) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L267-L267/10` | STRUCTURAL | It sends an Answer with a fresh key and its own primary slot id, subject to "Competing requests" and "Rate limit". (`features/device-pairing.md` L267-L267) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L268-L268/11` | STRUCTURAL | A Reveal whose `answer_slot` differs from its primary slot means the new device took another answer. (`features/device-pairing.md` L268-L268) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L268-L269/12` | STRUCTURAL | The device ends the session without sending anything. (`features/device-pairing.md` L268-L269) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L269-L269/13` | STRUCTURAL | On a Reveal naming its primary slot for a session it answered: (`features/device-pairing.md` L269-L269) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L272-L272/5` | DECLARATIVE | - if the shared secret is invalid, it sends Cancel `unexpected_message` and ends the session; (`features/device-pairing.md` L272-L272) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L274-L274/14` | STRUCTURAL | Its user decides once. (`features/device-pairing.md` L274-L274) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L274-L275/15` | STRUCTURAL | If the codes match, the device sends its Confirm with the id of the group it will add the new device to and the signature key of its own leaf in it. (`features/device-pairing.md` L274-L275) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L275-L276/16` | STRUCTURAL | Which group that is, the device group's rules decide ([device-group.md](./device-group.md), "Approving"). (`features/device-pairing.md` L275-L276) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L276-L277/17` | STRUCTURAL | For a group it has not created yet, that is the key it will create the group with. (`features/device-pairing.md` L276-L277) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L277-L278/18` | STRUCTURAL | It keeps that key on its leaf there through the Commit that adds the new device, so that key signs the Welcome's `GroupInfo`. (`features/device-pairing.md` L277-L278) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L278-L278/19` | STRUCTURAL | If the codes differ, it sends Cancel `mismatched_code` and ends the session. (`features/device-pairing.md` L278-L278) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L279-L279/20` | STRUCTURAL | It ignores a new device's Confirm that arrives before it has sent its own. (`features/device-pairing.md` L279-L279) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L279-L280/21` | STRUCTURAL | When the new device's Confirm arrives after that, it checks the MAC over the request's `key_package_ref`. (`features/device-pairing.md` L279-L280) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L280-L281/22` | STRUCTURAL | If the check fails, it sends Cancel `mismatched_confirm` and ends the session. (`features/device-pairing.md` L280-L281) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L282-L282/23` | STRUCTURAL | When the new device's Confirm has been verified, the link is confirmed. (`features/device-pairing.md` L282-L282) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L282-L284/3` | MAY | The device MAY then add the KeyPackage with exactly the confirmed `KeyPackageRef`, and no other, to the group its Confirm named, from the leaf whose signature key its Confirm named, so that leaf signs the Welcome's `GroupInfo`. (`features/device-pairing.md` L282-L284) | uncovered |  |  |
| `features/device-pairing.md#existing-device@L284-L284/4` | MUST NOT | It MUST NOT add it before then. (`features/device-pairing.md` L284-L284) | uncovered |  |  |
| `features/device-pairing.md#expiry@L324-L324/1` | STRUCTURAL | \| A request with no answer taken \| 600 seconds after it was sent, or, at an existing device, after the earlier of its timestamp and its arrival \| (`features/device-pairing.md` L324-L324) | uncovered |  |  |
| `features/device-pairing.md#expiry@L325-L325/2` | STRUCTURAL | \| A session with an answer \| 600 seconds after the answer was sent or taken \| (`features/device-pairing.md` L325-L325) | uncovered |  |  |
| `features/device-pairing.md#keys@L156-L157/1` | MUST | A side MUST end the session if the shared secret is 32 zero bytes, which a low-order public key produces (RFC 7748, section 6.1). (`features/device-pairing.md` L156-L157) | uncovered |  |  |
| `features/device-pairing.md#messages@L75-L75/3` | STRUCTURAL | \| `452` \| Request \| the new device    \| (`features/device-pairing.md` L75-L75) | uncovered |  |  |
| `features/device-pairing.md#messages@L76-L76/4` | STRUCTURAL | \| `453` \| Answer  \| an existing device \| (`features/device-pairing.md` L76-L76) | uncovered |  |  |
| `features/device-pairing.md#messages@L77-L77/5` | STRUCTURAL | \| `454` \| Reveal  \| the new device    \| (`features/device-pairing.md` L77-L77) | uncovered |  |  |
| `features/device-pairing.md#messages@L78-L78/6` | STRUCTURAL | \| `455` \| Confirm \| either side       \| (`features/device-pairing.md` L78-L78) | uncovered |  |  |
| `features/device-pairing.md#messages@L79-L79/7` | STRUCTURAL | \| `456` \| Cancel  \| either side       \| (`features/device-pairing.md` L79-L79) | uncovered |  |  |
| `features/device-pairing.md#messages@L84-L85/1` | MUST | A reader MUST reject content longer than 10,240 bytes (`10 KiB`); content that is not a JSON object; an unknown, duplicate or missing member; a member of the wrong type; and hex that is not lowercase or not of the exact length. (`features/device-pairing.md` L84-L85) | uncovered |  |  |
| `features/device-pairing.md#messages@L85-L86/2` | MUST | It MUST ignore a message whose `v` is not `1`, before reading any other member. (`features/device-pairing.md` L85-L86) | uncovered |  |  |
| `features/device-pairing.md#new-device@L234-L234/5` | STRUCTURAL | It chooses the package under the [link profile](./device-group.md#link-profile). (`features/device-pairing.md` L234-L234) | uncovered |  |  |
| `features/device-pairing.md#new-device@L234-L235/1` | MUST | For `0x0020` it MUST publish both the qualifying primary and the derived suite package before starting. (`features/device-pairing.md` L234-L235) | uncovered |  |  |
| `features/device-pairing.md#new-device@L235-L236/6` | STRUCTURAL | If unavailable, it waits or retries without changing suites. (`features/device-pairing.md` L235-L236) | uncovered |  |  |
| `features/device-pairing.md#new-device@L236-L237/7` | STRUCTURAL | It sends a Request naming the exact publication and reference of the chosen package. (`features/device-pairing.md` L236-L237) | uncovered |  |  |
| `features/device-pairing.md#new-device@L237-L237/8` | STRUCTURAL | It shows no code until it has taken an answer. (`features/device-pairing.md` L237-L237) | uncovered |  |  |
| `features/device-pairing.md#new-device@L238-L238/9` | STRUCTURAL | It takes the first Answer for its session and ignores every later one. (`features/device-pairing.md` L238-L238) | uncovered |  |  |
| `features/device-pairing.md#new-device@L238-L239/4` | DECLARATIVE | If the shared secret is invalid ("Keys"), it sends Cancel `unexpected_message` and ends the session. (`features/device-pairing.md` L238-L239) | uncovered |  |  |
| `features/device-pairing.md#new-device@L239-L240/10` | STRUCTURAL | Otherwise it sends a Reveal naming that answer's `slot`, derives the code, and shows it. (`features/device-pairing.md` L239-L240) | uncovered |  |  |
| `features/device-pairing.md#new-device@L241-L241/11` | STRUCTURAL | Its user decides once, at any time while the code is on screen. (`features/device-pairing.md` L241-L241) | uncovered |  |  |
| `features/device-pairing.md#new-device@L241-L242/12` | STRUCTURAL | If the codes differ, it sends Cancel `mismatched_code` and ends the session. (`features/device-pairing.md` L241-L242) | uncovered |  |  |
| `features/device-pairing.md#new-device@L242-L243/13` | STRUCTURAL | If they match, it holds its Confirm until the existing device's Confirm has been verified. (`features/device-pairing.md` L242-L243) | uncovered |  |  |
| `features/device-pairing.md#new-device@L244-L244/14` | STRUCTURAL | When the existing device's Confirm arrives, it checks the MAC over the named `device_group` and `signature_key`. (`features/device-pairing.md` L244-L244) | uncovered |  |  |
| `features/device-pairing.md#new-device@L244-L245/15` | STRUCTURAL | If the check fails, it sends Cancel `mismatched_confirm` and ends the session. (`features/device-pairing.md` L244-L245) | uncovered |  |  |
| `features/device-pairing.md#new-device@L246-L247/16` | STRUCTURAL | Once its user has confirmed and the existing device's Confirm has been verified, it sends its Confirm, and the link is confirmed. (`features/device-pairing.md` L246-L247) | uncovered |  |  |
| `features/device-pairing.md#new-device@L247-L247/2` | MUST NOT | It MUST NOT send its Confirm before then. (`features/device-pairing.md` L247-L247) | uncovered |  |  |
| `features/device-pairing.md#new-device@L247-L251/3` | MUST NOT | Until the link ends ([device-group.md](./device-group.md), "Joining"), the new device MUST NOT join any Welcome into the group the existing device's Confirm named, or any Welcome that adds the KeyPackage the link confirmed, except the link's Welcome: one into that group, whose sender has the signature key that Confirm named, that adds that KeyPackage, and that passes the [device group join checks](./device-group.md#joining). (`features/device-pairing.md` L247-L251) | uncovered |  |  |
| `features/device-pairing.md#new-device@L251-L252/17` | STRUCTURAL | The sender is the leaf at the `signer` index of the Welcome's `GroupInfo`, whose signature key verifies that `GroupInfo`. (`features/device-pairing.md` L251-L252) | uncovered |  |  |
| `features/device-pairing.md#new-device@L252-L253/18` | STRUCTURAL | It refuses every other such Welcome before joining, so none takes the group id or uses up the KeyPackage. (`features/device-pairing.md` L252-L253) | uncovered |  |  |
| `features/device-pairing.md#new-device@L253-L255/19` | STRUCTURAL | Any other Welcome never makes its group the device group, and a group that requires `0x800e` is joined only through the Welcome a confirmed link named ([device-group.md](./device-group.md), "Trust"). (`features/device-pairing.md` L253-L255) | uncovered |  |  |
| `features/device-pairing.md#rate-limit@L317-L318/1` | MAY | A device MAY send Cancel `rate_limited` for a request it does not answer for this reason. (`features/device-pairing.md` L317-L318) | uncovered |  |  |
| `features/device-pairing.md#rate-limit@L318-L318/2` | DECLARATIVE | Only Answers count; requests that are ignored or never answered do not. (`features/device-pairing.md` L318-L318) | uncovered |  |  |
| `features/device-pairing.md#request@L93-L93/1` | STRUCTURAL | \| `v`                 \| `1` \| (`features/device-pairing.md` L93-L93) | uncovered |  |  |
| `features/device-pairing.md#request@L94-L94/2` | STRUCTURAL | \| `session`           \| 32 random bytes the new device chose for this session \| (`features/device-pairing.md` L94-L94) | uncovered |  |  |
| `features/device-pairing.md#request@L95-L95/3` | STRUCTURAL | \| `key_package_event` \| 32 bytes: the transport id of the new device's KeyPackage publication, a Nostr event id in the Nostr binding \| (`features/device-pairing.md` L95-L95) | uncovered |  |  |
| `features/device-pairing.md#request@L96-L96/4` | STRUCTURAL | \| `key_package_ref`   \| 1 to 64 bytes: that KeyPackage's `KeyPackageRef` \| (`features/device-pairing.md` L96-L96) | uncovered |  |  |
| `features/device-pairing.md#request@L97-L97/5` | STRUCTURAL | \| `commitment`        \| 32 bytes: the commitment to the new device's key ("Commitment") \| (`features/device-pairing.md` L97-L97) | uncovered |  |  |
| `features/device-pairing.md#reveal@L112-L112/1` | STRUCTURAL | \| `v`           \| `1` \| (`features/device-pairing.md` L112-L112) | uncovered |  |  |
| `features/device-pairing.md#reveal@L113-L113/2` | STRUCTURAL | \| `session`     \| 32 bytes \| (`features/device-pairing.md` L113-L113) | uncovered |  |  |
| `features/device-pairing.md#reveal@L114-L114/3` | STRUCTURAL | \| `answer_slot` \| 32 bytes: the `slot` of the answer the new device took \| (`features/device-pairing.md` L114-L114) | uncovered |  |  |
| `features/device-pairing.md#reveal@L115-L115/4` | STRUCTURAL | \| `key`         \| 32 bytes: the new device's X25519 public key for this session \| (`features/device-pairing.md` L115-L115) | uncovered |  |  |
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
