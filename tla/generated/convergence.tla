------------------------------ MODULE convergence ------------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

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
  @type: ((Str) => Int);
*)
accountRank(a_539) ==
  IF a_539 = "a0"
  THEN 0
  ELSE IF a_539 = "a1" THEN 1 ELSE IF a_539 = "a2" THEN 2 ELSE 3

(*
  @type: ((Int, Int, Int) => Set(Int));
*)
ownCommitIds(id_81, forkEp_81, tipEp_81) ==
  { (id_81 * 1000 + e_79): e_79 \in forkEp_81 + 1 .. tipEp_81 }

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
Privileged == 0

(*
  @type: (() => Int);
*)
Stable == 0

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
doStart(cl_1358) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  [ cl_1358 EXCEPT !["pass_base"] = cl_1358["tip_epoch"] ] EXCEPT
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
          !["frozen_canonical"] = cl_1358["canonical"]
      ] EXCEPT
        !["selected"] = 0
    ] EXCEPT
      !["settled"] = FALSE
  ]

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }));
*)
updateClient(clients_1663, nc_1663) ==
  {
    (IF c_1661["id"] = nc_1663["id"] THEN nc_1663 ELSE c_1661):
      c_1661 \in clients_1663
  }

(*
  @type: (() => Int);
*)
AppPayloadPastEpochLimit == 5

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
rawDepth(c_498, forkEp_498) == c_498["tip_epoch"] - forkEp_498

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int)) => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
*)
snapshotBranches(branchMap_787, ids_787) ==
  (LET (*
    @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int) => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  __QUINT_LAMBDA1(acc_785, id_785) ==
    IF id_785 \in DOMAIN branchMap_787
    THEN LET (*
      @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
    *)
    __quint_var6 == acc_785
    IN
    LET (*@type: (() => Set(Int)); *) __quint_var7 == DOMAIN __quint_var6 IN
    [
      __quint_var8 \in {id_785} \union __quint_var7 |->
        IF __quint_var8 = id_785
        THEN branchMap_787[id_785]
        ELSE (__quint_var6)[__quint_var8]
    ]
    ELSE acc_785
  IN
  ApaFoldSet(__QUINT_LAMBDA1, (SetAsFun({})), ids_787))

(*
  @type: (() => Int);
*)
MaxRewind == 5

VARIABLE
  (*
    @type: { appMsgs: (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }), branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), clients: Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), commits: (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), nextId: Int, progressEnabled: Bool };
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
  @type: ((Int, (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => (Int -> Str));
*)
commitRejections(anchor_1005, pool_1005) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA0(acc_1003, cid_1003) ==
    IF (pool_1005[cid_1003]["source_epoch"] >= anchor_1005
        /\ pool_1005[cid_1003]["parent_present"])
      /\ pool_1005[cid_1003]["kind"] = "bad_signature"
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var0 == acc_1003 IN
    LET (*@type: (() => Set(Int)); *) __quint_var1 == DOMAIN __quint_var0 IN
    [
      __quint_var2 \in {cid_1003} \union __quint_var1 |->
        IF __quint_var2 = cid_1003
        THEN InvalidSignature
        ELSE (__quint_var0)[__quint_var2]
    ]
    ELSE IF (pool_1005[cid_1003]["source_epoch"] >= anchor_1005
        /\ pool_1005[cid_1003]["parent_present"])
      /\ pool_1005[cid_1003]["kind"] = "authorization_fail"
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var3 == acc_1003 IN
    LET (*@type: (() => Set(Int)); *) __quint_var4 == DOMAIN __quint_var3 IN
    [
      __quint_var5 \in {cid_1003} \union __quint_var4 |->
        IF __quint_var5 = cid_1003
        THEN AuthorizationFailed
        ELSE (__quint_var3)[__quint_var5]
    ]
    ELSE acc_1003
  IN
  ApaFoldSet(__QUINT_LAMBDA0, (SetAsFun({})), (DOMAIN pool_1005)))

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
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Bool);
*)
terminal(cl_1321) ==
  cl_1321["lifecycle"] = Disbanded \/ cl_1321["lifecycle"] = Reinitialized

