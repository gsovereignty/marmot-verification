# ADR-011 — Structural obligations and mixed-status documents

- Status: accepted (agent execution; maintainer review pending)
- Date: 2027-01-01 (UTC)
- Phase: 1 (triage every obligation); answers re-audit 2 findings H1, H2, H3

## Context

ADR-007 added `DECLARATIVE_RE` and said it picked up "numbered algorithm
steps and table rows". That claim was wrong. The pattern matches only
sentences containing a small set of words (`reject`, `is invalid`, `Require`
and similar). A numbered step or table row without one of those words was
never extracted. Re-audit 2 (H1) listed what was missing: the convergence
tie-break order (`convergence.md` L334-339), the Welcome receiving steps
(`joining.md` L86-116), all 40 numbered items and 19 of 21 table rows in
`transports/nostr.md`, and rows in `foundation/errors.md`.

Separately (H3), `features/push-notifications.md` has the status line
"adopted (`marmot-push-v1`); draft (`marmot-push-v2`)". The status reader
treated any status containing "draft" as draft, so the whole document,
including the adopted v1 material, was excluded.

## Decision 1: STRUCTURAL extraction

`scripts/spec_registry.py` now emits an obligation with
`modality: STRUCTURAL`, `keyword: null` for:

- every sentence of a numbered list item (`1.`, `2.`, ...) that has no
  BCP-14 keyword and does not match `DECLARATIVE_RE`
  (`structural_kind: numbered-step`);
- every table data row in which no sentence has a keyword or declarative
  match; the whole row is one obligation (`structural_kind: table-row`).
  Header rows and separator rows are skipped.

A STRUCTURAL obligation is a candidate rule, not a confirmed one. Triage
decides whether it is a rule (`uncovered`, `verified`) or not (`out-of-scope`).

### Id scheme

Within a section, ids are numbered in three bands so existing ids do not move:

1. sentences with a BCP-14 keyword: `1..K` (unchanged since before ADR-007);
2. declarative sentences: `K+1..K+D` (unchanged since ADR-007);
3. structural obligations: `K+D+1..` in document order.

All 1081 earlier normative ids and their `sentence_sha256` bindings are
unchanged. Because numbering is per band, the number after `/` is not the
position in the section: a structural step at L75 can carry a lower number
than the bare marker before it.

### What STRUCTURAL extraction does not cover

Gaps seen while triaging. None is fixed by this ADR.

- **Bare list markers.** The sentence splitter splits `1.` from the step
  text, so the marker becomes its own obligation. 86 of the 452 new
  normative STRUCTURAL obligations are a bare `N.` with no content. They are
  triaged `out-of-scope` / `meta` as extractor artifacts. They inflate the
  denominator and should be removed in the extractor, not in triage.
- **Code fences.** Fenced content is not parsed as rules. Lines inside a
  fence that begin with `||` match the table-row pattern and are extracted
  (the `token_fingerprint` preimage and `SignedRecord` layout in
  `push-notifications.md`), but the first line of each preimage, which has
  no leading `||`, is not. TLS-style struct definitions and other fenced
  layouts are not extracted at all.
- **Unnumbered bullet lists.** A `-` bullet with no keyword is not
  extracted. Examples: the canonical snapshot field list in
  `foundation/conformance.md` L13-33, and the HPKE sub-bullets under send
  step 3 in `transports/nostr.md` L457-465 (`hpke_info` layout,
  `SetupBaseS`, `Seal`), which sit under a numbered step but are bullets.
- **Prose rules.** A keywordless rule in an ordinary paragraph is still not
  extracted unless `DECLARATIVE_RE` matches it. Lowercase `must` / `should`
  stay excluded, as ADR-007 decided.
