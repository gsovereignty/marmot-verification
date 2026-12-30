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
  @type: ((Int, Str, Bool, Bool, Bool, { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Str);
*)
welcomeDecision(phase_302, oldStatus_302, pendingSettle_302, infoPresent_302, pskPresent_302,
w_302) ==
  IF w_302["non_reinit"]
  THEN IF w_302["trusted_handoff"]
  THEN "trusted_handoff"
  ELSE IF w_302["epoch"] < 1
  THEN "ordinary_join"
  ELSE IF pendingSettle_302
  THEN "deferred_non_reinit"
  ELSE IF (oldStatus_302 = "Disbanded" /\ w_302["has_0x8010"])
    /\ w_302["old_group_matches_disbanded"]
  THEN "ReInitPredecessorMismatch"
  ELSE IF ((oldStatus_302 = "Reinitialized" /\ infoPresent_302)
      /\ pskPresent_302)
    /\ (w_302["group_id_matches_new"]
      \/ (w_302["has_0x8010"] /\ w_302["old_group_matches_disbanded"]))
  THEN "ReInitPredecessorMismatch"
  ELSE "ordinary_join"
  ELSE IF phase_302 = 2 \/ phase_302 = 1
  THEN "reinit_welcome_candidate"
  ELSE "reinit_welcome_unexpected"

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }) => Set(Int));
*)
selectableOffers(st_122) ==
  {
    oid_120 \in DOMAIN (st_122["offers"]):
      LET (*
        @type: (() => { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool });
      *)
      o == st_122["offers"][oid_120]
      IN
      IF st_122["primary_creator"]
      THEN (o)["staged"]
      ELSE ((o)["ciphersuite"] = st_122["new_suite"] /\ (o)["leaf_binding_ok"])
        /\ (o)["new_extensions_ok"]
  }

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }, { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Bool);
*)
welcomeValidForInstall(st_351, w_351) ==
  ((~(w_351["non_reinit"]) /\ st_351["phase"] = 2) /\ st_351["old_terminal"])
    /\ st_351["reinit_info_present"]

VARIABLE
  (*
    @type: { abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) };
  *)
  s

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }) => Bool);
*)
reinitActive(st_80) == st_80["reinit_info_present"] /\ st_80["psk_present"]

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }, { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Str);
*)
welcomeDispositionRule(st_326, w_326) ==
  welcomeDecision(st_326["phase"], st_326["old_status"], st_326[
    "pending_settle"
  ], st_326["reinit_info_present"], st_326["psk_present"], w_326)

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }) => Bool);
*)
offerNotAfterPresentRule(st_132) == Cardinality((selectableOffers(st_132))) > 0

(*
  @type: (() => Bool);
*)
init ==
  s
      = [phase |-> 0,
        old_suite |-> Classical,
        new_suite |-> PQ,
        device_group |-> FALSE,
        primary_creator |-> TRUE,
        pending_settle |-> FALSE,
        old_terminal |-> FALSE,
        reinit_info_present |-> FALSE,
        gnew_installed |-> FALSE,
        psk_present |-> FALSE,
        offers_erased |-> FALSE,
        reinit_settled_at |-> 0,
        now |-> 0,
        offer_not_after_present |-> FALSE,
        offer_not_after |-> 0,
        abandonment_deadline |-> 0,
        old_status |-> "Stable",
        offers |-> SetAsFun({}),
        welcomes |-> SetAsFun({}),
        welcomeContexts |-> SetAsFun({}),
        accepted_welcomes |-> {},
        welcome_install_count |-> 0,
        last_outcome |-> "initialized",
        outcomes |-> SetAsFun({}),
        nextId |-> 1]

