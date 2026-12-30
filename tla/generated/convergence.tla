------------------------------ MODULE convergence ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
Accounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (() => Set(Str));
*)
CanonicalMembers == { "a0", "a1" }

(*
  @type: (() => Set(Str));
*)
CanonicalAdmins == {"a0"}

(*
  @type: (() => Set(Str));
*)
PreRemovalMembers == { "a0", "a1", "a2" }

(*
  @type: (((Int -> Str), (Int -> Str)) => (Int -> Str));
*)
mergeDispositionMaps(a_1039, b_1039) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA0(acc_1037, k_1037) ==
    LET (*@type: (() => (Int -> Str)); *) __quint_var0 == acc_1037 IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {k_1037} \union __quint_var1 |->
        IF __quint_var2 = k_1037
        THEN b_1039[k_1037]
        ELSE (__quint_var0)[__quint_var2]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA0, a_1039, (DOMAIN b_1039)))

(*
  @type: ((Str) => Int);
*)
accountRank(a_541) ==
  IF a_541 = "a0"
  THEN 0
  ELSE IF a_541 = "a1" THEN 1 ELSE IF a_541 = "a2" THEN 2 ELSE 3

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }), { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }) => Set({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }));
*)
updateClient(clients_1013, nc_1013) ==
  {
    (IF c_1011["id"] = nc_1013["id"] THEN nc_1013 ELSE c_1011):
      c_1011 \in clients_1013
  }

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: (() => Int);
*)
Privileged == 0

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
rawDepth(b_384) == b_384["tip_epoch"] - b_384["fork_epoch"]

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Set(Int));
*)
branchEpochs(b_2864) == b_2864["fork_epoch"] + 1 .. b_2864["tip_epoch"]

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

(*
  @type: (() => Int);
*)
MaxRewind == 5

(*
  @type: (((Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int)) => (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
*)
snapshotBranches(branchMap_755, ids_755) ==
  (LET (*
    @type: (((Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int) => (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  __QUINT_LAMBDA1(acc_753, id_753) ==
    IF id_753 \in DOMAIN branchMap_755
    THEN LET (*
      @type: (() => (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
    *)
    __quint_var3 == acc_753
    IN
    LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
    [
      __quint_var5 \in {id_753} \union __quint_var4 |->
        IF __quint_var5 = id_753
        THEN branchMap_755[id_753]
        ELSE (__quint_var3)[__quint_var5]
    ]
    ELSE acc_753
  IN
  ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), ids_755))

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }, { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Bool);
*)
appMaterializes(cl_938, m_938, selectedBranch_938) ==
  m_938["mls_epoch"] <= selectedBranch_938["tip_epoch"]
    /\ m_938["mls_epoch"] > selectedBranch_938["fork_epoch"]

VARIABLE
  (*
    @type: { appMsgs: (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }), branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), clients: Set({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }), commits: (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), nextId: Int, progressEnabled: Bool, states: (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }) };
  *)
  s

(*
  @type: (() => Int);
*)
WitnessQuorumSendersPerEpoch == 2

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Invalidated == "invalidated"

(*
  @type: (() => Int);
*)
Ordinary == 1

(*
  @type: (() => Int);
*)
WitnessQuorumEpochs == 1

(*
  @type: (() => Int);
*)
Disbanded == 5

(*
  @type: (() => Int);
*)
Reinitialized == 6

(*
  @type: (() => Int);
*)
MaxWitnessOverrideDepth == 1

(*
  @type: ((Str) => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
*)
mkInitialClient(id_138) ==
  [id |-> id_138,
    canonical |-> 6,
    applied |-> 0,
    tip_epoch |-> 6,
    retained_anchor |-> 1,
    retained_states |-> { 1, 2, 3, 4, 5, 6 },
    known |-> {},
    admitted |-> {},
    pass_base |-> 6,
    phase |-> 0,
    frozen |-> {},
    frozen_branches |-> SetAsFun({}),
    selected |-> 0,
    dispositions |-> SetAsFun({}),
    delivered |-> {},
    invalidated |-> {},
    stale |-> {},
    deferred |-> {},
    settled |-> TRUE,
    lifecycle |-> Stable,
    members |-> CanonicalMembers,
    admins |-> CanonicalAdmins]

(*
  @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
*)
UndefinedBranch ==
  [id |-> 0,
    base |-> 0,
    commits |-> {},
    fork_epoch |-> 0,
    tip_epoch |-> 0,
    tip_priority |-> Privileged,
    tip_committer |-> "",
    tip_digest |-> 0,
    witnesses |-> {},
    all_self_update |-> FALSE,
    result_members |-> {},
    result_admins |-> {},
    result_lifecycle |-> Stable,
    canonical_prefix_len |-> 0]

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Set(Int));
*)
windowEpochs(b_402) ==
  {
    ep_400 \in branchEpochs(b_402):
      b_402["tip_epoch"] - ep_400 <= AppPayloadPastEpochLimit
  }

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Set(Str));
*)
witnessesAt(b_445, ep_445) ==
  {
    (w_443["sender_account"]):
      w_443 \in
        {
          w_437 \in b_445["witnesses"]:
            ((w_437["valid_payload"] /\ w_437["branch_epoch"] = ep_445)
                /\ ep_445 > b_445["fork_epoch"])
              /\ b_445["tip_epoch"] - ep_445 <= AppPayloadPastEpochLimit
        }
  }

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int) => Bool);
*)
eligibleBranch(b_2892, base_2892, anchor_2892) ==
  (b_2892["fork_epoch"] >= anchor_2892 /\ b_2892["fork_epoch"] <= base_2892)
    /\ base_2892 - b_2892["fork_epoch"] <= MaxRewind

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Str);
*)
missingParentDisposition(cl_774, c_774) ==
  IF cl_774["tip_epoch"] - c_774["source_epoch"] > MaxRewind
  THEN Stale
  ELSE Deferred