- **Lead-ins and labels.** A numbered item that is only a label
  ("**Valid `0x8014` entry present ...:**") or a lead-in ("Dispatch on
  `rumor.kind`:") is extracted as an obligation. These are triaged
  `out-of-scope` / `meta`.
- **Rows with a keyword in one cell.** When any sentence in a row has a
  keyword or declarative match, only those sentences are extracted and the
  other cells of the row are not.
- **Whole-row granularity.** A row that states several things (a tag, its
  cardinality and who must understand it) is one obligation.

## Decision 2: mixed-status documents

`MIXED_STATUS_DOCS` in `scripts/spec_registry.py` lists documents whose
Status line adopts one version and drafts another. Today it has one entry,
`features/push-notifications.md`. For such a document the status is decided
per sentence:

1. the nearest enclosing heading that names a version decides: a heading
   naming `adopted` or `marmot-push-v1` makes the sentence normative; a
   heading naming `draft`, `v2` or `marmot-push-v2` makes it draft;
2. if no enclosing heading names a version, a sentence that names only the
   draft version is draft;
3. everything else is normative.

Effect on the document: 102 normative obligations (81 keyword or
declarative, 21 structural) and 42 draft.

Known weaknesses of this rule:

- A sentence that names both versions is normative as a whole, including its
  v2 half (for example L246-248 and L1394-1396).
- Rule 3 is a default. Text about v2 that does not contain the token `v2` or
  `marmot-push-v2` and sits under a versionless heading is counted as
  normative. This errs toward a larger denominator.
- The rule is keyed on literal tokens and on this one document's headings.
  Another mixed-status document needs its own entry.

### Upstream inconsistency (open question for the maintainer)

`spec-source/mip-coverage.md` L37 says "MIP-05, Push Notifications: Draft
and optional." The document's own Status line says v1 is adopted. This
repository follows the document's Status line, because status is read from
each document (`document_statuses()`), and treats v1 as normative. Whether
v1 is adopted is a question for the upstream maintainers. It is recorded
here only; nothing is sent upstream by this work.

If the answer is that v1 is draft, remove the `MIXED_STATUS_DOCS` entry. The
102 records then become unknown ids and must be removed from
`spec/obligations-triage.yaml`.

## Measured effect

- Normative obligations: 1081 -> 1614 (+452 STRUCTURAL, +81 push v1 keyword
  or declarative).
- Draft obligations: 964 (549 keyword or declarative, 415 STRUCTURAL), still
  `draft-excluded`.
- Total: 2578.
- The 533 new normative obligations were triaged one by one against
  `spec-source/`: 21 verified, 0 tested, 212 out-of-scope (86 of them bare
  list markers), 300 uncovered. All records are `reviewed: false,
  agent_checked: true`.
- No new `tested` record was possible: `conformance/run_conformance_tests.py`
  requires every case a tested obligation lists to cite that obligation, and
  the generator binds each case to one obligation. Rules that an existing
  case exercises under another id are recorded `uncovered` with that noted.
- No new `verified` record maps to a model listed as `decision-table` in
  `spec/model-shapes.yaml`.
- 15 existing `out-of-scope` records that state behavioural rules (H2) were
  changed to `uncovered` with a specific reason.

## Correction to ADR-007

ADR-007's statement that the declarative extractor covers "numbered
algorithm steps and table rows" is withdrawn. It covered them only when the
step or cell contained one of the listed words. Its "Measured effect"
figures were correct for what it extracted; its denominator of 1081 was too
low. ADR-007's consequence that "any further keywordless form requires a new
pattern with its own ADR entry" is what this ADR does.

## Alternatives rejected

- Extending `DECLARATIVE_RE` with more verbs (`verifies`, `validates`,
  `stores`): rejected; the missing rules are defined by list and table
  structure, and a verb list would miss rows that are pure data (constants,
  tag cardinalities, tie-break criteria).
- Treating push-notifications as wholly normative or wholly draft: rejected;
  either contradicts the document's own Status line.
- Following `mip-coverage.md` over the document Status line: rejected;
  every other document's status is read from its own Status line.
- Renumbering a section in document order: rejected, as in ADR-007; it
  would break every existing id and triage binding.

## Consequences

- The denominator is 1614 normative obligations, of which 86 are extractor
  artifacts until the bare-marker split is fixed.
- `uncovered` now appears in `spec/obligations-triage.yaml` for the first
  time (315 records). Coverage figures drop accordingly; that is the honest
  state.
- STRUCTURAL obligations in draft documents (415) stay draft-excluded.
- The gaps listed above mean the denominator is still understated for rules
  in code fences, unnumbered bullets and plain prose.
