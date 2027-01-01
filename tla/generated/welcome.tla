-------------------------------- MODULE welcome --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Int));
*)
LocalKps == { 1, 2 }

(*
  @type: (() => Set(Int));
*)
LastResortKps == {2}

(*
  @type: (() => Int);
*)
SiblingKp == 3

(*
  @type: (() => Set(Str));
*)
WelcomeAloneReasons ==
  { "proofs",
    "author_unidentified",
    "author_identity",
    "state",
    "authorization_failed" }

(*
  @type: (() => Int);
*)
ForeignKp == 4

(*
  @type: (() => Int);
*)
OwnAccount == 1

(*
  @type: (() => Set(Int));
*)
RefAdvertisingKps == { 1, 3 }

(*
  @type: (() => Set(Int));
*)
GroupIds == { 1, 2 }

(*
  @type: (() => Int);
*)
MaxDeliveries == 4

(*
  @type: (() => Int);
*)
MaxCommits == 2

(*
  @type: (() => Int);
*)
MaxCrashes == 1

(*
  @type: (() => Int);
*)
AdminAccount == 2

(*
  @type: (() => Set(Set(Int)));
*)
AddChoices == { {1}, {2}, { 1, 3 }, { 2, 3 } }

(*
  @type: (() => Int);
*)
MemberAccount == 3

(*
  @type: (() => Set(Str));
*)
Defects ==
  { "none",
    "unwrap",
    "other_account",
    "sibling_kp",
    "foreign_kp",
    "not_welcome",
    "both_sources",
    "no_source",
    "ref_multi",
    "ref_bytes",
    "mls",
    "no_entry",
    "proofs",
    "author_leaf",
    "author_id",
    "state",
    "caps",
    "feature",
    "not_admin",
    "own_no_ad" }

(*
  @type: (() => { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int });
*)
NoWelcome ==
  [wid |-> 0,
    group |-> 1,
    inline_tree |-> TRUE,
    entries |-> {},
    mls_ok |-> FALSE,
    proofs_ok |-> FALSE,
    author_leaf_ok |-> FALSE,
    author_id_ok |-> FALSE,
    state_ok |-> FALSE,
    caps_ok |-> FALSE,
    feature_ok |-> FALSE,
    author |-> 0,
    author_admin |-> FALSE,
    requires_ad |-> FALSE,
    pin_needed |-> FALSE,
    reinit |-> FALSE]

(*
  @type: (() => { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool });
*)
NoCommit ==
  [exists |-> FALSE,
    group |-> 1,
    adds |-> {},
    use_ref |-> FALSE,
    founding |-> FALSE,
    published |-> FALSE,
    single |-> TRUE,
    fanout_done |-> FALSE]

(*
  @type: (() => { discards: Int, joins: Int, present: Bool, via: Int });
*)
NoGroup == [present |-> FALSE, via |-> 0, joins |-> 0, discards |-> 0]

(*
  @type: (() => { consumed: Bool, init_key: Bool, rotated: Bool });
*)
FreshKp == [init_key |-> TRUE, consumed |-> FALSE, rotated |-> FALSE]

(*
  @type: ((Str) => Str);
*)
categoryOf(reason_868) ==
  IF reason_868 = ""
  THEN "none"
  ELSE IF reason_868 = "not_addressed" \/ reason_868 = "kp_not_local"
  THEN "wrong_recipient"
  ELSE IF reason_868 = "not_welcome"
  THEN "invalid_encoding"
  ELSE IF reason_868 = "unsupported"
  THEN "unsupported_required_feature"
  ELSE IF reason_868 = "authorization_failed"
  THEN "authorization_failed"
  ELSE "unspecified"

VARIABLE
  (*
    @type: { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) };
  *)
  s

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
crashed(st_1943) ==
  LET (*
    @type: (() => Bool);
  *)
  mid ==
    st_1943["proc"]["stage"] = "admitted"
      \/ st_1943["proc"]["stage"] = "processed"
  IN
  [
    [
      [
        [
          [
            [ st_1943 EXCEPT !["crashes"] = st_1943["crashes"] + 1 ] EXCEPT
              !["done"] = {}
          ] EXCEPT
            !["blocks"] = {}
        ] EXCEPT
          !["staged"] = {}
      ] EXCEPT
        !["proc"] = [ st_1943["proc"] EXCEPT !["stage"] = "idle" ]
    ] EXCEPT
      !["last"] =
        IF mid
        THEN [valid |-> TRUE,
          d |-> st_1943["proc"]["d"],
          reason |-> "crash",
          category |-> "none",
          fetch |-> st_1943["proc"]["fetch"],
          early |-> st_1943["proc"]["early"],
          tentative |-> TRUE,
          before |-> st_1943["proc"]["before"],
          after |-> st_1943["dur"],
          kept |-> st_1943["proc"]["d"]["did"] \in st_1943["held"],
          marked |-> FALSE]
        ELSE st_1943["last"]
  ]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int, Int) => Bool);
