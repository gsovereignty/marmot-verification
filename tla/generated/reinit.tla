-------------------------------- MODULE reinit --------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Int);
*)
Classical == 1

(*
  @type: (() => Int);
*)
PQ == 32

(*
  @type: (() => Int);
*)
MaxOfferLifetime == 7261200

(*
  @type: (((Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), Bool, Int) => Set(Int));
*)
selectableOffers(offers_127, creator_127, newSuite_127) ==
  {
    oid_125 \in DOMAIN offers_127:
      LET (*
        @type: (() => { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool });
      *)
      o == offers_127[oid_125]
      IN
      IF creator_127
      THEN (o)["staged"]
      ELSE ((o)["ciphersuite"] = newSuite_127 /\ (o)["leaf_binding_ok"])
        /\ (o)["new_extensions_ok"]
  }

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }) => Str);
*)
reinitWelcomeDecision(st_292, w_292) ==
  IF w_292["epoch"] /= 1
  THEN "invalid_encoding"
  ELSE IF w_292["digest"] \in st_292["accepted_welcomes"]
  THEN "duplicate"
  ELSE IF st_292["old_status"] = "Recovering"
  THEN "deferred"
  ELSE IF st_292["old_status"] = "Stable"
  THEN IF w_292["predecessor_in_horizon"]
  THEN "deferred"
  ELSE "ReInitPredecessorMismatch"
  ELSE IF st_292["old_status"] = "Disbanded"
    \/ st_292["old_status"] = "Unrecoverable"
  THEN "ReInitPredecessorMismatch"
  ELSE IF ~(st_292["psk_present"])
  THEN "authorization_failed"
  ELSE IF ~(w_292["binding_ok"])
  THEN "ReInitPredecessorMismatch"
  ELSE "installed"

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) => Str);
*)
welcomeDecision(st_353, w_353) ==
  LET (*
    @type: (() => Bool);
  *)
  namesTransition ==
    w_353["group_id_matches_new"]
      \/ (w_353["has_0x8010"] /\ w_353["names_old_group"])
  IN
  IF w_353["trusted_handoff"]
  THEN "trusted_handoff"
  ELSE IF st_353["pending_settle"] /\ namesTransition
  THEN "deferred"
  ELSE IF (st_353["old_status"] = "Disbanded" /\ w_353["has_0x8010"])
    /\ w_353["names_old_group"]
  THEN "ReInitPredecessorMismatch"
  ELSE IF (st_353["old_status"] = "Reinitialized" /\ st_353["psk_present"])
    /\ namesTransition
  THEN "ReInitPredecessorMismatch"
  ELSE "ordinary_join"

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, Str, Int) => { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) });
*)
abandoned(st_378, why_378, at_378) ==
  [
    [
      [
        [ [ st_378 EXCEPT !["phase"] = 4 ] EXCEPT !["psk_present"] = FALSE ] EXCEPT
          !["offers"] = SetAsFun({})
      ] EXCEPT
        !["ended_at"] = at_378
    ] EXCEPT
      !["last_outcome"] = why_378
  ]

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, Str) => { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) });
*)
installed(st_409, why_409) ==
  [
    [
      [
        [
          [
            [
              [ st_409 EXCEPT !["phase"] = 3 ] EXCEPT
                !["gnew_installed"] = TRUE
            ] EXCEPT
              !["psk_present"] = FALSE
          ] EXCEPT
            !["offers"] = SetAsFun({})
        ] EXCEPT
          !["lineage"] = TRUE
      ] EXCEPT
        !["ended_at"] = st_409["now"]
    ] EXCEPT
      !["last_outcome"] = why_409
  ]

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) }, Int, Str, Str) => { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) });
*)
logged(before_489, after_489, wid_489, kind_489, outcome_489) ==
  [
    [
      [
        after_489 EXCEPT
          !["log"] =
            Append(before_489["log"], [wid |-> wid_489,
              kind |-> kind_489,
              outcome |-> outcome_489,
              phase_before |-> before_489["phase"],
              old_status_before |-> before_489["old_status"],
              psk_before |-> before_489["psk_present"],
              psk_after |-> after_489["psk_present"],
              offers_before |-> DOMAIN (before_489["offers"]),
              offers_after |-> DOMAIN (after_489["offers"]),
              lineage_before |-> before_489["lineage"],
              lineage_after |-> after_489["lineage"],
              accepted_before |-> before_489["accepted_welcomes"],
              accepted_after |-> after_489["accepted_welcomes"]])
      ] EXCEPT
        !["outcomes"] =
          LET (*
            @type: (() => (Int -> Str));
          *)
          __quint_var0 == before_489["outcomes"]
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var1 == DOMAIN __quint_var0
          IN
          [
            __quint_var2 \in {wid_489} \union __quint_var1 |->
              IF __quint_var2 = wid_489
              THEN outcome_489
              ELSE (__quint_var0)[__quint_var2]
          ]
    ] EXCEPT
      !["last_outcome"] = outcome_489
  ]