(*
  @type: (({ ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }) => Bool);
*)
addOffer(o_457) ==
  ~(o_457["id"] \in DOMAIN (s["offers"]))
    /\ s["phase"] < 2
    /\ s'
      := [
        [
          s EXCEPT
            !["offers"] =
              LET (*
                @type: (() => (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }));
              *)
              __quint_var0 == s["offers"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {o_457["id"]} \union __quint_var1 |->
                  IF __quint_var2 = o_457["id"]
                  THEN o_457
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF o_457["id"] >= s["nextId"] THEN o_457["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: ((Int) => Bool);
*)
tick(delta_476) ==
  delta_476 >= 0 /\ s' := [ s EXCEPT !["now"] = s["now"] + delta_476 ]

(*
  @type: (() => Bool);
*)
initiate ==
  s["phase"] = 0
    /\ ~(s["device_group"])
    /\ s["primary_creator"]
    /\ s["new_suite"] /= s["old_suite"]
    /\ ~(s["gnew_installed"])
    /\ s'
      := [
        [ [ s EXCEPT !["phase"] = 1 ] EXCEPT !["psk_present"] = TRUE ] EXCEPT
          !["last_outcome"] = "gate_prepared"
      ]

(*
  @type: (() => Bool);
*)
rejectDeviceGroup ==
  (s["phase"] = 0 /\ s["device_group"])
    /\ s' := [ s EXCEPT !["last_outcome"] = "rejected_device_group" ]

(*
  @type: (() => Bool);
*)
rejectDowngrade ==
  (((s["phase"] = 0 /\ ~(s["device_group"])) /\ s["old_suite"] = PQ)
      /\ s["new_suite"] = Classical)
    /\ s' := [ s EXCEPT !["last_outcome"] = "rejected_downgrade" ]

(*
  @type: ((Str) => Bool);
*)
setOldStatus(status_663) ==
  (((status_663 = "Stable" \/ status_663 = "Disbanded")
        \/ status_663 = "Reinitialized")
      \/ status_663 = "Unrecoverable")
    /\ s' := [ s EXCEPT !["old_status"] = status_663 ]

(*
  @type: (() => Bool);
*)
abandonIfDue ==
  ((s["phase"] = 2 /\ s["reinit_info_present"]) /\ ~(s["gnew_installed"]))
    /\ s["now"] >= s["abandonment_deadline"]
    /\ s'
      := [
        [
          [
            [
              [ [ s EXCEPT !["phase"] = 4 ] EXCEPT !["psk_present"] = FALSE ] EXCEPT
                !["reinit_info_present"] = FALSE
            ] EXCEPT
              !["offers_erased"] = TRUE
          ] EXCEPT
            !["offers"] = SetAsFun({})
        ] EXCEPT
          !["last_outcome"] = "abandoned"
      ]

(*
  @type: (() => Bool);
*)
dismissReinit ==
  ((s["phase"] = 2 /\ s["reinit_info_present"]) /\ ~(s["gnew_installed"]))
    /\ s'
      := [
        [
          [
            [
              [ [ s EXCEPT !["phase"] = 4 ] EXCEPT !["psk_present"] = FALSE ] EXCEPT
                !["reinit_info_present"] = FALSE
            ] EXCEPT
              !["offers_erased"] = TRUE
          ] EXCEPT
            !["offers"] = SetAsFun({})
        ] EXCEPT
          !["last_outcome"] = "dismissed"
      ]

(*
  @type: (({ epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Bool);
*)
acceptReinitWelcome(w_832) ==
  LET (*
    @type: (() => Bool);
  *)
  already == w_832["id"] \in s["accepted_welcomes"]
  IN
  welcomeValidForInstall(s, w_832)
    /\ w_832["id"] >= 0
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["accepted_welcomes"] =
                IF already
                THEN s["accepted_welcomes"]
                ELSE s["accepted_welcomes"] \union {w_832["id"]}
          ] EXCEPT
            !["welcome_install_count"] =
              IF already
              THEN s["welcome_install_count"]
              ELSE s["welcome_install_count"] + 1
        ] EXCEPT
          !["last_outcome"] =
            IF already
            THEN "duplicate_welcome_ignored"
            ELSE "reinit_welcome_installed"
      ]

(*
  @type: (({ epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Bool);
*)
installGnew(w_909) ==
  LET (*@type: (() => Bool); *) valid == welcomeValidForInstall(s, w_909) IN
  LET (*
    @type: (() => Bool);
  *)
  already == w_909["id"] \in s["accepted_welcomes"]
  IN
  valid
    /\ ~already
    /\ ((s["phase"] = 2 /\ s["old_terminal"]) /\ s["reinit_info_present"])
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [ s EXCEPT !["phase"] = 3 ] EXCEPT
                        !["gnew_installed"] = TRUE
                    ] EXCEPT
                      !["psk_present"] = FALSE
                  ] EXCEPT
                    !["reinit_info_present"] = FALSE
                ] EXCEPT
                  !["offers_erased"] = TRUE
              ] EXCEPT
                !["offers"] = SetAsFun({})
            ] EXCEPT
              !["accepted_welcomes"] =
                s["accepted_welcomes"] \union {w_909["id"]}
          ] EXCEPT
            !["welcome_install_count"] = s["welcome_install_count"] + 1
        ] EXCEPT
          !["last_outcome"] = "gnew_installed"
      ]