(*
  @type: ((Str) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
mkInitialClient(id_170) ==
  [id |-> id_170,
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
pathCommits(b_226) ==
  IF b_226["id"] = CanonId
  THEN b_226["commits"]
  ELSE { (CanonId * 1000 + e_219): e_219 \in 1 .. b_226["fork_epoch"] }
    \union b_226["commits"]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
*)
divergenceEpoch(a_276, b_276) ==
  IF a_276["id"] = b_276["id"]
  THEN a_276["tip_epoch"]
  ELSE IF a_276["id"] = CanonId
  THEN b_276["fork_epoch"]
  ELSE IF b_276["id"] = CanonId
  THEN a_276["fork_epoch"]
  ELSE IF a_276["fork_epoch"] < b_276["fork_epoch"]
  THEN a_276["fork_epoch"]
  ELSE b_276["fork_epoch"]

(*
  @type: ((Int, Int, Int, Int) => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
*)
preparedChain(id_3166, forkEp_3166, tipEp_3166, digest_3166) ==
  [id |-> id_3166,
    commits |-> ownCommitIds(id_3166, forkEp_3166, tipEp_3166),
    fork_epoch |-> forkEp_3166,
    tip_epoch |-> tipEp_3166,
    tip_priority |-> Privileged,
    tip_committer |-> "a0",
    tip_digest |-> digest_3166,
    witnesses |-> {},
    all_self_update |-> FALSE,
    result_members |-> CanonicalMembers,
    result_admins |-> CanonicalAdmins,
    result_lifecycle |-> Stable]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Set(Str));
*)
chainWitnessSenders(canon_391, c_391, ep_391) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  src ==
    IF c_391["id"] /= CanonId /\ ep_391 <= c_391["fork_epoch"]
    THEN canon_391
    ELSE c_391
  IN
  {
    (w_388["sender_account"]):
      w_388 \in
        {
          w_382 \in (src)["witnesses"]:
            w_382["valid_payload"] /\ w_382["branch_epoch"] = ep_391
        }
  }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Set(Int));
*)
scoredEpochs(c_416, forkEp_416) ==
  {
    ep_414 \in forkEp_416 + 1 .. c_416["tip_epoch"]:
      c_416["tip_epoch"] - ep_414 <= AppPayloadPastEpochLimit
  }