(*
  @type: ((Int, Set(Str)) => { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) });
*)
mkState(id_82, members_82) ==
  [id |-> id_82,
    epoch |-> id_82,
    path |-> <<0, id_82>>,
    members |-> members_82,
    admins |-> {"a0"},
    lifecycle |-> Stable]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, Int, (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
*)
reclassifyClient(cl_1239, newTip_1239, commits_1239) ==
  LET (*
    @type: (() => Set(Int));
  *)
  expired ==
    {
      cid_1206 \in DOMAIN (cl_1239["dispositions"]):
        ((cid_1206 \in DOMAIN commits_1239
              /\ cl_1239["dispositions"][cid_1206] = Deferred)
            /\ newTip_1239 - commits_1239[cid_1206]["source_epoch"] > MaxRewind)
          /\ commits_1239[cid_1206]["source_epoch"]
            >= cl_1239["retained_anchor"]
    }
  IN
  [
    [
      [
        cl_1239 EXCEPT
          !["dispositions"] =
            (LET (*
              @type: (((Int -> Str), Int) => (Int -> Str));
            *)
            __QUINT_LAMBDA2(acc_1221, cid_1221) ==
              LET (*@type: (() => (Int -> Str)); *) __quint_var6 == acc_1221 IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var7 == DOMAIN __quint_var6
              IN
              [
                __quint_var8 \in {cid_1221} \union __quint_var7 |->
                  IF __quint_var8 = cid_1221
                  THEN Stale
                  ELSE (__quint_var6)[__quint_var8]
              ]
            IN
            ApaFoldSet(__QUINT_LAMBDA2, cl_1239["dispositions"], (expired)))
      ] EXCEPT
        !["deferred"] = cl_1239["deferred"] \ expired
    ] EXCEPT
      !["stale"] = cl_1239["stale"] \union expired
  ]

