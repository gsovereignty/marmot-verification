--------------------------- MODULE member_departure ---------------------------

EXTENDS Integers, Sequences, FiniteSets, TLC, Apalache, Variants

(*
  @type: (() => Set(Str));
*)
Accounts == { "A", "B", "C", "D" }

(*
  @type: (() => Set(Int));
*)
Digests == { 1, 2, 3 }

(*
  @type: (() => Int);
*)
MaxSid == 6

(*
  @type: (() => Set(Str));
*)
Leaves == { "a1", "a2", "b1", "c1", "d1" }

(*
  @type: ((Str) => Str);
*)
acct(l_44) ==
  IF l_44 = "a1" \/ l_44 = "a2"
  THEN "A"
  ELSE IF l_44 = "b1" THEN "B" ELSE IF l_44 = "c1" THEN "C" ELSE "D"

(*
  @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
*)
G0 ==
  [sid |-> 0, leaves |-> { "a1", "a2", "b1", "c1" }, admins |-> { "A", "B" }]

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, Int) => { admins: Set(Str), leaves: Set(Str), sid: Int });
*)
applyCommit(p_603, c_603, sid_603) ==
  LET (*
    @type: (() => Set(Str));
  *)
  gone ==
    IF c_603["kind"] = "SR"
    THEN { (r_546["sender"]): r_546 \in c_603["refs"] }
    ELSE IF c_603["kind"] = "RM" THEN c_603["removes"] ELSE {}
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  added == IF c_603["kind"] = "ADD" THEN c_603["adds"] ELSE {}
  IN
  [sid |-> sid_603,
    leaves |-> (p_603["leaves"] \ gone) \union added,
    admins |->
      IF c_603["kind"] = "RM" \/ c_603["kind"] = "AP"
      THEN c_603["admins"]
      ELSE p_603["admins"]]

VARIABLE
  (*
    @type: { cl: { down: Set(Str), gen: Set({ digest: Int, sender: Str, src: Int, target: Str }), joined_at: (Str -> Int), leaving: Set(Str), marked: Set(Str), notified_at: (Str -> Int), pending: (Str -> Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) })), present: (Str -> Str), removed_at: (Str -> Int), repair: Set(Str), retained: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), unsettled: Set(Str), used_w: Set({ leaf: Str, sid: Int }), view: (Str -> { admins: Set(Str), leaves: Set(Str), sid: Int }) }, g: { canon: { admins: Set(Str), leaves: Set(Str), sid: Int }, chain: Set({ admins: Set(Str), leaves: Set(Str), sid: Int }), nxt: Int, prev: { admins: Set(Str), leaves: Set(Str), sid: Int }, req_ad: Bool, tip: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }) }, h: { accepts: Set({ leaf: Str, sid: Int }), cancels: Set({ leaf: Str, settled: Bool, sid: Int, stable: Bool }), ccmts: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, intent: Str, leaving: Bool, retained: Set({ digest: Int, sender: Str, src: Int, target: Str }), target_acct: Str }), pubfails: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, leaf: Str, pending_after: Bool, retained_after: Set({ digest: Int, sender: Str, src: Int, target: Str }), view_after: Int }), recovered: Set(Str), rejected: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }), seen: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), sends: Set({ digest: Int, kind: Str, leaf: Str, leaving: Bool, sid: Int }), states: Set({ admins: Set(Str), leaves: Set(Str), sid: Int }), trans: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, child: Int, parent: Int }) }, net: { cmts: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }), props: Set({ digest: Int, sender: Str, src: Int, target: Str }), welcomes: Set({ leaf: Str, st: { admins: Set(Str), leaves: Set(Str), sid: Int } }) } };
  *)
  s

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, Str) => Bool);
*)
isAdminIn(p_225, l_225) == acct(l_225) \in p_225["admins"]

(*
  @type: (({ down: Set(Str), gen: Set({ digest: Int, sender: Str, src: Int, target: Str }), joined_at: (Str -> Int), leaving: Set(Str), marked: Set(Str), notified_at: (Str -> Int), pending: (Str -> Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) })), present: (Str -> Str), removed_at: (Str -> Int), repair: Set(Str), retained: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), unsettled: Set(Str), used_w: Set({ leaf: Str, sid: Int }), view: (Str -> { admins: Set(Str), leaves: Set(Str), sid: Int }) }, Str, { admins: Set(Str), leaves: Set(Str), sid: Int }) => { down: Set(Str), gen: Set({ digest: Int, sender: Str, src: Int, target: Str }), joined_at: (Str -> Int), leaving: Set(Str), marked: Set(Str), notified_at: (Str -> Int), pending: (Str -> Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) })), present: (Str -> Str), removed_at: (Str -> Int), repair: Set(Str), retained: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), unsettled: Set(Str), used_w: Set({ leaf: Str, sid: Int }), view: (Str -> { admins: Set(Str), leaves: Set(Str), sid: Int }) });
