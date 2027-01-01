------------------------------ MODULE keypackages ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Int));
*)
Devices == { 1, 2, 3 }

(*
  @type: (() => Set(Int));
*)
Groups == { 1, 2 }

(*
  @type: (() => Int);
*)
AdvSlot == 9

(*
  @type: (() => Int);
*)
classical == 1

(*
  @type: (() => Int);
*)
MaxKp == 5

(*
  @type: (() => Int);
*)
MaxCommits == 3

(*
  @type: (() => Int);
*)
MaxLifetime == 7261200

(*
  @type: (() => Int);
*)
PublishTarget == 2595600

(*
  @type: (() => Int);
*)
FreshWindow == 2592000

(*
  @type: (() => Int);
*)
ReplacementGrace == 86400

(*
  @type: (() => Int);
*)
SelectLimit == 2

(*
  @type: (() => Int);
*)
pq == 32

(*
  @type: (() => Set(Int));
*)
Ticks == { 1, 86399, 86400, 2592000, 7261200 }

(*
  @type: (() => Set(Int));
*)
HonestRanges == { 86400, 2595600, 7261200 }

(*
  @type: (() => Set(Int));
*)
AdvRanges == { 2595600, 7261200, 7261201 }

(*
  @type: (() => Set(Int));
*)
RetainChoices == { 0, 86400, 172800 }

(*
  @type: (() => Set(Int));
*)
Suites == { 1, 32 }

(*
  @type: ((Int, Int) => Int);
*)
minInt(a_207, b_207) == IF a_207 < b_207 THEN a_207 ELSE b_207

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }) => Bool);
*)
outranks(a_248, b_248) ==
  IF a_248["lr"] /= b_248["lr"]
  THEN ~(a_248["lr"])
  ELSE IF a_248["pub_time"] /= b_248["pub_time"]
  THEN a_248["pub_time"] > b_248["pub_time"]
  ELSE a_248["id"] < b_248["id"]

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }) => Bool);
*)
supersedes(a_302, b_302) ==
  ((a_302["slot"] = b_302["slot"] /\ a_302["slot_suite"] = b_302["slot_suite"])
      /\ a_302["id"] /= b_302["id"])
    /\ (a_302["pub_time"] > b_302["pub_time"]
      \/ (a_302["pub_time"] = b_302["pub_time"] /\ a_302["id"] < b_302["id"]))

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, Int, Bool) => Bool);
*)
compatible(k_431, suite_431, req_431) ==
  k_431["suite"] = suite_431 /\ (~req_431 \/ k_431["adv"])

(*
  @type: ((Int, Int, Int, Int, Bool, Int, Int, Bool, Int) => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
*)
honestKp(id_545, d_545, slot_545, suite_545, lr_545, span_545, t_545, adv_545, boot_545) ==
  [id |-> id_545,
    key |-> id_545,
    dev |-> d_545,
    pub_by |-> d_545,
    slot |-> slot_545,
    slot_suite |-> suite_545,
    suite |-> suite_545,
    lr |-> lr_545,
    nb |-> t_545,
    na |-> t_545 + span_545,
    pub_time |-> t_545,
    adv |-> adv_545,
    proof_ok |-> TRUE,
    author_ok |-> TRUE,
    boot |-> boot_545]

VARIABLE
  (*
    @type: { attempts: Set({ cur_after: Int, cur_before: Int, dev: Int, g: Int, garbled: Bool, had_key: Bool, has_key: Bool, key: Int, kp: Int, signed_in: Bool, time: Int }), boots: (Int -> Int), commits: Set({ dels: Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int }), fetched: Set(Int), founding: Bool, g: Int, rejected: Set(Int), req: Bool, selected: Set(Int), suite: Int, time: Int }), consumed: Set(Int), dels: Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int }), groups: (Int -> { founded: Bool, leaves: Set(Int), req: Bool, suite: Int }), held_keys: (Int -> Set(Int)), joins: Set({ dev: Int, g: Int, key: Int, kp: Int, signed_in: Bool, time: Int }), kps: (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }), latest: (<<Int, Int>> -> Int), member_leaves: (Int -> Set(Int)), member_seen: Set({ g: Int, kp: Int, time: Int }), n_commits: Int, next_kp: Int, next_slot: Int, now: Int, primary: (Int -> Int), repl_time: (Int -> Int), retain: (Int -> Int), signed_in: (Int -> Bool), slot_creator: (Int -> Int), supports: (Int -> Bool), up: (Int -> Bool), welcomes: Set({ g: Int, kp: Int }) };
  *)
  s