*)
deliveredTo(st_560, cid_560, k_560) ==
  \E i_558 \in DOMAIN (st_560["net"]):
    st_560["net"][i_558]["commit"] = cid_560
      /\ st_560["net"][i_558]["named_kp"] = k_560

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
store(st_1687) ==
  LET (*
    @type: (() => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
  *)
  d == st_1687["proc"]["d"]
  IN
  LET (*@type: (() => Int); *) g == (d)["w"]["group"] IN
  LET (*@type: (() => Int); *) k == (d)["named_kp"] IN
  LET (*
    @type: (() => { discards: Int, joins: Int, present: Bool, via: Int });
  *)
  old == st_1687["dur"]["groups"][(g)]
  IN
  LET (*
    @type: (() => { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool });
  *)
  dur2 ==
    [kp |->
        LET (*
          @type: (() => (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }));
        *)
        __quint_var4 == st_1687["dur"]["kp"]
        IN
        [
          (__quint_var4) EXCEPT
            ![k] =
              LET (*
                @type: (({ consumed: Bool, init_key: Bool, rotated: Bool }) => { consumed: Bool, init_key: Bool, rotated: Bool });
              *)
              __QUINT_LAMBDA1(r_1548) == [ r_1548 EXCEPT !["consumed"] = TRUE ]
              IN
              __QUINT_LAMBDA1((__quint_var4)[(k)])
        ],
      groups |->
        [
          st_1687["dur"]["groups"] EXCEPT
            ![g] =
              [present |-> TRUE,
                via |-> (d)["did"],
                joins |-> (old)["joins"] + 1,
                discards |-> (old)["discards"]]
        ],
      psk |-> st_1687["dur"]["psk"] /\ ~((d)["w"]["reinit"]),
      pending |-> st_1687["dur"]["pending"] \union {(k)}]
  IN
  [
    [
      [
        [
          [
            [ [ st_1687 EXCEPT !["dur"] = dur2 ] EXCEPT !["staged"] = {} ] EXCEPT
              !["done"] = st_1687["done"] \union {(d)["did"]}
          ] EXCEPT
            !["held"] = st_1687["held"] \ {(d)["did"]}
        ] EXCEPT
          !["pin_held"] = st_1687["pin_held"] \ {(d)["did"]}
      ] EXCEPT
        !["proc"] = [ st_1687["proc"] EXCEPT !["stage"] = "stored" ]
    ] EXCEPT
      !["last"] =
        [valid |-> TRUE,
          d |-> d,
          reason |-> "",
          category |-> "none",
          fetch |-> st_1687["proc"]["fetch"],
          early |-> st_1687["proc"]["early"],
          tentative |-> TRUE,
          before |-> st_1687["proc"]["before"],
          after |-> dur2,
          kept |-> FALSE,
          marked |-> TRUE]
  ]

(*
  @type: (({ author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int }) => Bool);
*)
authorMayAdd(w_1439) ==
  w_1439["author_admin"]
    \/ (w_1439["author"] = OwnAccount /\ w_1439["requires_ad"])

(*
  @type: (({ commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }) => Str);
*)
admitReason(d_1122) ==
  IF ~(d_1122["unwrap_ok"])
  THEN "unwrap"
  ELSE IF d_1122["to_account"] /= OwnAccount
  THEN "not_addressed"
  ELSE IF ~(d_1122["named_kp"] \in LocalKps)
  THEN "kp_not_local"
  ELSE IF ~(d_1122["is_welcome"]) THEN "not_welcome" ELSE ""

