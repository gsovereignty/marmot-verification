// Member departure properties, stated over protocol state (s.g, s.net, s.cl) and recorded
// history (s.h) of protocol/member_departure.qnt. None of them calls a model decision
// function; the account of a leaf and the lookup of a past state are restated here.
// Upstream: spec-source/protocol-core/member-departure.md, cited per property.
module member_departure_properties {
  import member_departure.* from "../protocol/member_departure"

  pure def accountOf(l: str): str =
    if (l == "a1" or l == "a2") "A" else if (l == "b1") "B" else if (l == "c1") "C" else "D"

  // true when the state with id `sid` was canonical at some time and satisfies `f`
  def stateAt(sid: int, f: GState => bool): bool = s.h.states.exists(x => x.sid == sid and f(x))

  def isUp(l: str): bool = not(s.cl.down.contains(l))

  // P-DEP-ACCOUNT-01. member-departure.md L31-L34: a client that removes an account
  // includes a Remove for every current leaf of it in one Commit and the same Commit takes
  // the account off the admin list; admin-policy-v1.md L37-L39: in valid group state every
  // key in `admins` has a member leaf.
  val P_DEP_ACCOUNT_01 = and {
    s.h.ccmts.forall(r => r.intent == "account" implies stateAt(r.c.parent, x => and {
      x.leaves.forall(l => accountOf(l) == r.target_acct implies r.c.removes.contains(l)),
      not(r.c.admins.contains(r.target_acct))
    })),
    s.h.states.forall(x => x.admins.forall(a => x.leaves.exists(l => accountOf(l) == a)))
  }

  val NV_P_DEP_ACCOUNT_01 = s.h.trans.exists(t => and {
    t.c.removes.size() >= 2,
    s.h.ccmts.exists(r => r.c == t.c and r.intent == "account"),
    stateAt(t.parent, x => x.admins.contains(accountOf("a1")) and t.c.removes.contains("a1")),
    stateAt(t.child, y => not(y.admins.contains(accountOf("a1"))))
  })

  // P-DEP-PARTIAL-01. member-departure.md L35-L39: a receiver MUST NOT reject a Commit for
  // removing only some of an account's leaves; such a Commit is a device removal. Stated as:
  // no Commit was rejected that is an admin's Remove of one account's leaves, some but not
  // all of them, with the admin list left as it was.
  def partialRemove(c: Cmt): bool = and {
    c.kind == "RM", c.removes.size() > 0,
    stateAt(c.parent, x => and {
      x.leaves.contains(c.committer),
      x.admins.contains(accountOf(c.committer)),
      not(c.removes.contains(c.committer)),
      c.removes.subseteq(x.leaves),
      c.removes.forall(r => c.removes.forall(q => accountOf(r) == accountOf(q))),
      c.removes.forall(r => x.leaves.exists(o => accountOf(o) == accountOf(r) and not(c.removes.contains(o)))),
      c.admins == x.admins
    })
  }

  val P_DEP_PARTIAL_01 = s.h.rejected.forall(c => not(partialRemove(c)))

  val NV_P_DEP_PARTIAL_01 = s.h.trans.exists(t => partialRemove(t.c))

  // P-DEP-CREATE-01. member-departure.md L50, L52-L54, L56-L57: a conforming client creates
  // a SelfRemove only as a current member whose account is off the admin list in the
  // canonical state it is created for.
  val P_DEP_CREATE_01 = s.h.sends.forall(e => e.kind == "sr" implies
    stateAt(e.sid, x => x.leaves.contains(e.leaf) and not(x.admins.contains(accountOf(e.leaf)))))

  // a departing admin: its leave was accepted while its account was an active admin
  val NV_P_DEP_CREATE_01 = s.h.sends.exists(e => e.kind == "sr" and
    s.h.accepts.exists(a => a.leaf == e.leaf and a.sid < e.sid and
      stateAt(a.sid, x => x.admins.contains(accountOf(a.leaf)))))