(*
  @type: (({ issuer: Int, slot: Int, slot_suite: Int, time: Int }, { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }) => Bool);
*)
deletionCovers(dl_352, k_352) ==
  (dl_352["slot"] = k_352["slot"] /\ k_352["pub_time"] <= dl_352["time"])
    /\ (dl_352["slot_suite"] = k_352["slot_suite"]
      \/ ((dl_352["slot_suite"] = classical /\ k_352["slot_suite"] /= classical)
        /\ k_352["suite"] = k_352["slot_suite"]))

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, Int) => Bool);
*)
lifetimeValid(k_380, t_380) ==
  (k_380["nb"] <= t_380 /\ t_380 <= k_380["na"])
    /\ k_380["na"] - k_380["nb"] <= MaxLifetime

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, Int) => Bool);
*)
isFresh(k_445, t_445) == t_445 - k_445["pub_time"] <= FreshWindow

(*
  @type: ((Set(Int), (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }), (Int -> Int), Int, Int) => Set(Int));
*)
retained(ks_491, pubs_491, repl_491, ret_491, t_491) ==
  {
    x_489 \in ks_491:
      t_491 < pubs_491[x_489]["na"]
        /\ (repl_491[x_489] < 0
          \/ t_491 < repl_491[x_489] + minInt(ret_491, (ReplacementGrace)))
  }

(*
  @type: ((Int, Int) => Bool);
*)
requestDelete(d_1096, suite_1096) ==
  s["up"][d_1096]
    /\ s["signed_in"][d_1096]
    /\ s["primary"][d_1096] /= 0
    /\ s'
      := [
        s EXCEPT
          !["dels"] =
            s["dels"]
              \union {[issuer |-> d_1096,
                slot |-> s["primary"][d_1096],
                slot_suite |-> suite_1096,
                time |-> s["now"]]}
      ]

(*
  @type: ((Int, Int, Bool) => Bool);
*)
advDelete(slot_1140, suite_1140, ahead_1140) ==
  slot_1140 \in DOMAIN (s["slot_creator"])
    /\ s'
      := [
        s EXCEPT
          !["dels"] =
            s["dels"]
              \union {[issuer |-> 0,
                slot |-> slot_1140,
                slot_suite |-> suite_1140,
                time |-> IF ahead_1140 THEN s["now"] + 3600 ELSE s["now"]]}
      ]

(*
  @type: ((Int) => Bool);
*)
capChange(d_1272) ==
  s["up"][d_1272]
    /\ s'
      := [
        s EXCEPT
          !["supports"] =
            [ s["supports"] EXCEPT ![d_1272] = ~(s["supports"][d_1272]) ]
      ]

(*
  @type: ((Int) => Bool);
*)
crash(d_1299) ==
  s["up"][d_1299]
    /\ s'
      := [
        [ s EXCEPT !["up"] = [ s["up"] EXCEPT ![d_1299] = FALSE ] ] EXCEPT
          !["primary"] = s["primary"]
      ]