(*
  @type: (() => Bool);
*)
randomOffer ==
  \E cs \in { (Classical), (PQ) }:
    \E staged \in { TRUE, FALSE }:
      \E binding \in { TRUE, FALSE }:
        \E ext \in { TRUE, FALSE }:
          \E na \in { 50, 100, 150, 200 }:
            s["nextId"] < 300
              /\ s["phase"] < 2
              /\ addOffer([id |-> s["nextId"],
                ciphersuite |-> cs,
                staged |-> staged,
                leaf_binding_ok |-> binding,
                new_extensions_ok |-> ext,
                not_after |-> na])

(*
  @type: (() => Bool);
*)
randomTick == \E delta \in { 0, 1, 50 }: tick(delta)

(*
  @type: (() => Bool);
*)
randomOldStatus ==
  \E status \in { "Stable", "Disbanded", "Reinitialized", "Unrecoverable" }:
    setOldStatus(status)

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }) => Int);
*)
offerNotAfterRule(st_196) ==
  IF ~(offerNotAfterPresentRule(st_196))
  THEN 0
  ELSE IF st_196["primary_creator"]
  THEN (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_169, x_169) == IF x_169 < acc_169 THEN x_169 ELSE acc_169
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (MaxOfferLifetime + st_196["reinit_settled_at"]), {
    (st_196["offers"][oid_154]["not_after"]):
      oid_154 \in selectableOffers(st_196)
  }))
  ELSE (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA1(acc_192, x_192) == IF x_192 > acc_192 THEN x_192 ELSE acc_192
  IN
  ApaFoldSet(__QUINT_LAMBDA1, 0, {
    (st_196["offers"][oid_181]["not_after"]):
      oid_181 \in selectableOffers(st_196)
  }))