(*
  @type: (({ admins: Set(Str), all_self_update: Bool, committer: Str, digest: Int, fork_epoch: Int, lifecycle: Int, members: Set(Str), priority: Int, tip_epoch: Int }) => Bool);
*)
addBranch(spec_1782) ==
  spec_1782["fork_epoch"] >= 1
    /\ spec_1782["fork_epoch"] <= CanonTip
    /\ spec_1782["tip_epoch"] > spec_1782["fork_epoch"]
    /\ (\A id_1701 \in DOMAIN (s["branches"]):
      s["branches"][id_1701]["tip_digest"] /= spec_1782["digest"])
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
                      ownCommitIds(s["nextId"], spec_1782["fork_epoch"], spec_1782[
                        "tip_epoch"
                      ]),
                    fork_epoch |-> spec_1782["fork_epoch"],
                    tip_epoch |-> spec_1782["tip_epoch"],
                    tip_priority |-> spec_1782["priority"],
                    tip_committer |-> spec_1782["committer"],
                    tip_digest |-> spec_1782["digest"],
                    witnesses |-> {},
                    all_self_update |-> spec_1782["all_self_update"],
                    result_members |-> spec_1782["members"],
                    result_admins |-> spec_1782["admins"],
                    result_lifecycle |-> spec_1782["lifecycle"]]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: (({ decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
addAppMessage(m_2047) ==
  (\A id_2031 \in DOMAIN (s["appMsgs"]): id_2031 /= m_2047["id"])
    /\ s'
      := [
        s EXCEPT
          !["appMsgs"] =
            LET (*
              @type: (() => (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }));
            *)
            __quint_var18 == s["appMsgs"]
            IN
            LET (*
              @type: (() => Set(Int));
            *)
            __quint_var19 == DOMAIN __quint_var18
            IN
            [
              __quint_var20 \in {m_2047["id"]} \union __quint_var19 |->
                IF __quint_var20 = m_2047["id"]
                THEN m_2047
                ELSE (__quint_var18)[__quint_var20]
            ]
      ]

(*
  @type: (({ author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Bool);
*)
createCommit(c_2683) ==
  (\A id_2644 \in DOMAIN (s["commits"]): id_2644 /= c_2683["id"])
    /\ c_2683["id"] < 1000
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
                __quint_var23 \in {c_2683["id"]} \union __quint_var22 |->
                  IF __quint_var23 = c_2683["id"]
                  THEN c_2683
                  ELSE (__quint_var21)[__quint_var23]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_2683["id"] >= s["nextId"]
            THEN c_2683["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
disableProgress == s' := [ s EXCEPT !["progressEnabled"] = FALSE ]

(*
  @type: ((Int, Str, Int, Bool) => Bool);
*)
addWitness(branchId_1966, sender_1966, ep_1966, valid_1966) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == s["branches"][branchId_1966]
  IN
  LET (*
    @type: (() => { branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool });
  *)
  w ==
    [message_id |-> s["nextId"],
      sender_account |-> sender_1966,
      branch_epoch |-> ep_1966,
      valid_payload |-> valid_1966]
  IN
  branchId_1966 \in DOMAIN (s["branches"])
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
                  __quint_var35 \in {branchId_1966} \union __quint_var34 |->
                    IF __quint_var35 = branchId_1966
                    THEN [
                      (b) EXCEPT
                        !["witnesses"] = (b)["witnesses"] \union {(w)}
                    ]
                    ELSE (__quint_var33)[__quint_var35]
                ]
          ] EXCEPT
            !["clients"] =
              {
                (IF branchId_1966 \in cl_1951["known"]
                THEN [
                  [ cl_1951 EXCEPT !["settled"] = FALSE ] EXCEPT
                    !["full_pass"] = FALSE
                ]
                ELSE cl_1951):
                  cl_1951 \in s["clients"]
              }
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: ((Int) => Bool);
*)
supplyParent(cid_2934) ==
  LET (*
    @type: (() => { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str });
  *)
  c == s["commits"][cid_2934]
  IN
  LET (*
    @type: (() => Bool);
  *)
  replays ==
    ((c)["kind"] = "valid" /\ (c)["source_epoch"] >= 1)
      /\ (c)["source_epoch"] <= CanonTip
  IN
  cid_2934 \in DOMAIN (s["commits"])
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
                  __QUINT_LAMBDA10(acc_2825, k_2825) ==
                    LET (*
                      @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                    *)
                    __quint_var42 == acc_2825
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var43 == DOMAIN __quint_var42
                    IN
                    [
                      __quint_var44 \in {k_2825} \union __quint_var43 |->
                        IF __quint_var44 = k_2825
                        THEN s["commits"][k_2825]
                        ELSE (__quint_var42)[__quint_var44]
                    ]
                  IN
                  ApaFoldSet(__QUINT_LAMBDA10, (SetAsFun({})), (DOMAIN (s[
                    "commits"
                  ])
                    \ {cid_2934})))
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
                      commits |-> {cid_2934},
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
                      cl_2906 EXCEPT
                        !["known"] = cl_2906["known"] \union {s["nextId"]}
                    ] EXCEPT
                      !["settled"] = FALSE
                  ] EXCEPT
                    !["full_pass"] = FALSE
                ]):
                  cl_2906 \in s["clients"]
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
              __quint_var50 \in {cid_2934} \union __quint_var49 |->
                IF __quint_var50 = cid_2934
                THEN [ (c) EXCEPT !["parent_present"] = TRUE ]
                ELSE (__quint_var48)[__quint_var50]
            ]
      ])

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
decryptsOn(view_1050, target_1050, m_1050) ==
  m_1050["mls_epoch"] <= target_1050["tip_epoch"]
    /\ (\E id_1047 \in m_1050["decryptable_states"]:
      id_1047 \in DOMAIN view_1050
        /\ (id_1047 = target_1050["id"]
          \/ m_1050["mls_epoch"]
            <= divergenceEpoch(target_1050, view_1050[id_1047])))

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), Str) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
clientById(clients_1640, id_1640) ==
  (LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA2(acc_1638, c_1638) == c_1638
  IN
  ApaFoldSet(__QUINT_LAMBDA2, (mkInitialClient("?")), {
    c_1631 \in clients_1640:
      c_1631["id"] = id_1640
  }))

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int) => Bool);
*)
candidateEligible(cur_308, c_308, base_308, anchor_308) ==
  c_308["id"] = cur_308["id"]
    \/ (divergenceEpoch(cur_308, c_308) >= anchor_308
      /\ base_308 - divergenceEpoch(cur_308, c_308) <= MaxRewind)