(*
  @type: (((Int -> Int), (Int -> Bool)) => Bool);
*)
initWith(ret_660, sup_660) ==
  s
      = [now |-> 1000000,
        kps |-> SetAsFun({}),
        next_kp |-> 1,
        dels |-> {},
        up |-> [ d_567 \in Devices |-> TRUE ],
        signed_in |-> [ d_573 \in Devices |-> TRUE ],
        boots |-> [ d_579 \in Devices |-> 0 ],
        primary |-> [ d_585 \in Devices |-> 0 ],
        next_slot |-> 1,
        slot_creator |-> SetAsFun({<<(AdvSlot), 0>>}),
        held_keys |-> [ d_598 \in Devices |-> {} ],
        latest |-> [ x_606 \in Devices \X Suites |-> 0 ],
        repl_time |-> [ x_615 \in 1 .. MaxKp |-> -1 ],
        consumed |-> {},
        supports |-> sup_660,
        retain |-> ret_660,
        groups |->
          [
            g_635 \in Groups |->
              [founded |-> FALSE,
                suite |-> classical,
                req |-> FALSE,
                leaves |-> {}]
          ],
        commits |-> {},
        n_commits |-> 0,
        welcomes |-> {},
        joins |-> {},
        attempts |-> {},
        member_leaves |-> [ g_651 \in Groups |-> {} ],
        member_seen |-> {}]

(*
  @type: ((Int) => Bool);
*)
advRepublish(src_1046) ==
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  rec ==
    [
      [
        [ s["kps"][src_1046] EXCEPT !["id"] = s["next_kp"] ] EXCEPT
          !["pub_by"] = 0
      ] EXCEPT
        !["pub_time"] = s["now"]
    ]
  IN
  s["next_kp"] <= MaxKp
    /\ src_1046 \in DOMAIN (s["kps"])
    /\ s'
      := [
        [
          s EXCEPT
            !["kps"] =
              LET (*
                @type: (() => (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }));
              *)
              __quint_var2 == s["kps"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var3 == DOMAIN __quint_var2
              IN
              [
                __quint_var4 \in {s["next_kp"]} \union __quint_var3 |->
                  IF __quint_var4 = s["next_kp"]
                  THEN rec
                  ELSE (__quint_var2)[__quint_var4]
              ]
        ] EXCEPT
          !["next_kp"] = s["next_kp"] + 1
      ]

(*
  @type: ((Int, Int) => Bool);
*)
memberApply(g_2153, i_2153) ==
  LET (*@type: (() => Bool); *) accept == s["kps"][i_2153]["proof_ok"] IN
  i_2153 \in DOMAIN (s["kps"])
    /\ ~(\E a_2111 \in s["member_seen"]:
      a_2111["g"] = g_2153 /\ a_2111["kp"] = i_2153)
    /\ s'
      := [
        [
          s EXCEPT
            !["member_leaves"] =
              IF accept
              THEN LET (*
                @type: (() => (Int -> Set(Int)));
              *)
              __quint_var5 == s["member_leaves"]
              IN
              [
                (__quint_var5) EXCEPT
                  ![g_2153] =
                    LET (*
                      @type: ((Set(Int)) => Set(Int));
                    *)
                    __QUINT_LAMBDA2(ls_2125) == ls_2125 \union {i_2153}
                    IN
                    __QUINT_LAMBDA2((__quint_var5)[g_2153])
              ]
              ELSE s["member_leaves"]
        ] EXCEPT
          !["member_seen"] =
            s["member_seen"]
              \union {[g |-> g_2153, kp |-> i_2153, time |-> s["now"]]}
      ]

(*
  @type: ((Int, Bool, Bool) => Bool);
*)
signOut(d_1245, wipe_1245, del_1245) ==
  LET (*
    @type: (() => Set(Int));
  *)
  mine == { x_1154 \in Devices: x_1154 = d_1245 }
  IN
  LET (*
    @type: (() => Set(<<Int, Int>>));
  *)
  active == { x_1168 \in mine \X Suites: s["latest"][x_1168] /= 0 }
  IN
  LET (*
    @type: (() => Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int }));
  *)
  requests ==
    {
      ([issuer |-> d_1245,
        slot |-> s["primary"][x_1192[1]],
        slot_suite |-> x_1192[2],
        time |-> s["now"]]):
        x_1192 \in active
    }
  IN
  s["up"][d_1245]
    /\ s["signed_in"][d_1245]
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["signed_in"] = [ s["signed_in"] EXCEPT ![d_1245] = FALSE ]
          ] EXCEPT
            !["held_keys"] =
              IF wipe_1245
              THEN [ s["held_keys"] EXCEPT ![d_1245] = {} ]
              ELSE s["held_keys"]
        ] EXCEPT
          !["dels"] = IF del_1245 THEN s["dels"] \union requests ELSE s["dels"]
      ]