(*
  @type: (({ admins: Set(Str), all_self_update: Bool, base: Int, committer: Str, digest: Int, fork_epoch: Int, lifecycle: Int, members: Set(Str), priority: Int, tip_epoch: Int }) => Bool);
*)
addBranch(spec_1374) ==
  LET (*
    @type: (() => Int);
  *)
  depth == spec_1374["tip_epoch"] - spec_1374["fork_epoch"]
  IN
  spec_1374["base"] \in DOMAIN (s["states"])
    /\ spec_1374["fork_epoch"] <= spec_1374["base"]
    /\ spec_1374["tip_epoch"] > spec_1374["fork_epoch"]
    /\ depth >= 1
    /\ s["nextId"] < 500
    /\ s'
      := [
        [
          s EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
              *)
              __quint_var12 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var13 == DOMAIN __quint_var12
              IN
              [
                __quint_var14 \in {s["nextId"]} \union __quint_var13 |->
                  IF __quint_var14 = s["nextId"]
                  THEN [id |-> s["nextId"],
                    base |-> spec_1374["base"],
                    commits |->
                      s["nextId"] * 100 + 1 .. s["nextId"] * 100 + depth,
                    fork_epoch |-> spec_1374["fork_epoch"],
                    tip_epoch |-> spec_1374["tip_epoch"],
                    tip_priority |-> spec_1374["priority"],
                    tip_committer |-> spec_1374["committer"],
                    tip_digest |-> spec_1374["digest"],
                    witnesses |-> {},
                    all_self_update |-> spec_1374["all_self_update"],
                    result_members |-> spec_1374["members"],
                    result_admins |-> spec_1374["admins"],
                    result_lifecycle |-> spec_1374["lifecycle"],
                    canonical_prefix_len |->
                      spec_1374["base"] - spec_1374["fork_epoch"]]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: (({ decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
addAppMessage(m_1613) ==
  (\A id_1597 \in DOMAIN (s["appMsgs"]): id_1597 /= m_1613["id"])
    /\ s'
      := [
        s EXCEPT
          !["appMsgs"] =
            LET (*
              @type: (() => (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }));
            *)
            __quint_var15 == s["appMsgs"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var16 == DOMAIN __quint_var15
            IN
            [
              __quint_var17 \in {m_1613["id"]} \union __quint_var16 |->
                IF __quint_var17 = m_1613["id"]
                THEN m_1613
                ELSE (__quint_var15)[__quint_var17]
            ]
      ]

(*
  @type: (({ author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Bool);
*)
createCommit(c_2198) ==
  (\A id_2164 \in DOMAIN (s["commits"]): id_2164 /= c_2198["id"])
    /\ s'
      := [
        [
          s EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
              *)
              __quint_var18 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var19 == DOMAIN __quint_var18
              IN
              [
                __quint_var20 \in {c_2198["id"]} \union __quint_var19 |->
                  IF __quint_var20 = c_2198["id"]
                  THEN c_2198
                  ELSE (__quint_var18)[__quint_var20]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_2198["id"] >= s["nextId"]
            THEN c_2198["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
disableProgress == s' := [ s EXCEPT !["progressEnabled"] = FALSE ]

(*
  @type: ((Int, Str, Int, Bool) => Bool);
*)
addWitness(branchId_1525, sender_1525, ep_1525, valid_1525) ==
  LET (*
    @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == s["branches"][branchId_1525]
  IN
  LET (*
    @type: (() => { branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool });
  *)
  w ==
    [message_id |-> s["nextId"],
      sender_account |-> sender_1525,
      branch_epoch |-> ep_1525,
      valid_payload |-> valid_1525]
  IN
  branchId_1525 \in DOMAIN (s["branches"])
    /\ s'
      := [
        [
          s EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
              *)
              __quint_var72 == s["branches"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var73 == DOMAIN __quint_var72
              IN
              [
                __quint_var74 \in {branchId_1525} \union __quint_var73 |->
                  IF __quint_var74 = branchId_1525
                  THEN [
                    (b) EXCEPT
                      !["witnesses"] = (b)["witnesses"] \union {(w)}
                  ]
                  ELSE (__quint_var72)[__quint_var74]
              ]
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: ((Int, Int) => Bool);
*)
supplyParent(cid_2311, parentState_2311) ==
  LET (*
    @type: (() => { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str });
  *)
  c == s["commits"][cid_2311]
  IN
  cid_2311 \in DOMAIN (s["commits"])
    /\ parentState_2311 \in DOMAIN (s["states"])
    /\ s'
      := [
        s EXCEPT
          !["commits"] =
            LET (*
              @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
            *)
            __quint_var75 == s["commits"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var76 == DOMAIN __quint_var75
            IN
            [
              __quint_var77 \in {cid_2311} \union __quint_var76 |->
                IF __quint_var77 = cid_2311
                THEN [
                  [ (c) EXCEPT !["parent_present"] = TRUE ] EXCEPT
                    !["parent"] = parentState_2311
                ]
                ELSE (__quint_var75)[__quint_var77]
            ]
      ]

(*
  @type: (((Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int) => Set(Int));
*)
eligibleSet(branchMap_647, ids_647, base_647, anchor_647) ==
  {
    id_645 \in ids_647:
      id_645 \in DOMAIN branchMap_647
        /\ eligibleBranch(branchMap_647[id_645], base_647, anchor_647)
  }

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => Bool);
*)
losingBranchDecrypts(cl_861, m_861, branchMap_861) ==
  \E id_859 \in DOMAIN branchMap_861:
    (id_859 /= cl_861["selected"]
        /\ eligibleBranch(branchMap_861[id_859], cl_861["pass_base"], cl_861[
          "retained_anchor"
        ]))
      /\ id_859 \in m_861["decryptable_states"]

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
qualifyingWitnessEpochs(b_498) ==
  Cardinality({
    ep_495 \in windowEpochs(b_498):
      Cardinality((witnessesAt(b_498, ep_495))) >= WitnessQuorumSendersPerEpoch
  })

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Str);
*)
commitDispositionRule(cl_823, b_823, c_823) ==
  IF c_823["source_epoch"] < cl_823["retained_anchor"]
  THEN Stale
  ELSE IF ~(c_823["parent_present"])
  THEN missingParentDisposition(cl_823, c_823)
  ELSE IF c_823["kind"] = "authorization_fail"
  THEN AuthorizationFailed
  ELSE IF b_823["id"] /= 0 /\ c_823["id"] \in b_823["commits"]
  THEN Accepted
  ELSE Deferred

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
*)
selectedBranchFor(cl_966, branchMap_966) ==
  IF cl_966["selected"] /= 0 /\ cl_966["selected"] \in DOMAIN branchMap_966
  THEN branchMap_966[cl_966["selected"]]
  ELSE UndefinedBranch

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }), Str) => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
*)
clientById(clients_990, id_990) ==
  (LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }) => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  __QUINT_LAMBDA3(acc_988, c_988) == c_988
  IN
  ApaFoldSet(__QUINT_LAMBDA3, (mkInitialClient("?")), {
    c_981 \in clients_990:
      c_981["id"] = id_990
  }))

(*
  @type: (() => Bool);
*)
init ==
  s
      = [states |->
          LET (*
            @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
          *)
          __quint_var36 ==
            LET (*
              @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
            *)
            __quint_var33 ==
              LET (*
                @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
              *)
              __quint_var30 ==
                LET (*
                  @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
                *)
                __quint_var27 ==
                  LET (*
                    @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
                  *)
                  __quint_var24 ==
                    LET (*
                      @type: (() => (Int -> { admins: Set(Str), epoch: Int, id: Int, lifecycle: Int, members: Set(Str), path: Seq(Int) }));
                    *)
                    __quint_var21 == SetAsFun({})
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var22 == DOMAIN __quint_var21
                    IN
                    [
                      __quint_var23 \in {1} \union __quint_var22 |->
                        IF __quint_var23 = 1
                        THEN mkState(1, (PreRemovalMembers))
                        ELSE (__quint_var21)[__quint_var23]
                    ]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var25 == DOMAIN __quint_var24
                  IN
                  [
                    __quint_var26 \in {2} \union __quint_var25 |->
                      IF __quint_var26 = 2
                      THEN mkState(2, (PreRemovalMembers))
                      ELSE (__quint_var24)[__quint_var26]
                  ]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var28 == DOMAIN __quint_var27
                IN
                [
                  __quint_var29 \in {3} \union __quint_var28 |->
                    IF __quint_var29 = 3
                    THEN mkState(3, (PreRemovalMembers))
                    ELSE (__quint_var27)[__quint_var29]
                ]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var31 == DOMAIN __quint_var30
              IN
              [
                __quint_var32 \in {4} \union __quint_var31 |->
                  IF __quint_var32 = 4
                  THEN mkState(4, (PreRemovalMembers))
                  ELSE (__quint_var30)[__quint_var32]
              ]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var34 == DOMAIN __quint_var33
            IN
            [
              __quint_var35 \in {5} \union __quint_var34 |->
                IF __quint_var35 = 5
                THEN mkState(5, (PreRemovalMembers))
                ELSE (__quint_var33)[__quint_var35]
            ]
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var37 == DOMAIN __quint_var36
          IN
          [
            __quint_var38 \in {6} \union __quint_var37 |->
              IF __quint_var38 = 6
              THEN mkState(6, (CanonicalMembers))
              ELSE (__quint_var36)[__quint_var38]
          ],
        branches |-> SetAsFun({}),
        commits |->
          LET (*
            @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
          *)
          __quint_var54 ==
            LET (*
              @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
            *)
            __quint_var51 ==
              LET (*
                @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
              *)
              __quint_var48 ==
                LET (*
                  @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                *)
                __quint_var45 ==
                  LET (*
                    @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                  *)
                  __quint_var42 ==
                    LET (*
                      @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                    *)
                    __quint_var39 == SetAsFun({})
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var40 == DOMAIN __quint_var39
                    IN
                    [
                      __quint_var41 \in {1} \union __quint_var40 |->
                        IF __quint_var41 = 1
                        THEN [id |-> 1,
                          author |-> "a0",
                          leaf |-> 0,
                          parent |-> 1,
                          parent_present |-> TRUE,
                          source_epoch |-> 1,
                          fork_epoch |-> 1,
                          kind |-> "self_update",
                          target |-> "",
                          priority |-> Ordinary,
                          digest |-> 1]
                        ELSE (__quint_var39)[__quint_var41]
                    ]
                  IN
                  LET (*
                    @type: (() => Set(Int));
                  *)
                  __quint_var43 == DOMAIN __quint_var42
                  IN
                  [
                    __quint_var44 \in {2} \union __quint_var43 |->
                      IF __quint_var44 = 2
                      THEN [id |-> 2,
                        author |-> "a0",
                        leaf |-> 0,
                        parent |-> 2,
                        parent_present |-> TRUE,
                        source_epoch |-> 2,
                        fork_epoch |-> 2,
                        kind |-> "self_update",
                        target |-> "",
                        priority |-> Ordinary,
                        digest |-> 2]
                      ELSE (__quint_var42)[__quint_var44]
                  ]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var46 == DOMAIN __quint_var45
                IN
                [
                  __quint_var47 \in {3} \union __quint_var46 |->
                    IF __quint_var47 = 3
                    THEN [id |-> 3,
                      author |-> "a0",
                      leaf |-> 0,
                      parent |-> 3,
                      parent_present |-> TRUE,
                      source_epoch |-> 3,
                      fork_epoch |-> 3,
                      kind |-> "self_update",
                      target |-> "",
                      priority |-> Ordinary,
                      digest |-> 3]
                    ELSE (__quint_var45)[__quint_var47]
                ]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var49 == DOMAIN __quint_var48
              IN
              [
                __quint_var50 \in {4} \union __quint_var49 |->
                  IF __quint_var50 = 4
                  THEN [id |-> 4,
                    author |-> "a0",
                    leaf |-> 0,
                    parent |-> 4,
                    parent_present |-> TRUE,
                    source_epoch |-> 4,
                    fork_epoch |-> 4,
                    kind |-> "self_update",
                    target |-> "",
                    priority |-> Ordinary,
                    digest |-> 4]
                  ELSE (__quint_var48)[__quint_var50]
              ]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var52 == DOMAIN __quint_var51
            IN
            [
              __quint_var53 \in {5} \union __quint_var52 |->
                IF __quint_var53 = 5
                THEN [id |-> 5,
                  author |-> "a0",
                  leaf |-> 0,
                  parent |-> 5,
                  parent_present |-> TRUE,
                  source_epoch |-> 5,
                  fork_epoch |-> 5,
                  kind |-> "self_update",
                  target |-> "",
                  priority |-> Ordinary,
                  digest |-> 5]
                ELSE (__quint_var51)[__quint_var53]
            ]
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var55 == DOMAIN __quint_var54
          IN
          [
            __quint_var56 \in {6} \union __quint_var55 |->
              IF __quint_var56 = 6
              THEN [id |-> 6,
                author |-> "a0",
                leaf |-> 0,
                parent |-> 5,
                parent_present |-> TRUE,
                source_epoch |-> 5,
                fork_epoch |-> 5,
                kind |-> "admin_remove",
                target |-> "a2",
                priority |-> Privileged,
                digest |-> 6]
              ELSE (__quint_var54)[__quint_var56]
          ],
        appMsgs |-> SetAsFun({}),
        clients |-> { (mkInitialClient("c1")), (mkInitialClient("c2")) },
        nextId |-> 100,
        progressEnabled |-> TRUE]

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
epochWitnessScore(b_464, ep_464) ==
  LET (*@type: (() => Int); *) c == Cardinality((witnessesAt(b_464, ep_464))) IN
  IF c < WitnessQuorumSendersPerEpoch THEN c ELSE WitnessQuorumSendersPerEpoch

(*
  @type: (() => Bool);
*)
addRandomBranch ==
  \E base \in { 3, 4, 5, 6 }:
    \E forkEp \in { 1, 2, 3, 4, 5, 6 }:
      \E tipEp \in forkEp + 1 .. forkEp + 4:
        \E prio \in { (Ordinary), (Privileged) }:
          \E committer \in Accounts:
            \E digest \in { 1, 2, 3, 4, 5, 6 }:
              \E selfOnly \in { TRUE, FALSE }:
                \E removed \in { TRUE, FALSE }:
                  addBranch([base |-> base,
                    fork_epoch |-> forkEp,
                    tip_epoch |-> tipEp,
                    priority |-> prio,
                    committer |-> committer,
                    digest |-> digest,
                    all_self_update |-> selfOnly,
                    members |->
                      IF removed THEN PreRemovalMembers ELSE CanonicalMembers,
                    admins |-> {"a0"},
                    lifecycle |-> Stable])

(*
  @type: (() => Bool);
*)
addRandomCommit ==
  \E author \in Accounts:
    \E leaf \in { 0, 1, 2 }:
      \E parentPresent \in { TRUE, FALSE }:
        \E sourceEp \in { 0, 1, 4, 5, 6, 7 }:
          \E kind \in { "self_update", "admin_remove", "authorization_fail" }:
            s["nextId"] < 400
              /\ createCommit([id |-> s["nextId"],
                author |-> author,
                leaf |-> leaf,
                parent |-> sourceEp,
                parent_present |-> parentPresent,
                source_epoch |-> sourceEp,
                fork_epoch |-> sourceEp,
                kind |-> kind,
                target |-> "",
                priority |-> Ordinary,
                digest |-> s["nextId"]])

(*
  @type: (() => Bool);
*)
addRandomWitness ==
  \E bid \in DOMAIN (s["branches"]):
    LET (*
      @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
    *)
    b == s["branches"][bid]
    IN
    \E sender \in Accounts:
      \E ep \in (b)["fork_epoch"] - 1 .. (b)["tip_epoch"] + 1:
        \E valid \in { TRUE, FALSE }:
          Cardinality((DOMAIN (s["branches"]))) > 0
            /\ s["nextId"] < 450
            /\ addWitness(bid, sender, ep, valid)

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }, { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => Str);
*)
appDispositionRule(cl_914, m_914, selectedBranch_914, branchMap_914) ==
  IF selectedBranch_914["tip_epoch"] - m_914["mls_epoch"]
    > AppPayloadPastEpochLimit
  THEN Stale
  ELSE IF m_914["payload_ok"]
    /\ selectedBranch_914["id"] \in m_914["decryptable_states"]
  THEN Accepted
  ELSE IF losingBranchDecrypts(cl_914, m_914, branchMap_914)
  THEN Invalidated
  ELSE IF m_914["mls_epoch"] > selectedBranch_914["tip_epoch"]
  THEN Deferred
  ELSE Stale

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Bool);
*)
witnessQuorumMet(b_507) == qualifyingWitnessEpochs(b_507) >= WitnessQuorumEpochs

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => (Int -> Str));
*)
commitDispositionMap(cl_1124, branchMap_1124, commits_1124) ==
  LET (*
    @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == selectedBranchFor(cl_1124, branchMap_1124)
  IN
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA5(acc_1121, cid_1121) ==
    LET (*
      @type: (() => { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str });
    *)
    c == commits_1124[cid_1121]
    IN
    IF (c)["source_epoch"] < cl_1124["retained_anchor"]
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var57 == acc_1121 IN
    LET (*@type: (() => Set(Int)); *) __quint_var58 == DOMAIN __quint_var57 IN
    [
      __quint_var59 \in {cid_1121} \union __quint_var58 |->
        IF __quint_var59 = cid_1121
        THEN Stale
        ELSE (__quint_var57)[__quint_var59]
    ]
    ELSE IF ~((c)["parent_present"])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var60 == acc_1121 IN
    LET (*@type: (() => Set(Int)); *) __quint_var61 == DOMAIN __quint_var60 IN
    [
      __quint_var62 \in {cid_1121} \union __quint_var61 |->
        IF __quint_var62 = cid_1121
        THEN missingParentDisposition(cl_1124, (c))
        ELSE (__quint_var60)[__quint_var62]
    ]
    ELSE IF (c)["kind"] = "authorization_fail"
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var63 == acc_1121 IN
    LET (*@type: (() => Set(Int)); *) __quint_var64 == DOMAIN __quint_var63 IN
    [
      __quint_var65 \in {cid_1121} \union __quint_var64 |->
        IF __quint_var65 = cid_1121
        THEN AuthorizationFailed
        ELSE (__quint_var63)[__quint_var65]
    ]
    ELSE IF (b)["id"] /= 0 /\ cid_1121 \in (b)["commits"]
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var66 == acc_1121 IN
    LET (*@type: (() => Set(Int)); *) __quint_var67 == DOMAIN __quint_var66 IN
    [
      __quint_var68 \in {cid_1121} \union __quint_var67 |->
        IF __quint_var68 = cid_1121
        THEN Accepted
        ELSE (__quint_var66)[__quint_var68]
    ]
    ELSE LET (*@type: (() => (Int -> Str)); *) __quint_var69 == acc_1121 IN
    LET (*@type: (() => Set(Int)); *) __quint_var70 == DOMAIN __quint_var69 IN
    [
      __quint_var71 \in {cid_1121} \union __quint_var70 |->
        IF __quint_var71 = cid_1121
        THEN Accepted
        ELSE (__quint_var69)[__quint_var71]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA5, (SetAsFun({})), (DOMAIN commits_1124)))