*)
realize(k_761, l_761, st_761) ==
  [
    [
      [
        [
          [
            [
              [
                [
                  k_761 EXCEPT
                    !["view"] = [ k_761["view"] EXCEPT ![l_761] = st_761 ]
                ] EXCEPT
                  !["marked"] = k_761["marked"] \union {l_761}
              ] EXCEPT
                !["leaving"] = k_761["leaving"] \ {l_761}
            ] EXCEPT
              !["pending"] = [ k_761["pending"] EXCEPT ![l_761] = {} ]
          ] EXCEPT
            !["retained"] = [ k_761["retained"] EXCEPT ![l_761] = {} ]
        ] EXCEPT
          !["present"] =
            [
              k_761["present"] EXCEPT
                ![l_761] =
                  IF \E o_728 \in st_761["leaves"]: acct(o_728) = acct(l_761)
                  THEN "inactive_device"
                  ELSE "removed_account"
            ]
      ] EXCEPT
        !["notified_at"] =
          [ k_761["notified_at"] EXCEPT ![l_761] = st_761["sid"] ]
    ] EXCEPT
      !["removed_at"] = [ k_761["removed_at"] EXCEPT ![l_761] = st_761["sid"] ]
  ]

(*
  @type: (() => { canon: { admins: Set(Str), leaves: Set(Str), sid: Int }, chain: Set({ admins: Set(Str), leaves: Set(Str), sid: Int }), nxt: Int, prev: { admins: Set(Str), leaves: Set(Str), sid: Int }, req_ad: Bool, tip: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }) });
*)
g == s["g"]

(*
  @type: (() => { cmts: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }), props: Set({ digest: Int, sender: Str, src: Int, target: Str }), welcomes: Set({ leaf: Str, st: { admins: Set(Str), leaves: Set(Str), sid: Int } }) });
*)
net == s["net"]

(*
  @type: (() => { down: Set(Str), gen: Set({ digest: Int, sender: Str, src: Int, target: Str }), joined_at: (Str -> Int), leaving: Set(Str), marked: Set(Str), notified_at: (Str -> Int), pending: (Str -> Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) })), present: (Str -> Str), removed_at: (Str -> Int), repair: Set(Str), retained: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), unsettled: Set(Str), used_w: Set({ leaf: Str, sid: Int }), view: (Str -> { admins: Set(Str), leaves: Set(Str), sid: Int }) });
*)
cl == s["cl"]

(*
  @type: (() => { accepts: Set({ leaf: Str, sid: Int }), cancels: Set({ leaf: Str, settled: Bool, sid: Int, stable: Bool }), ccmts: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, intent: Str, leaving: Bool, retained: Set({ digest: Int, sender: Str, src: Int, target: Str }), target_acct: Str }), pubfails: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, leaf: Str, pending_after: Bool, retained_after: Set({ digest: Int, sender: Str, src: Int, target: Str }), view_after: Int }), recovered: Set(Str), rejected: Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }), seen: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), sends: Set({ digest: Int, kind: Str, leaf: Str, leaving: Bool, sid: Int }), states: Set({ admins: Set(Str), leaves: Set(Str), sid: Int }), trans: Set({ c: { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, child: Int, parent: Int }) });
*)
h == s["h"]

