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
doStart(cl_1375) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  [ cl_1375 EXCEPT !["pass_base"] = cl_1375["tip_epoch"] ] EXCEPT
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
          !["frozen_canonical"] = cl_1375["canonical"]
      ] EXCEPT
        !["selected"] = 0
    ] EXCEPT
      !["settled"] = FALSE
  ]

(*
  @type: ((Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }), { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => Set({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }));
*)
updateClient(clients_1680, nc_1680) ==
  {
    (IF c_1678["id"] = nc_1680["id"] THEN nc_1680 ELSE c_1678):
      c_1678 \in clients_1680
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
terminal(cl_1338) ==
  cl_1338["lifecycle"] = Disbanded \/ cl_1338["lifecycle"] = Reinitialized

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
preparedChain(id_3183, forkEp_3183, tipEp_3183, digest_3183) ==
  [id |-> id_3183,
    commits |-> ownCommitIds(id_3183, forkEp_3183, tipEp_3183),
    fork_epoch |-> forkEp_3183,
    tip_epoch |-> tipEp_3183,
    tip_priority |-> Privileged,
    tip_committer |-> "a0",
    tip_digest |-> digest_3183,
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
addBranch(spec_1799) ==
  spec_1799["fork_epoch"] >= 1
    /\ spec_1799["fork_epoch"] <= CanonTip
    /\ spec_1799["tip_epoch"] > spec_1799["fork_epoch"]
    /\ (\A id_1718 \in DOMAIN (s["branches"]):
      s["branches"][id_1718]["tip_digest"] /= spec_1799["digest"])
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
                      ownCommitIds(s["nextId"], spec_1799["fork_epoch"], spec_1799[
                        "tip_epoch"
                      ]),
                    fork_epoch |-> spec_1799["fork_epoch"],
                    tip_epoch |-> spec_1799["tip_epoch"],
                    tip_priority |-> spec_1799["priority"],
                    tip_committer |-> spec_1799["committer"],
                    tip_digest |-> spec_1799["digest"],
                    witnesses |-> {},
                    all_self_update |-> spec_1799["all_self_update"],
                    result_members |-> spec_1799["members"],
                    result_admins |-> spec_1799["admins"],
                    result_lifecycle |-> spec_1799["lifecycle"]]
                  ELSE (__quint_var12)[__quint_var14]
              ]
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: (({ decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
addAppMessage(m_2064) ==
  (\A id_2048 \in DOMAIN (s["appMsgs"]): id_2048 /= m_2064["id"])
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
              __quint_var20 \in {m_2064["id"]} \union __quint_var19 |->
                IF __quint_var20 = m_2064["id"]
                THEN m_2064
                ELSE (__quint_var18)[__quint_var20]
            ]
      ]

(*
  @type: (({ author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }) => Bool);
*)
createCommit(c_2700) ==
  (\A id_2661 \in DOMAIN (s["commits"]): id_2661 /= c_2700["id"])
    /\ c_2700["id"] < 1000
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
                __quint_var23 \in {c_2700["id"]} \union __quint_var22 |->
                  IF __quint_var23 = c_2700["id"]
                  THEN c_2700
                  ELSE (__quint_var21)[__quint_var23]
              ]
        ] EXCEPT
          !["nextId"] =
            IF c_2700["id"] >= s["nextId"]
            THEN c_2700["id"] + 1
            ELSE s["nextId"]
      ]

(*
  @type: (() => Bool);
*)
disableProgress == s' := [ s EXCEPT !["progressEnabled"] = FALSE ]