(*
  @type: ((Str, Int) => Bool);
*)
deliverBranch(cid_1666, bid_1666) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_1666)
  IN
  (\E c_1635 \in s["clients"]: c_1635["id"] = cid_1666)
    /\ bid_1666 \in DOMAIN (s["branches"])
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [ (cl) EXCEPT !["known"] = (cl)["known"] \union {bid_1666} ] EXCEPT
                !["settled"] = FALSE
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
startPass(cid_1740) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_1740)
  IN
  (\E c_1686 \in s["clients"]: c_1686["id"] = cid_1740)
    /\ (((cl)["phase"] = 0 /\ (cl)["lifecycle"] /= Disbanded)
      /\ (cl)["lifecycle"] /= Reinitialized)
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [
                  [
                    [
                      [
                        [ (cl) EXCEPT !["pass_base"] = (cl)["tip_epoch"] ] EXCEPT
                          !["phase"] = 1
                      ] EXCEPT
                        !["admitted"] = {}
                    ] EXCEPT
                      !["frozen"] = {}
                  ] EXCEPT
                    !["frozen_branches"] = SetAsFun({})
                ] EXCEPT
                  !["selected"] = 0
              ] EXCEPT
                !["settled"] = FALSE
            ])
      ]

(*
  @type: ((Str, Int) => Bool);
*)
admitBranch(cid_1805, bid_1805) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_1805)
  IN
  (\E c_1762 \in s["clients"]: c_1762["id"] = cid_1805)
    /\ bid_1805 \in DOMAIN (s["branches"])
    /\ ((cl)["phase"] = 1 /\ ~(bid_1805 \in (cl)["admitted"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [ (cl) EXCEPT !["admitted"] = (cl)["admitted"] \union {bid_1805} ]
                EXCEPT
                !["settled"] = FALSE
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
cutoff(cid_1861) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_1861)
  IN
  (\E c_1825 \in s["clients"]: c_1825["id"] = cid_1861)
    /\ (cl)["phase"] = 1
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [ (cl) EXCEPT !["phase"] = 2 ] EXCEPT
                  !["frozen"] = (cl)["admitted"]
              ] EXCEPT
                !["frozen_branches"] =
                  snapshotBranches(s["branches"], (cl)["admitted"])
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
settleNoChange(cid_2412) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_2412)
  IN
  (\E c_2375 \in s["clients"]: c_2375["id"] = cid_2412)
    /\ ((cl)["phase"] = 3 /\ (cl)["selected"] = 0)
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [ [ (cl) EXCEPT !["phase"] = 0 ] EXCEPT !["settled"] = TRUE ] EXCEPT
                  !["frozen"] = {}
              ] EXCEPT
                !["admitted"] = {}
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
fairAdvance(cid_2499) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_2499)
  IN
  s["progressEnabled"]
    /\ (\E c_2435 \in s["clients"]: c_2435["id"] = cid_2499)
    /\ (((cl)["phase"] = 0 /\ ~((cl)["known"] \subseteq (cl)["admitted"]))
      /\ (cl)["lifecycle"] = Stable)
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [
                  [
                    [
                      [ (cl) EXCEPT !["pass_base"] = (cl)["tip_epoch"] ] EXCEPT
                        !["admitted"] = (cl)["known"]
                    ] EXCEPT
                      !["frozen"] = (cl)["known"]
                  ] EXCEPT
                    !["frozen_branches"] =
                      snapshotBranches(s["branches"], (cl)["known"])
                ] EXCEPT
                  !["phase"] = 2
              ] EXCEPT
                !["settled"] = FALSE
            ])
      ]

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
witnessScore(b_481) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA6(acc_479, ep_479) == acc_479 + epochWitnessScore(b_481, ep_479)
  IN
  ApaFoldSet(__QUINT_LAMBDA6, 0, (windowEpochs(b_481))))

