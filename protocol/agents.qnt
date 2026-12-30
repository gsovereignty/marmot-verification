// Agents-in-chats tag parsing, rights-holder key validation and setting option semantics.
module agents {
  import types.* from "./types"

  type Tag = { name: str, value: str, has_extra: bool }
  // Tags are an ordered list: repeated tag names and identical duplicates are preserved.
  type Kind9 = { id: int, tags: List[Tag], declared_commentary: bool }
  type KeyInfo = { id: int, length: int, lowercase_hex: bool, exact_compare: bool, validated: bool }
  type Setting = { id: int, options_present: bool, options: Set[str], presented: Set[str] }

  type AState = {
    kind9s: int -> Kind9,
    keys: int -> KeyInfo,
    settings: int -> Setting,
    outcomes: int -> str,
    nextId: int
  }

  var s: AState

  pure def tagCount(tags: List[Tag], name: str): int =
    tags.foldl(0, (acc, t) => if (t.name == name) acc + 1 else acc)

  pure def singleValue(tags: List[Tag], name: str): str =
    if (tagCount(tags, name) == 1)
      tags.foldl("", (acc, t) => if (t.name == name) t.value else acc)
    else ""

  pure def isCommentaryRule(m: Kind9): bool =
    tagCount(m.tags, "turn") <= 1 and tagCount(m.tags, "phase") == 1 and singleValue(m.tags, "phase") == "commentary"

  pure def keyValidRule(k: KeyInfo): bool =
    k.length == 64 and k.lowercase_hex

  pure def settingOptionsRule(st: Setting): Set[str] =
    if (st.options_present) st.options else Set()

  action init = all {
    s' = { kind9s: Map(), keys: Map(), settings: Map(), outcomes: Map(), nextId: 1 }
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
      s' = s.with("keys", s.keys.put(id, k.with("validated", true)))
        .with("outcomes", s.outcomes.put(1000 + id, if (keyValidRule(k) and k.exact_compare) "valid_key" else "invalid_key"))
    }
  }

  action addSetting(st: Setting): bool = all {
    not(s.settings.keys().contains(st.id)),
    s' = s.with("settings", s.settings.put(st.id, st.with("presented", settingOptionsRule(st))))
      .with("nextId", if (st.id >= s.nextId) st.id + 1 else s.nextId)
  }

  action presentSetting(id: int): bool = {
    val st = s.settings.get(id)
    all {
      s.settings.keys().contains(id),
      s' = s.with("settings", s.settings.put(id, st.with("presented", settingOptionsRule(st))))
        .with("outcomes", s.outcomes.put(2000 + id, if (st.options_present) "options_presented" else "options_absent"))
    }
  }

  action addRandomKind9 = {
    nondet phaseCount = Set(0, 1, 2, 3).oneOf()
    nondet phaseVal = Set("commentary", "final", "").oneOf()
    nondet phaseExtra = Set(true, false).oneOf()
    nondet turnCount = Set(0, 1, 2).oneOf()
    val turnTag: Tag = { name: "turn", value: "1", has_extra: false }
    val phaseTag: Tag = { name: "phase", value: phaseVal, has_extra: phaseExtra }
    val finalTag: Tag = { name: "phase", value: "final", has_extra: true }
    val tags: List[Tag] =
      if (phaseCount == 0)
        if (turnCount == 0) List()
        else if (turnCount == 1) List(turnTag)
        else List(turnTag, turnTag)
      else if (phaseCount == 1)
        if (turnCount == 0) List(phaseTag)
        else if (turnCount == 1) List(phaseTag, turnTag)
        else List(phaseTag, turnTag, turnTag)
      else if (phaseCount == 2)
        List(phaseTag, phaseTag)
      else
        List(phaseTag, finalTag)
    all {
      s.nextId < 500,
      addKind9({ id: s.nextId, tags: tags, declared_commentary: false })
    }
  }

  action step = any { addRandomKind9, classifyKind9(s.nextId - 1) }
}
