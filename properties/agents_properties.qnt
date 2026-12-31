// Agents-in-chats properties. The kind 9 reading is checked against an explicit table of
// (number of phase tags, first phase value, number of turn tags) taken from
// features/agents-in-chats.md L84-89 and L476-485; key validity against an explicit
// (length, charset) table from L92-93. No model rule function is called by a predicate.
module agents_properties {
  import types.* from "../protocol/types"
  import agents.* from "../protocol/agents"

  pure def named(tags: List[Tag], name: str): List[Tag] = tags.select(t => t.name == name)

  // P-AGENT-TAG-01.
  //   exactly one phase tag whose second element is "commentary" -> commentary,
  //     whatever the turn tags and whatever follows the second element;
  //   no phase tag, a repeated phase tag, or another value        -> ordinary;
  //   exactly one turn tag -> that turn; none or repeated          -> no turn.
  val P_AGENT_TAG_01 =
    s.outcomes.keys().forall(id => {
      val phases = named(s.kind9s.get(id).tags, "phase")
      val turnTags = named(s.kind9s.get(id).tags, "turn")
      and {
        s.outcomes.get(id) == "commentary" or s.outcomes.get(id) == "ordinary",
        (phases.length() == 1 and phases[0].value == "commentary") implies s.outcomes.get(id) == "commentary",
        phases.length() != 1 implies s.outcomes.get(id) == "ordinary",
        (phases.length() == 1 and phases[0].value != "commentary") implies s.outcomes.get(id) == "ordinary",
        turnTags.length() == 1 implies s.turns.get(id) == turnTags[0].value,
        turnTags.length() != 1 implies s.turns.get(id) == ""
      }
    })

  // The case the old model got wrong: commentary with a repeated turn tag, plus a repeated
  // phase tag read as ordinary.
  val NV_P_AGENT_TAG_01 =
    s.outcomes.keys().exists(id => s.outcomes.get(id) == "commentary" and
      named(s.kind9s.get(id).tags, "turn").length() == 2 and
      named(s.kind9s.get(id).tags, "phase")[0].has_extra) and
    s.outcomes.keys().exists(id => named(s.kind9s.get(id).tags, "phase").length() == 2)

  // L92-93: explicit validity table over (length, charset).
  pure val KeyTable: (int, str) -> str = Map(
    (63, "lower_hex") -> "invalid_key", (64, "lower_hex") -> "valid_key", (65, "lower_hex") -> "invalid_key",
    (63, "upper_hex") -> "invalid_key", (64, "upper_hex") -> "invalid_key", (65, "upper_hex") -> "invalid_key",
    (63, "mixed_hex") -> "invalid_key", (64, "mixed_hex") -> "invalid_key", (65, "mixed_hex") -> "invalid_key",
    (63, "non_hex") -> "invalid_key", (64, "non_hex") -> "invalid_key", (65, "non_hex") -> "invalid_key"
  )

  // P-AGENT-KEY-01. Keys are valid per the table; a rights-holder entry names a member
  // only when both are valid and their text is identical (never case-folded).
  val P_AGENT_KEY_01 = and {
    s.key_outcomes.keys().forall(id => {
      val k = s.keys.get(id)
      KeyTable.keys().contains((k.length, k.charset)) and s.key_outcomes.get(id) == KeyTable.get((k.length, k.charset))
    }),
    s.holder_matches.keys().forall(pair => {
      val h = s.keys.get(pair._1)
      val m = s.keys.get(pair._2)
      and {
        s.holder_matches.get(pair) implies (h.text == m.text and h.length == 64 and m.length == 64 and
          h.charset == "lower_hex" and m.charset == "lower_hex"),
        (h.text == m.text and h.length == 64 and m.length == 64 and h.charset == "lower_hex" and m.charset == "lower_hex")
          implies s.holder_matches.get(pair)
      }
    })
  }

  // A case-only difference between two 64-character keys that did not match, and a true
  // match between two distinct key records.
  val NV_P_AGENT_KEY_01 =
    s.holder_matches.keys().exists(pair => {
      val h = s.keys.get(pair._1)
      val m = s.keys.get(pair._2)
      h.length == 64 and m.length == 64 and Set(h.text, m.text) == Set("ab", "AB")
    }) and
    s.holder_matches.keys().exists(pair => pair._1 != pair._2 and s.holder_matches.get(pair))

