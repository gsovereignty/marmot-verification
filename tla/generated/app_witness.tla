------------------------------ MODULE app_witness ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Int));
*)
WitnessWindowOffsets == { 0, 1, 2, 3, 4, 5 }

(*
  @type: (() => Set(Str));
*)
WAccounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }) => Int);
*)
rawDepthRule(b_106) == b_106["tip_epoch"] - b_106["fork_epoch"]

(*
  @type: (({ branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }, { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }) => Bool);
*)
beats(a_425, b_425) ==
  IF a_425["effective_depth"] /= b_425["effective_depth"]
  THEN a_425["effective_depth"] > b_425["effective_depth"]
  ELSE IF a_425["quorum"] /= b_425["quorum"]
  THEN a_425["quorum"]
  ELSE IF a_425["score"] /= b_425["score"]
  THEN a_425["score"] > b_425["score"]
  ELSE IF a_425["tip_priority"] /= b_425["tip_priority"]
  THEN a_425["tip_priority"] < b_425["tip_priority"]
  ELSE IF a_425["tip_committer"] /= b_425["tip_committer"]
  THEN a_425["tip_committer"] < b_425["tip_committer"]
  ELSE a_425["tip_digest"] < b_425["tip_digest"]

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

(*
  @type: (() => Int);
*)
WitnessQuorumSendersPerEpoch == 2

VARIABLE
  (*
    @type: { branches: (Int -> { eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }), msgs: (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), nextId: Int, selected: Int, selections: Seq({ candidates: Set(Int), scores: (Int -> { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }), winner: Int }) };
  *)
  s

(*
  @type: (() => Int);
*)
WitnessQuorumEpochs == 1

(*
  @type: (() => Int);
*)
Privileged == 0

(*
  @type: (() => Int);
*)
Ordinary == 1

(*
  @type: (() => Int);
*)
MaxWitnessOverrideDepth == 1

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }) => Set(Int));
*)
wBranchEpochs(b_88) ==
  {
    ep_86 \in { (b_88["tip_epoch"] - o_78): o_78 \in WitnessWindowOffsets }:
      ep_86 > b_88["fork_epoch"]
  }

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Set(Str));
*)
qualifyingAccountsAt(b_187, msgs_187, ep_187) ==
  {
    (msgs_187[mid_185]["sender_account"]):
      mid_185 \in
        {
          mid_177 \in
            { mid_126 \in b_187["witnesses"]: mid_126 \in DOMAIN msgs_187 }:
            LET (*
              @type: (() => { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool });
            *)
            w == msgs_187[mid_177]
            IN
            (((((w)["valid_payload"] /\ (w)["branch"] = b_187["id"])
                    /\ (w)["branch_epoch"] = ep_187)
                  /\ (w)["branch_epoch"] > b_187["fork_epoch"])
                /\ (w)["branch_epoch"] <= b_187["tip_epoch"])
              /\ b_187["tip_epoch"] - (w)["branch_epoch"]
                <= AppPayloadPastEpochLimit
        }
  }

(*
  @type: (() => Bool);
*)
init ==
  s
      = [branches |-> SetAsFun({}),
        msgs |-> SetAsFun({}),
        nextId |-> 100,
        selected |-> 0,
        selections |-> <<>>]

(*
  @type: ((Int, Int, Int, Bool, Int, Int) => Bool);
*)
addBranch(id_517, forkEp_517, tipEp_517, eligible_517, priority_517, committer_517) ==
  ~(id_517 \in DOMAIN (s["branches"]))
    /\ forkEp_517 >= 1
    /\ tipEp_517 > forkEp_517
    /\ (priority_517 = Privileged \/ priority_517 = Ordinary)
    /\ s'
      := [
        [
          s EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }));
              *)
              __quint_var0 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var1 == DOMAIN __quint_var0
              IN
              [
                __quint_var2 \in {id_517} \union __quint_var1 |->
                  IF __quint_var2 = id_517
                  THEN [id |-> id_517,
                    fork_epoch |-> forkEp_517,
                    tip_epoch |-> tipEp_517,
                    eligible |-> eligible_517,
                    tip_priority |-> priority_517,
                    tip_committer |-> committer_517,
                    tip_digest |-> id_517,
                    witnesses |-> {}]
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF id_517 >= s["nextId"] THEN id_517 + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }) => Bool);
*)
addWitnessMsg(w_614) ==
  LET (*
    @type: (() => { eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) });
  *)
  b == s["branches"][w_614["branch"]]
  IN
  w_614["branch"] \in DOMAIN (s["branches"])
    /\ w_614["sender_account"] \in WAccounts
    /\ ~(w_614["id"] \in DOMAIN (s["msgs"]))
    /\ ~(w_614["id"] \in DOMAIN (s["branches"]))
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["msgs"] =
                LET (*
                  @type: (() => (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }));
                *)
                __quint_var3 == s["msgs"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var4 == DOMAIN __quint_var3
                IN
                [
                  __quint_var5 \in {w_614["id"]} \union __quint_var4 |->
                    IF __quint_var5 = w_614["id"]
                    THEN w_614
                    ELSE (__quint_var3)[__quint_var5]
                ]
          ] EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }));
              *)
              __quint_var6 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {w_614["branch"]} \union __quint_var7 |->
                  IF __quint_var8 = w_614["branch"]
                  THEN [
                    (b) EXCEPT
                      !["witnesses"] = (b)["witnesses"] \union {w_614["id"]}
                  ]
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_614["id"] >= s["nextId"] THEN w_614["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
qualifyingEpochsRule(b_255, msgs_255) ==
  Cardinality({
    ep_252 \in wBranchEpochs(b_255):
      Cardinality((qualifyingAccountsAt(b_255, msgs_255, ep_252)))
        >= WitnessQuorumSendersPerEpoch
  })

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Int);
*)
epochWitnessScoreRule(b_211, msgs_211, ep_211) ==
  LET (*
    @type: (() => Int);
  *)
  c == Cardinality((qualifyingAccountsAt(b_211, msgs_211, ep_211)))
  IN
  IF c < WitnessQuorumSendersPerEpoch THEN c ELSE WitnessQuorumSendersPerEpoch