  // P-DEP-LEAVE-START-01. member-departure.md L60-L61: a client MUST NOT accept a leave for
  // an account that canonical state makes the last active admin.
  val P_DEP_LEAVE_START_01 = s.h.accepts.forall(a =>
    stateAt(a.sid, x => x.leaves.contains(a.leaf) and x.admins != Set(accountOf(a.leaf))))

  // an admin's leave was accepted, and a device that is not leaving holds a canonical
  // state in which its account is the last active admin (the case that must be refused)
  val NV_P_DEP_LEAVE_START_01 = and {
    s.h.accepts.exists(a => stateAt(a.sid, x => x.admins.contains(accountOf(a.leaf)))),
    Leaves.exists(l => and {
      isUp(l), not(s.cl.marked.contains(l)), not(s.cl.leaving.contains(l)),
      s.cl.view.get(l).leaves.contains(l), s.cl.view.get(l).admins == Set(accountOf(l))
    })
  }

  // P-DEP-LEAVING-01. member-departure.md L78-L80: while `Leaving` the member sends no MLS
  // application message and no non-SelfRemove proposal; L81-L82: it never generates fresh
  // SelfRemove bytes for a source epoch it already generated one for.
  val P_DEP_LEAVING_01 = and {
    s.h.sends.forall(e => e.leaving implies e.kind == "sr"),
    s.h.sends.forall(e1 => s.h.sends.forall(e2 =>
      (e1.kind == "sr" and e2.kind == "sr" and e1.leaf == e2.leaf and e1.sid == e2.sid) implies e1.digest == e2.digest))
  }

  // a leaving member's first SelfRemove went stale and it generated one for a later epoch
  val NV_P_DEP_LEAVING_01 = s.h.sends.exists(e1 => s.h.sends.exists(e2 =>
    e1.kind == "sr" and e2.kind == "sr" and e1.leaf == e2.leaf and e1.sid < e2.sid))

  // P-DEP-ADMIN-01. member-departure.md L78-L79, L102-L104, L61-L62: the only group-state
  // Commit a `Leaving` member sends is the step-down, an admin-policy update that removes
  // its own account from that state's admin list and leaves every other entry.
  val P_DEP_ADMIN_01 = s.h.ccmts.forall(r => r.leaving implies and {
    r.c.kind == "AP",
    stateAt(r.c.parent, x => and {
      x.admins.contains(accountOf(r.c.committer)),
      r.c.admins == x.admins.exclude(Set(accountOf(r.c.committer)))
    })
  })

  val NV_P_DEP_ADMIN_01 = s.h.trans.exists(t => s.h.ccmts.exists(r => r.leaving and r.c == t.c))

  // P-DEP-BLOCKED-01. member-departure.md L110-L115: while canonical state makes the
  // account the last active admin the leave is blocked and the client generates no new
  // message in the group: no SelfRemove, admin-policy update, other proposal, Commit or
  // application message.
  val P_DEP_BLOCKED_01 = and {
    s.h.ccmts.forall(r => r.leaving implies stateAt(r.c.parent, x => x.admins != Set(accountOf(r.c.committer)))),
    s.h.sends.forall(e => e.leaving implies stateAt(e.sid, x => x.admins != Set(accountOf(e.leaf))))
  }

  // a `Leaving` device holds a canonical state that makes its account the last active admin
  val NV_P_DEP_BLOCKED_01 = Leaves.exists(l => and {
    s.cl.leaving.contains(l), isUp(l), not(s.cl.marked.contains(l)),
    s.cl.view.get(l).admins == Set(accountOf(l))
  })

  // P-DEP-CANCEL-01. member-departure.md L123-L127: a leave is cancelled only with the
  // lifecycle Stable, convergence Settled and the settled canonical state still making the
  // account the last active admin; L83-L86: while canonical state contains the local leaf,
  // `Leaving` otherwise ends only by removal (or rejoin after it).
  val P_DEP_CANCEL_01 = and {
    s.h.cancels.forall(k => k.stable and k.settled and stateAt(k.sid, x => x.admins == Set(accountOf(k.leaf)))),
    s.h.accepts.forall(a =>
      (s.cl.removed_at.get(a.leaf) < a.sid and not(s.h.cancels.exists(k => k.leaf == a.leaf and k.sid >= a.sid)))
        implies s.cl.leaving.contains(a.leaf))
  }