VARIABLE
  (*
    @type: { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) };
  *)
  s

(*
  @type: (() => Bool);
*)
dismissReinit == s["phase"] = 2 /\ s' := abandoned(s, "dismissed", s["now"])

(*
  @type: (() => Bool);
*)
init ==
  s
      = [phase |-> 0,
        new_suite |-> PQ,
        primary_creator |-> FALSE,
        pending_settle |-> FALSE,
        gnew_installed |-> FALSE,
        psk_present |-> FALSE,
        lineage |-> FALSE,
        reinit_settled_at |-> -1,
        now |-> 0,
        offer_not_after_present |-> FALSE,
        offer_not_after |-> 0,
        abandonment_deadline |-> 0,
        settled_offers |-> SetAsFun({}),
        ended_at |-> -1,
        old_status |-> "Stable",
        offers |-> SetAsFun({}),
        reinit_welcomes |-> SetAsFun({}),
        welcomes |-> SetAsFun({}),
        accepted_welcomes |-> {},
        welcome_install_count |-> 0,
        log |-> <<>>,
        last_outcome |-> "initialized",
        outcomes |-> SetAsFun({}),
        nextId |-> 1]

(*
  @type: (({ ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }) => Bool);
*)
addOffer(o_595) ==
  ~(o_595["id"] \in DOMAIN (s["offers"]))
    /\ s["phase"] < 2
    /\ s'
      := [
        [
          s EXCEPT
            !["offers"] =
              LET (*
                @type: (() => (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }));
              *)
              __quint_var3 == s["offers"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {o_595["id"]} \union __quint_var4 |->
                  IF __quint_var5 = o_595["id"]
                  THEN o_595
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF o_595["id"] >= s["nextId"] THEN o_595["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: ((Int) => Bool);
*)
tick(delta_645) ==
  delta_645 >= 0
    /\ s'
      := (IF s["phase"] = 2 /\ s["now"] + delta_645 >= s["abandonment_deadline"]
      THEN abandoned([ s EXCEPT !["now"] = s["now"] + delta_645 ], "abandoned", (s[
        "now"
      ]
        + delta_645))
      ELSE [ s EXCEPT !["now"] = s["now"] + delta_645 ])

(*
  @type: ((Bool) => Bool);
*)
observeReinit(asCreator_679) ==
  s["phase"] = 0
    /\ s["old_status"] = "Stable"
    /\ s'
      := [
        [
          [
            [
              [ s EXCEPT !["phase"] = 1 ] EXCEPT
                !["primary_creator"] = asCreator_679
            ] EXCEPT
              !["pending_settle"] = TRUE
          ] EXCEPT
            !["old_status"] = "Recovering"
        ] EXCEPT
          !["last_outcome"] = "reinit_candidate_admitted"
      ]

(*
  @type: (() => Bool);
*)
reinitLoses ==
  s["phase"] = 1
    /\ s'
      := [
        [
          [ [ s EXCEPT !["phase"] = 0 ] EXCEPT !["pending_settle"] = FALSE ] EXCEPT
            !["old_status"] = "Stable"
        ] EXCEPT
          !["last_outcome"] = "reinit_lost"
      ]

(*
  @type: (() => Bool);
*)
disbandOld ==
  s["phase"] = 0
    /\ s["old_status"] = "Stable"
    /\ s'
      := [
        [ s EXCEPT !["old_status"] = "Disbanded" ] EXCEPT
          !["last_outcome"] = "old_disbanded"
      ]

(*
  @type: (() => Bool);
*)
loseOldState ==
  s["phase"] = 0
    /\ s["old_status"] = "Stable"
    /\ s'
      := [
        [ s EXCEPT !["old_status"] = "Unrecoverable" ] EXCEPT
          !["last_outcome"] = "old_unrecoverable"
      ]

(*
  @type: (({ group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) => Bool);
*)
processWelcome(w_1057) ==
  LET (*@type: (() => Str); *) outcome == welcomeDecision(s, w_1057) IN
  ~(w_1057["id"] \in DOMAIN (s["reinit_welcomes"]))
    /\ (w_1057["id"] \in DOMAIN (s["welcomes"])
      => s["welcomes"][w_1057["id"]] = w_1057
        /\ s["outcomes"][w_1057["id"]] = "deferred")
    /\ s'
      := [
        [
          (logged(s, s, w_1057["id"], "non_reinit", (outcome))) EXCEPT
            !["welcomes"] =
              LET (*
                @type: (() => (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }));
              *)
              __quint_var6 == s["welcomes"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {w_1057["id"]} \union __quint_var7 |->
                  IF __quint_var8 = w_1057["id"]
                  THEN w_1057
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_1057["id"] >= s["nextId"]
            THEN w_1057["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (((Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), Bool, Int) => Int);
*)
offerNotAfterRule(offers_185, creator_185, newSuite_185) ==
  LET (*
    @type: (() => Set(Int));
  *)
  times ==
    {
      (offers_185[oid_148]["not_after"]):
        oid_148 \in selectableOffers(offers_185, creator_185, newSuite_185)
    }
  IN
  IF creator_185
  THEN (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_168, x_168) ==
    IF acc_168 = -1 \/ x_168 < acc_168 THEN x_168 ELSE acc_168
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (-1), (times)))
  ELSE (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA1(acc_181, x_181) == IF x_181 > acc_181 THEN x_181 ELSE acc_181
  IN
  ApaFoldSet(__QUINT_LAMBDA1, (-1), (times)))

(*
  @type: (() => Bool);
*)
creatorBuildGnew ==
  LET (*
    @type: (() => Set(Int));
  *)
  staged == selectableOffers(s["offers"], TRUE, s["new_suite"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  lapsed ==
    \E oid_1082 \in staged: s["now"] > s["offers"][oid_1082]["not_after"]
  IN
  s["phase"] = 2
    /\ s["primary_creator"]
    /\ s'
      := (IF lapsed
      THEN abandoned(s, "phase2_aborted_offer_lapsed", s["now"])
      ELSE installed(s, "gnew_built"))

(*
  @type: (({ binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }) => Bool);
*)
processReinitWelcome(w_971) ==
  LET (*@type: (() => Str); *) outcome == reinitWelcomeDecision(s, w_971) IN
  LET (*
    @type: (() => { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) });
  *)
  after ==
    IF outcome = "installed"
    THEN [
      [
        (installed(s, "gnew_installed")) EXCEPT
          !["accepted_welcomes"] =
            s["accepted_welcomes"] \union {w_971["digest"]}
      ] EXCEPT
        !["welcome_install_count"] = s["welcome_install_count"] + 1
    ]
    ELSE s
  IN
  ~(s["primary_creator"] /\ s["phase"] >= 1)
    /\ ~(w_971["id"] \in DOMAIN (s["welcomes"]))
    /\ (w_971["id"] \in DOMAIN (s["reinit_welcomes"])
      => s["reinit_welcomes"][w_971["id"]] = w_971
        /\ s["outcomes"][w_971["id"]] = "deferred")
    /\ s'
      := [
        [
          (logged(s, (after), w_971["id"], "reinit", (outcome))) EXCEPT
            !["reinit_welcomes"] =
              LET (*
                @type: (() => (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }));
              *)
              __quint_var9 == s["reinit_welcomes"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {w_971["id"]} \union __quint_var10 |->
                  IF __quint_var11 = w_971["id"]
                  THEN w_971
                  ELSE (__quint_var9)[__quint_var11]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_971["id"] >= s["nextId"] THEN w_971["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
randomOffer ==
  \E csDraw \in 0 .. 3:
    \E stagedDraw \in 0 .. 2:
      \E bindingDraw \in 0 .. 3:
        \E extDraw \in 0 .. 3:
          \E na \in { 50, 100, 150, 200 }:
            s["nextId"] < 300
              /\ addOffer([id |-> s["nextId"],
                ciphersuite |-> IF csDraw = 0 THEN Classical ELSE PQ,
                staged |-> stagedDraw > 0,
                leaf_binding_ok |-> bindingDraw > 0,
                new_extensions_ok |-> extDraw > 0,
                not_after |-> na])

(*
  @type: (((Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), Bool, Int, Int) => Int);
*)
abandonmentDeadlineRule(offers_224, creator_224, newSuite_224, settledAt_224) ==
  LET (*@type: (() => Int); *) bound == settledAt_224 + MaxOfferLifetime IN
  LET (*
    @type: (() => Int);
  *)
  na == offerNotAfterRule(offers_224, creator_224, newSuite_224)
  IN
  IF Cardinality((selectableOffers(offers_224, creator_224, newSuite_224))) = 0
  THEN bound
  ELSE IF na < bound THEN na ELSE bound

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
settleReinit ==
  LET (*
    @type: (() => Bool);
  *)
  present ==
    Cardinality((selectableOffers(s["offers"], s["primary_creator"], s[
      "new_suite"
    ])))
      > 0
  IN
  LET (*
    @type: (() => Int);
  *)
  deadline ==
    abandonmentDeadlineRule(s["offers"], s["primary_creator"], s["new_suite"], s[
      "now"
    ])
  IN
  LET (*
    @type: (() => { abandonment_deadline: Int, accepted_welcomes: Set(Int), ended_at: Int, gnew_installed: Bool, last_outcome: Str, lineage: Bool, log: Seq({ accepted_after: Set(Int), accepted_before: Set(Int), kind: Str, lineage_after: Bool, lineage_before: Bool, offers_after: Set(Int), offers_before: Set(Int), old_status_before: Str, outcome: Str, phase_before: Int, psk_after: Bool, psk_before: Bool, wid: Int }), new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), old_status: Str, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_settled_at: Int, reinit_welcomes: (Int -> { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool }), settled_offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), welcome_install_count: Int, welcomes: (Int -> { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool }) });
  *)
  settled ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      [ s EXCEPT !["phase"] = 2 ] EXCEPT
                        !["old_status"] = "Reinitialized"
                    ] EXCEPT
                      !["pending_settle"] = FALSE
                  ] EXCEPT
                    !["psk_present"] = TRUE
                ] EXCEPT
                  !["reinit_settled_at"] = s["now"]
              ] EXCEPT
                !["settled_offers"] = s["offers"]
            ] EXCEPT
              !["offer_not_after_present"] = present
          ] EXCEPT
            !["offer_not_after"] =
              IF present
              THEN offerNotAfterRule(s["offers"], s["primary_creator"], s[
                "new_suite"
              ])
              ELSE 0
        ] EXCEPT
          !["abandonment_deadline"] = deadline
      ] EXCEPT
        !["last_outcome"] = "reinit_settled"
    ]
  IN
  s["phase"] = 1
    /\ s'
      := (IF s["now"] >= deadline
      THEN abandoned((settled), "abandoned", s["now"])
      ELSE settled)