(*
  @type: (() => Bool);
*)
init ==
  \E ad \in { TRUE, FALSE }:
    s
        = [g |->
            [canon |-> G0,
              prev |-> G0,
              tip |-> {},
              chain |-> {(G0)},
              nxt |-> 1,
              req_ad |-> ad],
          net |-> [cmts |-> {}, props |-> {}, welcomes |-> {}],
          cl |->
            [view |-> [ l_809 \in Leaves |-> G0 ],
              marked |-> {"d1"},
              down |-> {},
              leaving |-> {},
              gen |-> {},
              retained |-> [ l_824 \in Leaves |-> {} ],
              pending |-> [ l_830 \in Leaves |-> {} ],
              unsettled |-> {},
              present |->
                [
                  l_843 \in Leaves |->
                    IF l_843 = "d1" THEN "removed_account" ELSE "active"
                ],
              notified_at |->
                [ l_855 \in Leaves |-> IF l_855 = "d1" THEN 0 ELSE -1 ],
              joined_at |->
                [ l_867 \in Leaves |-> IF l_867 = "d1" THEN -1 ELSE 0 ],
              removed_at |->
                [ l_879 \in Leaves |-> IF l_879 = "d1" THEN 0 ELSE -1 ],
              used_w |-> {},
              repair |-> {}],
          h |->
            [states |-> {(G0)},
              trans |-> {},
              rejected |-> {},
              sends |-> {},
              ccmts |-> {},
              accepts |-> {},
              cancels |-> {},
              pubfails |-> {},
              seen |-> [ l_908 \in Leaves |-> {} ],
              recovered |-> {}]]

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }) => Bool);
*)
selfRemoveCommitValid(p_302, c_302) ==
  Cardinality(c_302["refs"]) > 0
    /\ ~(c_302["other"])
    /\ (\A r_253 \in c_302["refs"]: r_253["target"] = r_253["sender"])
    /\ (\A r_274 \in c_302["refs"]:
      r_274["src"] = p_302["sid"] /\ r_274["sender"] \in p_302["leaves"])
    /\ (\A r_286 \in c_302["refs"]: ~(isAdminIn(p_302, r_286["sender"])))
    /\ (\A r_299 \in c_302["refs"]: r_299["sender"] /= c_302["committer"])

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, Bool) => Bool);
*)
removeValid(p_378, c_378, ad_378) ==
  Cardinality(c_378["removes"]) > 0
    /\ c_378["removes"] \subseteq p_378["leaves"]
    /\ ~(c_378["committer"] \in c_378["removes"])
    /\ (isAdminIn(p_378, c_378["committer"])
      \/ (ad_378
        /\ (\A r_349 \in c_378["removes"]:
          acct(r_349) = acct(c_378["committer"]))))
    /\ c_378["admins"]
      = {
        a_374 \in p_378["admins"]:
          \E o_372 \in p_378["leaves"] \ c_378["removes"]: acct(o_372) = a_374
      }

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }) => Bool);
*)
adminUpdateValid(p_413, c_413) ==
  isAdminIn(p_413, c_413["committer"])
    /\ Cardinality(c_413["admins"]) > 0
    /\ (\A a_410 \in c_413["admins"]:
      \E o_408 \in p_413["leaves"]: acct(o_408) = a_410)

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, Bool) => Bool);
*)
addValid(p_462, c_462, ad_462) ==
  Cardinality(c_462["adds"]) = 1
    /\ (\A t_438 \in c_462["adds"]: ~(t_438 \in p_462["leaves"]))
    /\ (isAdminIn(p_462, c_462["committer"])
      \/ (ad_462
        /\ (\A t_457 \in c_462["adds"]: acct(t_457) = acct(c_462["committer"]))))

(*
  @type: ((Str) => Set({ admins: Set(Str), leaves: Set(Str), sid: Int }));
*)
removingStates(l_1252) ==
  {
    st_1250 \in (g)["chain"]:
      st_1250["sid"] > (cl)["view"][l_1252]["sid"]
        /\ ~(l_1252 \in st_1250["leaves"])
  }

(*
  @type: ((Str, Int) => { digest: Int, sender: Str, src: Int, target: Str });
*)
freshSelfRemove(l_1621, d_1621) ==
  [sender |-> l_1621,
    target |-> l_1621,
    src |-> (cl)["view"][l_1621]["sid"],
    digest |-> d_1621]

(*
  @type: ((Str) => Bool);
*)
generatedHere(l_1649) ==
  \E p_1647 \in (cl)["gen"]:
    p_1647["sender"] = l_1649 /\ p_1647["src"] = (cl)["view"][l_1649]["sid"]

(*
  @type: ((Str, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, Str, Str) => Bool);
*)
submit(l_2056, c_2056, intent_2056, target_2056) ==
  s'
      := [g |-> g,
        net |-> [ (net) EXCEPT !["cmts"] = (net)["cmts"] \union {c_2056} ],
        cl |->
          [
            (cl) EXCEPT
              !["pending"] = [ (cl)["pending"] EXCEPT ![l_2056] = {c_2056} ]
          ],
        h |->
          [
            (h) EXCEPT
              !["ccmts"] =
                (h)["ccmts"]
                  \union {[c |-> c_2056,
                    leaving |-> l_2056 \in (cl)["leaving"],
                    intent |-> intent_2056,
                    target_acct |-> target_2056,
                    retained |-> (cl)["retained"][l_2056]]}
          ]]

(*
  @type: (() => Bool);
*)
advProposal ==
  \E sender \in Leaves:
    \E selfTarget \in { TRUE, FALSE }:
      \E src \in 0 .. MaxSid:
        \E d \in Digests:
          LET (*
            @type: (() => { digest: Int, sender: Str, src: Int, target: Str });
          *)
          p ==
            [sender |-> sender,
              target |->
                IF selfTarget
                THEN sender
                ELSE IF sender = "b1" THEN "c1" ELSE "b1",
              src |-> src,
              digest |-> d]
          IN
          src < (g)["nxt"]
            /\ ~(p \in (net)["props"])
            /\ s'
              := [g |-> g,
                net |->
                  [ (net) EXCEPT !["props"] = (net)["props"] \union {(p)} ],
                cl |-> cl,
                h |-> h]

(*
  @type: ((Str) => Bool);
*)
up(l_614) == ~(l_614 \in (cl)["down"])

(*
  @type: ((Str) => Bool);
*)
lastAdmin(l_670) == (cl)["view"][l_670]["admins"] = {(acct(l_670))}