(*
  @type: (() => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
*)
NoDelivery ==
  [did |-> 0,
    commit |-> 0,
    unwrap_ok |-> FALSE,
    to_account |-> 0,
    named_kp |-> 0,
    is_welcome |-> FALSE,
    has_ref |-> FALSE,
    ref_bytes_ok |-> FALSE,
    hint_group |-> 1,
    w |-> NoWelcome]

(*
  @type: ((Bool) => { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool });
*)
initDurable(preJoined_299) ==
  [kp |-> SetAsFun({ <<1, (FreshKp)>>, <<2, (FreshKp)>> }),
    groups |->
      SetAsFun({ <<
          1, (IF preJoined_299
          THEN [present |-> TRUE, via |-> 0, joins |-> 1, discards |-> 0]
          ELSE NoGroup)
        >>,
        <<2, (NoGroup)>> }),
    psk |-> TRUE,
    pending |-> {}]

(*
  @type: ((Int, Int, { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }, Int) => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
*)
honestDelivery(did_460, cid_460, c_460, k_460) ==
  [did |-> did_460,
    commit |-> cid_460,
    unwrap_ok |-> TRUE,
    to_account |-> OwnAccount,
    named_kp |-> k_460,
    is_welcome |-> TRUE,
    has_ref |-> c_460["use_ref"],
    ref_bytes_ok |-> TRUE,
    hint_group |-> c_460["group"],
    w |->
      [wid |-> IF c_460["single"] THEN 10 * cid_460 + k_460 ELSE 10 * cid_460,
        group |-> c_460["group"],
        inline_tree |-> ~(c_460["use_ref"]),
        entries |-> IF c_460["single"] THEN {k_460} ELSE c_460["adds"],
        mls_ok |-> TRUE,
        proofs_ok |-> TRUE,
        author_leaf_ok |-> TRUE,
        author_id_ok |-> TRUE,
        state_ok |-> TRUE,
        caps_ok |-> TRUE,
        feature_ok |-> TRUE,
        author |-> AdminAccount,
        author_admin |-> TRUE,
        requires_ad |-> FALSE,
        pin_needed |-> FALSE,
        reinit |-> FALSE]]

(*
  @type: ((Int, Str, Int, Int, Bool, Bool, Bool, Bool, Bool, Int) => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
*)
advDelivery(did_833, defect_833, g_833, k_833, useRef_833, multi_833, authorOwn_833,
pin_833, reinit_833, hint_833) ==
  LET (*
    @type: (() => Int);
  *)
  named ==
    IF defect_833 = "sibling_kp"
    THEN SiblingKp
    ELSE IF defect_833 = "foreign_kp" THEN ForeignKp ELSE k_833
  IN
  LET (*
    @type: (() => Bool);
  *)
  hasRef ==
    IF (defect_833 = "both_sources" \/ defect_833 = "ref_multi")
      \/ defect_833 = "ref_bytes"
    THEN TRUE
    ELSE IF defect_833 = "no_source" THEN FALSE ELSE useRef_833
  IN
  LET (*
    @type: (() => Bool);
  *)
  inline ==
    IF defect_833 = "both_sources"
    THEN TRUE
    ELSE IF (defect_833 = "no_source" \/ defect_833 = "ref_multi")
      \/ defect_833 = "ref_bytes"
    THEN FALSE
    ELSE ~useRef_833
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  entries ==
    IF defect_833 = "no_entry"
    THEN {(SiblingKp)}
    ELSE IF defect_833 = "ref_multi" \/ (multi_833 /\ ~hasRef)
    THEN { (named), (SiblingKp) }
    ELSE {(named)}
  IN
  LET (*
    @type: (() => Bool);
  *)
  ownAuthor ==
    defect_833 = "own_no_ad" \/ (authorOwn_833 /\ defect_833 /= "not_admin")
  IN
  [did |-> did_833,
    commit |-> 0,
    unwrap_ok |-> defect_833 /= "unwrap",
    to_account |->
      IF defect_833 = "other_account" THEN AdminAccount ELSE OwnAccount,
    named_kp |-> named,
    is_welcome |-> defect_833 /= "not_welcome",
    has_ref |-> hasRef,
    ref_bytes_ok |-> defect_833 /= "ref_bytes",
    hint_group |-> hint_833,
    w |->
      [wid |-> 100 + did_833,
        group |-> g_833,
        inline_tree |-> inline,
        entries |-> entries,
        mls_ok |-> defect_833 /= "mls",
        proofs_ok |-> defect_833 /= "proofs",
        author_leaf_ok |-> defect_833 /= "author_leaf",
        author_id_ok |-> defect_833 /= "author_id",
        state_ok |-> defect_833 /= "state",
        caps_ok |-> defect_833 /= "caps",
        feature_ok |-> defect_833 /= "feature",
        author |->
          IF defect_833 = "not_admin"
          THEN MemberAccount
          ELSE IF ownAuthor THEN OwnAccount ELSE AdminAccount,
        author_admin |-> ~ownAuthor /\ defect_833 /= "not_admin",
        requires_ad |-> ownAuthor /\ defect_833 /= "own_no_ad",
        pin_needed |-> pin_833,
        reinit |-> reinit_833]]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, Str, Str, Bool) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
endAttempt(st_1089, d_1089, reason_1089, kind_1089, block_1089) ==
  LET (*
    @type: (() => Bool);
  *)
  tentative ==
    st_1089["proc"]["stage"] /= "idle" /\ st_1089["proc"]["stage"] /= "stored"
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  done2 ==
    IF kind_1089 = "refused" \/ kind_1089 = "skipped"
    THEN st_1089["done"] \union {d_1089["did"]}
    ELSE st_1089["done"]
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  held2 ==
    IF kind_1089 = "held"
    THEN st_1089["held"] \union {d_1089["did"]}
    ELSE st_1089["held"] \ {d_1089["did"]}
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  pin2 ==
    IF kind_1089 = "pin"
    THEN st_1089["pin_held"] \union {d_1089["did"]}
    ELSE st_1089["pin_held"] \ {d_1089["did"]}
  IN
  [
    [
      [
        [
          [
            [
              [ [ st_1089 EXCEPT !["done"] = done2 ] EXCEPT !["held"] = held2 ] EXCEPT
                !["pin_held"] = pin2
            ] EXCEPT
              !["blocks"] =
                IF block_1089
                THEN st_1089["blocks"]
                  \union {[wid |-> d_1089["w"]["wid"], by |-> d_1089["did"]]}
                ELSE st_1089["blocks"]
          ] EXCEPT
            !["skipped"] =
              IF kind_1089 = "skipped"
              THEN st_1089["skipped"] \union {d_1089["did"]}
              ELSE st_1089["skipped"]
        ] EXCEPT
          !["staged"] = {}
      ] EXCEPT
        !["proc"] =
          [
            st_1089["proc"] EXCEPT
              !["stage"] =
                IF tentative THEN "idle" ELSE st_1089["proc"]["stage"]
          ]
    ] EXCEPT
      !["last"] =
        [valid |-> TRUE,
          d |-> d_1089,
          reason |-> reason_1089,
          category |-> categoryOf(reason_1089),
          fetch |-> IF tentative THEN st_1089["proc"]["fetch"] ELSE "none",
          early |-> tentative /\ st_1089["proc"]["early"],
          tentative |-> tentative,
          before |->
            IF tentative THEN st_1089["proc"]["before"] ELSE st_1089["dur"],
          after |-> st_1089["dur"],
          kept |-> d_1089["did"] \in held2,
          marked |-> d_1089["did"] \in done2]
  ]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int) => Bool);