(*
  @type: (() => Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }));
*)
init_clients == { (mkInitialClient(id_3176)): id_3176 \in { "c1", "c2" } }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Set({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => Int);
*)
commonFork(cur_344, cands_344) ==
  (LET (*
    @type: ((Int, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Int);
  *)
  __QUINT_LAMBDA3(acc_342, c_342) ==
    IF divergenceEpoch(cur_344, c_342) < acc_342
    THEN divergenceEpoch(cur_344, c_342)
    ELSE acc_342
  IN
  ApaFoldSet(__QUINT_LAMBDA3, cur_344["tip_epoch"], {
    c_325 \in cands_344:
      c_325["id"] /= cur_344["id"]
  }))

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Bool);
*)
witnessQuorumMet(canon_486, c_486, forkEp_486) ==
  Cardinality({
    ep_481 \in scoredEpochs(c_486, forkEp_486):
      Cardinality((chainWitnessSenders(canon_486, c_486, ep_481)))
        >= WitnessQuorumSendersPerEpoch
  })
    >= WitnessQuorumEpochs

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int) => Bool);
*)
chainLiveEligible(cur_811, c_811, tip_811, anchor_811) ==
  divergenceEpoch(cur_811, c_811) >= anchor_811
    /\ tip_811 - divergenceEpoch(cur_811, c_811) <= MaxRewind

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doCutoff(cl_1485, branches_1485) ==
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  snap ==
    snapshotBranches(branches_1485, (cl_1485["admitted"]
      \union { (CanonId), cl_1485["canonical"] }))
  IN
  [
    [
      [
        [ cl_1485 EXCEPT !["phase"] = 2 ] EXCEPT
          !["frozen"] = cl_1485["admitted"]
      ] EXCEPT
        !["frozen_branches"] = snap
    ] EXCEPT
      !["frozen_forks"] =
        (LET (*
          @type: (((Int -> Int), Int) => (Int -> Int));
        *)
        __QUINT_LAMBDA4(acc_1481, id_1481) ==
          LET (*@type: (() => (Int -> Int)); *) __quint_var9 == acc_1481 IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var10 == DOMAIN __quint_var9
          IN
          [
            __quint_var11 \in {id_1481} \union __quint_var10 |->
              IF __quint_var11 = id_1481
              THEN divergenceEpoch((snap)[cl_1485["canonical"]], (snap)[id_1481])
              ELSE (__quint_var9)[__quint_var11]
          ]
        IN
        ApaFoldSet(__QUINT_LAMBDA4, (SetAsFun({})), cl_1485["admitted"]))
  ]

(*
  @type: (() => Bool);
*)
init ==
  s
      = [branches |->
          LET (*
            @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
          *)
          __quint_var15 == SetAsFun({})
          IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var16 == DOMAIN __quint_var15
          IN
          [
            __quint_var17 \in {(CanonId)} \union __quint_var16 |->
              IF __quint_var17 = CanonId
              THEN CanonChain
              ELSE (__quint_var15)[__quint_var17]
          ],
        commits |-> SetAsFun({}),
        appMsgs |-> SetAsFun({}),
        clients |-> { (mkInitialClient("c1")), (mkInitialClient("c2")) },
        nextId |-> 100,
        progressEnabled |-> TRUE]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int) => Int);
