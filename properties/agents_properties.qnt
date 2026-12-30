module agents_properties {
  import types.* from "../protocol/types"
  import agents.* from "../protocol/agents"

  pure def testTagCount(tags: List[Tag], name: str): int =
    tags.foldl(0, (acc, t) => if (t.name == name) acc + 1 else acc)

  pure def testSingle(tags: List[Tag], name: str): str =
    if (testTagCount(tags, name) == 1) tags.foldl("", (acc, t) => if (t.name == name) t.value else acc) else ""

  pure def testCommentary(m: Kind9): bool =
    testTagCount(m.tags, "turn") <= 1 and testTagCount(m.tags, "phase") == 1 and testSingle(m.tags, "phase") == "commentary"

  pure def testKeyValid(k: KeyInfo): bool = k.length == 64 and k.lowercase_hex and k.exact_compare

  pure def testDisplayed(st: Setting): Set[str] = if (st.options_present) st.options else Set()

  // Kind 9 repeated turn/phase is ignored (ordinary chat), duplicate identical tags are preserved,
  // and extra tag elements do not change the second-element value.
  val P_AGENT_TAG_01 =
    s.kind9s.keys().forall(id => {
      val m = s.kind9s.get(id)
      if (s.outcomes.keys().contains(id))
        ((s.outcomes.get(id) == "commentary") iff testCommentary(m)) and
        (testTagCount(m.tags, "phase") == 1 and testSingle(m.tags, "phase") == "commentary" and testTagCount(m.tags, "turn") <= 1 implies s.outcomes.get(id) == "commentary") and
        (testTagCount(m.tags, "phase") > 1 implies s.outcomes.get(id) == "ordinary") and
        (testTagCount(m.tags, "turn") > 1 implies s.outcomes.get(id) == "ordinary")
      else true
    })

  // Rights-holder account keys are exactly 64 lowercase hex characters and compared exactly, never case-insensitively.
  val P_AGENT_KEY_01 =
    s.keys.keys().forall(id => {
      val k = s.keys.get(id)
      if (k.validated)
        (s.outcomes.get(1000 + id) == "valid_key") iff testKeyValid(k)
      else true
    })

  // Absent setting options mean nobody stated options: displayed options remain empty.
  val P_AGENT_SETTING_01 =
    s.settings.keys().forall(id => {
      val st = s.settings.get(id)
      (st.presented == testDisplayed(st)) and
      (st.options_present == false implies st.presented == Set())
    })

  run PropertyWitness_P_AGENT_TAG_01 = init
    .then(addKind9({ id: 1, tags: List({ name: "phase", value: "commentary", has_extra: false }, { name: "turn", value: "1", has_extra: false }), declared_commentary: false }))
    .then(addKind9({ id: 2, tags: List({ name: "phase", value: "commentary", has_extra: false }, { name: "phase", value: "commentary", has_extra: false }), declared_commentary: false }))
    .then(addKind9({ id: 3, tags: List({ name: "phase", value: "commentary", has_extra: true }), declared_commentary: false }))
    .then(addKind9({ id: 4, tags: List({ name: "phase", value: "commentary", has_extra: false }, { name: "phase", value: "final", has_extra: false }), declared_commentary: false }))
    .then(addKind9({ id: 5, tags: List({ name: "phase", value: "commentary", has_extra: false }, { name: "turn", value: "1", has_extra: false }, { name: "turn", value: "1", has_extra: false }), declared_commentary: false }))
    .then(classifyKind9(1)).then(classifyKind9(2)).then(classifyKind9(3)).then(classifyKind9(4)).then(classifyKind9(5))
    .expect(P_AGENT_TAG_01 and s.outcomes.get(1) == "commentary" and s.outcomes.get(2) == "ordinary" and s.outcomes.get(3) == "commentary" and s.outcomes.get(4) == "ordinary" and s.outcomes.get(5) == "ordinary")

  run PropertyWitness_P_AGENT_KEY_01 = init
    .then(addKey({ id: 1, length: 64, lowercase_hex: true, exact_compare: true, validated: false }))
    .then(addKey({ id: 2, length: 64, lowercase_hex: true, exact_compare: false, validated: false }))
    .then(addKey({ id: 3, length: 63, lowercase_hex: true, exact_compare: true, validated: false }))
    .then(validateKey(1)).then(validateKey(2)).then(validateKey(3))
    .expect(P_AGENT_KEY_01 and s.outcomes.get(1001) == "valid_key" and s.outcomes.get(1002) == "invalid_key" and s.outcomes.get(1003) == "invalid_key")

  run PropertyWitness_P_AGENT_SETTING_01 = init
    .then(addSetting({ id: 1, options_present: false, options: Set(), presented: Set() }))
    .then(addSetting({ id: 2, options_present: true, options: Set("codex", "claude"), presented: Set() }))
    .then(presentSetting(1)).then(presentSetting(2))
    .expect(P_AGENT_SETTING_01 and s.settings.get(1).presented == Set() and s.settings.get(2).presented == Set("codex", "claude"))
}