*)
kpUsable(st_1208, k_1208) ==
  (k_1208 \in LocalKps /\ st_1208["dur"]["kp"][k_1208]["init_key"])
    /\ ~(k_1208 \in st_1208["staged"])

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int, Bool, Bool) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
finalize(st_1838, k_1838, keep_1838, rotate_1838) ==
  [
    [
      st_1838 EXCEPT
        !["dur"] =
          [
            [
              st_1838["dur"] EXCEPT
                !["kp"] =
                  LET (*
                    @type: (() => (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }));
                  *)
                  __quint_var0 == st_1838["dur"]["kp"]
                  IN
                  [
                    (__quint_var0) EXCEPT
                      ![k_1838] =
                        LET (*
                          @type: (({ consumed: Bool, init_key: Bool, rotated: Bool }) => { consumed: Bool, init_key: Bool, rotated: Bool });
                        *)
                        __QUINT_LAMBDA0(r_1814) ==
                          [
                            [
                              r_1814 EXCEPT
                                !["init_key"] =
                                  (r_1814["init_key"]
                                      /\ k_1838 \in LastResortKps)
                                    /\ keep_1838
                            ] EXCEPT
                              !["rotated"] = r_1814["rotated"] \/ rotate_1838
                          ]
                        IN
                        __QUINT_LAMBDA0((__quint_var0)[k_1838])
                  ]
            ] EXCEPT
              !["pending"] = st_1838["dur"]["pending"] \ {k_1838}
          ]
    ] EXCEPT
      !["proc"] = [ st_1838["proc"] EXCEPT !["stage"] = "idle" ]
  ]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int, Set(Int), Bool, Bool, Bool) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
makeCommit(st_368, g_368, adds_368, wantRef_368, founding_368, wantSingle_368) ==
  LET (*
    @type: (() => Bool);
  *)
  useRef == wantRef_368 /\ adds_368 \subseteq RefAdvertisingKps
  IN
  LET (*@type: (() => Bool); *) single == wantSingle_368 \/ useRef IN
  IF st_368["next_commit"] > MaxCommits
  THEN st_368
  ELSE [
    [
      st_368 EXCEPT
        !["commits"] =
          [
            st_368["commits"] EXCEPT
              ![st_368["next_commit"]] =
                [exists |-> TRUE,
                  group |-> g_368,
                  adds |-> adds_368,
                  use_ref |-> useRef,
                  founding |-> founding_368,
                  published |-> FALSE,
                  single |-> single,
                  fanout_done |-> FALSE]
          ]
    ] EXCEPT
      !["next_commit"] = st_368["next_commit"] + 1
  ]

(*
  @type: ((Int) => Bool);
*)
inviterCommitPublishedWith(cid_2096) ==
  s["commits"][cid_2096]["exists"]
    /\ ~(s["commits"][cid_2096]["founding"])
    /\ s'
      := [
        s EXCEPT
          !["commits"] =
            LET (*
              @type: (() => (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }));
            *)
            __quint_var5 == s["commits"]
            IN
            [
              (__quint_var5) EXCEPT
                ![cid_2096] =
                  LET (*
                    @type: (({ adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }) => { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool });
                  *)
                  __QUINT_LAMBDA2(c_2089) ==
                    [ c_2089 EXCEPT !["published"] = TRUE ]
                  IN
                  __QUINT_LAMBDA2((__quint_var5)[cid_2096])
            ]
      ]

(*
  @type: ((Int, Int, Bool, Bool, Int) => Bool);
*)
advRewrapWith(src_2249, k_2249, hasRef_2249, refBytesOk_2249, hint_2249) ==
  s["next_did"] <= MaxDeliveries
    /\ src_2249 \in DOMAIN (s["net"])
    /\ s'
      := [
        [
          s EXCEPT
            !["net"] =
              LET (*
                @type: (() => (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }));
              *)
              __quint_var9 == s["net"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {s["next_did"]} \union __quint_var10 |->
                  IF __quint_var11 = s["next_did"]
                  THEN [
                    [
                      [
                        [
                          [
                            [
                              s["net"][src_2249] EXCEPT
                                !["did"] = s["next_did"]
                            ] EXCEPT
                              !["commit"] = 0
                          ] EXCEPT
                            !["named_kp"] = k_2249
                        ] EXCEPT
                          !["has_ref"] = hasRef_2249
                      ] EXCEPT
                        !["ref_bytes_ok"] = refBytesOk_2249
                    ] EXCEPT
                      !["hint_group"] = hint_2249
                  ]
                  ELSE (__quint_var9)[__quint_var11]
              ]
        ] EXCEPT
          !["next_did"] = s["next_did"] + 1
      ]