  // P-AGENT-SETTING-01. L363: with `options` absent nothing is shown as an option and the
  // setting is reported as having no stated options; stated options are shown unchanged.
  val P_AGENT_SETTING_01 =
    s.presented.keys().forall(id => {
      val st = s.settings.get(id)
      and {
        s.presented.get(id).subseteq(st.options),
        not(st.options_present) implies (s.presented.get(id) == Set() and s.setting_outcomes.get(id) == "options_absent"),
        st.options_present implies (st.options.subseteq(s.presented.get(id)) and s.setting_outcomes.get(id) == "options_presented")
      }
    })

  val NV_P_AGENT_SETTING_01 =
    s.presented.keys().exists(id => not(s.settings.get(id).options_present)) and
    s.presented.keys().exists(id => s.settings.get(id).options_present and s.settings.get(id).options == Set()) and
    s.presented.keys().exists(id => s.presented.get(id).size() == 2)

  pure def tg(name: str, value: str, extra: bool): Tag = { name: name, value: value, has_extra: extra }

  // 1: commentary + one turn            -> commentary, turn t1
  // 2: phase repeated                   -> ordinary
  // 3: commentary with extra elements, turn repeated -> commentary, no turn
  // 4: phase commentary + phase final   -> ordinary
  // 5: phase final                      -> ordinary
  // 6: no tags                          -> ordinary
  run PropertyWitness_P_AGENT_TAG_01 = init
    .then(addKind9({ id: 1, tags: List(tg("phase", "commentary", false), tg("turn", "t1", false)) }))
    .then(addKind9({ id: 2, tags: List(tg("phase", "commentary", false), tg("phase", "commentary", false)) }))
    .then(addKind9({ id: 3, tags: List(tg("phase", "commentary", true), tg("turn", "t1", false), tg("turn", "t2", false)) }))
    .then(addKind9({ id: 4, tags: List(tg("phase", "commentary", false), tg("phase", "final", false)) }))
    .then(addKind9({ id: 5, tags: List(tg("phase", "final", false), tg("turn", "t1", false)) }))
    .then(addKind9({ id: 6, tags: List() }))
    .then(classifyKind9(1)).then(classifyKind9(2)).then(classifyKind9(3)).then(classifyKind9(4))
    .then(classifyKind9(5)).then(classifyKind9(6))
    .expect(P_AGENT_TAG_01 and NV_P_AGENT_TAG_01 and
      s.outcomes == Map(1 -> "commentary", 2 -> "ordinary", 3 -> "commentary", 4 -> "ordinary", 5 -> "ordinary", 6 -> "ordinary") and
      s.turns == Map(1 -> "t1", 2 -> "", 3 -> "", 4 -> "", 5 -> "t1", 6 -> "") and
      isCommentaryRule(s.kind9s.get(3)) and not(isCommentaryRule(s.kind9s.get(2))))

  run PropertyWitness_P_AGENT_KEY_01 = init
    .then(addKey({ id: 1, text: "ab", length: 64, charset: "lower_hex" }))
    .then(addKey({ id: 2, text: "AB", length: 64, charset: "upper_hex" }))
    .then(addKey({ id: 3, text: "ab", length: 63, charset: "lower_hex" }))
    .then(addKey({ id: 4, text: "ab", length: 64, charset: "lower_hex" }))
    .then(addKey({ id: 5, text: "cd", length: 64, charset: "lower_hex" }))
    .then(validateKey(1)).then(validateKey(2)).then(validateKey(3))
    .then(matchHolder(1, 2)).then(matchHolder(2, 1)).then(matchHolder(1, 4)).then(matchHolder(1, 5)).then(matchHolder(3, 3))
    .expect(P_AGENT_KEY_01 and NV_P_AGENT_KEY_01 and
      s.key_outcomes == Map(1 -> "valid_key", 2 -> "invalid_key", 3 -> "invalid_key") and
      not(s.holder_matches.get((1, 2))) and not(s.holder_matches.get((2, 1))) and s.holder_matches.get((1, 4)) and
      not(s.holder_matches.get((1, 5))) and not(s.holder_matches.get((3, 3))) and keyValidRule(s.keys.get(5)))

  run PropertyWitness_P_AGENT_SETTING_01 = init
    .then(addSetting({ id: 1, options_present: false, options: Set() }))
    .then(addSetting({ id: 2, options_present: true, options: Set("fast", "slow") }))
    .then(addSetting({ id: 3, options_present: true, options: Set() }))
    .then(presentSetting(1)).then(presentSetting(2)).then(presentSetting(3))
    .expect(P_AGENT_SETTING_01 and NV_P_AGENT_SETTING_01 and
      s.presented == Map(1 -> Set(), 2 -> Set("fast", "slow"), 3 -> Set()) and
      s.setting_outcomes == Map(1 -> "options_absent", 2 -> "options_presented", 3 -> "options_presented") and
      settingOptionsRule(s.settings.get(1)) == Set())
}