(*
  @type: ((Int, Int, Int, Bool, Bool, Bool, Bool, Int, Str, Int) => Bool);
*)
advPublish(slot_989, slotSuite_989, suite_989, lr_989, adv_989, proofOk_989, authorOk_989,
span_989, when_989, age_989) ==
  LET (*
    @type: (() => Int);
  *)
  nb ==
    IF when_989 = "future"
    THEN s["now"] + 1
    ELSE IF when_989 = "edge"
    THEN s["now"] - span_989
    ELSE IF when_989 = "expired" THEN (s["now"] - span_989) - 1 ELSE s["now"]
  IN
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  rec ==
    [id |-> s["next_kp"],
      key |-> s["next_kp"],
      dev |-> 0,
      pub_by |-> 0,
      slot |-> slot_989,
      slot_suite |-> slotSuite_989,
      suite |-> suite_989,
      lr |-> lr_989,
      nb |-> nb,
      na |-> nb + span_989,
      pub_time |-> s["now"] - age_989,
      adv |-> adv_989,
      proof_ok |-> proofOk_989,
      author_ok |-> authorOk_989,
      boot |-> 0]
  IN
  s["next_kp"] <= MaxKp
    /\ slot_989 \in DOMAIN (s["slot_creator"])
    /\ s'
      := [
        [
          s EXCEPT
            !["kps"] =
              LET (*
                @type: (() => (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }));
              *)
              __quint_var6 == s["kps"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {s["next_kp"]} \union __quint_var7 |->
                  IF __quint_var8 = s["next_kp"]
                  THEN rec
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["next_kp"] = s["next_kp"] + 1
      ]

(*
  @type: ((Int, Int, Bool, Int) => Bool);
*)
publish(d_856, suite_856, lr_856, span_856) ==
  LET (*@type: (() => Bool); *) fresh == s["primary"][d_856] = 0 IN
  LET (*
    @type: (() => Int);
  *)
  slot == IF fresh THEN s["next_slot"] ELSE s["primary"][d_856]
  IN
  LET (*@type: (() => Int); *) old == s["latest"][<<d_856, suite_856>>] IN
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  rec ==
    honestKp(s["next_kp"], d_856, (slot), suite_856, lr_856, span_856, s["now"],
    s["supports"][d_856], s["boots"][d_856])
  IN
  s["up"][d_856]
    /\ s["signed_in"][d_856]
    /\ s["next_kp"] <= MaxKp
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      s EXCEPT
                        !["kps"] =
                          LET (*
                            @type: (() => (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }));
                          *)
                          __quint_var9 == s["kps"]
                          IN
                          LET (*
                            @type: (() => Set(Int));
                          *)
                          __quint_var10 == DOMAIN __quint_var9
                          IN
                          [
                            __quint_var11 \in
                              {s["next_kp"]} \union __quint_var10 |->
                              IF __quint_var11 = s["next_kp"]
                              THEN rec
                              ELSE (__quint_var9)[__quint_var11]
                          ]
                    ] EXCEPT
                      !["next_kp"] = s["next_kp"] + 1
                  ] EXCEPT
                    !["primary"] = [ s["primary"] EXCEPT ![d_856] = slot ]
                ] EXCEPT
                  !["next_slot"] =
                    IF fresh THEN s["next_slot"] + 1 ELSE s["next_slot"]
              ] EXCEPT
                !["slot_creator"] =
                  IF fresh
                  THEN LET (*
                    @type: (() => (Int -> Int));
                  *)
                  __quint_var12 == s["slot_creator"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var13 == DOMAIN __quint_var12
                  IN
                  [
                    __quint_var14 \in {(slot)} \union __quint_var13 |->
                      IF __quint_var14 = slot
                      THEN d_856
                      ELSE (__quint_var12)[__quint_var14]
                  ]
                  ELSE s["slot_creator"]
            ] EXCEPT
              !["held_keys"] =
                LET (*
                  @type: (() => (Int -> Set(Int)));
                *)
                __quint_var15 == s["held_keys"]
                IN
                [
                  (__quint_var15) EXCEPT
                    ![d_856] =
                      LET (*
                        @type: ((Set(Int)) => Set(Int));
                      *)
                      __QUINT_LAMBDA3(ks_811) == ks_811 \union {s["next_kp"]}
                      IN
                      __QUINT_LAMBDA3((__quint_var15)[d_856])
                ]
          ] EXCEPT
            !["latest"] =
              [ s["latest"] EXCEPT ![<<d_856, suite_856>>] = s["next_kp"] ]
        ] EXCEPT
          !["repl_time"] =
            IF old /= 0
            THEN [ s["repl_time"] EXCEPT ![old] = s["now"] ]
            ELSE s["repl_time"]
      ]