  val NV_P_DEP_CANCEL_01 = s.h.cancels.size() > 0

  // P-DEP-PUBLISH-FAIL-01. member-departure.md L156-L157: after a failed publish of its own
  // SelfRemove-only Commit the client has discarded the pending state (it is still on the
  // Commit's parent state, nothing pending) and the SelfRemove is still retained. Also the
  // publish-before-apply consequence: a device's group state is always one that was
  // canonical.
  val P_DEP_PUBLISH_FAIL_01 = and {
    s.h.pubfails.forall(f => not(f.pending_after) and f.view_after == f.c.parent and f.c.refs.subseteq(f.retained_after)),
    Leaves.forall(l => s.h.states.contains(s.cl.view.get(l)))
  }

  val NV_P_DEP_PUBLISH_FAIL_01 = s.h.pubfails.exists(f => f.c.kind == "SR" and f.c.refs.size() > 0)

  // P-DEP-AUTH-COMMIT-01. member-departure.md L69, L269-L270: the leaving member does not
  // commit its own SelfRemove; neither a conforming client's Commit nor any accepted Commit
  // has the committer as the sender of a referenced SelfRemove.
  val P_DEP_AUTH_COMMIT_01 = and {
    s.h.trans.forall(t => t.c.kind == "SR" implies t.c.refs.forall(p => p.sender != t.c.committer)),
    s.h.ccmts.forall(r => r.c.kind == "SR" implies r.c.refs.forall(p => p.sender != r.c.committer))
  }

  // a leaving non-admin member's Commit of its own, otherwise valid, SelfRemove was rejected
  val NV_P_DEP_AUTH_COMMIT_01 = s.h.rejected.exists(c => and {
    c.kind == "SR", not(c.other), c.refs.size() == 1,
    c.refs.forall(p => p.sender == c.committer and p.target == p.sender and p.src == c.parent),
    stateAt(c.parent, x => x.leaves.contains(c.committer) and not(x.admins.contains(accountOf(c.committer))))
  })

  // P-DEP-RETAIN-01. member-departure.md L159-L160: every distinct valid SelfRemove a
  // client received from a leaving leaf for the source epoch it is on stays retained while
  // that leaf is still a member there.
  val P_DEP_RETAIN_01 = Leaves.forall(l => (isUp(l) and not(s.cl.marked.contains(l))) implies
    s.h.seen.get(l).forall(p =>
      (p.src == s.cl.view.get(l).sid and s.cl.view.get(l).leaves.contains(p.sender)) implies s.cl.retained.get(l).contains(p)))

  val NV_P_DEP_RETAIN_01 = Leaves.exists(l => s.cl.retained.get(l).exists(p => s.cl.retained.get(l).exists(q =>
    p.sender == q.sender and p.src == q.src and p.digest != q.digest and p.src == s.cl.view.get(l).sid)))

  // P-DEP-SELECT-01. member-departure.md L160-L162, L175-L176: for a local SelfRemove-only
  // Commit the client uses the retained proposal with the lowest digest among those of that
  // leaf for that source epoch.
  val P_DEP_SELECT_01 = s.h.ccmts.forall(r => r.c.kind == "SR" implies
    r.c.refs.forall(p => r.retained.forall(q =>
      (q.sender == p.sender and q.src == r.c.parent) implies p.digest <= q.digest)))

  val NV_P_DEP_SELECT_01 = s.h.ccmts.exists(r => r.c.kind == "SR" and
    r.c.refs.exists(p => r.retained.exists(q => q.sender == p.sender and q.src == r.c.parent and q.digest != p.digest)))