(*
  @type: (() => Bool);
*)
addRandomBranch ==
  LET (*@type: (() => Int); *) bid == s["nextId"] IN
  \E forkEp \in { 4, 5 }:
    \E span \in { 1, 2, 3, 7 }:
      \E eligibleDraw \in 0 .. 3:
        \E priority \in { (Privileged), (Ordinary) }:
          \E committer \in { 1, 2 }:
            s["nextId"] < 300
              /\ addBranch((bid), forkEp, (forkEp + span), (eligibleDraw > 0), priority,
              committer)

(*
  @type: (() => Bool);
*)
addRandomWitness ==
  \E bid \in DOMAIN (s["branches"]) \union {0}:
    \E acct \in WAccounts:
      \E leaf \in { 0, 1, 2 }:
        \E offset \in { 0, 1, 2, 3 }:
          \E validDraw \in 0 .. 3:
            bid \in DOMAIN (s["branches"])
              /\ s["nextId"] < 600
              /\ addWitnessMsg([id |-> s["nextId"],
                sender_account |-> acct,
                sender_leaf |-> leaf,
                branch |-> bid,
                branch_epoch |-> s["branches"][bid]["fork_epoch"] + offset,
                valid_payload |-> validDraw > 0])

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Bool);
*)
quorumMetRule(b_269, msgs_269) ==
  qualifyingEpochsRule(b_269, msgs_269) >= WitnessQuorumEpochs

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
witnessScoreRule(b_233, msgs_233) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_231, ep_231) ==
    acc_231 + epochWitnessScoreRule(b_233, msgs_233, ep_231)
  IN
  ApaFoldSet(__QUINT_LAMBDA0, 0, (wBranchEpochs(b_233))))

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
effectiveDepthRule(b_287, msgs_287) ==
  rawDepthRule(b_287)
    + (IF quorumMetRule(b_287, msgs_287) THEN MaxWitnessOverrideDepth ELSE 0)

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) });
*)
scoreOf(b_340, msgs_340) ==
  [branch |-> b_340["id"],
    fork_epoch |-> b_340["fork_epoch"],
    tip_epoch |-> b_340["tip_epoch"],
    raw_depth |-> rawDepthRule(b_340),
    quorum |-> quorumMetRule(b_340, msgs_340),
    score |-> witnessScoreRule(b_340, msgs_340),
    effective_depth |-> effectiveDepthRule(b_340, msgs_340),
    tip_priority |-> b_340["tip_priority"],
    tip_committer |-> b_340["tip_committer"],
    tip_digest |-> b_340["tip_digest"],
    witness_ids |-> b_340["witnesses"]]

(*
  @type: (() => Bool);
*)
selectBest ==
  LET (*
    @type: (() => Set(Int));
  *)
  candidates ==
    { bid_629 \in DOMAIN (s["branches"]): s["branches"][bid_629]["eligible"] }
  IN
  LET (*
    @type: (() => (Int -> { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }));
  *)
  scores ==
    [ bid_646 \in candidates |-> scoreOf(s["branches"][bid_646], s["msgs"]) ]
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  winners ==
    {
      bid_666 \in candidates:
        \A o_664 \in candidates:
          o_664 = bid_666 \/ beats((scores)[bid_666], (scores)[o_664])
    }
  IN
  LET (*
    @type: (() => Int);
  *)
  winner ==
    (LET (*
      @type: ((Int, Int) => Int);
    *)
    __QUINT_LAMBDA1(acc_674, bid_674) == bid_674
    IN
    ApaFoldSet(__QUINT_LAMBDA1, 0, (winners)))
  IN
  Cardinality((candidates)) > 0
    /\ Cardinality((winners)) = 1
    /\ s'
      := [
        [ s EXCEPT !["selected"] = winner ] EXCEPT
          !["selections"] =
            Append(s["selections"], [candidates |-> candidates,
              scores |-> scores,
              winner |-> winner])
      ]

(*
  @type: (() => Bool);
*)
step == addRandomBranch\/ addRandomWitness\/ addRandomWitness\/ selectBest

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
