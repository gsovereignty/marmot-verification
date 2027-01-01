# Finding P-CONV-DEPTH-01 — self-update elongation can reverse a privileged removal

Date: 2026-12-31 (UTC). Normative pin: `spec-source/` at
`2f213a42850c67d60b730e7b6a6c2161bdc13956`.
Property: `P-CONV-DEPTH-01` (falsified observation property; documented
upstream non-guarantee, not a defect). Model: `protocol/convergence.qnt`,
property module `properties/convergence_properties.qnt`.

## Upstream clause involved

- `protocol-core/convergence.md` L153-155 (Status: adopted):
  > The preparation opportunity is bounded anti-starvation behavior, not an unconditional administrative-progress
  > guarantee. Marmot does not guarantee that a privileged transition becomes canonical while valid selection-relevant
  > input, including ordinary self-updates, continues without bound.

Also relevant to branch eligibility:
`protocol-core/convergence.md` L265-271 (rollback horizon from the fixed
`pass_base_epoch`).

## Minimal scenario

Canonical chain `1` has tip epoch 6; its tip commit is the privileged admin
removal of `a2` by `a0`, so canonical members are `a0,a1`. A competing
branch `100` is prepared with:

- `fork_epoch = 5`, `tip_epoch = 8` (three ordinary self-update commits);
- `tip_priority = Ordinary`, committer `a2`, `all_self_update = true`;
- `result_members = {a0,a1,a2}`.

One client `c1` with retained anchor 1 and `max_rewind_commits = 5`.

## Trace

Witness run `Finding_P_CONV_DEPTH_01` in
`properties/convergence_properties.qnt` L397-404. Reproduce the ITF trace
with:

```sh
quint test properties/convergence_properties.qnt --match '^Finding_P_CONV_DEPTH_01$' \
  --seed 1 --backend typescript --out-itf 'out_{test}_{seq}.itf.json'
```

The generated trace has 8 states (8 actions):

1. `init`: c1 canonical 1, tip 6, members `a0,a1`.
2. `addBranch(BranchReversal)` adds branch 100 (fork 5, tip 8, self-update-only).
3. `deliverBranch("c1", 100)`: c1 knows `{1,100}`.
4. `startPass("c1")`: pass_base 6, phase 1.
5. `admitBranch("c1", 100)`: branch 100 admitted; `6 - 5 = 1 <= 5`.
6. `cutoff("c1")`: phase 2.
7. `resolve("c1")`: canonical suffix (fork 5, tip 6, depth 1, privileged) and
   branch 100 (fork 5, tip 8, depth 3, ordinary) both eligible; branch 100 wins
   on greater effective depth; phase 3.
8. `applySelected("c1")`: canonical becomes 100, tip 8, members
   `{a0,a1,a2}`, lifecycle Stable, phase 0, settled.

`P_CONV_DEPTH_01` is false: a longer self-update-only branch displaced the
shorter canonical privileged removal.

## When it does and does not occur

- Occurs when a competing self-update-only branch is eligible under the
  rollback horizon and has a greater selection depth than the branch carrying
  the privileged removal.
- Does not occur when the self-update branch is outside the rollback horizon,
  needs state older than the retained anchor, is invalid, or no longer branch
  competes; then the privileged removal remains canonical.
- Upstream explicitly states this is not guaranteed (L153-155), so this is a
  documented non-guarantee observation, not an implementation or specification
  defect. The property carries `observation: true` and owns no obligation.

## Suggested clarification

No normative change is required. Upstream could optionally add a non-normative
note in the convergence or admin policy guidance that clients and operators
must not rely on a privileged removal surviving unbounded ordinary
self-update traffic, and that anti-starvation is bounded only.