  // P-DEP-VALIDATE-01. member-departure.md L264-L272, L138-L140, L92-L93: every accepted
  // SelfRemove-only Commit references at least one SelfRemove and nothing else, was sent by
  // a current member other than a referenced sender, and each referenced proposal targets
  // its sender, is bound to the Commit's parent epoch, and has a sender that is a member
  // and not an active admin in that source-epoch state.
  val P_DEP_VALIDATE_01 = s.h.trans.forall(t => t.c.kind == "SR" implies and {
    t.c.refs.size() > 0,
    not(t.c.other),
    stateAt(t.parent, x => x.leaves.contains(t.c.committer)),
    t.c.refs.forall(p => and {
      p.target == p.sender,
      p.src == t.parent,
      p.sender != t.c.committer,
      stateAt(p.src, y => y.leaves.contains(p.sender) and not(y.admins.contains(accountOf(p.sender))))
    })
  })

  val NV_P_DEP_VALIDATE_01 = s.h.trans.exists(t => t.c.kind == "SR" and t.c.refs.size() > 0)

  // P-DEP-DEVICE-01. member-departure.md L180-L184, L191-L195 with admin-policy-v1.md
  // L110-L113: a Remove accepted from a committer that is not an active admin removes only
  // other leaves of the committer's own account, and only while account-devices is
  // required; a same-account Remove leaves the account's admin status as it was.
  val P_DEP_DEVICE_01 = s.h.trans.forall(t => t.c.kind == "RM" implies
    stateAt(t.parent, x => stateAt(t.child, y => and {
      not(x.admins.contains(accountOf(t.c.committer))) implies
        (s.g.req_ad and t.c.removes.forall(r => accountOf(r) == accountOf(t.c.committer) and r != t.c.committer)),
      t.c.removes.forall(r => accountOf(r) == accountOf(t.c.committer)) implies
        (x.admins.contains(accountOf(t.c.committer)) == y.admins.contains(accountOf(t.c.committer)))
    })))

  // another device of an admin account removed a device and the account is still an admin
  val NV_P_DEP_DEVICE_01 = s.h.trans.exists(t => and {
    t.c.kind == "RM",
    t.c.removes.forall(r => accountOf(r) == accountOf(t.c.committer)),
    stateAt(t.parent, x => x.admins.contains(accountOf(t.c.committer))),
    stateAt(t.child, y => y.admins.contains(accountOf(t.c.committer)))
  })

  // P-DEP-REALIZE-01. member-departure.md L209-L217: whenever a running client's retained
  // canonical state records its own leaf's removal, the copy is marked removed and the
  // self-removed notification for that state was emitted, including after a crash between
  // recording the state and realizing it; L232: a removed copy is not presented as active;
  // L245-L248: it is not presented as removed from the group while a leaf of its account
  // remains in the resulting state.
  val P_DEP_REALIZE_01 = Leaves.forall(l => isUp(l) implies and {
    not(s.cl.view.get(l).leaves.contains(l)) implies
      (s.cl.marked.contains(l) and s.cl.notified_at.get(l) == s.cl.view.get(l).sid),
    s.cl.marked.contains(l) implies s.cl.present.get(l) != "active",
    (s.cl.marked.contains(l) and s.cl.view.get(l).leaves.exists(o => accountOf(o) == accountOf(l))) implies
      s.cl.present.get(l) != "removed_account"
  })

  // a removal was realized on restart after a crash
  val NV_P_DEP_REALIZE_01 = s.h.recovered.size() > 0

  // a device was removed while another device of its account stays
  val NV_P_DEP_REALIZE_01_DEVICE = Leaves.exists(l => and {
    s.cl.marked.contains(l), s.cl.removed_at.get(l) > 0,
    s.cl.view.get(l).leaves.exists(o => accountOf(o) == accountOf(l))
  })

