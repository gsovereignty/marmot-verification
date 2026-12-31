------------------------------ MODULE convergence ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Int));
*)
WitnessEpochOffsets == { 0, 1, 2, 3, 4, 5, 6, 7, 8 }

(*
  @type: (() => Set(Str));
*)
Accounts == { "a0", "a1", "a2", "a3" }

(*
  @type: (() => Int);
*)
CanonId == 1

(*
  @type: (() => Int);
*)
CanonTip == 6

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
  @type: (() => Set(Int));
*)
BranchEpochOffsets == { 1, 2, 3, 4, 5, 6, 7 }

(*
  @type: (() => Set(Int));
*)
CanonPathOffsets == { 1, 2, 3, 4, 5, 6 }

(*
  @type: (() => Set(Int));
*)
WindowOffsets == { 0, 1, 2, 3, 4, 5 }

(*
  @type: ((Str) => Int);
*)
accountRank(a_593) ==
  IF a_593 = "a0"
  THEN 0
  ELSE IF a_593 = "a1" THEN 1 ELSE IF a_593 = "a2" THEN 2 ELSE 3

(*
  @type: (() => Str);
*)
InvalidSignature == "invalid_signature"

(*
  @type: (() => Str);
*)
AuthorizationFailed == "authorization_failed"

(*
  @type: (() => Int);
*)
Disbanded == 5

(*
  @type: (() => Int);
*)
Reinitialized == 6

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doStart(cl_1429) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  [ cl_1429 EXCEPT !["pass_base"] = cl_1429["tip_epoch"] ] EXCEPT
                    !["phase"] = 1
                ] EXCEPT
                  !["admitted"] = {}
              ] EXCEPT
                !["frozen"] = {}
            ] EXCEPT
              !["frozen_branches"] = SetAsFun({})
          ] EXCEPT
            !["frozen_forks"] = SetAsFun({})
        ] EXCEPT
          !["frozen_canonical"] = cl_1429["canonical"]
      ] EXCEPT
        !["selected"] = 0
    ] EXCEPT
      !["settled"] = FALSE
  ]

(*
  @type: (() => Int);
*)
Privileged == 0

(*
  @type: (() => Int);
*)
Stable == 0

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }));
*)
updateClient(clients_1734, nc_1734) ==
  {
    (IF c_1732["id"] = nc_1734["id"] THEN nc_1734 ELSE c_1732):
      c_1732 \in clients_1734
  }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
rawDepth(c_552, forkEp_552) == c_552["tip_epoch"] - forkEp_552

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int)) => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
*)
snapshotBranches(branchMap_841, ids_841) ==
  (LET (*
    @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int) => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  __QUINT_LAMBDA1(acc_839, id_839) ==
    IF id_839 \in DOMAIN branchMap_841
    THEN LET (*
      @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
    *)
    __quint_var6 == acc_839
    IN
    LET (*@type: (() => Set(Int)); *) __quint_var7 == DOMAIN __quint_var6 IN
    [
      __quint_var8 \in {id_839} \union __quint_var7 |->
        IF __quint_var8 = id_839
        THEN branchMap_841[id_839]
        ELSE (__quint_var6)[__quint_var8]
    ]
    ELSE acc_839
  IN
  ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), ids_841))

VARIABLE
  (*
    @type: { appMsgs: (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }), branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), clients: Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), commits: (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), nextId: Int, progressEnabled: Bool };
  *)
  s

(*
  @type: (() => Int);
*)
MaxRewind == 5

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
  @type: (() => Str);
*)
Accepted == "accepted"

(*
  @type: (() => Str);
*)
Deferred == "deferred"

(*
  @type: (() => Str);
*)
Stale == "stale"

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

(*
  @type: (() => Str);
*)
Invalidated == "invalidated"

(*
  @type: (() => Int);
*)
Recovering == 3

(*
  @type: (() => Int);
*)
Ordinary == 1

(*
  @type: (() => Str);
*)
InvalidEncoding == "invalid_encoding"

(*
  @type: ((Int, Int, Int) => Set(Int));
*)
ownCommitIds(id_133, forkEp_133, tipEp_133) ==
  {
    (id_133 * 1000 + e_131):
      e_131 \in
        {
          e_123 \in { (forkEp_133 + k_117): k_117 \in BranchEpochOffsets }:
            e_123 <= tipEp_133
        }
  }

(*
  @type: ((Int, (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => (Int -> Str));
*)
commitRejections(anchor_1059, pool_1059) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA0(acc_1057, cid_1057) ==
    IF (pool_1059[cid_1057]["source_epoch"] >= anchor_1059
        /\ pool_1059[cid_1057]["parent_present"])
      /\ pool_1059[cid_1057]["kind"] = "bad_signature"
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var0 == acc_1057 IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {cid_1057} \union __quint_var1 |->
        IF __quint_var2 = cid_1057
        THEN InvalidSignature
        ELSE (__quint_var0)[__quint_var2]
    ]
    ELSE IF (pool_1059[cid_1057]["source_epoch"] >= anchor_1059
        /\ pool_1059[cid_1057]["parent_present"])
      /\ pool_1059[cid_1057]["kind"] = "authorization_fail"
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var3 == acc_1057 IN
    LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
    [
      __quint_var5 \in {cid_1057} \union __quint_var4 |->
        IF __quint_var5 = cid_1057
        THEN AuthorizationFailed
        ELSE (__quint_var3)[__quint_var5]
    ]
    ELSE acc_1057
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN pool_1059)))

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Bool);
*)
terminal(cl_1392) ==
  cl_1392["lifecycle"] = Disbanded \/ cl_1392["lifecycle"] = Reinitialized