(*
  @type: (() => Bool);
*)
crash == s["crashes"] < MaxCrashes /\ s' := crashed(s)

(*
  @type: ((Int) => Bool);
*)
discardGroupWith(g_2449) ==
  (s["proc"]["stage"] = "idle" \/ s["proc"]["stage"] = "stored")
    /\ s["dur"]["groups"][g_2449]["present"]
    /\ s'
      := [
        s EXCEPT
          !["dur"] =
            [
              s["dur"] EXCEPT
                !["groups"] =
                  LET (*
                    @type: (() => (Int -> { discards: Int, joins: Int, present: Bool, via: Int }));
                  *)
                  __quint_var12 == s["dur"]["groups"]
                  IN
                  [
                    (__quint_var12) EXCEPT
                      ![g_2449] =
                        LET (*
                          @type: (({ discards: Int, joins: Int, present: Bool, via: Int }) => { discards: Int, joins: Int, present: Bool, via: Int });
                        *)
                        __QUINT_LAMBDA3(r_2440) ==
                          [
                            [ r_2440 EXCEPT !["present"] = FALSE ] EXCEPT
                              !["discards"] = r_2440["discards"] + 1
                          ]
                        IN
                        __QUINT_LAMBDA3((__quint_var12)[g_2449])
                  ]
            ]
      ]

(*
  @type: ((Int) => Bool);
*)
expireHeldWith(id_2486) ==
  id_2486 \in s["held"]
    /\ (s["proc"]["stage"] = "idle" \/ s["proc"]["stage"] = "stored")
    /\ s' := [ s EXCEPT !["held"] = s["held"] \ {id_2486} ]

(*
  @type: ((Int) => Bool);
*)
confirmPinWith(id_2524) ==
  id_2524 \in s["pin_held"]
    /\ s'
      := [
        [
          s EXCEPT
            !["pins_ok"] = s["pins_ok"] \union {s["net"][id_2524]["w"]["wid"]}
        ] EXCEPT
          !["pin_held"] = s["pin_held"] \ {id_2524}
      ]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
closeFanout(st_602, cid_602) ==
  LET (*
    @type: (() => { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool });
  *)
  c == st_602["commits"][cid_602]
  IN
  IF (c)["exists"]
    /\ (\A k_584 \in (c)["adds"]: deliveredTo(st_602, cid_602, k_584))
  THEN [
    st_602 EXCEPT
      !["commits"] =
        [
          st_602["commits"] EXCEPT
            ![cid_602] = [ (c) EXCEPT !["fanout_done"] = TRUE ]
        ]
  ]
  ELSE st_602

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int }) => Str);
*)
validateReason(st_1501, w_1501) ==
  IF ~(w_1501["proofs_ok"])
  THEN "proofs"
  ELSE IF ~(w_1501["author_leaf_ok"])
  THEN "author_unidentified"
  ELSE IF ~(w_1501["author_id_ok"])
  THEN "author_identity"
  ELSE IF ~(w_1501["state_ok"])
  THEN "state"
  ELSE IF ~(w_1501["caps_ok"])
  THEN "unsupported"
  ELSE IF ~(authorMayAdd(w_1501))
  THEN "authorization_failed"
  ELSE IF ~(w_1501["feature_ok"])
  THEN "feature_check"
  ELSE IF st_1501["dur"]["groups"][w_1501["group"]]["present"]
  THEN "group_id_retained"
  ELSE ""

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Int, Int) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
sendWelcome(st_525, cid_525, k_525) ==
  LET (*
    @type: (() => { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool });
  *)
  c == st_525["commits"][cid_525]
  IN
  IF (((c)["exists"] /\ k_525 \in (c)["adds"])
      /\ st_525["next_did"] <= MaxDeliveries)
    /\ ((c)["founding"] \/ (c)["published"])
  THEN [
    [
      st_525 EXCEPT
        !["net"] =
          LET (*
            @type: (() => (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }));
          *)
          __quint_var1 == st_525["net"]
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var2 == DOMAIN __quint_var1
          IN
          [
            __quint_var3 \in {st_525["next_did"]} \union __quint_var2 |->
              IF __quint_var3 = st_525["next_did"]
              THEN honestDelivery(st_525["next_did"], cid_525, (c), k_525)
              ELSE (__quint_var1)[__quint_var3]
          ]
    ] EXCEPT
      !["next_did"] = st_525["next_did"] + 1
  ]
  ELSE st_525

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
begin(st_1181, d_1181) ==
  LET (*@type: (() => Str); *) reason == admitReason(d_1181) IN
  IF reason /= ""
  THEN endAttempt(st_1181, d_1181, (reason), "refused", FALSE)
  ELSE IF \E b_1154 \in st_1181["blocks"]: b_1154["wid"] = d_1181["w"]["wid"]
  THEN endAttempt(st_1181, d_1181, "welcome_refused", "skipped", FALSE)
  ELSE [
    st_1181 EXCEPT
      !["proc"] =
        [stage |-> "admitted",
          d |-> d_1181,
          before |-> st_1181["dur"],
          fetch |-> "none",
          early |-> FALSE]
  ]

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }) => Str);
*)
mlsReason(st_1279, d_1279) ==
  IF ~(kpUsable(st_1279, d_1279["named_kp"]))
  THEN "kp_material"
  ELSE IF d_1279["w"]["reinit"] /\ ~(st_1279["dur"]["psk"])
  THEN "reinit_state"
  ELSE IF ~(d_1279["named_kp"] \in d_1279["w"]["entries"])
  THEN "no_entry"
  ELSE IF d_1279["w"]["inline_tree"] = d_1279["has_ref"]
  THEN "tree_source"
  ELSE IF d_1279["has_ref"] /\ ~(d_1279["ref_bytes_ok"])
  THEN "ref_invalid"
  ELSE IF ~(d_1279["w"]["mls_ok"]) THEN "mls" ELSE ""