  // P-DEP-REMOVED-01. member-departure.md L229-L231: a removed member prepares and
  // publishes no Commit, proposal or application message, so every message a conforming
  // client generated came from a leaf of the canonical state it was generated on;
  // L224-L227: a copy is marked removed only on a canonical state that records the removal
  // of its own leaf, never because input was undecryptable.
  val P_DEP_REMOVED_01 = and {
    s.h.sends.forall(e => stateAt(e.sid, x => x.leaves.contains(e.leaf))),
    s.h.ccmts.forall(r => stateAt(r.c.parent, x => x.leaves.contains(r.c.committer))),
    Leaves.forall(l => s.cl.marked.contains(l) implies not(s.cl.view.get(l).leaves.contains(l)))
  }

  // a member was removed during the run, and a member with undecryptable input is not
  val NV_P_DEP_REMOVED_01 = and {
    Leaves.exists(l => s.cl.marked.contains(l) and s.cl.removed_at.get(l) > 0),
    Leaves.exists(l => s.cl.repair.contains(l) and not(s.cl.marked.contains(l)))
  }

  // P-DEP-REENTRY-01. member-departure.md L253-L256 with admin-policy-v1.md L104-L113: a
  // leaf that is not in a canonical state is in the next one only through an Add committed
  // by a current member that is an active admin (or, while account-devices is required, by
  // a device of the same account); and a local copy that was removed is active again only
  // after processing a Welcome for a state that such an accepted Add produced after the
  // removal.
  val P_DEP_REENTRY_01 = and {
    s.h.trans.forall(t => stateAt(t.parent, x => stateAt(t.child, y =>
      y.leaves.forall(l => not(x.leaves.contains(l)) implies and {
        t.c.kind == "ADD",
        t.c.adds.contains(l),
        x.leaves.contains(t.c.committer),
        x.admins.contains(accountOf(t.c.committer)) or (s.g.req_ad and accountOf(l) == accountOf(t.c.committer))
      })))),
    Leaves.forall(l => (s.cl.removed_at.get(l) >= 0 and not(s.cl.marked.contains(l)) and isUp(l)) implies and {
      s.cl.joined_at.get(l) > s.cl.removed_at.get(l),
      s.h.trans.exists(t => t.child == s.cl.joined_at.get(l) and t.c.kind == "ADD" and t.c.adds.contains(l))
    })
  }

  // a removed member is a member again, on its own device, after an authorized Add
  val NV_P_DEP_REENTRY_01 = Leaves.exists(l => and {
    s.cl.removed_at.get(l) >= 0, not(s.cl.marked.contains(l)),
    s.cl.view.get(l).leaves.contains(l), s.cl.joined_at.get(l) > s.cl.removed_at.get(l)
  })

  // an unauthorized Add (by the removed member itself or by a non-admin) was rejected
  val NV_P_DEP_REENTRY_01_UNAUTHORIZED = s.h.rejected.exists(c => c.kind == "ADD" and
    stateAt(c.parent, x => c.adds.forall(t => not(x.leaves.contains(t))) and
      not(x.admins.contains(accountOf(c.committer)))))

  // ---- witnesses ----

  def rm(committer: str, parent: int, removes: Set[str], admins: Set[str]): Cmt = {
    kind: "RM", committer: committer, parent: parent, refs: Set(), removes: removes, adds: Set(), admins: admins, other: false
  }

  action inject(c: Cmt): bool = all {
    s' = { ...s, net: { ...s.net, cmts: s.net.cmts.union(Set(c)) } }
  }

  action injectProp(p: Prop): bool = all {
    s' = { ...s, net: { ...s.net, props: s.net.props.union(Set(p)) } }
  }

  def sr(committer: str, parent: int, refs: Set[Prop], other: bool): Cmt = {
    kind: "SR", committer: committer, parent: parent, refs: refs, removes: Set(), adds: Set(), admins: Set(), other: other
  }

  def add(committer: str, parent: int, t: str): Cmt = {
    kind: "ADD", committer: committer, parent: parent, refs: Set(), removes: Set(), adds: Set(t), admins: Set(), other: false
  }