*)
epochWitnessScore(canon_438, c_438, ep_438) ==
  LET (*
    @type: (() => Int);
  *)
  n == Cardinality((chainWitnessSenders(canon_438, c_438, ep_438)))
  IN
  IF n < WitnessQuorumSendersPerEpoch THEN n ELSE WitnessQuorumSendersPerEpoch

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
      \E ep \in s["branches"][bid]["fork_epoch"]
        .. s["branches"][bid]["tip_epoch"] + 1:
        \E valid \in { TRUE, TRUE, FALSE }:
          s["nextId"] < 450 /\ addWitness(bid, sender, ep, valid)

(*
  @type: (() => Bool);
*)
supplyRandomParent == \E cid \in DOMAIN (s["commits"]): supplyParent(cid)

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
decryptsSomewhere(view_1070, m_1070) ==
  \E id_1068 \in DOMAIN view_1070:
    decryptsOn(view_1070, view_1070[id_1068], m_1070)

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
effectiveDepth(canon_518, c_518, forkEp_518) ==
  rawDepth(c_518, forkEp_518)
    + (IF witnessQuorumMet(canon_518, c_518, forkEp_518)
    THEN MaxWitnessOverrideDepth
    ELSE 0)

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Set(Int), Int, Int, Int) => Set(Int));
*)
eligibleIds(branchMap_679, ids_679, curId_679, base_679, anchor_679) ==
  {
    id_677 \in ids_679 \union {curId_679}:
      id_677 \in DOMAIN branchMap_679
        /\ candidateEligible(branchMap_679[curId_679], branchMap_679[id_677], base_679,
        anchor_679)
  }

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, Int, Int) => Str);
*)
chainCommitDisposition(cur_838, c_838, cid_838, tip_838, anchor_838) ==
  IF cid_838 \in pathCommits(cur_838)
  THEN Accepted
  ELSE IF chainLiveEligible(cur_838, c_838, tip_838, anchor_838)
  THEN Deferred
  ELSE Stale

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doAdmit(cl_1429, branches_1429, bid_1429) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  cur == branches_1429[cl_1429["canonical"]]
  IN
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  c == branches_1429[bid_1429]
  IN
  LET (*
    @type: (() => Bool);
  *)
  forcesRecovery ==
    (bid_1429 /= cl_1429["canonical"]
        /\ candidateEligible((cur), (c), cl_1429["pass_base"], cl_1429[
          "retained_anchor"
        ]))
      /\ (divergenceEpoch((cur), (c)) < (cur)["tip_epoch"]
        \/ (c)["result_lifecycle"] = Disbanded)
  IN
  [
    [ cl_1429 EXCEPT !["admitted"] = cl_1429["admitted"] \union {bid_1429} ] EXCEPT
      !["lifecycle"] =
        IF forcesRecovery THEN Recovering ELSE cl_1429["lifecycle"]
  ]

(*
  @type: ((Str, Int) => Bool);
*)
deliverBranch(cid_2175, bid_2175) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2175)
  IN
  (\E c_2141 \in s["clients"]: c_2141["id"] = cid_2175)
    /\ bid_2175 \in DOMAIN (s["branches"])
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [ (cl) EXCEPT !["known"] = (cl)["known"] \union {bid_2175} ] EXCEPT
                  !["settled"] = FALSE
              ] EXCEPT
                !["full_pass"] = FALSE
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
startPass(cid_2247) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2247)
  IN
  (\E c_2223 \in s["clients"]: c_2223["id"] = cid_2247)
    /\ ((cl)["phase"] = 0 /\ ~(terminal((cl))))
    /\ s'
      := [ s EXCEPT !["clients"] = updateClient(s["clients"], (doStart((cl)))) ]