(*
  @type: ((Int, Str, Int, Bool) => Bool);
*)
addWitness(branchId_1983, sender_1983, ep_1983, valid_1983) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == s["branches"][branchId_1983]
  IN
  LET (*
    @type: (() => { branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool });
  *)
  w ==
    [message_id |-> s["nextId"],
      sender_account |-> sender_1983,
      branch_epoch |-> ep_1983,
      valid_payload |-> valid_1983]
  IN
  branchId_1983 \in DOMAIN (s["branches"])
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
                  __quint_var35 \in {branchId_1983} \union __quint_var34 |->
                    IF __quint_var35 = branchId_1983
                    THEN [
                      (b) EXCEPT
                        !["witnesses"] = (b)["witnesses"] \union {(w)}
                    ]
                    ELSE (__quint_var33)[__quint_var35]
                ]
          ] EXCEPT
            !["clients"] =
              {
                (IF branchId_1983 \in cl_1968["known"]
                THEN [
                  [ cl_1968 EXCEPT !["settled"] = FALSE ] EXCEPT
                    !["full_pass"] = FALSE
                ]
                ELSE cl_1968):
                  cl_1968 \in s["clients"]
              }
        ] EXCEPT
          !["nextId"] = s["nextId"] + 1
      ]

(*
  @type: ((Int) => Bool);
*)
supplyParent(cid_2951) ==
  LET (*
    @type: (() => { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str });
  *)
  c == s["commits"][cid_2951]
  IN
  LET (*
    @type: (() => Bool);
  *)
  replays ==
    ((c)["kind"] = "valid" /\ (c)["source_epoch"] >= 1)
      /\ (c)["source_epoch"] <= CanonTip
  IN
  cid_2951 \in DOMAIN (s["commits"])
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
                  __QUINT_LAMBDA10(acc_2842, k_2842) ==
                    LET (*
                      @type: (() => (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }));
                    *)
                    __quint_var42 == acc_2842
                    IN
                    LET (*
                      @type: (() => Set(Int));
                    *)
                    __quint_var43 == DOMAIN __quint_var42
                    IN
                    [
                      __quint_var44 \in {k_2842} \union __quint_var43 |->
                        IF __quint_var44 = k_2842
                        THEN s["commits"][k_2842]
                        ELSE (__quint_var42)[__quint_var44]
                    ]
                  IN
                  ApaFoldSet(__QUINT_LAMBDA10, (SetAsFun({})), (DOMAIN (s[
                    "commits"
                  ])
                    \ {cid_2951})))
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
                      commits |-> {cid_2951},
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
                      cl_2923 EXCEPT
                        !["known"] = cl_2923["known"] \union {s["nextId"]}
                    ] EXCEPT
                      !["settled"] = FALSE
                  ] EXCEPT
                    !["full_pass"] = FALSE
                ]):
                  cl_2923 \in s["clients"]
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
              __quint_var50 \in {cid_2951} \union __quint_var49 |->
                IF __quint_var50 = cid_2951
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
clientById(clients_1657, id_1657) ==
  (LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA2(acc_1655, c_1655) == c_1655
  IN
  ApaFoldSet(__QUINT_LAMBDA2, (mkInitialClient("?")), {
    c_1648 \in clients_1657:
      c_1648["id"] = id_1657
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
init_clients == { (mkInitialClient(id_3193)): id_3193 \in { "c1", "c2" } }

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
doCutoff(cl_1502, branches_1502) ==
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  snap ==
    snapshotBranches(branches_1502, (cl_1502["admitted"]
      \union { (CanonId), cl_1502["canonical"] }))
  IN
  [
    [
      [
        [ cl_1502 EXCEPT !["phase"] = 2 ] EXCEPT
          !["frozen"] = cl_1502["admitted"]
      ] EXCEPT
        !["frozen_branches"] = snap
    ] EXCEPT
      !["frozen_forks"] =
        (LET (*
          @type: (((Int -> Int), Int) => (Int -> Int));
        *)
        __QUINT_LAMBDA4(acc_1498, id_1498) ==
          LET (*@type: (() => (Int -> Int)); *) __quint_var9 == acc_1498 IN
          LET (*
            @type: (() => Set(Int));
          *)
          __quint_var10 == DOMAIN __quint_var9
          IN
          [
            __quint_var11 \in {id_1498} \union __quint_var10 |->
              IF __quint_var11 = id_1498
              THEN divergenceEpoch((snap)[cl_1502["canonical"]], (snap)[id_1498])
              ELSE (__quint_var9)[__quint_var11]
          ]
        IN
        ApaFoldSet(__QUINT_LAMBDA4, (SetAsFun({})), cl_1502["admitted"]))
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
doAdmit(cl_1446, branches_1446, bid_1446) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  cur == branches_1446[cl_1446["canonical"]]
  IN
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  c == branches_1446[bid_1446]
  IN
  LET (*
    @type: (() => Bool);
  *)
  forcesRecovery ==
    (bid_1446 /= cl_1446["canonical"]
        /\ candidateEligible((cur), (c), cl_1446["pass_base"], cl_1446[
          "retained_anchor"
        ]))
      /\ (divergenceEpoch((cur), (c)) < (cur)["tip_epoch"]
        \/ (c)["result_lifecycle"] = Disbanded)
  IN
  [
    [ cl_1446 EXCEPT !["admitted"] = cl_1446["admitted"] \union {bid_1446} ] EXCEPT
      !["lifecycle"] =
        IF forcesRecovery THEN Recovering ELSE cl_1446["lifecycle"]
  ]

(*
  @type: ((Str, Int) => Bool);
*)
deliverBranch(cid_2192, bid_2192) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2192)
  IN
  (\E c_2158 \in s["clients"]: c_2158["id"] = cid_2192)
    /\ bid_2192 \in DOMAIN (s["branches"])
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], [
              [
                [ (cl) EXCEPT !["known"] = (cl)["known"] \union {bid_2192} ] EXCEPT
                  !["settled"] = FALSE
              ] EXCEPT
                !["full_pass"] = FALSE
            ])
      ]