(*
  @type: ((Str) => Bool);
*)
doRestart(l_1455) ==
  LET (*
    @type: (() => Bool);
  *)
  owed ==
    ~(l_1455 \in (cl)["view"][l_1455]["leaves"]) /\ ~(l_1455 \in (cl)["marked"])
  IN
  LET (*
    @type: (() => { down: Set(Str), gen: Set({ digest: Int, sender: Str, src: Int, target: Str }), joined_at: (Str -> Int), leaving: Set(Str), marked: Set(Str), notified_at: (Str -> Int), pending: (Str -> Set({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) })), present: (Str -> Str), removed_at: (Str -> Int), repair: Set(Str), retained: (Str -> Set({ digest: Int, sender: Str, src: Int, target: Str })), unsettled: Set(Str), used_w: Set({ leaf: Str, sid: Int }), view: (Str -> { admins: Set(Str), leaves: Set(Str), sid: Int }) });
  *)
  k == [ (cl) EXCEPT !["down"] = (cl)["down"] \ {l_1455} ]
  IN
  l_1455 \in (cl)["down"]
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |-> IF owed THEN realize((k), l_1455, (cl)["view"][l_1455]) ELSE k,
        h |->
          [
            (h) EXCEPT
              !["recovered"] =
                IF owed
                THEN (h)["recovered"] \union {l_1455}
                ELSE (h)["recovered"]
          ]]

(*
  @type: (() => Bool);
*)
advCommit ==
  \E kind \in { "SR", "RM", "AP", "ADD" }:
    \E committer \in Leaves:
      \E onTip \in { TRUE, FALSE }:
        \E t \in Leaves:
          \E s1 \in Leaves:
            \E d1 \in Digests:
              \E x \in Accounts:
                \E mode \in { 0, 1, 2 }:
                  \E flag \in { TRUE, FALSE }:
                    LET (*
                      @type: (() => Set(Str));
                    *)
                    base == (g)["canon"]["admins"]
                    IN
                    LET (*
                      @type: (() => { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) });
                    *)
                    c ==
                      [kind |-> kind,
                        committer |-> committer,
                        parent |->
                          IF onTip
                          THEN (g)["canon"]["sid"]
                          ELSE (g)["prev"]["sid"],
                        refs |->
                          IF kind = "SR"
                          THEN {
                            p_2900 \in (net)["props"]:
                              (p_2900["sender"] = s1 \/ p_2900["sender"] = t)
                                /\ (flag \/ p_2900["digest"] = d1)
                          }
                          ELSE {},
                        removes |->
                          IF kind /= "RM"
                          THEN {}
                          ELSE IF flag
                          THEN {
                            o_2921 \in (g)["canon"]["leaves"]:
                              acct(o_2921) = acct(t)
                          }
                          ELSE {t},
                        adds |-> IF kind = "ADD" THEN {t} ELSE {},
                        admins |->
                          IF kind = "SR" \/ kind = "ADD"
                          THEN {}
                          ELSE IF mode = 0
                          THEN base
                          ELSE IF mode = 1 THEN base \ {x} ELSE base \union {x},
                        other |-> kind = "SR" /\ mode = 1]
                    IN
                    ~(c \in (net)["cmts"])
                      /\ s'
                        := [g |-> g,
                          net |->
                            [
                              (net) EXCEPT
                                !["cmts"] = (net)["cmts"] \union {(c)}
                            ],
                          cl |-> cl,
                          h |-> h]

(*
  @type: (() => Bool);
*)
q_init == init