(*
  @type: ((Str) => Bool);
*)
cutoff(cid_2355) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2355)
  IN
  (\E c_2332 \in s["clients"]: c_2332["id"] = cid_2355)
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
witnessScore(canon_461, c_461, forkEp_461) ==
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA5(acc_459, ep_459) ==
    acc_459 + epochWitnessScore(canon_461, c_461, ep_459)
  IN
  ApaFoldSet(__QUINT_LAMBDA5, 0, (scoredEpochs(c_461, forkEp_461))))

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Str);
*)
msgDisposition(view_1104, cur_1104, tip_1104, m_1104) ==
  IF tip_1104 - m_1104["mls_epoch"] > AppPayloadPastEpochLimit
  THEN Stale
  ELSE IF decryptsOn(view_1104, cur_1104, m_1104)
  THEN Accepted
  ELSE IF decryptsSomewhere(view_1104, m_1104) THEN Invalidated ELSE Deferred

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
msgRejected(view_1121, m_1121) ==
  ~(m_1121["payload_ok"]) /\ decryptsSomewhere(view_1121, m_1121)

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
admitBranch(cid_2312, bid_2312) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2312)
  IN
  (\E c_2269 \in s["clients"]: c_2269["id"] = cid_2312)
    /\ bid_2312 \in DOMAIN (s["branches"])
    /\ (((cl)["phase"] = 1 /\ bid_2312 \in (cl)["known"])
      /\ ~(bid_2312 \in (cl)["admitted"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doAdmit((cl), s["branches"], bid_2312)))
      ]

(*
  @type: ((Str) => Bool);
*)
collectPass(cid_2517) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2517)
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
              __QUINT_LAMBDA8(acc_2504, bid_2504) ==
                doAdmit(acc_2504, s["branches"], bid_2504)
              IN
              ApaFoldSet(__QUINT_LAMBDA8, (doStart((cl))), batch))), s[
                "branches"
              ])))
        ]

(*
  @type: ((Str) => Bool);
*)
fairAdvance(cid_2618) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2618)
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
            __QUINT_LAMBDA9(acc_2606, bid_2606) ==
              doAdmit(acc_2606, s["branches"], bid_2606)
            IN
            ApaFoldSet(__QUINT_LAMBDA9, (doStart((cl))), (cl)["known"]))), s[
              "branches"
            ])))
      ]