  def selfRemove(l: str, src: int, d: int): Prop = { sender: l, target: l, src: src, digest: d }

  // Witness convention: `init.then(...).then(a).fail().then(init)` states that action `a`
  // is not enabled for a conforming client after that prefix, then starts again from init.

  // b1 removes account A (two leaves, an admin) in one Commit. Before that, a Remove of
  // both leaves that keeps A on the admin list is offered and rejected.
  run PropertyWitness_P_DEP_ACCOUNT_01 = init
    .then(inject(rm("b1", 0, Set("a1", "a2"), Set("A", "B"))))
    .then(doAccept(rm("b1", 0, Set("a1", "a2"), Set("A", "B"))))
    .expect(s.g.canon.sid == 0 and s.h.rejected.size() == 1)
    .then(doRemove("b1", "a1", true))
    .then(doAccept(rm("b1", 0, Set("a1", "a2"), Set("B"))))
    .expect(P_DEP_ACCOUNT_01 and NV_P_DEP_ACCOUNT_01 and s.g.canon.leaves == Set("b1", "c1") and s.g.canon.admins == Set("B"))

  // b1 removes only a1; the Commit is accepted as a device removal
  run PropertyWitness_P_DEP_PARTIAL_01 = init
    .then(doRemove("b1", "a1", false))
    .then(accept)
    .expect(P_DEP_PARTIAL_01 and NV_P_DEP_PARTIAL_01 and s.g.canon.leaves == Set("a2", "b1", "c1") and s.g.canon.admins == Set("A", "B"))