(*
  @type: (({ admins: Set(Str), leaves: Set(Str), sid: Int }, { adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, Bool) => Bool);
*)
commitValid(p_525, c_525, ad_525) ==
  c_525["parent"] = p_525["sid"]
    /\ c_525["committer"] \in p_525["leaves"]
    /\ (IF c_525["kind"] = "SR"
    THEN selfRemoveCommitValid(p_525, c_525)
    ELSE IF c_525["kind"] = "RM"
    THEN removeValid(p_525, c_525, ad_525)
    ELSE IF c_525["kind"] = "AP"
    THEN adminUpdateValid(p_525, c_525)
    ELSE IF c_525["kind"] = "ADD" THEN addValid(p_525, c_525, ad_525) ELSE FALSE)

(*
  @type: ((Str) => Bool);
*)
doWelcome(l_1599) ==
  \E w \in (net)["welcomes"]:
    w["leaf"] = l_1599
      /\ up(l_1599)
      /\ l_1599 \in (cl)["marked"]
      /\ ~([leaf |-> l_1599, sid |-> w["st"]["sid"]] \in (cl)["used_w"])
      /\ s'
        := [g |-> g,
          net |-> net,
          cl |->
            [
              [
                [
                  [
                    [
                      [
                        (cl) EXCEPT
                          !["view"] =
                            [ (cl)["view"] EXCEPT ![l_1599] = w["st"] ]
                      ] EXCEPT
                        !["marked"] = (cl)["marked"] \ {l_1599}
                    ] EXCEPT
                      !["present"] =
                        [ (cl)["present"] EXCEPT ![l_1599] = "active" ]
                  ] EXCEPT
                    !["joined_at"] =
                      [ (cl)["joined_at"] EXCEPT ![l_1599] = w["st"]["sid"] ]
                ] EXCEPT
                  !["used_w"] =
                    (cl)["used_w"]
                      \union {[leaf |-> l_1599, sid |-> w["st"]["sid"]]}
              ] EXCEPT
                !["repair"] = (cl)["repair"] \ {l_1599}
            ],
          h |-> h]

(*
  @type: ((Str) => Bool);
*)
active(l_638) ==
  (up(l_638) /\ ~(l_638 \in (cl)["marked"]))
    /\ l_638 \in (cl)["view"][l_638]["leaves"]

(*
  @type: (({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }, { admins: Set(Str), leaves: Set(Str), sid: Int }, Bool) => Bool);
*)
applyCanonical(c_1105, parent_1105, isFork_1105) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  st == applyCommit(parent_1105, c_1105, (g)["nxt"])
  IN
  LET (*
    @type: (() => Bool);
  *)
  own ==
    (up(c_1105["committer"]) /\ ~(c_1105["committer"] \in (cl)["marked"]))
      /\ (cl)["pending"][c_1105["committer"]] = {c_1105}
  IN
  s'
      := [g |->
          [
            [
              [
                [
                  [ (g) EXCEPT !["canon"] = st ] EXCEPT
                    !["prev"] = parent_1105
                ] EXCEPT
                  !["tip"] = {c_1105}
              ] EXCEPT
                !["nxt"] = (g)["nxt"] + 1
            ] EXCEPT
              !["chain"] =
                (IF isFork_1105
                THEN (g)["chain"] \ {(g)["canon"]}
                ELSE (g)["chain"])
                  \union {(st)}
          ],
        net |->
          [
            (net) EXCEPT
              !["welcomes"] =
                (net)["welcomes"]
                  \union {
                    ([leaf |-> t_1017, st |-> st]):
                      t_1017 \in
                        (IF c_1105["kind"] = "ADD" THEN c_1105["adds"] ELSE {})
                  }
          ],
        cl |->
          [
            [
              [
                (cl) EXCEPT
                  !["view"] =
                    IF own
                    THEN [ (cl)["view"] EXCEPT ![c_1105["committer"]] = st ]
                    ELSE (cl)["view"]
              ] EXCEPT
                !["pending"] =
                  IF own
                  THEN [ (cl)["pending"] EXCEPT ![c_1105["committer"]] = {} ]
                  ELSE (cl)["pending"]
            ] EXCEPT
              !["unsettled"] =
                IF isFork_1105
                THEN Leaves \ (IF own THEN {c_1105["committer"]} ELSE {})
                ELSE (cl)["unsettled"]
          ],
        h |->
          [
            [ (h) EXCEPT !["states"] = (h)["states"] \union {(st)} ] EXCEPT
              !["trans"] =
                (h)["trans"]
                  \union {[parent |-> parent_1105["sid"],
                    child |-> (st)["sid"],
                    c |-> c_1105]}
          ]]

(*
  @type: ((Str) => Bool);
*)
doSync(l_1315) ==
  active(l_1315)
    /\ (cl)["view"][l_1315]["sid"] /= (g)["canon"]["sid"]
    /\ Cardinality((removingStates(l_1315))) = 0
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |->
          [
            [
              [
                (cl) EXCEPT
                  !["view"] = [ (cl)["view"] EXCEPT ![l_1315] = (g)["canon"] ]
              ] EXCEPT
                !["pending"] = [ (cl)["pending"] EXCEPT ![l_1315] = {} ]
            ] EXCEPT
              !["unsettled"] = (cl)["unsettled"] \ {l_1315}
          ],
        h |-> h]

(*
  @type: ((Str, Bool) => Bool);
*)
doSyncRemoved(l_1380, crash_1380) ==
  \E st \in (g)["chain"]:
    active(l_1380)
      /\ st \in removingStates(l_1380)
      /\ (\A o_1343 \in removingStates(l_1380): st["sid"] <= o_1343["sid"])
      /\ s'
        := [g |-> g,
          net |-> net,
          cl |->
            IF crash_1380
            THEN [
              [ (cl) EXCEPT !["view"] = [ (cl)["view"] EXCEPT ![l_1380] = st ] ]
                EXCEPT
                !["down"] = (cl)["down"] \union {l_1380}
            ]
            ELSE realize((cl), l_1380, st),
          h |-> h]

(*
  @type: ((Str) => Bool);
*)
doUndecryptable(l_1488) ==
  active(l_1488)
    /\ ~(l_1488 \in (cl)["repair"])
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |-> [ (cl) EXCEPT !["repair"] = (cl)["repair"] \union {l_1488} ],
        h |-> h]