(*
  @type: ((Str) => Bool);
*)
startPass(cid_2264) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2264)
  IN
  (\E c_2240 \in s["clients"]: c_2240["id"] = cid_2264)
    /\ ((cl)["phase"] = 0 /\ ~(terminal((cl))))
    /\ s'
      := [ s EXCEPT !["clients"] = updateClient(s["clients"], (doStart((cl)))) ]

(*
  @type: ((Str) => Bool);
*)
cutoff(cid_2372) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2372)
  IN
  (\E c_2349 \in s["clients"]: c_2349["id"] = cid_2372)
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
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str }) => Bool);
*)
msgRejected(view_1131, tip_1131, m_1131) ==
  (~(m_1131["payload_ok"]) /\ decryptsSomewhere(view_1131, m_1131))
    /\ tip_1131 - m_1131["mls_epoch"] <= AppPayloadPastEpochLimit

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
admitBranch(cid_2329, bid_2329) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2329)
  IN
  (\E c_2286 \in s["clients"]: c_2286["id"] = cid_2329)
    /\ bid_2329 \in DOMAIN (s["branches"])
    /\ (((cl)["phase"] = 1 /\ bid_2329 \in (cl)["known"])
      /\ ~(bid_2329 \in (cl)["admitted"]))
    /\ s'
      := [
        s EXCEPT
          !["clients"] =
            updateClient(s["clients"], (doAdmit((cl), s["branches"], bid_2329)))
      ]

(*
  @type: ((Str) => Bool);
*)
collectPass(cid_2534) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2534)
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
              __QUINT_LAMBDA8(acc_2521, bid_2521) ==
                doAdmit(acc_2521, s["branches"], bid_2521)
              IN
              ApaFoldSet(__QUINT_LAMBDA8, (doStart((cl))), batch))), s[
                "branches"
              ])))
        ]

