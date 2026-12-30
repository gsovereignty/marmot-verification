------------------------------ MODULE app_witness ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
WAccounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }) => Set(Int));
*)
wBranchEpochs(b_57) == b_57["fork_epoch"] + 1 .. b_57["tip_epoch"]

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

VARIABLE
  (*
    @type: { applied: Int, branches: (Int -> { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }), commits: (Int -> { author: Str, author_leaf: Int, branch: Int, epoch: Int, id: Int, self_update: Bool }), msgs: (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), nextId: Int, selected: Int };
  *)
  s

(*
  @type: (() => Int);
*)
WitnessQuorumSendersPerEpoch == 2

(*
  @type: (() => Int);
*)
WitnessQuorumEpochs == 1

(*
  @type: (() => Int);
*)
MaxWitnessOverrideDepth == 1

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Set(Str));
*)
qualifyingAccountsAt(b_144, msgs_144, ep_144) ==
  {
    (msgs_144[mid_142]["sender_account"]):
      mid_142 \in
        {
          mid_134 \in
            { mid_83 \in b_144["witnesses"]: mid_83 \in DOMAIN msgs_144 }:
            LET (*
              @type: (() => { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool });
            *)
            w == msgs_144[mid_134]
            IN
            (((((w)["valid_payload"] /\ (w)["branch"] = b_144["id"])
                    /\ (w)["branch_epoch"] = ep_144)
                  /\ (w)["branch_epoch"] > b_144["fork_epoch"])
                /\ (w)["branch_epoch"] <= b_144["tip_epoch"])
              /\ b_144["tip_epoch"] - (w)["branch_epoch"]
                <= AppPayloadPastEpochLimit
        }
  }

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Bool);
*)
witnessCountsRule(b_309, msgs_309, mid_309) ==
  LET (*
    @type: (() => { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool });
  *)
  w == msgs_309[mid_309]
  IN
  (((((mid_309 \in b_309["witnesses"] /\ mid_309 \in DOMAIN msgs_309)
            /\ (w)["valid_payload"])
          /\ (w)["branch"] = b_309["id"])
        /\ (w)["branch_epoch"] > b_309["fork_epoch"])
      /\ (w)["branch_epoch"] <= b_309["tip_epoch"])
    /\ b_309["tip_epoch"] - (w)["branch_epoch"] <= AppPayloadPastEpochLimit

(*
  @type: (() => { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) });
*)
selectedBranch ==
  IF s["selected"] /= 0 /\ s["selected"] \in DOMAIN (s["branches"])
  THEN s["branches"][s["selected"]]
  ELSE [id |-> 0,
    fork_epoch |-> 0,
    tip_epoch |-> 0,
    depth |-> 0,
    eligible |-> FALSE,
    all_self_update |-> FALSE,
    witnesses |-> {}]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [branches |-> SetAsFun({}),
        commits |-> SetAsFun({}),
        msgs |-> SetAsFun({}),
        nextId |-> 100,
        selected |-> 0,
        applied |-> 0]