(*
  @type: ((Str, Int) => Bool);
*)
doRequestLeave(l_1771, d_1771) ==
  LET (*
    @type: (() => { digest: Int, sender: Str, src: Int, target: Str });
  *)
  p == freshSelfRemove(l_1771, d_1771)
  IN
  LET (*
    @type: (() => Bool);
  *)
  admin == isAdminIn((cl)["view"][l_1771], l_1771)
  IN
  active(l_1771)
    /\ ~(l_1771 \in (cl)["leaving"])
    /\ ~(lastAdmin(l_1771))
    /\ (admin \/ ~(generatedHere(l_1771)))
    /\ s'
      := [g |-> g,
        net |->
          [
            (net) EXCEPT
              !["props"] =
                IF admin THEN (net)["props"] ELSE (net)["props"] \union {(p)}
          ],
        cl |->
          [
            [ (cl) EXCEPT !["leaving"] = (cl)["leaving"] \union {l_1771} ] EXCEPT
              !["gen"] = IF admin THEN (cl)["gen"] ELSE (cl)["gen"] \union {(p)}
          ],
        h |->
          [
            [
              (h) EXCEPT
                !["accepts"] =
                  (h)["accepts"] \union {[leaf |-> l_1771, sid |-> (p)["src"]]}
            ] EXCEPT
              !["sends"] =
                IF admin
                THEN (h)["sends"]
                ELSE (h)["sends"]
                  \union {[leaf |-> l_1771,
                    kind |-> "sr",
                    sid |-> (p)["src"],
                    leaving |-> TRUE,
                    digest |-> d_1771]}
          ]]

(*
  @type: ((Str, Str) => Bool);
*)
doSendOther(l_1908, kind_1908) ==
  active(l_1908)
    /\ ~(l_1908 \in (cl)["leaving"])
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |-> cl,
        h |->
          [
            (h) EXCEPT
              !["sends"] =
                (h)["sends"]
                  \union {[leaf |-> l_1908,
                    kind |-> kind_1908,
                    sid |-> (cl)["view"][l_1908]["sid"],
                    leaving |-> l_1908 \in (cl)["leaving"],
                    digest |-> 0]}
          ]]

(*
  @type: ((Str) => Bool);
*)
doCancel(l_1990) ==
  active(l_1990)
    /\ l_1990 \in (cl)["leaving"]
    /\ lastAdmin(l_1990)
    /\ Cardinality((cl)["pending"][l_1990]) = 0
    /\ ~(l_1990 \in (cl)["unsettled"])
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |-> [ (cl) EXCEPT !["leaving"] = (cl)["leaving"] \ {l_1990} ],
        h |->
          [
            (h) EXCEPT
              !["cancels"] =
                (h)["cancels"]
                  \union {[leaf |-> l_1990,
                    sid |-> (cl)["view"][l_1990]["sid"],
                    stable |-> Cardinality((cl)["pending"][l_1990]) = 0,
                    settled |-> ~(l_1990 \in (cl)["unsettled"])]}
          ]]

(*
  @type: ((Str) => Bool);
*)
doDeliverProposal(l_2481) ==
  \E p \in (net)["props"]:
    LET (*
      @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
    *)
    v == (cl)["view"][l_2481]
    IN
    active(l_2481)
      /\ p["src"] = (v)["sid"]
      /\ p["sender"] \in (v)["leaves"]
      /\ p["target"] = p["sender"]
      /\ ~(isAdminIn((v), p["sender"]))
      /\ ~(p \in (cl)["retained"][l_2481])
      /\ s'
        := [g |-> g,
          net |-> net,
          cl |->
            [
              (cl) EXCEPT
                !["retained"] =
                  [
                    (cl)["retained"] EXCEPT
                      ![l_2481] = (cl)["retained"][l_2481] \union {p}
                  ]
            ],
          h |->
            [
              (h) EXCEPT
                !["seen"] =
                  [
                    (h)["seen"] EXCEPT
                      ![l_2481] = (h)["seen"][l_2481] \union {p}
                  ]
            ]]

(*
  @type: ((Str) => Bool);
*)
doRelease(l_2547) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  v == (cl)["view"][l_2547]
  IN
  LET (*
    @type: (() => Set({ digest: Int, sender: Str, src: Int, target: Str }));
  *)
  keep ==
    {
      p_2513 \in (cl)["retained"][l_2547]:
        p_2513["src"] = (v)["sid"] /\ p_2513["sender"] \in (v)["leaves"]
    }
  IN
  active(l_2547)
    /\ keep /= (cl)["retained"][l_2547]
    /\ s'
      := [g |-> g,
        net |-> net,
        cl |->
          [
            (cl) EXCEPT
              !["retained"] = [ (cl)["retained"] EXCEPT ![l_2547] = keep ]
          ],
        h |-> h]