(*
  @type: (() => Bool);
*)
step ==
  \E delta \in { 1, 50, 100 }:
    \E asCreator \in { TRUE, FALSE }:
      \E back \in { 1, 2, 3 }:
        \E fresh \in { TRUE, FALSE }:
          \E digest \in { 7, 8 }:
            \E epochDraw \in 0 .. 5:
              \E inHorizon \in { TRUE, FALSE }:
                \E bindingDraw \in 0 .. 3:
                  \E has8010 \in { TRUE, FALSE }:
                    \E namesOld \in { TRUE, FALSE }:
                      \E newMatch \in { TRUE, FALSE }:
                        \E trustedDraw \in 0 .. 5:
                          LET (*
                            @type: (() => Int);
                          *)
                          wid ==
                            IF fresh THEN s["nextId"] ELSE s["nextId"] - back
                          IN
                          LET (*
                            @type: (() => { binding_ok: Bool, digest: Int, epoch: Int, id: Int, predecessor_in_horizon: Bool });
                          *)
                          rw ==
                            IF wid \in DOMAIN (s["reinit_welcomes"])
                            THEN s["reinit_welcomes"][(wid)]
                            ELSE [id |-> wid,
                              digest |-> digest,
                              epoch |-> IF epochDraw = 0 THEN 2 ELSE 1,
                              predecessor_in_horizon |-> inHorizon,
                              binding_ok |-> bindingDraw > 0]
                          IN
                          LET (*
                            @type: (() => { group_id_matches_new: Bool, has_0x8010: Bool, id: Int, names_old_group: Bool, trusted_handoff: Bool });
                          *)
                          nw ==
                            IF wid \in DOMAIN (s["welcomes"])
                            THEN s["welcomes"][(wid)]
                            ELSE [id |-> wid,
                              has_0x8010 |-> has8010,
                              names_old_group |-> namesOld,
                              group_id_matches_new |-> newMatch,
                              trusted_handoff |-> trustedDraw = 0]
                          IN
                          randomOffer
                            \/ tick(delta)
                            \/ observeReinit(asCreator)
                            \/ reinitLoses
                            \/ settleReinit
                            \/ disbandOld
                            \/ loseOldState
                            \/ (s["nextId"] < 300
                              /\ wid >= 1
                              /\ ~(wid \in DOMAIN (s["offers"]))
                              /\ processReinitWelcome((rw)))
                            \/ (s["nextId"] < 300
                              /\ wid >= 1
                              /\ ~(wid \in DOMAIN (s["offers"]))
                              /\ processWelcome((nw)))
                            \/ creatorBuildGnew
                            \/ dismissReinit

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