(*
  @type: ((Str) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
mkInitialClient(id_222) ==
  [id |-> id_222,
    canonical |-> CanonId,
    tip_epoch |-> CanonTip,
    retained_anchor |-> 1,
    known |-> {(CanonId)},
    admitted |-> {},
    pass_base |-> CanonTip,
    phase |-> 0,
    frozen |-> {},
    frozen_branches |-> SetAsFun({}),
    frozen_canonical |-> CanonId,
    frozen_forks |-> SetAsFun({}),
    selected |-> 0,
    view_ids |-> {},
    commit_disp |-> SetAsFun({}),
    msg_disp |-> SetAsFun({}),
    commit_rejections |-> SetAsFun({}),
    msg_rejections |-> SetAsFun({}),
    delivered |-> {},
    withdrawn |-> {},
    settled |-> TRUE,
    full_pass |-> FALSE,
    passes |-> 0,
    lifecycle |-> Stable,
    members |-> CanonicalMembers,
    admins |-> CanonicalAdmins]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Set(Int));
*)
pathCommits(b_282) ==
  IF b_282["id"] = CanonId
  THEN b_282["commits"]
  ELSE {
    (CanonId * 1000 + k_275):
      k_275 \in { k_267 \in CanonPathOffsets: k_267 <= b_282["fork_epoch"] }
  }
    \union b_282["commits"]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
divergenceEpoch(a_332, b_332) ==
  IF a_332["id"] = b_332["id"]
  THEN a_332["tip_epoch"]
  ELSE IF a_332["id"] = CanonId
  THEN b_332["fork_epoch"]
  ELSE IF b_332["id"] = CanonId
  THEN a_332["fork_epoch"]
  ELSE IF a_332["fork_epoch"] < b_332["fork_epoch"]
  THEN a_332["fork_epoch"]
  ELSE b_332["fork_epoch"]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Set(Str));
*)
chainWitnessSenders(canon_447, c_447, ep_447) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  src ==
    IF c_447["id"] /= CanonId /\ ep_447 <= c_447["fork_epoch"]
    THEN canon_447
    ELSE c_447
  IN
  {
    (w_444["sender_account"]):
      w_444 \in
        {
          w_438 \in (src)["witnesses"]:
            w_438["valid_payload"] /\ w_438["branch_epoch"] = ep_447
        }
  }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Set(Int));
*)
scoredEpochs(c_470, forkEp_470) ==
  {
    ep_468 \in { (c_470["tip_epoch"] - o_462): o_462 \in WindowOffsets }:
      ep_468 > forkEp_470
  }