(*
  @type: ((Str) => Bool);
*)
sweepDeferred(cid_2355) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_2355)
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  reclass == reclassifyClient((cl), (cl)["tip_epoch"], s["commits"])
  IN
  (\E c_2340 \in s["clients"]: c_2340["id"] = cid_2355)
    /\ s' := [ s EXCEPT !["clients"] = updateClient(s["clients"], (reclass)) ]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
appDispositionMap(cl_1158, b_1158, branchMap_1158, appMsgs_1158) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA4(acc_1156, mid_1156) ==
    LET (*@type: (() => (Int -> Str)); *) __quint_var9 == acc_1156 IN
    LET (*@type: (() => Set(Int)); *) __quint_var10 == DOMAIN __quint_var9 IN
    [
      __quint_var11 \in {mid_1156} \union __quint_var10 |->
        IF __quint_var11 = mid_1156
        THEN appDispositionRule(cl_1158, appMsgs_1158[mid_1156], b_1158, branchMap_1158)
        ELSE (__quint_var9)[__quint_var11]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA4, (SetAsFun({})), (DOMAIN appMsgs_1158)))

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
effectiveDepth(b_520) ==
  rawDepth(b_520)
    + (IF witnessQuorumMet(b_520) THEN MaxWitnessOverrideDepth ELSE 0)