  // admin a1 leaves: no SelfRemove while its account is an admin; step-down first
  run PropertyWitness_P_DEP_CREATE_01 = init
    .then(doRequestLeave("a1", 2))
    .then(doPublishSelfRemove("a1", 2))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 2))
    .then(doStepDown("a1"))
    .then(accept)
    .then(doPublishSelfRemove("a1", 2))
    .expect(P_DEP_CREATE_01 and NV_P_DEP_CREATE_01 and s.g.canon.admins == Set("B") and s.net.props.size() == 1)

  // a1's leave is accepted; B steps out, so on a2 account A is the last active admin and
  // a2's leave is not accepted
  run PropertyWitness_P_DEP_LEAVE_START_01 = init
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a2"))
    .then(doRequestLeave("a2", 1))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a2"))
    .expect(P_DEP_LEAVE_START_01 and NV_P_DEP_LEAVE_START_01 and s.g.canon.admins == Set("A") and not(s.cl.leaving.contains("a2")))

  // c1 is leaving: no application message, no second SelfRemove for the same source epoch;
  // its SelfRemove goes stale when another Commit is accepted and it publishes one for the
  // new epoch
  run PropertyWitness_P_DEP_LEAVING_01 = init
    .then(doRequestLeave("c1", 2))
    .then(doSendOther("c1", "app"))
    .fail()
    .then(init)
    .then(doRequestLeave("c1", 2))
    .then(doPublishSelfRemove("c1", 3))
    .fail()
    .then(init)
    .then(doRequestLeave("c1", 2))
    .expect(P_DEP_LEAVING_01 and s.h.sends.size() == 1)
    .then(doAdd("b1", "d1"))
    .then(accept)
    .then(doSync("c1"))
    .then(doPublishSelfRemove("c1", 3))
    .expect(P_DEP_LEAVING_01 and NV_P_DEP_LEAVING_01 and s.cl.gen.size() == 2)

  // a1 is leaving: it designates no other admin; its step-down removes only A
  run PropertyWitness_P_DEP_ADMIN_01 = init
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("a1", "C"))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doStepDown("a1"))
    .then(accept)
    .expect(P_DEP_ADMIN_01 and NV_P_DEP_ADMIN_01 and s.g.canon.admins == Set("B") and s.cl.view.get("a1").sid == 1)

  // a1 is leaving; B steps out first, so canonical state makes A the last active admin:
  // a1 sends no step-down, no SelfRemove and no application message
  run PropertyWitness_P_DEP_BLOCKED_01 = init
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a1"))
    .then(doStepDown("a1"))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a1"))
    .then(doPublishSelfRemove("a1", 1))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a1"))
    .then(doSendOther("a1", "app"))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a1"))
    .expect(P_DEP_BLOCKED_01 and NV_P_DEP_BLOCKED_01 and s.cl.leaving.contains("a1") and s.h.ccmts.size() == 1 and s.h.sends.size() == 0)

  // a leave that is not blocked cannot be cancelled; a blocked one can
  run PropertyWitness_P_DEP_CANCEL_01 = init
    .then(doRequestLeave("a1", 1))
    .then(doCancel("a1"))
    .fail()
    .then(init)
    .then(doRequestLeave("a1", 1))
    .then(doAdminUpdate("b1", "B"))
    .then(accept)
    .then(doSync("a1"))
    .then(doCancel("a1"))
    .expect(P_DEP_CANCEL_01 and NV_P_DEP_CANCEL_01 and not(s.cl.leaving.contains("a1")))

  run PropertyWitness_P_DEP_PUBLISH_FAIL_01 = init
    .then(doRequestLeave("c1", 2))
    .then(doDeliverProposal("b1"))
    .then(doCommitSelfRemove("b1"))
    .then(doPublishFail("b1"))
    .expect(P_DEP_PUBLISH_FAIL_01 and NV_P_DEP_PUBLISH_FAIL_01 and s.net.cmts.size() == 0 and s.cl.retained.get("b1").size() == 1)

  // c1 commits its own SelfRemove; the Commit is rejected
  run PropertyWitness_P_DEP_AUTH_COMMIT_01 = init
    .then(doRequestLeave("c1", 2))
    .then(inject(sr("c1", 0, Set(selfRemove("c1", 0, 2)), false)))
    .then(accept)
    .expect(P_DEP_AUTH_COMMIT_01 and NV_P_DEP_AUTH_COMMIT_01 and s.g.canon.sid == 0)

  // two distinct SelfRemove proposals of c1 for the same source epoch are both retained
  run PropertyWitness_P_DEP_RETAIN_01 = init
    .then(doRequestLeave("c1", 2))
    .then(injectProp(selfRemove("c1", 0, 1)))
    .then(doDeliverProposal("b1"))
    .then(doDeliverProposal("b1"))
    .expect(P_DEP_RETAIN_01 and NV_P_DEP_RETAIN_01 and s.cl.retained.get("b1").size() == 2)

  run PropertyWitness_P_DEP_SELECT_01 = init
    .then(doRequestLeave("c1", 2))
    .then(injectProp(selfRemove("c1", 0, 1)))
    .then(doDeliverProposal("b1"))
    .then(doDeliverProposal("b1"))
    .then(doCommitSelfRemove("b1"))
    .expect(P_DEP_SELECT_01 and NV_P_DEP_SELECT_01 and s.net.cmts.forall(c => c.refs.forall(p => p.digest == 1)))

  // a SelfRemove-only Commit that references an admin's SelfRemove, and one that also
  // carries another proposal, are rejected; b1's Commit of c1's SelfRemove is accepted
  run PropertyWitness_P_DEP_VALIDATE_01 = init
    .then(doRequestLeave("c1", 2))
    .then(injectProp(selfRemove("a1", 0, 1)))
    .then(inject(sr("b1", 0, Set(selfRemove("a1", 0, 1)), false)))
    .then(doAccept(sr("b1", 0, Set(selfRemove("a1", 0, 1)), false)))
    .then(inject(sr("b1", 0, Set(selfRemove("c1", 0, 2)), true)))
    .then(doAccept(sr("b1", 0, Set(selfRemove("c1", 0, 2)), true)))
    .expect(P_DEP_VALIDATE_01 and s.g.canon.sid == 0 and s.h.rejected.size() == 2)
    .then(doDeliverProposal("b1"))
    .then(doCommitSelfRemove("b1"))
    .then(doAccept(sr("b1", 0, Set(selfRemove("c1", 0, 2)), false)))
    .expect(P_DEP_VALIDATE_01 and NV_P_DEP_VALIDATE_01 and s.g.canon.leaves == Set("a1", "a2", "b1"))

  // non-admin c1's Remove of a1 is rejected; a2 removes a1 (same account, an admin) and
  // account A keeps its admin entry
  run PropertyWitness_P_DEP_DEVICE_01 = init
    .then(inject(rm("c1", 0, Set("a1"), Set("A", "B"))))
    .then(doAccept(rm("c1", 0, Set("a1"), Set("A", "B"))))
    .expect(P_DEP_DEVICE_01 and s.g.canon.sid == 0)
    .then(doRemove("a2", "a1", false))
    .then(doAccept(rm("a2", 0, Set("a1"), Set("A", "B"))))
    .expect(P_DEP_DEVICE_01 and NV_P_DEP_DEVICE_01 and s.g.canon.admins == Set("A", "B"))

  // c1 crashes after recording the removing state and realizes it on restart; a1 is removed
  // while a2 stays and is shown as inactive on this device
  run PropertyWitness_P_DEP_REALIZE_01 = init
    .then(doRemove("b1", "c1", true))
    .then(accept)
    .then(doSyncRemoved("c1", true))
    .then(doRestart("c1"))
    .expect(P_DEP_REALIZE_01 and NV_P_DEP_REALIZE_01)
    .then(doRemove("b1", "a1", false))
    .then(doAccept(rm("b1", 1, Set("a1"), Set("A", "B"))))
    .then(doSyncRemoved("a1", false))
    .expect(P_DEP_REALIZE_01 and NV_P_DEP_REALIZE_01 and NV_P_DEP_REALIZE_01_DEVICE and
      s.cl.present.get("c1") == "removed_account" and s.cl.present.get("a1") == "inactive_device")

  // the removed d1 sends nothing; undecryptable input does not make a1 removed; c1 is removed
  run PropertyWitness_P_DEP_REMOVED_01 = init
    .then(doSendOther("d1", "app"))
    .fail()
    .then(init)
    .then(doUndecryptable("a1"))
    .expect(P_DEP_REMOVED_01 and s.h.sends.size() == 0 and not(s.cl.marked.contains("a1")))
    .then(doRemove("b1", "c1", false))
    .then(accept)
    .then(doSyncRemoved("c1", false))
    .expect(P_DEP_REMOVED_01 and NV_P_DEP_REMOVED_01 and not(s.cl.marked.contains("a1")))

  // Unauthorized Adds of the removed d1 are rejected: by d1 itself, by non-admin c1, and by
  // a1 after its own leaf was removed (its account is still an admin). Admin b1 adds d1 and
  // d1 rejoins by Welcome.
  run PropertyWitness_P_DEP_REENTRY_01 = init
    .then(inject(add("d1", 0, "d1")))
    .then(doAccept(add("d1", 0, "d1")))
    .then(inject(add("c1", 0, "d1")))
    .then(doAccept(add("c1", 0, "d1")))
    .then(doRemove("b1", "a1", false))
    .then(doAccept(rm("b1", 0, Set("a1"), Set("A", "B"))))
    .then(inject(add("a1", 1, "d1")))
    .then(doAccept(add("a1", 1, "d1")))
    .expect(P_DEP_REENTRY_01 and s.g.canon.sid == 1 and s.h.rejected.size() == 3)
    .then(doAdd("b1", "d1"))
    .then(doAccept(add("b1", 1, "d1")))
    .then(doWelcome("d1"))
    .expect(P_DEP_REENTRY_01 and NV_P_DEP_REENTRY_01 and NV_P_DEP_REENTRY_01_UNAUTHORIZED and
      s.g.canon.leaves.contains("d1") and s.cl.view.get("d1").sid == 2)
}