(*
  @type: (({ decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
addAppMessage(m_2128) ==
  (\A id_2112 \in DOMAIN (s["appMsgs"]): id_2112 /= m_2128["id"])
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
              __quint_var17 \in {m_2128["id"]} \union __quint_var16 |->
                IF __quint_var17 = m_2128["id"]
                THEN m_2128
                ELSE (__quint_var15)[__quint_var17]
            ]
      ]

(*
  @type: (({ author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Bool);
*)
createCommit(c_2764) ==
  (\A id_2725 \in DOMAIN (s["commits"]): id_2725 /= c_2764["id"])
    /\ c_2764["id"] < 1000
    /\ s'
      := [
        [
          s EXCEPT
            !["commits"] =
              LET (*
                @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
              *)
              __quint_var21 == s["commits"]
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var22 == DOMAIN __quint_var21
              IN
              [
                __quint_var23 \in {c_2764["id"]} \union __quint_var22 |->
                  IF __quint_var23 = c_2764["id"]
                  THEN c_2764
                  ELSE (__quint_var21)[__quint_var23]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_2764["id"] >= s["nextId"]
            THEN c_2764["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
disableProgress == s' := [ s EXCEPT !["progressEnabled"] = FALSE ]

(*
  @type: ((Int, Str, Int, Bool) => Bool);
*)
addWitness(branchId_2037, sender_2037, ep_2037, valid_2037) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == s["branches"][branchId_2037]
  IN
  LET (*
    @type: (() => { branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool });
  *)
  w ==
    [message_id |-> s["nextId"],
      sender_account |-> sender_2037,
      branch_epoch |-> ep_2037,
      valid_payload |-> valid_2037]
  IN
  branchId_2037 \in DOMAIN (s["branches"])
    /\ s'
      := [
        [
          [
            s EXCEPT
              !["branches"] =
                LET (*
                  @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
                *)
                __quint_var33 == s["branches"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var34 == DOMAIN __quint_var33
                IN
                [
                  __quint_var35 \in {branchId_2037} \union __quint_var34 |->
                    IF __quint_var35 = branchId_2037
                    THEN [
                      (b) EXCEPT
                        !["witnesses"] = (b)["witnesses"] \union {(w)}
                    ]
                    ELSE (__quint_var33)[__quint_var35]
                ]
          ] EXCEPT
            !["clients"] =
              {
                (IF branchId_2037 \in cl_2022["known"]
                THEN [
                  [ cl_2022 EXCEPT !["settled"] = FALSE ] EXCEPT
                    !["full_pass"] = FALSE
                ]
                ELSE cl_2022):
                  cl_2022 \in s["clients"]
              }
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: ((Int) => Bool);
*)
supplyParent(cid_3015) ==
  LET (*
    @type: (() => { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str });
  *)
  c == s["commits"][cid_3015]
  IN
  LET (*
    @type: (() => Bool);
  *)
  replays ==
    ((c)["kind"] = "valid" /\ (c)["source_epoch"] >= 1)
      /\ (c)["source_epoch"] <= CanonTip
  IN
  cid_3015 \in DOMAIN (s["commits"])
    /\ ~((c)["parent_present"])
    /\ s'
      := (IF replays
      THEN [
        [
          [
            [
              s EXCEPT
                !["commits"] =
                  (LET (*
                    @type: (((Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), Int) => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                  *)
                  __QUINT_LAMBDA10(acc_2906, k_2906) ==
                    LET (*
                      @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                    *)
                    __quint_var42 == acc_2906
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var43 == DOMAIN __quint_var42
                    IN
                    [
                      __quint_var44 \in {k_2906} \union __quint_var43 |->
                        IF __quint_var44 = k_2906
                        THEN s["commits"][k_2906]
                        ELSE (__quint_var42)[__quint_var44]
                    ]
                  IN
                  ApaFoldSet(__QUINT_LAMBDA10, (SetAsFun({})), (DOMAIN (s[
                    "commits"
                  ])
                    \ {cid_3015})))
            ] EXCEPT
              !["branches"] =
                LET (*
                  @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
                *)
                __quint_var45 == s["branches"]
                IN
                LET (*
                  @type: (() => Set(Int));
                *)
                __quint_var46 == DOMAIN __quint_var45
                IN
                [
                  __quint_var47 \in {s["nextId"]} \union __quint_var46 |->
                    IF __quint_var47 = s["nextId"]
                    THEN [id |-> s["nextId"],
                      commits |-> {cid_3015},
                      fork_epoch |-> (c)["source_epoch"],
                      tip_epoch |-> (c)["source_epoch"] + 1,
                      tip_priority |-> (c)["priority"],
                      tip_committer |-> (c)["author"],
                      tip_digest |-> (c)["digest"],
                      witnesses |-> {},
                      all_self_update |-> TRUE,
                      result_members |->
                        IF (c)["source_epoch"] < CanonTip
                        THEN PreRemovalMembers
                        ELSE CanonicalMembers,
                      result_admins |-> CanonicalAdmins,
                      result_lifecycle |-> Stable]
                    ELSE (__quint_var45)[__quint_var47]
                ]
          ] EXCEPT
            !["clients"] =
              {
                ([
                  [
                    [
                      cl_2987 EXCEPT
                        !["known"] = cl_2987["known"] \union {s["nextId"]}
                    ] EXCEPT
                      !["settled"] = FALSE
                  ] EXCEPT
                    !["full_pass"] = FALSE
                ]):
                  cl_2987 \in s["clients"]
              }
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]
      ELSE [
        s EXCEPT
          !["commits"] =
            LET (*
              @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
            *)
            __quint_var48 == s["commits"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var49 == DOMAIN __quint_var48
            IN
            [
              __quint_var50 \in {cid_3015} \union __quint_var49 |->
                IF __quint_var50 = cid_3015
                THEN [ (c) EXCEPT !["parent_present"] = TRUE ]
                ELSE (__quint_var48)[__quint_var50]
            ]
      ])

(*
  @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
*)
CanonChain ==
  [id |-> CanonId,
    commits |-> ownCommitIds((CanonId), 0, (CanonTip)),
    fork_epoch |-> 0,
    tip_epoch |-> CanonTip,
    tip_priority |-> Privileged,
    tip_committer |-> "a0",
    tip_digest |-> 6,
    witnesses |-> {},
    all_self_update |-> FALSE,
    result_members |-> CanonicalMembers,
    result_admins |-> CanonicalAdmins,
    result_lifecycle |-> Stable]

(*
  @type: ((Int, Int, Int, Int) => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
*)
preparedChain(id_3247, forkEp_3247, tipEp_3247, digest_3247) ==
  [id |-> id_3247,
    commits |-> ownCommitIds(id_3247, forkEp_3247, tipEp_3247),
    fork_epoch |-> forkEp_3247,
    tip_epoch |-> tipEp_3247,
    tip_priority |-> Privileged,
    tip_committer |-> "a0",
    tip_digest |-> digest_3247,
    witnesses |-> {},
    all_self_update |-> FALSE,
    result_members |-> CanonicalMembers,
    result_admins |-> CanonicalAdmins,
    result_lifecycle |-> Stable]

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
decryptsOn(view_1104, target_1104, m_1104) ==
  m_1104["mls_epoch"] <= target_1104["tip_epoch"]
    /\ (\E id_1101 \in m_1104["decryptable_states"]:
      id_1101 \in DOMAIN view_1104
        /\ (id_1101 = target_1104["id"]
          \/ m_1104["mls_epoch"]
            <= divergenceEpoch(target_1104, view_1104[id_1101])))

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), Str) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
clientById(clients_1711, id_1711) ==
  (LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA2(acc_1709, c_1709) == c_1709
  IN
  ApaFoldSet(__QUINT_LAMBDA2, (mkInitialClient("?")), {
    c_1702 \in clients_1711:
      c_1702["id"] = id_1711
  }))

(*
  @type: (() => Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }));
*)
init_clients == { (mkInitialClient(id_3257)): id_3257 \in { "c1", "c2" } }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int) => Bool);
*)
candidateEligible(cur_364, c_364, base_364, anchor_364) ==
  c_364["id"] = cur_364["id"]
    \/ (divergenceEpoch(cur_364, c_364) >= anchor_364
      /\ base_364 - divergenceEpoch(cur_364, c_364) <= MaxRewind)

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Set({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => Int);
*)
commonFork(cur_400, cands_400) ==
  (LET (*
    @type: ((Int, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
  *)
  __QUINT_LAMBDA3(acc_398, c_398) ==
    IF divergenceEpoch(cur_400, c_398) < acc_398
    THEN divergenceEpoch(cur_400, c_398)
    ELSE acc_398
  IN
  ApaFoldSet(__QUINT_LAMBDA3, cur_400["tip_epoch"], {
    c_381 \in cands_400:
      c_381["id"] /= cur_400["id"]
  }))

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Bool);
*)
witnessQuorumMet(canon_540, c_540, forkEp_540) ==
  Cardinality({
    ep_535 \in scoredEpochs(c_540, forkEp_540):
      Cardinality((chainWitnessSenders(canon_540, c_540, ep_535)))
        >= WitnessQuorumSendersPerEpoch
  })
    >= WitnessQuorumEpochs

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int) => Bool);
*)
chainLiveEligible(cur_865, c_865, tip_865, anchor_865) ==
  divergenceEpoch(cur_865, c_865) >= anchor_865
    /\ tip_865 - divergenceEpoch(cur_865, c_865) <= MaxRewind

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doCutoff(cl_1556, branches_1556) ==
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  snap ==
    snapshotBranches(branches_1556, (cl_1556["admitted"]
      \union { (CanonId), cl_1556["canonical"] }))
  IN
  [
    [
      [
        [ cl_1556 EXCEPT !["phase"] = 2 ] EXCEPT
          !["frozen"] = cl_1556["admitted"]
      ] EXCEPT
        !["frozen_branches"] = snap
    ] EXCEPT
      !["frozen_forks"] =
        (LET (*
          @type: (((Int -> Int), Int) => (Int -> Int));
        *)
        __QUINT_LAMBDA4(acc_1552, id_1552) ==
          LET (*@type: (() => (Int -> Int)); *) __quint_var9 == acc_1552 IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var10 == DOMAIN __quint_var9
          IN
          [
            __quint_var11 \in {id_1552} \union __quint_var10 |->
              IF __quint_var11 = id_1552
              THEN divergenceEpoch((snap)[cl_1556["canonical"]], (snap)[id_1552])
              ELSE (__quint_var9)[__quint_var11]
          ]
        IN
        ApaFoldSet(__QUINT_LAMBDA4, (SetAsFun({})), cl_1556["admitted"]))
  ]

(*
  @type: (({ admins: Set(Str), all_self_update: Bool, committer: Str, digest: Int, fork_epoch: Int, lifecycle: Int, members: Set(Str), priority: Int, tip_epoch: Int }) => Bool);
*)
addBranch(spec_1853) ==
  spec_1853["fork_epoch"] >= 1
    /\ spec_1853["fork_epoch"] <= CanonTip
    /\ spec_1853["tip_epoch"] > spec_1853["fork_epoch"]
    /\ (\A id_1772 \in DOMAIN (s["branches"]):
      s["branches"][id_1772]["tip_digest"] /= spec_1853["digest"])
    /\ s["nextId"] < 500
    /\ s'
      := [
        [
          s EXCEPT
            !["branches"] =
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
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
                    commits |->
                      ownCommitIds(s["nextId"], spec_1853["fork_epoch"], spec_1853[
                        "tip_epoch"
                      ]),
                    fork_epoch |-> spec_1853["fork_epoch"],
                    tip_epoch |-> spec_1853["tip_epoch"],
                    tip_priority |-> spec_1853["priority"],
                    tip_committer |-> spec_1853["committer"],
                    tip_digest |-> spec_1853["digest"],
                    witnesses |-> {},
                    all_self_update |-> spec_1853["all_self_update"],
                    result_members |-> spec_1853["members"],
                    result_admins |-> spec_1853["admins"],
                    result_lifecycle |-> spec_1853["lifecycle"]]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
epochWitnessScore(canon_492, c_492, ep_492) ==
  LET (*
    @type: (() => Int);
  *)
  n == Cardinality((chainWitnessSenders(canon_492, c_492, ep_492)))
  IN
  IF n < WitnessQuorumSendersPerEpoch THEN n ELSE WitnessQuorumSendersPerEpoch

(*
  @type: (() => Bool);
*)
addRandomAppMessage ==
  \E b1 \in DOMAIN (s["branches"]):
    \E b2 \in DOMAIN (s["branches"]):
      \E ep \in 1 .. 10:
        \E ok \in { TRUE, FALSE }:
          \E none \in 0 .. 4:
            Cardinality((DOMAIN (s["appMsgs"]))) < 4
              /\ addAppMessage([id |-> Cardinality((DOMAIN (s["appMsgs"]))) + 1,
                mls_epoch |-> ep,
                sender |-> "a0",
                leaf |-> 0,
                payload_ok |-> ok \/ none > 1,
                decryptable_states |-> IF none = 0 THEN {} ELSE { b1, b2 }])

(*
  @type: (() => Bool);
*)
addRandomCommit ==
  \E author \in Accounts:
    \E leaf \in { 0, 1, 2 }:
      \E parentPresent \in { TRUE, FALSE }:
        \E sourceEp \in { 0, 1, 3, 5, 6, 8 }:
          \E kind \in { "valid", "authorization_fail", "bad_signature" }:
            Cardinality((DOMAIN (s["commits"]))) < 4
              /\ s["nextId"] < 400
              /\ createCommit([id |-> s["nextId"],
                author |-> author,
                leaf |-> leaf,
                parent |-> 0,
                parent_present |-> parentPresent /\ kind /= "valid",
                source_epoch |-> sourceEp,
                fork_epoch |-> sourceEp,
                kind |-> kind,
                target |-> "",
                priority |-> Ordinary,
                digest |-> 50 + s["nextId"]])

(*
  @type: (() => Bool);
*)
addRandomWitness ==
  \E bid \in DOMAIN (s["branches"]):
    \E sender \in Accounts:
      \E ep \in {
        e_2073 \in
          {
            (s["branches"][bid]["fork_epoch"] + k_2059):
              k_2059 \in WitnessEpochOffsets
          }:
          e_2073 <= s["branches"][bid]["tip_epoch"] + 1
      }:
        \E valid \in { TRUE, TRUE, FALSE }:
          s["nextId"] < 450 /\ addWitness(bid, sender, ep, valid)

(*
  @type: (() => Bool);
*)
supplyRandomParent == \E cid \in DOMAIN (s["commits"]): supplyParent(cid)

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
decryptsSomewhere(view_1124, m_1124) ==
  \E id_1122 \in DOMAIN view_1124:
    decryptsOn(view_1124, view_1124[id_1122], m_1124)

(*
  @type: (() => Bool);
*)
init ==
  s
      = [branches |->
          LET (*
            @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
          *)
          __quint_var18 == SetAsFun({})
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var19 == DOMAIN __quint_var18
          IN
          [
            __quint_var20 \in {(CanonId)} \union __quint_var19 |->
              IF __quint_var20 = CanonId
              THEN CanonChain
              ELSE (__quint_var18)[__quint_var20]
          ],
        commits |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        clients |-> { (mkInitialClient("c1")), (mkInitialClient("c2")) },
        nextId |-> 100,
        progressEnabled |-> TRUE]

(*
  @type: (() => Bool);
*)
initPartition ==
  s'
      := [branches |->
          LET (*
            @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
          *)
          __quint_var30 ==
            LET (*
              @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
            *)
            __quint_var27 ==
              LET (*
                @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
              *)
              __quint_var24 == SetAsFun({})
              IN
              LET (*
                @type: (() => Set(Int));
              *)
              __quint_var25 == DOMAIN __quint_var24
              IN
              [
                __quint_var26 \in {(CanonId)} \union __quint_var25 |->
                  IF __quint_var26 = CanonId
                  THEN CanonChain
                  ELSE (__quint_var24)[__quint_var26]
              ]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var28 == DOMAIN __quint_var27
            IN
            [
              __quint_var29 \in {100} \union __quint_var28 |->
                IF __quint_var29 = 100
                THEN preparedChain(100, 6, 7, 21)
                ELSE (__quint_var27)[__quint_var29]
            ]
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var31 == DOMAIN __quint_var30
          IN
          [
            __quint_var32 \in {101} \union __quint_var31 |->
              IF __quint_var32 = 101
              THEN preparedChain(101, 1, 8, 22)
              ELSE (__quint_var30)[__quint_var32]
          ],
        commits |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        clients |-> init_clients,
        nextId |-> 102,
        progressEnabled |-> TRUE]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
effectiveDepth(canon_572, c_572, forkEp_572) ==
  rawDepth(c_572, forkEp_572)
    + (IF witnessQuorumMet(canon_572, c_572, forkEp_572)
    THEN MaxWitnessOverrideDepth
    ELSE 0)

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int, Int) => Set(Int));
*)
eligibleIds(branchMap_733, ids_733, curId_733, base_733, anchor_733) ==
  {
    id_731 \in ids_733 \union {curId_733}:
      id_731 \in DOMAIN branchMap_733
        /\ candidateEligible(branchMap_733[curId_733], branchMap_733[id_731], base_733,
        anchor_733)
  }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int, Int) => Str);
