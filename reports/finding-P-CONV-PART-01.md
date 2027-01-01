# Finding P-CONV-PART-01 — pass partitioning changes the quiescent canonical branch

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b731e7b6a6c2161bdc13956`.
Property: `P-CONV-PART-01` (falsified model result; tension for upstream review,
not a confirmed upstream defect). Model: `protocol/convergence.qnt`, property
module `properties/convergence_properties.qnt`.

## Upstream clauses involved

- `protocol-core/convergence.md` L139-142 (Status: adopted):
  > After relevant input closes under the assumptions above, dividing that same retained input across different bounded
  > passes MUST NOT change the eventual canonical result. Input excluded by one cutoff remains eligible for a later pass
  > until the protocol assigns it a terminal disposition. Implementations MUST NOT use timer tuning or pass partitioning to
  > resolve a difference that the deterministic selection rules leave open.
- `protocol-core/convergence.md` L262-264:
  > A convergence pass snapshots `pass_base_epoch`, the epoch of the canonical group state when that pass starts. It stays
  > fixed until the pass selects and applies one branch; candidate replay during the pass does not advance it.
- `protocol-core/convergence.md` L265-271:
  > Only branches inside the rollback horizon relative to that fixed base are eligible:
  > ```text
  > pass_base_epoch - fork_epoch <= max_rewind_commits
  > ```
  > Branches outside that horizon MUST NOT be selected.
- `protocol-core/convergence.md` L275-279:
  > A losing branch remains eligible for a later pass while its `fork_epoch` is inside the rollback horizon measured from
  > the live canonical tip and all state needed to replay it remains at or after the retained anchor. It becomes permanently
  > ineligible, and its retained-only inputs become stale, when the live canonical tip moves it outside that horizon, its
  > required state is older than the retained anchor, or it has a terminal validity failure. Losing one pass is not by
  > itself permanent ineligibility.

## Minimal scenario

Two clients `c1`, `c2` start on canonical chain `1` (tip epoch 6, members
`a0,a1`), retained anchor 1, `max_rewind_commits = 5`. Two prepared branches
are added to the state:

- branch `100`: `fork_epoch = 6`, `tip_epoch = 7` (near tip);
- branch `101`: `fork_epoch = 1`, `tip_epoch = 8` (far fork).

Both clients eventually know `{1, 100, 101}`.

## Trace

Witness run `Finding_P_CONV_PART_01` in
`properties/convergence_properties.qnt` L385-394. Reproduce the ITF trace
with:

```sh
quint test properties/convergence_properties.qnt --match '^Finding_P_CONV_PART_01$' \
  --seed 1 --backend typescript --out-itf 'out_{test}_{seq}.itf.json'
```

The generated trace has 15 states (15 actions):

1. `initPartition`: c1/c2 canonical 1, tip 6, pass_base 6, members `a0,a1`.
2. `addBranch(BranchNearTip)` (100) and `addBranch(BranchFarFork)` (101).
3. c1 receives branch 100 and runs a full pass: `pass_base = 6`,
   `6 - 6 = 0 <= 5` eligible; selects 100, becomes canonical 100, tip 7,
   members `a0,a1`.
4. c1 receives branch 101; its next pass has `pass_base = 7`, branch 101's
   `fork_epoch = 1`, `7 - 1 = 6 > 5`, so 101 is ineligible; c1 settles
   quiescent on canonical 100, tip 7.
5. c2 instead receives branch 101 first and runs a full pass: `pass_base = 6`,
   `6 - 1 = 5 <= 5` eligible; selects 101, becomes canonical 101, tip 8.
6. c2 then receives branch 100; its next pass has `pass_base = 8`, branch 100's
   divergence `fork_epoch = 1` for two non-canonical branches (`min(6,1)`),
   `8 - 1 = 7 > 5`, ineligible; c2 settles quiescent on canonical 101, tip 8.

Final state: both clients are quiescent, both know `{1,100,101}` and retain
anchor 1, yet `c1.canonical = 100` (tip 7) and `c2.canonical = 101` (tip 8).
`P_CONV_PART_01` is false.

## When it does and does not occur

- Occurs when the same retained input is split across passes so each client's
  fixed `pass_base_epoch` differs when it evaluates the other branch, and the
  eligibility horizon is measured from that pass's base (L262-271). The losing
  branch is then deemed ineligible rather than merely losing a pass (L275-279
  would allow a later pass only if it stays inside the horizon from the live
  canonical tip).
- Does not occur when both branches arrive in the same pass before cutoff
  (both evaluated with `pass_base = 6`, so both remain eligible and both
  clients evaluate the same branch set), when both branches diverge from the
  same epoch, or when no branch is pushed outside the horizon by an earlier
  pass application. It also cannot occur with one client.

## Suggested clarification

Ask upstream to reconcile L139-142 with L262-279: either state that
partition-invariance applies only to input retained in a single bounded pass,
or specify how a branch that became ineligible by advancing the live canonical
tip is to remain eligible for a later pass when the full retained input has
closed, or require eligibility against a common retained-input baseline. This
is a reported tension between two adopted passages, not an assertion that an
implementation is defective.