(*
  @type: ((Bool) => Bool);
*)
initWith(preJoined_2026) ==
  s
      = [net |-> SetAsFun({}),
        next_did |-> 1,
        commits |-> SetAsFun({ <<1, (NoCommit)>>, <<2, (NoCommit)>> }),
        next_commit |-> 1,
        crashes |-> 0,
        dur |-> initDurable(preJoined_2026),
        held |-> {},
        pin_held |-> {},
        pins_ok |-> {},
        done |-> {},
        blocks |-> {},
        staged |-> {},
        proc |->
          [stage |-> "idle",
            d |-> NoDelivery,
            before |-> initDurable(preJoined_2026),
            fetch |-> "none",
            early |-> FALSE],
        skipped |-> {},
        declined |-> {},
        last |->
          [valid |-> FALSE,
            d |-> NoDelivery,
            reason |-> "",
            category |-> "none",
            fetch |-> "none",
            early |-> FALSE,
            tentative |-> FALSE,
            before |-> initDurable(preJoined_2026),
            after |-> initDurable(preJoined_2026),
            kept |-> FALSE,
            marked |-> FALSE]]

(*
  @type: ((Int, Set(Int), Bool, Bool, Bool) => Bool);
*)
inviterCommitWith(g_2059, adds_2059, wantRef_2059, founding_2059, wantSingle_2059) ==
  s'
      := makeCommit(s, g_2059, adds_2059, wantRef_2059, founding_2059, wantSingle_2059)