*)
chainCommitDisposition(cur_892, c_892, cid_892, tip_892, anchor_892) ==
  IF cid_892 \in pathCommits(cur_892)
  THEN Accepted
  ELSE IF chainLiveEligible(cur_892, c_892, tip_892, anchor_892)
  THEN Deferred
  ELSE Stale

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doAdmit(cl_1500, branches_1500, bid_1500) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  cur == branches_1500[cl_1500["canonical"]]
  IN
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  c == branches_1500[bid_1500]
  IN
  LET (*
    @type: (() => Bool);
  *)
  forcesRecovery ==
    (bid_1500 /= cl_1500["canonical"]
        /\ candidateEligible((cur), (c), cl_1500["pass_base"], cl_1500[
          "retained_anchor"
        ]))
      /\ (divergenceEpoch((cur), (c)) < (cur)["tip_epoch"]
        \/ (c)["result_lifecycle"] = Disbanded)
  IN
  [
    [ cl_1500 EXCEPT !["admitted"] = cl_1500["admitted"] \union {bid_1500} ] EXCEPT
      !["lifecycle"] =
        IF forcesRecovery THEN Recovering ELSE cl_1500["lifecycle"]
  ]

(*
  @type: (() => Bool);
*)
addRandomBranch ==
  \E forkEp \in 1 .. CanonTip:
    \E len \in 1 .. 7:
      \E prio \in { (Ordinary), (Privileged) }:
        \E committer \in Accounts:
          \E digest \in 10 .. 40:
            \E selfOnly \in { TRUE, FALSE }:
              \E removes \in { TRUE, FALSE }:
                \E ending \in 0 .. 5:
                  Cardinality((DOMAIN (s["branches"]))) < 6
                    /\ addBranch([fork_epoch |-> forkEp,
                      tip_epoch |-> forkEp + len,
                      priority |-> IF selfOnly THEN Ordinary ELSE prio,
                      committer |-> committer,
                      digest |-> digest,
                      all_self_update |-> selfOnly,
                      members |->
                        IF forkEp < CanonTip /\ (selfOnly \/ ~removes)
                        THEN PreRemovalMembers
                        ELSE CanonicalMembers,
                      admins |-> CanonicalAdmins,
                      lifecycle |->
                        IF ending = 0 /\ ~selfOnly THEN Disbanded ELSE Stable])