(*
  @type: (({ epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) => Bool);
*)
processWelcome(w_773) ==
  LET (*@type: (() => Str); *) disp == welcomeDispositionRule(s, w_773) IN
  LET (*
    @type: (() => { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool });
  *)
  ctx ==
    [phase |-> s["phase"],
      old_status |-> s["old_status"],
      pending_settle |-> s["pending_settle"],
      reinit_info_present |-> s["reinit_info_present"],
      psk_present |-> s["psk_present"]]
  IN
  (\A k_705 \in DOMAIN (s["welcomes"]): k_705 /= w_773["id"])
    /\ ~(w_773["id"] \in DOMAIN (s["outcomes"]))
    /\ s'
      := [
        [
          [
            [
              [
                s EXCEPT
                  !["outcomes"] =
                    LET (*
                      @type: (() => (Int -> Str));
                    *)
                    __quint_var3 == s["outcomes"]
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var4 == DOMAIN __quint_var3
                    IN
                    [
                      __quint_var5 \in {w_773["id"]} \union __quint_var4 |->
                        IF __quint_var5 = w_773["id"]
                        THEN disp
                        ELSE (__quint_var3)[__quint_var5]
                    ]
              ] EXCEPT
                !["welcomes"] =
                  LET (*
                    @type: (() => (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }));
                  *)
                  __quint_var6 == s["welcomes"]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var7 == DOMAIN __quint_var6
                  IN
                  [
                    __quint_var8 \in {w_773["id"]} \union __quint_var7 |->
                      IF __quint_var8 = w_773["id"]
                      THEN w_773
                      ELSE (__quint_var6)[__quint_var8]
                  ]
            ] EXCEPT
              !["welcomeContexts"] =
                LET (*
                  @type: (() => (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }));
                *)
                __quint_var9 == s["welcomeContexts"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var10 == DOMAIN __quint_var9
                IN
                [
                  __quint_var11 \in {w_773["id"]} \union __quint_var10 |->
                    IF __quint_var11 = w_773["id"]
                    THEN ctx
                    ELSE (__quint_var9)[__quint_var11]
                ]
          ] EXCEPT
            !["last_outcome"] = disp
        ] EXCEPT
          !["nextId"] =
            IF w_773["id"] >= s["nextId"] THEN w_773["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (() => Bool);
*)
randomWelcome ==
  \E nonReinit \in { TRUE, FALSE }:
    \E epoch \in { 0, 1, 2 }:
      \E has8010 \in { TRUE, FALSE }:
        \E disbandMatch \in { TRUE, FALSE }:
          \E newMatch \in { TRUE, FALSE }:
            \E trusted \in { TRUE, FALSE }:
              s["nextId"] < 300
                /\ processWelcome([id |-> s["nextId"],
                  non_reinit |-> nonReinit,
                  epoch |-> epoch,
                  has_0x8010 |-> has8010,
                  old_group_matches_disbanded |-> disbandMatch,
                  group_id_matches_new |-> newMatch,
                  trusted_handoff |-> trusted])

(*
  @type: (({ abandonment_deadline: Int, accepted_welcomes: Set(Int), device_group: Bool, gnew_installed: Bool, last_outcome: Str, new_suite: Int, nextId: Int, now: Int, offer_not_after: Int, offer_not_after_present: Bool, offers: (Int -> { ciphersuite: Int, id: Int, leaf_binding_ok: Bool, new_extensions_ok: Bool, not_after: Int, staged: Bool }), offers_erased: Bool, old_status: Str, old_suite: Int, old_terminal: Bool, outcomes: (Int -> Str), pending_settle: Bool, phase: Int, primary_creator: Bool, psk_present: Bool, reinit_info_present: Bool, reinit_settled_at: Int, welcomeContexts: (Int -> { old_status: Str, pending_settle: Bool, phase: Int, psk_present: Bool, reinit_info_present: Bool }), welcome_install_count: Int, welcomes: (Int -> { epoch: Int, group_id_matches_new: Bool, has_0x8010: Bool, id: Int, non_reinit: Bool, old_group_matches_disbanded: Bool, trusted_handoff: Bool }) }) => Int);
*)
abandonmentDeadlineRule(st_223) ==
  LET (*
    @type: (() => Int);
  *)
  bound == st_223["reinit_settled_at"] + MaxOfferLifetime
  IN
  IF ~(offerNotAfterPresentRule(st_223))
  THEN bound
  ELSE LET (*@type: (() => Int); *) offerNa == offerNotAfterRule(st_223) IN
  IF offerNa < bound THEN offerNa ELSE bound

(*
  @type: (() => Bool);
*)
settleReinit ==
  LET (*@type: (() => Bool); *) present == offerNotAfterPresentRule(s) IN
  LET (*@type: (() => Int); *) na == offerNotAfterRule(s) IN
  LET (*
    @type: (() => Int);
  *)
  deadline ==
    IF ~present
    THEN s["reinit_settled_at"] + MaxOfferLifetime
    ELSE IF na < s["reinit_settled_at"] + MaxOfferLifetime
    THEN na
    ELSE s["reinit_settled_at"] + MaxOfferLifetime
  IN
  s["phase"] = 1
    /\ s["primary_creator"]
    /\ s'
      := [
        [
          [
            [
              [
                [
                  [
                    [
                      [ s EXCEPT !["phase"] = 2 ] EXCEPT
                        !["old_terminal"] = TRUE
                    ] EXCEPT
                      !["reinit_info_present"] = TRUE
                  ] EXCEPT
                    !["old_status"] = "Reinitialized"
                ] EXCEPT
                  !["pending_settle"] = FALSE
              ] EXCEPT
                !["offer_not_after_present"] = present
            ] EXCEPT
              !["offer_not_after"] = na
          ] EXCEPT
            !["abandonment_deadline"] = deadline
        ] EXCEPT
          !["last_outcome"] = "reinit_settled"
      ]

(*
  @type: (() => Bool);
*)
step ==
  randomOffer
    \/ randomTick
    \/ initiate
    \/ settleReinit
    \/ randomOldStatus
    \/ randomWelcome
    \/ abandonIfDue
    \/ dismissReinit

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