(*
  @type: ((Int, Int, Int, Int, Bool, Bool) => Bool);
*)
addBranch(id_436, forkEp_436, tipEp_436, depth_436, eligible_436, selfOnly_436) ==
  ~(id_436 \in DOMAIN (s["branches"]))
    /\ forkEp_436 >= 1
    /\ tipEp_436 > forkEp_436
    /\ depth_436 >= 1
    /\ s'
      := [
        [
          s EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }));
              *)
              __quint_var0 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {id_436} \union __quint_var1 |->
                  IF __quint_var2 = id_436
                  THEN [id |-> id_436,
                    fork_epoch |-> forkEp_436,
                    tip_epoch |-> tipEp_436,
                    depth |-> depth_436,
                    eligible |-> eligible_436,
                    all_self_update |-> selfOnly_436,
                    witnesses |-> {}]
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF id_436 >= s["nextId"] THEN id_436 + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ author: Str, author_leaf: Int, branch: Int, epoch: Int, id: Int, self_update: Bool }) => Bool);
*)
addCommit(c_503) ==
  c_503["branch"] \in DOMAIN (s["branches"])
    /\ ~(c_503["id"] \in DOMAIN (s["commits"]))
    /\ c_503["epoch"] > s["branches"][c_503["branch"]]["fork_epoch"]
    /\ s'
      := [
        [
          s EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { author: Str, author_leaf: Int, branch: Int, epoch: Int, id: Int, self_update: Bool }));
              *)
              __quint_var3 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var4 == DOMAIN __quint_var3
              IN
              [
                __quint_var5 \in {c_503["id"]} \union __quint_var4 |->
                  IF __quint_var5 = c_503["id"]
                  THEN c_503
                  ELSE (__quint_var3)[__quint_var5]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_503["id"] >= s["nextId"] THEN c_503["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: ((Int) => Bool);
*)
selectBranch(bid_747) ==
  bid_747 \in DOMAIN (s["branches"])
    /\ s["branches"][bid_747]["eligible"]
    /\ s' := [ s EXCEPT !["selected"] = bid_747 ]

(*
  @type: (() => Bool);
*)
applySelected ==
  s["selected"] /= 0 /\ s' := [ s EXCEPT !["applied"] = s["selected"] ]

(*
  @type: (({ branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }) => Bool);
*)
addWitnessMsg(w_591) ==
  LET (*
    @type: (() => { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) });
  *)
  b == s["branches"][w_591["branch"]]
  IN
  w_591["branch"] \in DOMAIN (s["branches"])
    /\ w_591["sender_account"] \in WAccounts
    /\ ~(w_591["id"] \in DOMAIN (s["msgs"]))
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["msgs"] =
                LET (*
                  @type: (() => (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }));
                *)
                __quint_var6 == s["msgs"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var7 == DOMAIN __quint_var6
                IN
                [
                  __quint_var8 \in {w_591["id"]} \union __quint_var7 |->
                    IF __quint_var8 = w_591["id"]
                    THEN w_591
                    ELSE (__quint_var6)[__quint_var8]
                ]
          ] EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }));
              *)
              __quint_var9 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var10 == DOMAIN __quint_var9
              IN
              [
                __quint_var11 \in {w_591["branch"]} \union __quint_var10 |->
                  IF __quint_var11 = w_591["branch"]
                  THEN [
                    (b) EXCEPT
                      !["witnesses"] = (b)["witnesses"] \union {w_591["id"]}
                  ]
                  ELSE (__quint_var9)[__quint_var11]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_591["id"] >= s["nextId"] THEN w_591["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
qualifyingEpochsRule(b_212, msgs_212) ==
  Cardinality({
    ep_209 \in wBranchEpochs(b_212):
      Cardinality((qualifyingAccountsAt(b_212, msgs_212, ep_209)))
        >= WitnessQuorumSendersPerEpoch
  })

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Int);
*)
epochWitnessScoreRule(b_168, msgs_168, ep_168) ==
  LET (*
    @type: (() => Int);
  *)
  c == Cardinality((qualifyingAccountsAt(b_168, msgs_168, ep_168)))
  IN
  IF c < WitnessQuorumSendersPerEpoch THEN c ELSE WitnessQuorumSendersPerEpoch

(*
  @type: (() => Bool);
*)
addRandomBranch ==
  LET (*@type: (() => Int); *) bid == s["nextId"] IN
  \E forkEp \in { 1, 2, 3, 4, 5 }:
    \E tipEp \in forkEp + 1 .. forkEp + 4:
      \E depth \in { 1, 2, 3, 4 }:
        \E eligible \in { TRUE, FALSE }:
          \E selfOnly \in { TRUE, FALSE }:
            s["nextId"] < 300
              /\ addBranch((bid), forkEp, tipEp, depth, eligible, selfOnly)

(*
  @type: (() => Bool);
*)
selectRandom == \E bid \in DOMAIN (s["branches"]): selectBranch(bid)

(*
  @type: (() => Bool);
*)
addRandomWitness ==
  \E bid \in DOMAIN (s["branches"]):
    LET (*
      @type: (() => { all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) });
    *)
    b == s["branches"][bid]
    IN
    \E acct \in WAccounts:
      \E leaf \in { 0, 1, 2 }:
        \E ep \in (b)["fork_epoch"] .. (b)["tip_epoch"] + 2:
          \E valid \in { TRUE, FALSE }:
            Cardinality((DOMAIN (s["branches"]))) > 0
              /\ s["nextId"] < 600
              /\ addWitnessMsg([id |-> s["nextId"],
                sender_account |-> acct,
                sender_leaf |-> leaf,
                branch |-> bid,
                branch_epoch |-> ep,
                valid_payload |-> valid])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Bool);
*)
quorumMetRule(b_226, msgs_226) ==
  qualifyingEpochsRule(b_226, msgs_226) >= WitnessQuorumEpochs

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
witnessScoreRule(b_190, msgs_190) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_188, ep_188) ==
    acc_188 + epochWitnessScoreRule(b_190, msgs_190, ep_188)
  IN
  ApaFoldSet(__QUINT_LAMBDA0, 0, (wBranchEpochs(b_190))))

(*
  @type: (() => Bool);
*)
step == addRandomBranch\/ addRandomWitness\/ selectRandom\/ applySelected

(*
  @type: (({ all_self_update: Bool, depth: Int, eligible: Bool, fork_epoch: Int, id: Int, tip_epoch: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
effectiveDepthRule(b_245, msgs_245) ==
  b_245["depth"]
    + (IF quorumMetRule(b_245, msgs_245) THEN MaxWitnessOverrideDepth ELSE 0)

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