(*
  @type: ((Str, Int) => Bool);
*)
deliverBranch(cid_2256, bid_2256) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2256)
  IN
  (\E c_2222 \in s["clients"]: c_2222["id"] = cid_2256)
    /\ bid_2256 \in DOMAIN (s["branches"])
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [ (cl) EXCEPT !["known"] = (cl)["known"] \union {bid_2256} ] EXCEPT
                  !["settled"] = FALSE
              ] EXCEPT
                !["full_pass"] = FALSE
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
startPass(cid_2328) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2328)
  IN
  (\E c_2304 \in s["clients"]: c_2304["id"] = cid_2328)
    /\ ((cl)["phase"] = 0 /\ ~(terminal((cl))))
    /\ s'
      := [ s EXCEPT !["clients"] = updateClient(s["clients"], (doStart((cl)))) ]

(*
  @type: ((Str) => Bool);
*)
cutoff(cid_2436) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2436)
  IN
  (\E c_2413 \in s["clients"]: c_2413["id"] = cid_2436)
    /\ (cl)["phase"] = 1
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doCutoff((cl), s["branches"])))
      ]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
witnessScore(canon_515, c_515, forkEp_515) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA5(acc_513, ep_513) ==
    acc_513 + epochWitnessScore(canon_515, c_515, ep_513)
  IN
  ApaFoldSet(__QUINT_LAMBDA5, 0, (scoredEpochs(c_515, forkEp_515))))

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Str);
*)
msgDisposition(view_1158, cur_1158, tip_1158, m_1158) ==
  IF tip_1158 - m_1158["mls_epoch"] > AppPayloadPastEpochLimit
  THEN Stale
  ELSE IF decryptsOn(view_1158, cur_1158, m_1158)
  THEN Accepted
  ELSE IF decryptsSomewhere(view_1158, m_1158) THEN Invalidated ELSE Deferred

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
msgRejected(view_1185, tip_1185, m_1185) ==
  (~(m_1185["payload_ok"]) /\ decryptsSomewhere(view_1185, m_1185))
    /\ tip_1185 - m_1185["mls_epoch"] <= AppPayloadPastEpochLimit