(*
  @type: ((Str) => Bool);
*)
doPublishFail(l_2740) ==
  \E c \in (cl)["pending"][l_2740]:
    LET (*
      @type: (() => Set({ digest: Int, sender: Str, src: Int, target: Str }));
    *)
    kept == (cl)["retained"][l_2740]
    IN
    active(l_2740)
      /\ s'
        := [g |-> g,
          net |-> [ (net) EXCEPT !["cmts"] = (net)["cmts"] \ {c} ],
          cl |->
            [
              [
                (cl) EXCEPT
                  !["pending"] = [ (cl)["pending"] EXCEPT ![l_2740] = {} ]
              ] EXCEPT
                !["retained"] = [ (cl)["retained"] EXCEPT ![l_2740] = kept ]
            ],
          h |->
            [
              (h) EXCEPT
                !["pubfails"] =
                  (h)["pubfails"]
                    \union {[leaf |-> l_2740,
                      c |-> c,
                      view_after |-> (cl)["view"][l_2740]["sid"],
                      retained_after |-> kept,
                      pending_after |-> FALSE]}
            ]]

(*
  @type: ((Str) => Bool);
*)
canCommit(l_654) == active(l_654) /\ Cardinality((cl)["pending"][l_654]) = 0

(*
  @type: (({ adds: Set(Str), admins: Set(Str), committer: Str, kind: Str, other: Bool, parent: Int, refs: Set({ digest: Int, sender: Str, src: Int, target: Str }), removes: Set(Str) }) => Bool);
*)
doAccept(c_1165) ==
  c_1165 \in (net)["cmts"]
    /\ c_1165["parent"] = (g)["canon"]["sid"]
    /\ (g)["nxt"] <= MaxSid
    /\ (IF commitValid((g)["canon"], c_1165, (g)["req_ad"])
    THEN applyCanonical(c_1165, (g)["canon"], FALSE)
    ELSE s'
        := [g |-> g,
          net |-> net,
          cl |-> cl,
          h |-> [ (h) EXCEPT !["rejected"] = (h)["rejected"] \union {c_1165} ]])

(*
  @type: (() => Bool);
*)
forkSwitch ==
  \E c \in (net)["cmts"]:
    Cardinality((g)["tip"]) > 0
      /\ ~(c \in (g)["tip"])
      /\ c["parent"] = (g)["prev"]["sid"]
      /\ (g)["nxt"] <= MaxSid
      /\ commitValid((g)["prev"], c, (g)["req_ad"])
      /\ applyCanonical(c, (g)["prev"], TRUE)

(*
  @type: ((Str, Int) => Bool);
*)
doPublishSelfRemove(l_1853, d_1853) ==
  LET (*
    @type: (() => { digest: Int, sender: Str, src: Int, target: Str });
  *)
  p == freshSelfRemove(l_1853, d_1853)
  IN
  canCommit(l_1853)
    /\ l_1853 \in (cl)["leaving"]
    /\ ~(isAdminIn((cl)["view"][l_1853], l_1853))
    /\ ~(generatedHere(l_1853))
    /\ s'
      := [g |-> g,
        net |-> [ (net) EXCEPT !["props"] = (net)["props"] \union {(p)} ],
        cl |-> [ (cl) EXCEPT !["gen"] = (cl)["gen"] \union {(p)} ],
        h |->
          [
            (h) EXCEPT
              !["sends"] =
                (h)["sends"]
                  \union {[leaf |-> l_1853,
                    kind |-> "sr",
                    sid |-> (p)["src"],
                    leaving |-> l_1853 \in (cl)["leaving"],
                    digest |-> d_1853]}
          ]]

(*
  @type: ((Str) => Bool);
*)
doStepDown(l_2112) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  v == (cl)["view"][l_2112]
  IN
  canCommit(l_2112)
    /\ l_2112 \in (cl)["leaving"]
    /\ isAdminIn((v), l_2112)
    /\ ~(lastAdmin(l_2112))
    /\ submit(l_2112, [kind |-> "AP",
      committer |-> l_2112,
      parent |-> (v)["sid"],
      refs |-> {},
      removes |-> {},
      adds |-> {},
      admins |-> (v)["admins"] \ {(acct(l_2112))},
      other |-> FALSE], "stepdown", (acct(l_2112)))

(*
  @type: ((Str, Str) => Bool);
*)
doAdminUpdate(l_2199, x_2199) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  v == (cl)["view"][l_2199]
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  upd ==
    IF x_2199 \in (v)["admins"]
    THEN (v)["admins"] \ {x_2199}
    ELSE (v)["admins"] \union {x_2199}
  IN
  canCommit(l_2199)
    /\ ~(l_2199 \in (cl)["leaving"])
    /\ isAdminIn((v), l_2199)
    /\ Cardinality((upd)) > 0
    /\ (\A a_2171 \in upd: \E o_2169 \in (v)["leaves"]: acct(o_2169) = a_2171)
    /\ submit(l_2199, [kind |-> "AP",
      committer |-> l_2199,
      parent |-> (v)["sid"],
      refs |-> {},
      removes |-> {},
      adds |-> {},
      admins |-> upd,
      other |-> FALSE], "admin_update", x_2199)