(*
  @type: ((Str) => Bool);
*)
fairAdvance(cid_2635) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2635)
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
            __QUINT_LAMBDA9(acc_2623, bid_2623) ==
              doAdmit(acc_2623, s["branches"], bid_2623)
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
msgDispositions(view_1175, curId_1175, tip_1175, msgs_1175) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA6(acc_1173, mid_1173) ==
    IF msgRejected(view_1175, tip_1175, msgs_1175[mid_1173])
    THEN acc_1173
    ELSE LET (*@type: (() => (Int -> Str)); *) __quint_var36 == acc_1173 IN
    LET (*@type: (() => Set(Int)); *) __quint_var37 == DOMAIN __quint_var36 IN
    [
      __quint_var38 \in {mid_1173} \union __quint_var37 |->
        IF __quint_var38 = mid_1173
        THEN msgDisposition(view_1175, view_1175[curId_1175], tip_1175, msgs_1175[
          mid_1173
        ])
        ELSE (__quint_var36)[__quint_var38]
    ]
  IN
  ApaFoldSet(__QUINT_LAMBDA6, (SetAsFun({})), (DOMAIN msgs_1175)))

(*
  @type: (((Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), Int, (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => (Int -> Str));
*)
msgRejections(view_1209, tip_1209, msgs_1209) ==
  (LET (*
    @type: (((Int -> Str), Int) => (Int -> Str));
  *)
  __QUINT_LAMBDA7(acc_1207, mid_1207) ==
    IF msgRejected(view_1209, tip_1209, msgs_1209[mid_1207])
    THEN LET (*@type: (() => (Int -> Str)); *) __quint_var39 == acc_1207 IN
    LET (*@type: (() => Set(Int)); *) __quint_var40 == DOMAIN __quint_var39 IN
    [
      __quint_var41 \in {mid_1207} \union __quint_var40 |->
        IF __quint_var41 = mid_1207
        THEN InvalidEncoding
        ELSE (__quint_var39)[__quint_var41]
    ]
    ELSE acc_1207
  IN
  ApaFoldSet(__QUINT_LAMBDA7, (SetAsFun({})), (DOMAIN msgs_1209)))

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
classify(cl_1322, branches_1322, pool_1322, msgs_1322) ==
  LET (*
    @type: (() => Set(Int));
  *)
  ids ==
    {
      id_1240 \in cl_1322["known"] \union { (CanonId), cl_1322["canonical"] }:
        id_1240 \in DOMAIN branches_1322
    }
  IN
  LET (*
    @type: (() => (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }));
  *)
  view == snapshotBranches(branches_1322, (ids))
  IN
  LET (*
    @type: (() => (Int -> Str));
  *)
  md ==
    msgDispositions((view), cl_1322["canonical"], cl_1322["tip_epoch"], msgs_1322)
  IN
  LET (*
    @type: (() => Set(Int));
  *)
  nowDelivered == { mid_1265 \in DOMAIN md: (md)[mid_1265] = Accepted }
  IN
  [
    [
      [
        [
          [
            [
              [ cl_1322 EXCEPT !["view_ids"] = ids ] EXCEPT
                !["commit_disp"] =
                  commitDispositions((view), cl_1322["canonical"], cl_1322[
                    "tip_epoch"
                  ], cl_1322["retained_anchor"], pool_1322)
            ] EXCEPT
              !["commit_rejections"] =
                commitRejections(cl_1322["retained_anchor"], pool_1322)
          ] EXCEPT
            !["msg_disp"] = md
        ] EXCEPT
          !["msg_rejections"] =
            msgRejections((view), cl_1322["tip_epoch"], msgs_1322)
      ] EXCEPT
        !["withdrawn"] =
          cl_1322["withdrawn"] \union (cl_1322["delivered"] \ nowDelivered)
    ] EXCEPT
      !["delivered"] = nowDelivered
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doResolve(cl_1515) ==
  [
    [ cl_1515 EXCEPT !["selected"] = modelWinner(cl_1515) ] EXCEPT
      !["phase"] = 3
  ]

(*
  @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), (Int -> { author: Str, digest: Int, fork_epoch: Int, id: Int, kind: Str, leaf: Int, parent: Int, parent_present: Bool, priority: Int, source_epoch: Int, target: Str }), (Int -> { decryptable_states: Set(Int), id: Int, leaf: Int, mls_epoch: Int, payload_ok: Bool, sender: Str })) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
*)
doApply(cl_1633, branches_1633, pool_1633, msgs_1633) ==
  LET (*
    @type: (() => { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) });
  *)
  b == cl_1633["frozen_branches"][cl_1633["selected"]]
  IN
  LET (*
    @type: (() => Bool);
  *)
  changed == cl_1633["selected"] /= cl_1633["frozen_canonical"]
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
                    [ cl_1633 EXCEPT !["canonical"] = cl_1633["selected"] ] EXCEPT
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
                /\ cl_1633["known"]
                  \subseteq cl_1633["frozen"]
                    \union {cl_1633["frozen_canonical"]})
              /\ (\A id_1613 \in DOMAIN (cl_1633["frozen_branches"]):
                branches_1633[id_1613] = cl_1633["frozen_branches"][id_1613])
      ] EXCEPT
        !["passes"] = cl_1633["passes"] + 1
    ]
  IN
  classify((applied), branches_1633, pool_1633, msgs_1633)