(*
  @type: (() => Bool);
*)
deliverRandom ==
  \E cid \in { "c1", "c2" }:
    \E bid \in DOMAIN (s["branches"]):
      ~(bid \in (clientById(s["clients"], cid))["known"])
        /\ deliverBranch(cid, bid)

(*
  @type: ((Str, Int) => Bool);
*)
admitBranch(cid_2393, bid_2393) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2393)
  IN
  (\E c_2350 \in s["clients"]: c_2350["id"] = cid_2393)
    /\ bid_2393 \in DOMAIN (s["branches"])
    /\ (((cl)["phase"] = 1 /\ bid_2393 \in (cl)["known"])
      /\ ~(bid_2393 \in (cl)["admitted"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doAdmit((cl), s["branches"], bid_2393)))
      ]

(*
  @type: ((Str) => Bool);
*)
collectPass(cid_2598) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2598)
  IN
  \E batch \in SUBSET ((cl)["known"]):
    (((cl)["phase"] = 0 /\ ~(terminal((cl))))
        /\ ~((cl)["settled"] /\ (cl)["full_pass"]))
      /\ s'
        := [
          s EXCEPT
            !["clients"] =
              updateClient(s["clients"], (doCutoff(((LET (*
                @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
              *)
              __QUINT_LAMBDA8(acc_2585, bid_2585) ==
                doAdmit(acc_2585, s["branches"], bid_2585)
              IN
              ApaFoldSet(__QUINT_LAMBDA8, (doStart((cl))), batch))), s[
                "branches"
              ])))
        ]

(*
  @type: ((Str) => Bool);
*)
fairAdvance(cid_2699) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2699)
  IN
  s["progressEnabled"]
    /\ (((cl)["phase"] = 0 /\ ~(terminal((cl))))
      /\ ~((cl)["settled"] /\ (cl)["full_pass"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doCutoff(((LET (*
              @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
            *)
            __QUINT_LAMBDA9(acc_2687, bid_2687) ==
              doAdmit(acc_2687, s["branches"], bid_2687)
            IN
            ApaFoldSet(__QUINT_LAMBDA9, (doStart((cl))), (cl)["known"]))), s[
              "branches"
            ])))
      ]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Bool);