(*
  @type: (() => Bool);
*)
deliverRandom ==
  \E cid \in { "c1", "c2" }:
    \E bid \in DOMAIN (s["branches"]):
      Cardinality((DOMAIN (s["branches"]))) > 0 /\ deliverBranch(cid, bid)

(*
  @type: (({ all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Bool);
*)
compareFieldWinner(a_617, b_617) ==
  IF effectiveDepth(a_617) /= effectiveDepth(b_617)
  THEN effectiveDepth(a_617) > effectiveDepth(b_617)
  ELSE IF witnessQuorumMet(a_617) /= witnessQuorumMet(b_617)
  THEN witnessQuorumMet(a_617)
  ELSE IF witnessScore(a_617) /= witnessScore(b_617)
  THEN witnessScore(a_617) > witnessScore(b_617)
  ELSE IF a_617["tip_priority"] /= b_617["tip_priority"]
  THEN a_617["tip_priority"] < b_617["tip_priority"]
  ELSE IF a_617["tip_committer"] /= b_617["tip_committer"]
  THEN accountRank(a_617["tip_committer"]) < accountRank(b_617["tip_committer"])
  ELSE a_617["tip_digest"] < b_617["tip_digest"]

(*
  @type: (() => Bool);
*)
unfairStep ==
  addRandomBranch
    \/ addRandomWitness
    \/ addRandomCommit
    \/ deliverRandom
    \/ disableProgress

(*
  @type: ((Str) => Bool);
*)
applySelected(cid_2149) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_2149)
  IN
  LET (*
    @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == selectedBranchFor((cl), (cl)["frozen_branches"])
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  dispMap == appDispositionMap((cl), (b), (cl)["frozen_branches"], s["appMsgs"])
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  deliveredIds ==
    {
      mid_1980 \in DOMAIN (s["appMsgs"]):
        appDispositionRule((cl), s["appMsgs"][mid_1980], (b), (cl)[
            "frozen_branches"
          ])
            = Accepted
          /\ appMaterializes((cl), s["appMsgs"][mid_1980], (b))
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  invalidatedIds ==
    {
      mid_2001 \in DOMAIN (s["appMsgs"]):
        appDispositionRule((cl), s["appMsgs"][mid_2001], (b), (cl)[
          "frozen_branches"
        ])
          = Invalidated
    }
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  staleIds ==
    {
      mid_2022 \in DOMAIN (s["appMsgs"]):
        appDispositionRule((cl), s["appMsgs"][mid_2022], (b), (cl)[
          "frozen_branches"
        ])
          = Stale
    }
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  updated ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [
                      [
                        [
                          [
                            [
                              [ (cl) EXCEPT !["canonical"] = (b)["id"] ] EXCEPT
                                !["applied"] = (b)["id"]
                            ] EXCEPT
                              !["tip_epoch"] = (b)["tip_epoch"]
                          ] EXCEPT
                            !["members"] = (b)["result_members"]
                        ] EXCEPT
                          !["admins"] = (b)["result_admins"]
                      ] EXCEPT
                        !["lifecycle"] = (b)["result_lifecycle"]
                    ] EXCEPT
                      !["phase"] = 0
                  ] EXCEPT
                    !["frozen"] = {}
                ] EXCEPT
                  !["admitted"] = {}
              ] EXCEPT
                !["settled"] = TRUE
            ] EXCEPT
              !["delivered"] = deliveredIds
          ] EXCEPT
            !["invalidated"] = invalidatedIds
        ] EXCEPT
          !["stale"] = staleIds
      ] EXCEPT
        !["dispositions"] =
          mergeDispositionMaps((commitDispositionMap((cl), (cl)[
            "frozen_branches"
          ], s["commits"])), (dispMap))
    ]
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  reclass == reclassifyClient((updated), (b)["tip_epoch"], s["commits"])
  IN
  (\E c_2108 \in s["clients"]: c_2108["id"] = cid_2149)
    /\ (((cl)["phase"] = 3 /\ (cl)["selected"] /= 0)
      /\ (cl)["selected"] \in DOMAIN ((cl)["frozen_branches"]))
    /\ s' := [ s EXCEPT !["clients"] = updateClient(s["clients"], (reclass)) ]