(*
  @type: ((Str) => Bool);
*)
sweepDeferred(cid_3010) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_3010)
  IN
  (\E c_2981 \in s["clients"]: c_2981["id"] = cid_3010)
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
resolve(cid_2412) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2412)
  IN
  (\E c_2392 \in s["clients"]: c_2392["id"] = cid_2412)
    /\ (cl)["phase"] = 2
    /\ s'
      := [
        s EXCEPT
          !["clients"] = updateClient(s["clients"], (doResolve((cl))))
      ]

(*
  @type: ((Str) => Bool);
*)
applySelected(cid_2470) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2470)
  IN
  (\E c_2432 \in s["clients"]: c_2432["id"] = cid_2470)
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
resolveAndApply(cid_2573) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_2573)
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
fullPass(cl_3080, branches_3080, pool_3080, msgs_3080) ==
  doApply((doResolve((doCutoff(((LET (*
    @type: (({ admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) }, Int) => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  __QUINT_LAMBDA15(acc_3071, bid_3071) ==
    doAdmit(acc_3071, branches_3080, bid_3071)
  IN
  ApaFoldSet(__QUINT_LAMBDA15, (doStart(cl_3080)), cl_3080["known"]))), branches_3080)))),
  branches_3080, pool_3080, msgs_3080)

(*
  @type: ((Str) => Bool);
*)
fairSettle(cid_2646) == s["progressEnabled"] /\ resolveAndApply(cid_2646)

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
settleFully(cid_3144) ==
  LET (*
    @type: (() => { admins: Set(Str), admitted: Set(Int), canonical: Int, commit_disp: (Int -> Str), commit_rejections: (Int -> Str), delivered: Set(Int), frozen: Set(Int), frozen_branches: (Int -> { all_self_update: Bool, commits: Set(Int), fork_epoch: Int, id: Int, result_admins: Set(Str), result_lifecycle: Int, result_members: Set(Str), tip_committer: Str, tip_digest: Int, tip_epoch: Int, tip_priority: Int, witnesses: Set({ branch_epoch: Int, message_id: Int, sender_account: Str, valid_payload: Bool }) }), frozen_canonical: Int, frozen_forks: (Int -> Int), full_pass: Bool, id: Str, known: Set(Int), lifecycle: Int, members: Set(Str), msg_disp: (Int -> Str), msg_rejections: (Int -> Str), pass_base: Int, passes: Int, phase: Int, retained_anchor: Int, selected: Int, settled: Bool, tip_epoch: Int, view_ids: Set(Int), withdrawn: Set(Int) });
  *)
  cl == clientById(s["clients"], cid_3144)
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