*)
beats(canon_695, forkEp_695, a_695, b_695) ==
  IF effectiveDepth(canon_695, a_695, forkEp_695)
    /= effectiveDepth(canon_695, b_695, forkEp_695)
  THEN effectiveDepth(canon_695, a_695, forkEp_695)
    > effectiveDepth(canon_695, b_695, forkEp_695)
  ELSE IF witnessQuorumMet(canon_695, a_695, forkEp_695)
    /= witnessQuorumMet(canon_695, b_695, forkEp_695)
  THEN witnessQuorumMet(canon_695, a_695, forkEp_695)
  ELSE IF witnessScore(canon_695, a_695, forkEp_695)
    /= witnessScore(canon_695, b_695, forkEp_695)
  THEN witnessScore(canon_695, a_695, forkEp_695)
    > witnessScore(canon_695, b_695, forkEp_695)
  ELSE IF a_695["tip_priority"] /= b_695["tip_priority"]
  THEN a_695["tip_priority"] < b_695["tip_priority"]
  ELSE IF a_695["tip_committer"] /= b_695["tip_committer"]
  THEN accountRank(a_695["tip_committer"]) < accountRank(b_695["tip_committer"])
  ELSE a_695["tip_digest"] < b_695["tip_digest"]

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, Int, Int, (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => (Int -> Str));
*)
commitDispositions(view_988, curId_988, tip_988, anchor_988, pool_988) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  cur == view_988[curId_988]
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  chainPart ==
    (LET (*
      @type: (((Int -> Str), Int) => (Int -> Str));
    *)
    __QUINT_LAMBDA12(acc_941, id_941) ==
      (LET (*
        @type: (((Int -> Str), Int) => (Int -> Str));
      *)
      __QUINT_LAMBDA11(inner_939, cid_939) ==
        LET (*@type: (() => (Int -> Str)); *) __quint_var51 == inner_939 IN
        LET (*
          @type: (() => Set(Int));
        *)
        __quint_var52 == DOMAIN __quint_var51
        IN
        [
          __quint_var53 \in {cid_939} \union __quint_var52 |->
            IF __quint_var53 = cid_939
            THEN chainCommitDisposition((cur), view_988[id_941], cid_939, tip_988,
            anchor_988)
            ELSE (__quint_var51)[__quint_var53]
        ]
      IN
      ApaFoldSet(__QUINT_LAMBDA11, acc_941, view_988[id_941]["commits"]))
    IN
    ApaFoldSet(__QUINT_LAMBDA12, (SetAsFun({})), (DOMAIN view_988)))
  IN
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA13(acc_984, cid_984) ==
    IF pool_988[cid_984]["source_epoch"] < anchor_988
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var54 == acc_984 IN
    LET (*@type: (() => Set(Int)); *) __quint_var55 == DOMAIN __quint_var54 IN
    [
      __quint_var56 \in {cid_984} \union __quint_var55 |->
        IF __quint_var56 = cid_984
        THEN Stale
        ELSE (__quint_var54)[__quint_var56]
    ]
    ELSE IF ~(pool_988[cid_984]["parent_present"])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var57 == acc_984 IN
    LET (*@type: (() => Set(Int)); *) __quint_var58 == DOMAIN __quint_var57 IN
    [
      __quint_var59 \in {cid_984} \union __quint_var58 |->
        IF __quint_var59 = cid_984
        THEN IF tip_988 - pool_988[cid_984]["source_epoch"] > MaxRewind
        THEN Stale
        ELSE Deferred
        ELSE (__quint_var57)[__quint_var59]
    ]
    ELSE acc_984
  IN
  ApaFoldSet(__QUINT_LAMBDA13, (chainPart), (DOMAIN pool_988)))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, Int, (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
msgDispositions(view_1229, curId_1229, tip_1229, msgs_1229) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA6(acc_1227, mid_1227) ==
    IF msgRejected(view_1229, tip_1229, msgs_1229[mid_1227])
    THEN acc_1227
    ELSE LET (*@type: (() => (Int -> Str)); *) __quint_var36 == acc_1227 IN
    LET (*@type: (() => Set(Int)); *) __quint_var37 == DOMAIN __quint_var36 IN
    [
      __quint_var38 \in {mid_1227} \union __quint_var37 |->
        IF __quint_var38 = mid_1227
        THEN msgDisposition(view_1229, view_1229[curId_1229], tip_1229, msgs_1229[
          mid_1227
        ])
        ELSE (__quint_var36)[__quint_var38]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA6, (SetAsFun({})), (DOMAIN msgs_1229)))

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
msgRejections(view_1263, tip_1263, msgs_1263) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA7(acc_1261, mid_1261) ==
    IF msgRejected(view_1263, tip_1263, msgs_1263[mid_1261])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var39 == acc_1261 IN
    LET (*@type: (() => Set(Int)); *) __quint_var40 == DOMAIN __quint_var39 IN
    [
      __quint_var41 \in {mid_1261} \union __quint_var40 |->
        IF __quint_var41 = mid_1261
        THEN InvalidEncoding
        ELSE (__quint_var39)[__quint_var41]
    ]
    ELSE acc_1261
  IN
  ApaFoldSet(__QUINT_LAMBDA7, (SetAsFun({})), (DOMAIN msgs_1263)))