(*
  @type: ((Int, { g: Int, kp: Int }, Bool, Bool) => Bool);
*)
processWelcome(d_2075, w_2075, garbled_2075, rotate_2075) ==
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  k == s["kps"][w_2075["kp"]]
  IN
  LET (*
    @type: (() => Bool);
  *)
  hadKey == (k)["key"] \in s["held_keys"][d_2075]
  IN
  LET (*
    @type: (() => Bool);
  *)
  already ==
    \E j_1757 \in s["joins"]:
      j_1757["dev"] = d_2075 /\ j_1757["g"] = w_2075["g"]
  IN
  LET (*
    @type: (() => Bool);
  *)
  ok == ((s["signed_in"][d_2075] /\ ~garbled_2075) /\ hadKey) /\ ~already
  IN
  LET (*@type: (() => Bool); *) dropKey == ok /\ ~((k)["lr"]) IN
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  own == s["kps"][(k)["key"]]
  IN
  LET (*
    @type: (() => Int);
  *)
  old == s["latest"][<<d_2075, (own)["slot_suite"]>>]
  IN
  LET (*
    @type: (() => Bool);
  *)
  doRotate == (ok /\ rotate_2075) /\ s["next_kp"] <= MaxKp
  IN
  LET (*
    @type: (() => { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int });
  *)
  rec ==
    honestKp(s["next_kp"], d_2075, s["primary"][d_2075], (own)["slot_suite"], (own)[
      "lr"
    ], (PublishTarget), s["now"], s["supports"][d_2075], s["boots"][d_2075])
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  kept ==
    IF dropKey
    THEN s["held_keys"][d_2075] \ {(k)["key"]}
    ELSE s["held_keys"][d_2075]
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  keysAfter == IF doRotate THEN kept \union {s["next_kp"]} ELSE kept
  IN
  LET (*
    @type: (() => Int);
  *)
  curAfter == IF doRotate THEN s["next_kp"] ELSE old
  IN
  s["up"][d_2075]
    /\ w_2075 \in s["welcomes"]
    /\ (k)["dev"] = d_2075
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      s EXCEPT
                        !["held_keys"] =
                          [ s["held_keys"] EXCEPT ![d_2075] = keysAfter ]
                    ] EXCEPT
                      !["kps"] =
                        IF doRotate
                        THEN LET (*
                          @type: (() => (Int -> { adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }));
                        *)
                        __quint_var16 == s["kps"]
                        IN
                        LET (*
                          @type: (() => Set(Int));
                        *)
                        __quint_var17 == DOMAIN __quint_var16
                        IN
                        [
                          __quint_var18 \in {s["next_kp"]} \union __quint_var17 |->
                            IF __quint_var18 = s["next_kp"]
                            THEN rec
                            ELSE (__quint_var16)[__quint_var18]
                        ]
                        ELSE s["kps"]
                  ] EXCEPT
                    !["next_kp"] =
                      IF doRotate THEN s["next_kp"] + 1 ELSE s["next_kp"]
                ] EXCEPT
                  !["latest"] =
                    [
                      s["latest"] EXCEPT
                        ![<<d_2075, (own)["slot_suite"]>>] = curAfter
                    ]
              ] EXCEPT
                !["repl_time"] =
                  IF doRotate /\ old /= 0
                  THEN [ s["repl_time"] EXCEPT ![old] = s["now"] ]
                  ELSE s["repl_time"]
            ] EXCEPT
              !["consumed"] =
                IF ok THEN s["consumed"] \union {(k)["key"]} ELSE s["consumed"]
          ] EXCEPT
            !["joins"] =
              IF ok
              THEN s["joins"]
                \union {[dev |-> d_2075,
                  kp |-> w_2075["kp"],
                  key |-> (k)["key"],
                  g |-> w_2075["g"],
                  time |-> s["now"],
                  signed_in |-> s["signed_in"][d_2075]]}
              ELSE s["joins"]
        ] EXCEPT
          !["attempts"] =
            IF ok
            THEN s["attempts"]
            ELSE s["attempts"]
              \union {[dev |-> d_2075,
                kp |-> w_2075["kp"],
                key |-> (k)["key"],
                g |-> w_2075["g"],
                time |-> s["now"],
                garbled |-> garbled_2075,
                signed_in |-> s["signed_in"][d_2075],
                had_key |-> hadKey,
                has_key |-> (k)["key"] \in keysAfter,
                cur_before |-> old,
                cur_after |-> curAfter]}
      ]

