// Agents-in-chats: kind 9 tag reading, account-key validation/comparison and harness
// setting options.
// Upstream: spec-source/features/agents-in-chats.md
//  - "Common rules" L80-93 (tag value, single tags, account keys, text comparison);
//  - "The agent's words" L476-485 (turn / phase tags on kind 9);
//  - settings table L357-364 (`options` absent: nobody has said);
//  - rights holders L366-367 (arrays of account keys).
module agents {
  import types.* from "./types"

  // has_extra: the tag carries elements after the second (ignored, L82-83).
  type Tag = { name: str, value: str, has_extra: bool }
  // Tags are an ordered list: repeated tag names and identical duplicates are preserved.
  type Kind9 = { id: int, tags: List[Tag] }
  // text is the key's characters; length and charset describe them
  // (charset: "lower_hex", "upper_hex", "mixed_hex", "non_hex").
  type KeyInfo = { id: int, text: str, length: int, charset: str }
  type Setting = { id: int, options_present: bool, options: Set[str] }

  type AState = {
    kind9s: int -> Kind9,
    keys: int -> KeyInfo,
    settings: int -> Setting,
    // kind 9 reading: "commentary" or "ordinary", and the turn it belongs to ("" = none)
    outcomes: int -> str,
    turns: int -> str,
    key_outcomes: int -> str,
    // (holder key id, member key id) -> does the member hold the right
    holder_matches: (int, int) -> bool,
    presented: int -> Set[str],
    setting_outcomes: int -> str,
    nextId: int
  }

  var s: AState

  pure def tagCount(tags: List[Tag], name: str): int =
    tags.foldl(0, (acc, t) => if (t.name == name) acc + 1 else acc)

  // L84-85: a repeated single tag never reads as one of its values.
  pure def singleValue(tags: List[Tag], name: str): str =
    if (tagCount(tags, name) == 1)
      tags.foldl("", (acc, t) => if (t.name == name) t.value else acc)
    else ""

  // L88-89 and L482-485: commentary keys on the `phase` tag alone. A repeated `phase` is
  // ignored (so the message is not commentary); a repeated `turn` is ignored too, which
  // only means the message belongs to no turn. Either way it is still a chat message.
  pure def isCommentaryRule(m: Kind9): bool =
    tagCount(m.tags, "phase") == 1 and singleValue(m.tags, "phase") == "commentary"

  pure def turnRule(m: Kind9): str = singleValue(m.tags, "turn")

  // L92-93: an account key is exactly 64 lowercase hexadecimal characters.
  pure def keyValidRule(k: KeyInfo): bool =
    k.length == 64 and k.charset == "lower_hex"

  // L99 ("Text ... is compared byte for byte. No normalisation applies") applied to a
  // rights-holder list entry: both must be valid keys and equal as written.
  pure def holderMatchRule(holder: KeyInfo, member: KeyInfo): bool =
    keyValidRule(holder) and keyValidRule(member) and holder.text == member.text

  // L363: `options` absent means nobody has said; nothing is invented.
  pure def settingOptionsRule(st: Setting): Set[str] =
    if (st.options_present) st.options else Set()