(*
  @type: (({ all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, Int, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }, { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }) => Bool);
*)
beats(canon_641, forkEp_641, a_641, b_641) ==
  IF effectiveDepth(canon_641, a_641, forkEp_641)
    /= effectiveDepth(canon_641, b_641, forkEp_641)
  THEN effectiveDepth(canon_641, a_641, forkEp_641)
    > effectiveDepth(canon_641, b_641, forkEp_641)
  ELSE IF witnessQuorumMet(canon_641, a_641, forkEp_641)
    /= witnessQuorumMet(canon_641, b_641, forkEp_641)
  THEN witnessQuorumMet(canon_641, a_641, forkEp_641)
  ELSE IF witnessScore(canon_641, a_641, forkEp_641)
    /= witnessScore(canon_641, b_641, forkEp_641)
  THEN witnessScore(canon_641, a_641, forkEp_641)
    > witnessScore(canon_641, b_641, forkEp_641)
  ELSE IF a_641["tip_priority"] /= b_641["tip_priority"]
  THEN a_641["tip_priority"] < b_641["tip_priority"]
  ELSE IF a_641["tip_committer"] /= b_641["tip_committer"]
  THEN accountRank(a_641["tip_committer"]) < accountRank(b_641["tip_committer"])
  ELSE a_641["tip_digest"] < b_641["tip_digest"]

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, Int, Int, (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str })) => (Int -> Str));
*)
commitDispositions(view_934, curId_934, tip_934, anchor_934, pool_934) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  cur == view_934[curId_934]
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  chainPart ==
    (LET (*
      @type: (((Int -> Str), Int) => (Int -> Str));
    *)
    __QUINT_LAMBDA12(acc_887, id_887) ==
      (LET (*
        @type: (((Int -> Str), Int) => (Int -> Str));
      *)
      __QUINT_LAMBDA11(inner_885, cid_885) ==
        LET (*@type: (() => (Int -> Str)); *) __quint_var51 == inner_885 IN
        LET (*
          @type: (() => Set(Int));
        *)
        __quint_var52 == DOMAIN __quint_var51
        IN
        [
          __quint_var53 \in {cid_885} \union __quint_var52 |->
            IF __quint_var53 = cid_885
            THEN chainCommitDisposition((cur), view_934[id_887], cid_885, tip_934,
            anchor_934)
            ELSE (__quint_var51)[__quint_var53]
        ]
      IN
      ApaFoldSet(__QUINT_LAMBDA11, acc_887, view_934[id_887]["commits"]))
    IN
    ApaFoldSet(__QUINT_LAMBDA12, (SetAsFun({})), (DOMAIN view_934)))
  IN
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA13(acc_930, cid_930) ==
    IF pool_934[cid_930]["source_epoch"] < anchor_934
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var54 == acc_930 IN
    LET (*@type: (() => Set(Int)); *) __quint_var55 == DOMAIN __quint_var54 IN
    [
      __quint_var56 \in {cid_930} \union __quint_var55 |->
        IF __quint_var56 = cid_930
        THEN Stale
        ELSE (__quint_var54)[__quint_var56]
    ]
    ELSE IF ~(pool_934[cid_930]["parent_present"])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var57 == acc_930 IN
    LET (*@type: (() => Set(Int)); *) __quint_var58 == DOMAIN __quint_var57 IN
    [
      __quint_var59 \in {cid_930} \union __quint_var58 |->
        IF __quint_var59 = cid_930
        THEN IF tip_934 - pool_934[cid_930]["source_epoch"] > MaxRewind
        THEN Stale
        ELSE Deferred
        ELSE (__quint_var57)[__quint_var59]
    ]
    ELSE acc_930
  IN
  ApaFoldSet(__QUINT_LAMBDA13, (chainPart), (DOMAIN pool_934)))

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, Int, (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
msgDispositions(view_1164, curId_1164, tip_1164, msgs_1164) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA6(acc_1162, mid_1162) ==
    IF msgRejected(view_1164, msgs_1164[mid_1162])
    THEN acc_1162
    ELSE LET (*@type: (() => (Int -> Str)); *) __quint_var36 == acc_1162 IN
    LET (*@type: (() => Set(Int)); *) __quint_var37 == DOMAIN __quint_var36 IN
    [
      __quint_var38 \in {mid_1162} \union __quint_var37 |->
        IF __quint_var38 = mid_1162
        THEN msgDisposition(view_1164, view_1164[curId_1164], tip_1164, msgs_1164[
          mid_1162
        ])
        ELSE (__quint_var36)[__quint_var38]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA6, (SetAsFun({})), (DOMAIN msgs_1164)))

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
msgRejections(view_1195, msgs_1195) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA7(acc_1193, mid_1193) ==
    IF msgRejected(view_1195, msgs_1195[mid_1193])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var39 == acc_1193 IN
    LET (*@type: (() => Set(Int)); *) __quint_var40 == DOMAIN __quint_var39 IN
    [
      __quint_var41 \in {mid_1193} \union __quint_var40 |->
        IF __quint_var41 = mid_1193
        THEN InvalidEncoding
        ELSE (__quint_var39)[__quint_var41]
    ]
    ELSE acc_1193
  IN
  ApaFoldSet(__QUINT_LAMBDA7, (SetAsFun({})), (DOMAIN msgs_1195)))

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
selectWinner(branchMap_736, ids_736, curId_736, base_736, anchor_736) ==
  LET (*
    @type: (() => Set(Int));
  *)
  elig == eligibleIds(branchMap_736, ids_736, curId_736, base_736, anchor_736)
  IN
  LET (*
    @type: (() => Int);
  *)
  forkEp ==
    commonFork(branchMap_736[curId_736], {
      (branchMap_736[id_710]):
        id_710 \in elig
    })
  IN
  (LET (*
    @type: ((Int, Int) => Int);
  *)
  __QUINT_LAMBDA14(best_732, id_732) ==
    IF beats(branchMap_736[(CanonId)], (forkEp), branchMap_736[id_732], branchMap_736[
      best_732
    ])
    THEN id_732
    ELSE best_732
  IN
  ApaFoldSet(__QUINT_LAMBDA14, curId_736, (elig)))

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Int);
*)
modelWinner(cl_757) ==
  selectWinner(cl_757["frozen_branches"], cl_757["frozen"], cl_757[
    "frozen_canonical"
  ], cl_757["pass_base"], cl_757["retained_anchor"])

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
classify(cl_1305, branches_1305, pool_1305, msgs_1305) ==
  LET (*
    @type: (() => Set(Int));
  *)
  ids ==
    {
      id_1226 \in cl_1305["known"] \union { (CanonId), cl_1305["canonical"] }:
        id_1226 \in DOMAIN branches_1305
    }
  IN
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  view == snapshotBranches(branches_1305, (ids))
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  md ==
    msgDispositions((view), cl_1305["canonical"], cl_1305["tip_epoch"], msgs_1305)
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  nowDelivered == { mid_1251 \in DOMAIN md: (md)[mid_1251] = Accepted }
  IN
  [
    [
      [
        [
          [
            [
              [ cl_1305 EXCEPT !["view_ids"] = ids ] EXCEPT
                !["commit_disp"] =
                  commitDispositions((view), cl_1305["canonical"], cl_1305[
                    "tip_epoch"
                  ], cl_1305["retained_anchor"], pool_1305)
            ] EXCEPT
              !["commit_rejections"] =
                commitRejections(cl_1305["retained_anchor"], pool_1305)
          ] EXCEPT
            !["msg_disp"] = md
        ] EXCEPT
          !["msg_rejections"] = msgRejections((view), msgs_1305)
      ] EXCEPT
        !["withdrawn"] =
          cl_1305["withdrawn"] \union (cl_1305["delivered"] \ nowDelivered)
    ] EXCEPT
      !["delivered"] = nowDelivered
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doResolve(cl_1498) ==
  [
    [ cl_1498 EXCEPT !["selected"] = modelWinner(cl_1498) ] EXCEPT
      !["phase"] = 3
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doApply(cl_1616, branches_1616, pool_1616, msgs_1616) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == cl_1616["frozen_branches"][cl_1616["selected"]]
  IN
  LET (*
    @type: (() => Bool);
  *)
  changed == cl_1616["selected"] /= cl_1616["frozen_canonical"]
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
                    [ cl_1616 EXCEPT !["canonical"] = cl_1616["selected"] ] EXCEPT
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
                /\ cl_1616["known"]
                  \subseteq cl_1616["frozen"]
                    \union {cl_1616["frozen_canonical"]})
              /\ (\A id_1596 \in DOMAIN (cl_1616["frozen_branches"]):
                branches_1616[id_1596] = cl_1616["frozen_branches"][id_1596])
      ] EXCEPT
        !["passes"] = cl_1616["passes"] + 1
    ]
  IN
  classify((applied), branches_1616, pool_1616, msgs_1616)