(*
  @type: (({ adv: Bool, author_ok: Bool, boot: Int, dev: Int, id: Int, key: Int, lr: Bool, na: Int, nb: Int, proof_ok: Bool, pub_by: Int, pub_time: Int, slot: Int, slot_suite: Int, suite: Int }, Int, Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int })) => Bool);
*)
candidateValid(k_410, t_410, held_410) ==
  ((k_410["proof_ok"] /\ k_410["author_ok"]) /\ lifetimeValid(k_410, t_410))
    /\ ~(\E dl_406 \in held_410: deletionCovers(dl_406, k_410))

(*
  @type: ((Int) => Bool);
*)
restart(d_1359) ==
  ~(s["up"][d_1359])
    /\ s'
      := [
        [
          [ s EXCEPT !["up"] = [ s["up"] EXCEPT ![d_1359] = TRUE ] ] EXCEPT
            !["boots"] =
              LET (*
                @type: (() => (Int -> Int));
              *)
              __quint_var0 == s["boots"]
              IN
              [
                (__quint_var0) EXCEPT
                  ![d_1359] =
                    LET (*
                      @type: ((Int) => Int);
                    *)
                    __QUINT_LAMBDA0(b_1326) == b_1326 + 1
                    IN
                    __QUINT_LAMBDA0((__quint_var0)[d_1359])
              ]
        ] EXCEPT
          !["held_keys"] =
            LET (*
              @type: (() => (Int -> Set(Int)));
            *)
            __quint_var1 == s["held_keys"]
            IN
            [
              (__quint_var1) EXCEPT
                ![d_1359] =
                  LET (*
                    @type: ((Set(Int)) => Set(Int));
                  *)
                  __QUINT_LAMBDA1(ks_1350) ==
                    retained(ks_1350, s["kps"], s["repl_time"], s["retain"][
                      d_1359
                    ], s["now"])
                  IN
                  __QUINT_LAMBDA1((__quint_var1)[d_1359])
            ]
      ]