(*
  @type: ((Str, Str, Bool) => Bool);
*)
doRemove(l_2317, t_2317, whole_2317) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  v == (cl)["view"][l_2317]
  IN
  LET (*
    @type: (() => Set(Str));
  *)
  removes ==
    IF whole_2317
    THEN { o_2224 \in (v)["leaves"]: acct(o_2224) = acct(t_2317) }
    ELSE {t_2317}
  IN
  canCommit(l_2317)
    /\ ~(l_2317 \in (cl)["leaving"])
    /\ t_2317 /= l_2317
    /\ t_2317 \in (v)["leaves"]
    /\ (IF whole_2317
    THEN isAdminIn((v), l_2317) /\ acct(t_2317) /= acct(l_2317)
    ELSE isAdminIn((v), l_2317)
      \/ ((g)["req_ad"] /\ acct(t_2317) = acct(l_2317)))
    /\ submit(l_2317, [kind |-> "RM",
      committer |-> l_2317,
      parent |-> (v)["sid"],
      refs |-> {},
      removes |-> removes,
      adds |-> {},
      admins |->
        {
          a_2301 \in (v)["admins"]:
            \E o_2299 \in (v)["leaves"] \ removes: acct(o_2299) = a_2301
        },
      other |-> FALSE], (IF whole_2317 THEN "account" ELSE "device"), (acct(t_2317)))

(*
  @type: ((Str, Str) => Bool);
*)
doAdd(l_2384, t_2384) ==
  LET (*
    @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
  *)
  v == (cl)["view"][l_2384]
  IN
  canCommit(l_2384)
    /\ ~(l_2384 \in (cl)["leaving"])
    /\ ~(t_2384 \in (v)["leaves"])
    /\ (isAdminIn((v), l_2384) \/ ((g)["req_ad"] /\ acct(t_2384) = acct(l_2384)))
    /\ submit(l_2384, [kind |-> "ADD",
      committer |-> l_2384,
      parent |-> (v)["sid"],
      refs |-> {},
      removes |-> {},
      adds |-> {t_2384},
      admins |-> {},
      other |-> FALSE], "add", (acct(t_2384)))

(*
  @type: ((Str) => Bool);
*)
doCommitSelfRemove(l_2658) ==
  \E p \in (cl)["retained"][l_2658]:
    LET (*
      @type: (() => { admins: Set(Str), leaves: Set(Str), sid: Int });
    *)
    v == (cl)["view"][l_2658]
    IN
    LET (*
      @type: (() => Set({ digest: Int, sender: Str, src: Int, target: Str }));
    *)
    cands ==
      {
        q_2586 \in (cl)["retained"][l_2658]:
          q_2586["sender"] = p["sender"] /\ q_2586["src"] = (v)["sid"]
      }
    IN
    canCommit(l_2658)
      /\ ~(l_2658 \in (cl)["leaving"])
      /\ p["src"] = (v)["sid"]
      /\ p["sender"] \in (v)["leaves"]
      /\ p["sender"] /= l_2658
      /\ (\A q_2625 \in cands: p["digest"] <= q_2625["digest"])
      /\ submit(l_2658, [kind |-> "SR",
        committer |-> l_2658,
        parent |-> (v)["sid"],
        refs |-> {p},
        removes |-> {},
        adds |-> {},
        admins |-> {},
        other |-> FALSE], "selfremove", (acct(p["sender"])))

(*
  @type: (() => Bool);
*)
accept == \E c \in (net)["cmts"]: doAccept(c)

(*
  @type: (() => Bool);
*)
step ==
  \E l \in Leaves:
    \E t \in Leaves:
      \E x \in Accounts:
        \E d \in Digests:
          \E b \in { TRUE, FALSE }:
            accept
              \/ forkSwitch
              \/ doSync(l)
              \/ doSyncRemoved(l, b)
              \/ doRestart(l)
              \/ doUndecryptable(l)
              \/ doWelcome(l)
              \/ doRequestLeave(l, d)
              \/ doPublishSelfRemove(l, d)
              \/ doSendOther(l, (IF b THEN "app" ELSE "proposal"))
              \/ doCancel(l)
              \/ doStepDown(l)
              \/ doAdminUpdate(l, x)
              \/ doRemove(l, t, b)
              \/ doAdd(l, t)
              \/ doDeliverProposal(l)
              \/ doRelease(l)
              \/ doCommitSelfRemove(l)
              \/ doPublishFail(l)
              \/ advProposal
              \/ advCommit

(*
  @type: (() => Bool);
*)
q_step == step

================================================================================