(*
  @type: ((Str) => Bool);
*)
sweepDeferred(cid_2993) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2993)
  IN
  (\E c_2964 \in s["clients"]: c_2964["id"] = cid_2993)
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
resolve(cid_2395) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2395)
  IN
  (\E c_2375 \in s["clients"]: c_2375["id"] = cid_2395)
    /\ (cl)["phase"] = 2
    /\ s'
      := [
        s EXCEPT
          !["clients"] = updateClient(s["clients"], (doResolve((cl))))
      ]

(*
  @type: ((Str) => Bool);
*)
applySelected(cid_2453) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2453)
  IN
  (\E c_2415 \in s["clients"]: c_2415["id"] = cid_2453)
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
resolveAndApply(cid_2556) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2556)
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
fullPass(cl_3063, branches_3063, pool_3063, msgs_3063) ==
  doApply((doResolve((doCutoff(((LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA15(acc_3054, bid_3054) ==
    doAdmit(acc_3054, branches_3063, bid_3054)
  IN
  ApaFoldSet(__QUINT_LAMBDA15, (doStart(cl_3063)), cl_3063["known"]))), branches_3063)))),
  branches_3063, pool_3063, msgs_3063)

(*
  @type: ((Str) => Bool);
*)
fairSettle(cid_2629) == s["progressEnabled"] /\ resolveAndApply(cid_2629)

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
settleFully(cid_3127) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_3127)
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