  action init = all {
    s' = {
      kind9s: Map(), keys: Map(), settings: Map(), outcomes: Map(), turns: Map(), key_outcomes: Map(),
      holder_matches: Map(), presented: Map(), setting_outcomes: Map(), nextId: 1
    }
  }

  action addKind9(m: Kind9): bool = all {
    not(s.kind9s.keys().contains(m.id)),
    s' = s.with("kind9s", s.kind9s.put(m.id, m))
      .with("nextId", if (m.id >= s.nextId) m.id + 1 else s.nextId)
  }

  action classifyKind9(id: int): bool = {
    val m = s.kind9s.get(id)
    all {
      s.kind9s.keys().contains(id),
      s' = s.with("outcomes", s.outcomes.put(id, if (isCommentaryRule(m)) "commentary" else "ordinary"))
        .with("turns", s.turns.put(id, turnRule(m)))
    }
  }

  action addKey(k: KeyInfo): bool = all {
    not(s.keys.keys().contains(k.id)),
    s' = s.with("keys", s.keys.put(k.id, k))
      .with("nextId", if (k.id >= s.nextId) k.id + 1 else s.nextId)
  }

  action validateKey(id: int): bool = {
    val k = s.keys.get(id)
    all {
      s.keys.keys().contains(id),
      s' = s.with("key_outcomes", s.key_outcomes.put(id, if (keyValidRule(k)) "valid_key" else "invalid_key"))
    }
  }

  // Is the member key `memberId` named by rights-holder entry `holderId`?
  action matchHolder(holderId: int, memberId: int): bool = all {
    s.keys.keys().contains(holderId),
    s.keys.keys().contains(memberId),
    s' = s.with("holder_matches",
      s.holder_matches.put((holderId, memberId), holderMatchRule(s.keys.get(holderId), s.keys.get(memberId))))
  }

  action addSetting(st: Setting): bool = all {
    not(s.settings.keys().contains(st.id)),
    s' = s.with("settings", s.settings.put(st.id, st))
      .with("nextId", if (st.id >= s.nextId) st.id + 1 else s.nextId)
  }

  action presentSetting(id: int): bool = {
    val st = s.settings.get(id)
    all {
      s.settings.keys().contains(id),
      s' = s.with("presented", s.presented.put(id, settingOptionsRule(st)))
        .with("setting_outcomes", s.setting_outcomes.put(id, if (st.options_present) "options_presented" else "options_absent"))
    }
  }

  action addRandomKind9 = {
    nondet phaseCount = Set(0, 1, 2, 3).oneOf()
    nondet phaseVal = Set("commentary", "final", "").oneOf()
    nondet phaseExtra = Set(true, false).oneOf()
    nondet turnCount = Set(0, 1, 2).oneOf()
    nondet turnVal = Set("t1", "t2").oneOf()
    val turnTag: Tag = { name: "turn", value: turnVal, has_extra: false }
    val otherTurn: Tag = { name: "turn", value: "t9", has_extra: false }
    val phaseTag: Tag = { name: "phase", value: phaseVal, has_extra: phaseExtra }
    val finalTag: Tag = { name: "phase", value: "final", has_extra: true }
    val turnTags: List[Tag] =
      if (turnCount == 0) List() else if (turnCount == 1) List(turnTag) else List(turnTag, otherTurn)
    val phaseTags: List[Tag] =
      if (phaseCount == 0) List() else if (phaseCount == 1) List(phaseTag)
      else if (phaseCount == 2) List(phaseTag, phaseTag) else List(phaseTag, finalTag)
    all {
      s.nextId < 500,
      addKind9({ id: s.nextId, tags: phaseTags.concat(turnTags) })
    }
  }

  action addRandomKey = {
    nondet textDraw = 0.to(5).oneOf()
    nondet lenDraw = 0.to(4).oneOf()
    val text = if (textDraw < 2) "ab" else if (textDraw < 4) "AB" else if (textDraw == 4) "cd" else "zz"
    all {
      s.nextId < 500,
      addKey({
        id: s.nextId, text: text, length: if (lenDraw == 0) 63 else if (lenDraw == 1) 65 else 64,
        charset: if (text == "AB") "upper_hex" else if (text == "zz") "non_hex" else "lower_hex"
      })
    }
  }

  action addRandomSetting = {
    nondet present = Set(true, false).oneOf()
    nondet options = Set(Set(), Set("fast"), Set("fast", "slow")).oneOf()
    all {
      s.nextId < 500,
      addSetting({ id: s.nextId, options_present: present, options: if (present) options else Set() })
    }
  }

  action step = {
    nondet back = Set(1, 2, 3).oneOf()
    // 0 is never a key id, so the union keeps the draw total when no key exists yet
    nondet holder = s.keys.keys().union(Set(0)).oneOf()
    nondet member = s.keys.keys().union(Set(0)).oneOf()
    val id = s.nextId - back
    any {
      addRandomKind9, classifyKind9(id),
      addRandomKey, validateKey(holder), matchHolder(holder, member),
      addRandomSetting, presentSetting(id)
    }
  }
}
