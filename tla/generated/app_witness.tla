------------------------------ MODULE app_witness ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
WAccounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (({ branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }, { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }) => Bool);
*)
beats(a_407, b_407) ==
  IF a_407["effective_depth"] /= b_407["effective_depth"]
  THEN a_407["effective_depth"] > b_407["effective_depth"]
  ELSE IF a_407["quorum"] /= b_407["quorum"]
  THEN a_407["quorum"]
  ELSE IF a_407["score"] /= b_407["score"]
  THEN a_407["score"] > b_407["score"]
  ELSE IF a_407["tip_priority"] /= b_407["tip_priority"]
  THEN a_407["tip_priority"] < b_407["tip_priority"]
  ELSE IF a_407["tip_committer"] /= b_407["tip_committer"]
  THEN a_407["tip_committer"] < b_407["tip_committer"]
  ELSE a_407["tip_digest"] < b_407["tip_digest"]

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }) => Set(Int));
*)
wBranchEpochs(b_70) == b_70["fork_epoch"] + 1 .. b_70["tip_epoch"]

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }) => Int);
*)
rawDepthRule(b_88) == b_88["tip_epoch"] - b_88["fork_epoch"]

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
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Set(Str));
*)
qualifyingAccountsAt(b_169, msgs_169, ep_169) ==
  {
    (msgs_169[mid_167]["sender_account"]):
      mid_167 \in
        {
          mid_159 \in
            { mid_108 \in b_169["witnesses"]: mid_108 \in DOMAIN msgs_169 }:
            LET (*
              @type: (() => { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool });
            *)
            w == msgs_169[mid_159]
            IN
            (((((w)["valid_payload"] /\ (w)["branch"] = b_169["id"])
                    /\ (w)["branch_epoch"] = ep_169)
                  /\ (w)["branch_epoch"] > b_169["fork_epoch"])
                /\ (w)["branch_epoch"] <= b_169["tip_epoch"])
              /\ b_169["tip_epoch"] - (w)["branch_epoch"]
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
addBranch(id_499, forkEp_499, tipEp_499, eligible_499, priority_499, committer_499) ==
  ~(id_499 \in DOMAIN (s["branches"]))
    /\ forkEp_499 >= 1
    /\ tipEp_499 > forkEp_499
    /\ (priority_499 = Privileged \/ priority_499 = Ordinary)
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
                __quint_var2 \in {id_499} \union __quint_var1 |->
                  IF __quint_var2 = id_499
                  THEN [id |-> id_499,
                    fork_epoch |-> forkEp_499,
                    tip_epoch |-> tipEp_499,
                    eligible |-> eligible_499,
                    tip_priority |-> priority_499,
                    tip_committer |-> committer_499,
                    tip_digest |-> id_499,
                    witnesses |-> {}]
                  ELSE (__quint_var0)[__quint_var2]
              ]
        ] EXCEPT
          !["nextId"] =
            IF id_499 >= s["nextId"] THEN id_499 + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }) => Bool);
*)
addWitnessMsg(w_596) ==
  LET (*
    @type: (() => { eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) });
  *)
  b == s["branches"][w_596["branch"]]
  IN
  w_596["branch"] \in DOMAIN (s["branches"])
    /\ w_596["sender_account"] \in WAccounts
    /\ ~(w_596["id"] \in DOMAIN (s["msgs"]))
    /\ ~(w_596["id"] \in DOMAIN (s["branches"]))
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
                  __quint_var5 \in {w_596["id"]} \union __quint_var4 |->
                    IF __quint_var5 = w_596["id"]
                    THEN w_596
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
                __quint_var8 \in {w_596["branch"]} \union __quint_var7 |->
                  IF __quint_var8 = w_596["branch"]
                  THEN [
                    (b) EXCEPT
                      !["witnesses"] = (b)["witnesses"] \union {w_596["id"]}
                  ]
                  ELSE (__quint_var6)[__quint_var8]
              ]
        ] EXCEPT
          !["nextId"] =
            IF w_596["id"] >= s["nextId"] THEN w_596["id"] + 1 ELSE s["nextId"]
      ]

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
qualifyingEpochsRule(b_237, msgs_237) ==
  Cardinality({
    ep_234 \in wBranchEpochs(b_237):
      Cardinality((qualifyingAccountsAt(b_237, msgs_237, ep_234)))
        >= WitnessQuorumSendersPerEpoch
  })

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool }), Int) => Int);
*)
epochWitnessScoreRule(b_193, msgs_193, ep_193) ==
  LET (*
    @type: (() => Int);
  *)
  c == Cardinality((qualifyingAccountsAt(b_193, msgs_193, ep_193)))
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
quorumMetRule(b_251, msgs_251) ==
  qualifyingEpochsRule(b_251, msgs_251) >= WitnessQuorumEpochs

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
witnessScoreRule(b_215, msgs_215) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA0(acc_213, ep_213) ==
    acc_213 + epochWitnessScoreRule(b_215, msgs_215, ep_213)
  IN
  ApaFoldSet(__QUINT_LAMBDA0, 0, (wBranchEpochs(b_215))))

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => Int);
*)
effectiveDepthRule(b_269, msgs_269) ==
  rawDepthRule(b_269)
    + (IF quorumMetRule(b_269, msgs_269) THEN MaxWitnessOverrideDepth ELSE 0)

(*
  @type: (({ eligible: Bool, fork_epoch: Int, id: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set(Int) }, (Int -> { branch: Int, branch_epoch: Int, id: Int, sender_account: Str, sender_leaf: Int, valid_payload: Bool })) => { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) });
*)
scoreOf(b_322, msgs_322) ==
  [branch |-> b_322["id"],
    fork_epoch |-> b_322["fork_epoch"],
    tip_epoch |-> b_322["tip_epoch"],
    raw_depth |-> rawDepthRule(b_322),
    quorum |-> quorumMetRule(b_322, msgs_322),
    score |-> witnessScoreRule(b_322, msgs_322),
    effective_depth |-> effectiveDepthRule(b_322, msgs_322),
    tip_priority |-> b_322["tip_priority"],
    tip_committer |-> b_322["tip_committer"],
    tip_digest |-> b_322["tip_digest"],
    witness_ids |-> b_322["witnesses"]]

(*
  @type: (() => Bool);
*)
selectBest ==
  LET (*
    @type: (() => Set(Int));
  *)
  candidates ==
    { bid_611 \in DOMAIN (s["branches"]): s["branches"][bid_611]["eligible"] }
  IN
  LET (*
    @type: (() => (Int -> { branch: Int, effective_depth: Int, fork_epoch: Int, quorum: Bool, raw_depth: Int, score: Int, tip_committer: Int, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witness_ids: Set(Int) }));
  *)
  scores ==
    [ bid_628 \in candidates |-> scoreOf(s["branches"][bid_628], s["msgs"]) ]
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  winners ==
    {
      bid_648 \in candidates:
        \A o_646 \in candidates:
          o_646 = bid_648 \/ beats((scores)[bid_648], (scores)[o_646])
    }
  IN
  LET (*
    @type: (() => Int);
  *)
  winner ==
    (LET (*
      @type: ((Int, Int) => Int);
    *)
    __QUINT_LAMBDA1(acc_656, bid_656) == bid_656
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