(*
  @type: ((Int) => Bool);
*)
tick(dt_1414) ==
  s'
      := [
        [ s EXCEPT !["now"] = s["now"] + dt_1414 ] EXCEPT
          !["held_keys"] =
            [
              d_1406 \in Devices |->
                IF s["up"][d_1406]
                THEN retained(s["held_keys"][d_1406], s["kps"], s["repl_time"], s[
                  "retain"
                ][
                  d_1406
                ], (s["now"] + dt_1414))
                ELSE s["held_keys"][d_1406]
            ]
      ]

(*
  @type: (() => Bool);
*)
stepRequestDelete ==
  \E d \in Devices: \E suite \in Suites: requestDelete(d, suite)

(*
  @type: (() => Bool);
*)
stepAdvDelete ==
  \E slot \in DOMAIN (s["slot_creator"]):
    \E suite \in Suites:
      \E ahead \in { TRUE, FALSE }: advDelete(slot, suite, ahead)

(*
  @type: (() => Bool);
*)
stepCapChange == \E d \in Devices: capChange(d)

(*
  @type: (() => Bool);
*)
stepCrash == \E d \in Devices: crash(d)

(*
  @type: (() => Bool);
*)
init ==
  \E ret \in [(Devices) -> (RetainChoices)]:
    \E sup \in [(Devices) -> { TRUE, FALSE }]: initWith(ret, sup)

(*
  @type: (() => Bool);
*)
stepAdvRepublish == \E src \in DOMAIN (s["kps"]): advRepublish(src)

(*
  @type: (() => Bool);
*)
stepMemberApply ==
  \E g \in Groups: \E i \in DOMAIN (s["kps"]): memberApply(g, i)

(*
  @type: (() => Bool);
*)
stepAdvPublish ==
  \E slot \in DOMAIN (s["slot_creator"]):
    \E slotSuite \in Suites:
      \E suite \in Suites:
        \E lr \in { TRUE, FALSE }:
          \E adv \in { TRUE, FALSE }:
            \E proofOk \in { TRUE, FALSE }:
              \E authorOk \in { TRUE, FALSE }:
                \E span \in AdvRanges:
                  \E when \in { "now", "future", "edge", "expired" }:
                    \E age \in { 0, 2592000, 2592001 }:
                      advPublish(slot, slotSuite, suite, lr, adv, proofOk, authorOk,
                      span, when, age)

(*
  @type: (() => Bool);
*)
stepSignOut ==
  \E d \in Devices:
    \E wipe \in { TRUE, FALSE }:
      \E del \in { TRUE, FALSE }: signOut(d, wipe, del)

(*
  @type: (() => Bool);
*)
stepPublish ==
  \E d \in Devices:
    \E suite \in Suites:
      \E lr \in { TRUE, FALSE }:
        \E span \in HonestRanges: publish(d, suite, lr, span)

(*
  @type: (() => Bool);
*)
stepProcessWelcome ==
  \E d \in Devices:
    \E w \in s["welcomes"]:
      \E garbled \in { TRUE, FALSE }:
        \E rotate \in { TRUE, FALSE }: processWelcome(d, w, garbled, rotate)

(*
  @type: (() => Bool);
*)
stepRestart == \E d \in Devices: restart(d)

(*
  @type: (() => Bool);
*)
stepTick == \E dt \in Ticks: tick(dt)

(*
  @type: ((Int, Set(Int), Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int }), Int, Bool, Bool, Bool) => Bool);