(*
  @type: (() => Bool);
*)
unfairStep ==
  addRandomBranch
    \/ addRandomWitness
    \/ addRandomCommit
    \/ addRandomAppMessage
    \/ deliverRandom
    \/ disableProgress

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int, Int) => Int);
*)
selectWinner(branchMap_790, ids_790, curId_790, base_790, anchor_790) ==
  LET (*
    @type: (() => Set(Int));
  *)
  elig == eligibleIds(branchMap_790, ids_790, curId_790, base_790, anchor_790)
  IN
  LET (*
    @type: (() => Int);
  *)
  forkEp ==
    commonFork(branchMap_790[curId_790], {
      (branchMap_790[id_764]):
        id_764 \in elig
    })
  IN
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA14(best_786, id_786) ==
    IF beats(branchMap_790[(CanonId)], (forkEp), branchMap_790[id_786], branchMap_790[
      best_786
    ])
    THEN id_786
    ELSE best_786
  IN
  ApaFoldSet(__QUINT_LAMBDA14, curId_790, (elig)))

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Int);
*)
modelWinner(cl_811) ==
  selectWinner(cl_811["frozen_branches"], cl_811["frozen"], cl_811[
    "frozen_canonical"
  ], cl_811["pass_base"], cl_811["retained_anchor"])

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
classify(cl_1376, branches_1376, pool_1376, msgs_1376) ==
  LET (*
    @type: (() => Set(Int));
  *)
  ids ==
    {
      id_1294 \in cl_1376["known"] \union { (CanonId), cl_1376["canonical"] }:
        id_1294 \in DOMAIN branches_1376
    }
  IN
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  view == snapshotBranches(branches_1376, (ids))
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  md ==
    msgDispositions((view), cl_1376["canonical"], cl_1376["tip_epoch"], msgs_1376)
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  nowDelivered == { mid_1319 \in DOMAIN md: (md)[mid_1319] = Accepted }
  IN
  [
    [
      [
        [
          [
            [
              [ cl_1376 EXCEPT !["view_ids"] = ids ] EXCEPT
                !["commit_disp"] =
                  commitDispositions((view), cl_1376["canonical"], cl_1376[
                    "tip_epoch"
                  ], cl_1376["retained_anchor"], pool_1376)
            ] EXCEPT
              !["commit_rejections"] =
                commitRejections(cl_1376["retained_anchor"], pool_1376)
          ] EXCEPT
            !["msg_disp"] = md
        ] EXCEPT
          !["msg_rejections"] =
            msgRejections((view), cl_1376["tip_epoch"], msgs_1376)
      ] EXCEPT
        !["withdrawn"] =
          cl_1376["withdrawn"] \union (cl_1376["delivered"] \ nowDelivered)
    ] EXCEPT
      !["delivered"] = nowDelivered
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doResolve(cl_1569) ==
  [
    [ cl_1569 EXCEPT !["selected"] = modelWinner(cl_1569) ] EXCEPT
      !["phase"] = 3
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doApply(cl_1687, branches_1687, pool_1687, msgs_1687) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == cl_1687["frozen_branches"][cl_1687["selected"]]
  IN
  LET (*
    @type: (() => Bool);
  *)
  changed == cl_1687["selected"] /= cl_1687["frozen_canonical"]
  IN
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  applied ==
    [
      [
        [
          [
            [
              [
                [
                  [
                    [ cl_1687 EXCEPT !["canonical"] = cl_1687["selected"] ] EXCEPT
                      !["tip_epoch"] = (b)["tip_epoch"]
                  ] EXCEPT
                    !["members"] = (b)["result_members"]
                ] EXCEPT
                  !["admins"] = (b)["result_admins"]
              ] EXCEPT
                !["lifecycle"] =
                  IF changed THEN (b)["result_lifecycle"] ELSE Stable
            ] EXCEPT
              !["phase"] = 0
          ] EXCEPT
            !["settled"] = TRUE
        ] EXCEPT
          !["full_pass"] =
            (~changed
                /\ cl_1687["known"]
                  \subseteq cl_1687["frozen"]
                    \union {cl_1687["frozen_canonical"]})
              /\ (\A id_1667 \in DOMAIN (cl_1687["frozen_branches"]):
                branches_1687[id_1667] = cl_1687["frozen_branches"][id_1667])
      ] EXCEPT
        !["passes"] = cl_1687["passes"] + 1
    ]
  IN
  classify((applied), branches_1687, pool_1687, msgs_1687)

(*
  @type: ((Str) => Bool);
*)
sweepDeferred(cid_3074) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_3074)
  IN
  (\E c_3045 \in s["clients"]: c_3045["id"] = cid_3074)
    /\ (cl)["phase"] = 0
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (classify((cl), s["branches"], s[
              "commits"
            ], s["appMsgs"])))
      ]

(*
  @type: ((Str) => Bool);
*)
resolve(cid_2476) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2476)
  IN
  (\E c_2456 \in s["clients"]: c_2456["id"] = cid_2476)
    /\ (cl)["phase"] = 2
    /\ s'
      := [
        s EXCEPT
          !["clients"] = updateClient(s["clients"], (doResolve((cl))))
      ]

(*
  @type: ((Str) => Bool);
*)
applySelected(cid_2534) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2534)
  IN
  (\E c_2496 \in s["clients"]: c_2496["id"] = cid_2534)
    /\ ((cl)["phase"] = 3
      /\ (cl)["selected"] \in DOMAIN ((cl)["frozen_branches"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doApply((cl), s["branches"], s[
              "commits"
            ], s["appMsgs"])))
      ]

(*
  @type: ((Str) => Bool);
*)
resolveAndApply(cid_2637) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2637)
  IN
  (cl)["phase"] = 2
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doApply((doResolve((cl))), s["branches"],
            s["commits"], s["appMsgs"])))
      ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
fullPass(cl_3144, branches_3144, pool_3144, msgs_3144) ==
  doApply((doResolve((doCutoff(((LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA15(acc_3135, bid_3135) ==
    doAdmit(acc_3135, branches_3144, bid_3135)
  IN
  ApaFoldSet(__QUINT_LAMBDA15, (doStart(cl_3144)), cl_3144["known"]))), branches_3144)))),
  branches_3144, pool_3144, msgs_3144)

(*
  @type: ((Str) => Bool);
*)
fairSettle(cid_2710) == s["progressEnabled"] /\ resolveAndApply(cid_2710)

(*
  @type: (() => Bool);
*)
step ==
  addRandomBranch
    \/ addRandomWitness
    \/ addRandomCommit
    \/ supplyRandomParent
    \/ addRandomAppMessage
    \/ deliverRandom
    \/ collectPass("c1")
    \/ collectPass("c2")
    \/ resolveAndApply("c1")
    \/ resolveAndApply("c2")
    \/ fairAdvance("c1")
    \/ fairAdvance("c2")
    \/ sweepDeferred("c1")
    \/ sweepDeferred("c2")

(*
  @type: ((Str) => Bool);
*)
settleFully(cid_3208) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_3208)
  IN
  s["progressEnabled"]
    /\ (((cl)["phase"] = 0 /\ ~(terminal((cl))))
      /\ ~((cl)["settled"] /\ (cl)["full_pass"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (fullPass((fullPass((cl), s["branches"], s[
              "commits"
            ], s["appMsgs"])), s["branches"], s["commits"], s["appMsgs"])))
      ]

(*
  @type: (() => Bool);
*)
partitionStep == deliverRandom \/ settleFully("c1") \/ settleFully("c2")

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