(*
  @type: ((Str, Int, Int, Bool, Bool, Bool, Bool, Bool, Int) => Bool);
*)
advInjectWith(defect_2180, g_2180, k_2180, useRef_2180, multi_2180, authorOwn_2180,
pin_2180, reinit_2180, hint_2180) ==
  s["next_did"] <= MaxDeliveries
    /\ s'
      := [
        [
          s EXCEPT
            !["net"] =
              LET (*
                @type: (() => (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }));
              *)
              __quint_var6 == s["net"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {s["next_did"]} \union __quint_var7 |->
                  IF __quint_var8 = s["next_did"]
                  THEN advDelivery(s["next_did"], defect_2180, g_2180, k_2180, useRef_2180,
                  multi_2180, authorOwn_2180, pin_2180, reinit_2180, hint_2180)
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["next_did"] = s["next_did"] + 1
      ]

(*
  @type: ((Int, Bool, Bool) => Bool);
*)
recvFinalizeWith(k_2378, keep_2378, rotate_2378) ==
  (s["proc"]["stage"] = "idle" \/ s["proc"]["stage"] = "stored")
    /\ k_2378 \in s["dur"]["pending"]
    /\ s' := finalize(s, k_2378, keep_2378, rotate_2378)

(*
  @type: ((Int) => Bool);
*)
inviterFanoutDoneWith(cid_2121) == s' := closeFanout(s, cid_2121)

(*
  @type: (() => Bool);
*)
inviterCommitPublished ==
  \E cid \in 1 .. MaxCommits:
    ~(s["commits"][cid]["published"]) /\ inviterCommitPublishedWith(cid)

(*
  @type: (() => Bool);
*)
advRewrapPick ==
  \E src \in 1 .. MaxDeliveries:
    \E k \in { 1, 2, 3 }:
      \E hasRef \in { TRUE, FALSE }:
        \E refBytesOk \in { TRUE, FALSE }:
          \E hint \in GroupIds: advRewrapWith(src, k, hasRef, refBytesOk, hint)

(*
  @type: (() => Bool);
*)
discardGroup == \E g \in GroupIds: discardGroupWith(g)

(*
  @type: (() => Bool);
*)
expireHeldPick == \E id \in 1 .. MaxDeliveries: expireHeldWith(id)

(*
  @type: (() => Bool);
*)
confirmPinPick == \E id \in 1 .. MaxDeliveries: confirmPinWith(id)

(*
  @type: ((Int, Int) => Bool);
*)
inviterSendWelcomeWith(cid_2110, k_2110) ==
  s' := sendWelcome(s, cid_2110, k_2110)

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Bool, Bool, Bool) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
validate(st_1773, present_1773, decline_1773, remember_1773) ==
  LET (*
    @type: (() => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
  *)
  d == st_1773["proc"]["d"]
  IN
  LET (*@type: (() => Str); *) reason == validateReason(st_1773, (d)["w"]) IN
  IF reason /= ""
  THEN endAttempt(st_1773, (d), (reason), "refused", (remember_1773
    /\ reason \in WelcomeAloneReasons))
  ELSE IF present_1773 /\ decline_1773
  THEN endAttempt([
    st_1773 EXCEPT
      !["declined"] = st_1773["declined"] \union {(d)["w"]["wid"]}
  ], (d), "user_declined", "refused", remember_1773)
  ELSE IF (d)["w"]["pin_needed"] /\ ~((d)["w"]["wid"] \in st_1773["pins_ok"])
  THEN endAttempt(st_1773, (d), "", "pin", FALSE)
  ELSE store(st_1773)

(*
  @type: (() => Bool);
*)
init == \E preJoined \in { TRUE, FALSE }: initWith(preJoined)

(*
  @type: ((Int) => Bool);
*)
recvBeginWith(id_2291) ==
  (s["proc"]["stage"] = "idle" \/ s["proc"]["stage"] = "stored")
    /\ id_2291 \in DOMAIN (s["net"])
    /\ ~(id_2291 \in s["done"])
    /\ s' := begin(s, s["net"][id_2291])

(*
  @type: (() => Bool);
*)
inviterCommitPick ==
  \E g \in GroupIds:
    \E adds \in AddChoices:
      \E wantRef \in { TRUE, FALSE }:
        \E founding \in { TRUE, FALSE }:
          \E wantSingle \in { TRUE, FALSE }:
            inviterCommitWith(g, adds, wantRef, founding, wantSingle)

(*
  @type: (() => Bool);
*)
advInjectPick ==
  \E clean \in { TRUE, FALSE }:
    \E defect \in Defects:
      \E g \in GroupIds:
        \E k \in LocalKps:
          \E useRef \in { TRUE, FALSE }:
            \E multi \in { TRUE, FALSE }:
              \E authorOwn \in { TRUE, FALSE }:
                \E pin \in { TRUE, FALSE }:
                  \E reinit \in { TRUE, FALSE }:
                    \E hint \in GroupIds:
                      advInjectWith((IF clean THEN "none" ELSE defect), g, k, useRef,
                      multi, authorOwn, pin, reinit, hint)

(*
  @type: (() => Bool);
*)
recvFinalizePick ==
  \E k \in LocalKps:
    \E keep \in { TRUE, FALSE }:
      \E rotate \in { TRUE, FALSE }: recvFinalizeWith(k, keep, rotate)

(*
  @type: (() => Bool);
*)
inviterFanoutDone ==
  \E cid \in 1 .. MaxCommits:
    s["commits"][cid]["exists"]
      /\ ~(s["commits"][cid]["fanout_done"])
      /\ inviterFanoutDoneWith(cid)

(*
  @type: (() => Bool);
*)
advRewrap ==
  s["next_did"] <= MaxDeliveries /\ s["next_did"] > 1 /\ advRewrapPick

(*
  @type: (() => Bool);
*)
expireHeld == s["held"] /= {} /\ expireHeldPick

(*
  @type: (() => Bool);
*)
confirmPin == s["pin_held"] /= {} /\ confirmPinPick

(*
  @type: (({ blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) }, Bool, Bool, Bool) => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
*)
processMls(st_1421, served_1421, early_1421, remember_1421) ==
  LET (*
    @type: (() => { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } });
  *)
  d == st_1421["proc"]["d"]
  IN
  IF (d)["has_ref"] /\ Cardinality((d)["w"]["entries"]) /= 1
  THEN endAttempt(st_1421, (d), "ref_multi_entry", "refused", FALSE)
  ELSE LET (*
    @type: (() => Str);
  *)
  fetch ==
    IF ~((d)["has_ref"])
    THEN "none"
    ELSE IF served_1421 THEN "served" ELSE "unserved"
  IN
  LET (*
    @type: (() => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
  *)
  st1 ==
    [ st_1421 EXCEPT !["proc"] = [ st_1421["proc"] EXCEPT !["fetch"] = fetch ] ]
  IN
  IF fetch = "unserved"
  THEN endAttempt((st1), (d), "", "held", FALSE)
  ELSE LET (*@type: (() => Str); *) reason == mlsReason((st1), (d)) IN
  LET (*
    @type: (() => Bool);
  *)
  decrypted ==
    ((reason = "" \/ reason = "tree_source") \/ reason = "ref_invalid")
      \/ reason = "mls"
  IN
  LET (*
    @type: (() => { blocks: Set({ by: Int, wid: Int }), commits: (Int -> { adds: Set(Int), exists: Bool, fanout_done: Bool, founding: Bool, group: Int, published: Bool, single: Bool, use_ref: Bool }), crashes: Int, declined: Set(Int), done: Set(Int), dur: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, held: Set(Int), last: { after: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, category: Str, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, kept: Bool, marked: Bool, reason: Str, tentative: Bool, valid: Bool }, net: (Int -> { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }), next_commit: Int, next_did: Int, pin_held: Set(Int), pins_ok: Set(Int), proc: { before: { groups: (Int -> { discards: Int, joins: Int, present: Bool, via: Int }), kp: (Int -> { consumed: Bool, init_key: Bool, rotated: Bool }), pending: Set(Int), psk: Bool }, d: { commit: Int, did: Int, has_ref: Bool, hint_group: Int, is_welcome: Bool, named_kp: Int, ref_bytes_ok: Bool, to_account: Int, unwrap_ok: Bool, w: { author: Int, author_admin: Bool, author_id_ok: Bool, author_leaf_ok: Bool, caps_ok: Bool, entries: Set(Int), feature_ok: Bool, group: Int, inline_tree: Bool, mls_ok: Bool, pin_needed: Bool, proofs_ok: Bool, reinit: Bool, requires_ad: Bool, state_ok: Bool, wid: Int } }, early: Bool, fetch: Str, stage: Str }, skipped: Set(Int), staged: Set(Int) });
  *)
  st2 ==
    [
      (st1) EXCEPT
        !["proc"] =
          [ (st1)["proc"] EXCEPT !["early"] = early_1421 /\ decrypted ]
    ]
  IN
  IF reason /= ""
  THEN endAttempt((st2), (d), (reason), "refused", ((remember_1421
      /\ reason = "mls")
    /\ ~((d)["has_ref"])))
  ELSE [
    [ (st2) EXCEPT !["staged"] = IF early_1421 THEN {(d)["named_kp"]} ELSE {} ] EXCEPT
      !["proc"] = [ (st2)["proc"] EXCEPT !["stage"] = "processed" ]
  ]

(*
  @type: (() => Bool);
*)
inviterSendWelcomePick ==
  \E cid \in 1 .. MaxCommits:
    \E k \in { 1, 2, 3 }: inviterSendWelcomeWith(cid, k)

(*
  @type: ((Bool, Bool, Bool) => Bool);
*)
recvValidateWith(present_2339, decline_2339, remember_2339) ==
  s["proc"]["stage"] = "processed"
    /\ s' := validate(s, present_2339, decline_2339, remember_2339)

(*
  @type: (() => Bool);
*)
inviterCommit == s["next_commit"] <= MaxCommits /\ inviterCommitPick

(*
  @type: (() => Bool);
*)
advInject == s["next_did"] <= MaxDeliveries /\ advInjectPick

(*
  @type: (() => Bool);
*)
recvBeginPick == \E id \in 1 .. MaxDeliveries: recvBeginWith(id)

(*
  @type: (() => Bool);
*)
recvFinalize == s["dur"]["pending"] /= {} /\ recvFinalizePick

(*
  @type: ((Bool, Bool, Bool) => Bool);
*)
recvProcessMlsWith(served_2315, early_2315, remember_2315) ==
  s["proc"]["stage"] = "admitted"
    /\ s' := processMls(s, served_2315, early_2315, remember_2315)

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
inviterSendWelcome ==
  s["next_did"] <= MaxDeliveries
    /\ s["next_commit"] > 1
    /\ inviterSendWelcomePick

(*
  @type: (() => Bool);
*)
recvBegin ==
  (s["proc"]["stage"] = "idle" \/ s["proc"]["stage"] = "stored")
    /\ recvBeginPick

(*
  @type: (() => Bool);
*)
recvValidatePick ==
  \E present \in { TRUE, FALSE }:
    \E decline \in { TRUE, FALSE }:
      \E remember \in { TRUE, FALSE }:
        recvValidateWith(present, decline, remember)

(*
  @type: (() => Bool);
*)
recvProcessMlsPick ==
  \E served \in { TRUE, FALSE }:
    \E early \in { TRUE, FALSE }:
      \E remember \in { TRUE, FALSE }:
        recvProcessMlsWith(served, early, remember)

(*
  @type: (() => Bool);
*)
recvValidate == s["proc"]["stage"] = "processed" /\ recvValidatePick

(*
  @type: (() => Bool);
*)
recvProcessMls == s["proc"]["stage"] = "admitted" /\ recvProcessMlsPick

(*
  @type: (() => Bool);
*)
step ==
  inviterCommit
    \/ inviterCommitPublished
    \/ inviterSendWelcome
    \/ inviterFanoutDone
    \/ advInject
    \/ advRewrap
    \/ recvBegin
    \/ recvProcessMls
    \/ recvValidate
    \/ recvFinalize
    \/ crash
    \/ discardGroup
    \/ expireHeld
    \/ confirmPin

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