*)
selectAdd(g_1711, fetchedIds_1711, held_1711, fSuite_1711, fReq_1711, full_1711,
fallback_1711) ==
  LET (*
    @type: (() => { founded: Bool, leaves: Set(Int), req: Bool, suite: Int });
  *)
  grp == s["groups"][g_1711]
  IN
  LET (*
    @type: (() => Int);
  *)
  suite == IF (grp)["founded"] THEN (grp)["suite"] ELSE fSuite_1711
  IN
  LET (*
    @type: (() => Bool);
  *)
  req == IF (grp)["founded"] THEN (grp)["req"] ELSE fReq_1711
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  current ==
    {
      i_1475 \in fetchedIds_1711:
        ~(\E j_1472 \in fetchedIds_1711:
          supersedes(s["kps"][j_1472], s["kps"][i_1475]))
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  valid ==
    {
      i_1490 \in current:
        candidateValid(s["kps"][i_1490], s["now"], held_1711)
    }
  IN
  LET (*@type: (() => Set(Int)); *) rejected == current \ valid IN
  LET (*
    @type: (() => Set(Int));
  *)
  usable == { i_1507 \in valid: compatible(s["kps"][i_1507], (suite), (req)) }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  freshOnes == { i_1521 \in usable: isFresh(s["kps"][i_1521], s["now"]) }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  top ==
    {
      i_1544 \in freshOnes:
        Cardinality({
          j_1539 \in freshOnes:
            outranks(s["kps"][j_1539], s["kps"][i_1544])
        })
          < SelectLimit
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  bestFresh ==
    {
      i_1565 \in freshOnes:
        ~(\E j_1562 \in freshOnes: outranks(s["kps"][j_1562], s["kps"][i_1565]))
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  bestAny ==
    {
      i_1586 \in usable:
        ~(\E j_1583 \in usable: outranks(s["kps"][j_1583], s["kps"][i_1586]))
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  selected ==
    IF freshOnes /= {}
    THEN IF full_1711 THEN top ELSE bestFresh
    ELSE IF fallback_1711 THEN bestAny ELSE {}
  IN
  LET (*
    @type: (() => { dels: Set({ issuer: Int, slot: Int, slot_suite: Int, time: Int }), fetched: Set(Int), founding: Bool, g: Int, rejected: Set(Int), req: Bool, selected: Set(Int), suite: Int, time: Int });
  *)
  rec ==
    [g |-> g_1711,
      time |-> s["now"],
      founding |-> ~((grp)["founded"]),
      suite |-> suite,
      req |-> req,
      fetched |-> fetchedIds_1711,
      dels |-> held_1711,
      rejected |-> rejected,
      selected |-> selected]
  IN
  s["n_commits"] < MaxCommits
    /\ fetchedIds_1711 \subseteq DOMAIN (s["kps"])
    /\ held_1711 \subseteq s["dels"]
    /\ s'
      := [
        [
          [
            [
              s EXCEPT
                !["groups"] =
                  [
                    s["groups"] EXCEPT
                      ![g_1711] =
                        [founded |-> TRUE,
                          suite |-> suite,
                          req |-> req,
                          leaves |-> (grp)["leaves"] \union selected]
                  ]
            ] EXCEPT
              !["commits"] = s["commits"] \union {(rec)}
          ] EXCEPT
            !["n_commits"] = s["n_commits"] + 1
        ] EXCEPT
          !["welcomes"] =
            s["welcomes"]
              \union { ([kp |-> i_1687, g |-> g_1711]): i_1687 \in selected }
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
stepSelect ==
  \E g \in Groups:
    \E fetchedIds \in SUBSET (DOMAIN (s["kps"])):
      \E held \in SUBSET (s["dels"]):
        \E fSuite \in Suites:
          \E fReq \in { TRUE, FALSE }:
            \E full \in { TRUE, FALSE }:
              \E fallback \in { TRUE, FALSE }:
                selectAdd(g, fetchedIds, held, fSuite, fReq, full, fallback)

(*
  @type: (() => Bool);
*)
step ==
  stepPublish
    \/ stepAdvPublish
    \/ stepAdvRepublish
    \/ stepRequestDelete
    \/ stepAdvDelete
    \/ stepSignOut
    \/ stepCapChange
    \/ stepCrash
    \/ stepRestart
    \/ stepTick
    \/ stepSelect
    \/ stepProcessWelcome
    \/ stepMemberApply

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