(*
  @type: (((Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int) => Int);
*)
winnerAt(branchMap_686, ids_686, base_686, anchor_686) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA7(best_684, id_684) ==
    IF best_684 = 0
    THEN id_684
    ELSE IF compareFieldWinner(branchMap_686[id_684], branchMap_686[best_684])
    THEN id_684
    ELSE best_684
  IN
  ApaFoldSet(__QUINT_LAMBDA7, 0, (eligibleSet(branchMap_686, ids_686, base_686, anchor_686))))

(*
  @type: (((Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int) => Int);
*)
selectWinnerAt(branchMap_705, ids_705, base_705, anchor_705) ==
  winnerAt(branchMap_705, ids_705, base_705, anchor_705)

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int }, (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => Int);
*)
modelWinner(cl_725, branchMap_725) ==
  selectWinnerAt(branchMap_725, cl_725["frozen"], cl_725["pass_base"], cl_725[
    "retained_anchor"
  ])

(*
  @type: ((Str) => Bool);
*)
resolve(cid_1926) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_1926)
  IN
  LET (*
    @type: (() => Int);
  *)
  win == modelWinner((cl), (cl)["frozen_branches"])
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  clResolved == [ (cl) EXCEPT !["selected"] = win ]
  IN
  (\E c_1892 \in s["clients"]: c_1892["id"] = cid_1926)
    /\ (cl)["phase"] = 2
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [ (clResolved) EXCEPT !["phase"] = 3 ] EXCEPT
                !["dispositions"] =
                  commitDispositionMap((clResolved), (cl)["frozen_branches"], s[
                    "commits"
                  ])
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
fairSettle(cid_2648) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  cl == clientById(s["clients"], cid_2648)
  IN
  LET (*
    @type: (() => Int);
  *)
  win == modelWinner((cl), (cl)["frozen_branches"])
  IN
  LET (*
    @type: (() => { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b ==
    IF win /= 0 /\ win \in DOMAIN ((cl)["frozen_branches"])
    THEN (cl)["frozen_branches"][(win)]
    ELSE UndefinedBranch
  IN
  LET (*
    @type: (() => Int);
  *)
  newTip == IF win = 0 THEN (cl)["tip_epoch"] ELSE (b)["tip_epoch"]
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  updated ==
    [
      [
        [
          [
            [
              [
                [ [ (cl) EXCEPT !["phase"] = 0 ] EXCEPT !["selected"] = win ] EXCEPT
                  !["applied"] = IF win = 0 THEN (cl)["applied"] ELSE win
              ] EXCEPT
                !["tip_epoch"] = newTip
            ] EXCEPT
              !["members"] =
                IF win = 0 THEN (cl)["members"] ELSE (b)["result_members"]
          ] EXCEPT
            !["admins"] =
              IF win = 0 THEN (cl)["admins"] ELSE (b)["result_admins"]
        ] EXCEPT
          !["lifecycle"] =
            IF win = 0 THEN (cl)["lifecycle"] ELSE (b)["result_lifecycle"]
      ] EXCEPT
        !["settled"] = TRUE
    ]
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), applied: Int, canonical: Int, deferred: Set(Int), delivered: Set(Int), dispositions: (Int -> Str), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, base: Int, canonical_prefix_len: Int, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), id: Str, invalidated: Set(Int), known: Set(Int), lifecycle: Int, members: Set(Str), pass_base: Int, phase: Int, retained_anchor: Int, retained_states: Set(Int), selected: Int, settled: Bool, stale: Set(Int), tip_epoch: Int });
  *)
  reclass == reclassifyClient((updated), (newTip), s["commits"])
  IN
  s["progressEnabled"]
    /\ (\E c_2624 \in s["clients"]: c_2624["id"] = cid_2648)
    /\ (cl)["phase"] = 2
    /\ s' := [ s EXCEPT !["clients"] = updateClient(s["clients"], (reclass)) ]

(*
  @type: (() => Bool);
*)
step ==
  addRandomBranch
    \/ addRandomWitness
    \/ addRandomCommit
    \/ deliverRandom
    \/ fairAdvance("c1")
    \/ fairSettle("c1")
    \/ fairAdvance("c2")
    \/ fairSettle("c2")

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
