# ADR-007 — Declarative obligation extraction gap

- Status: accepted (agent execution; maintainer review pending)
- Date: 2026-12-31 (UTC)
- Phase: 1, step 4

## Context

The obligation extractor counted only uppercase BCP-14 keywords (MUST, MUST NOT,
REQUIRED, SHALL, SHALL NOT, SHOULD, SHOULD NOT, RECOMMENDED, MAY, OPTIONAL).
Upstream's working rule says to use MUST/SHOULD/MAY only when a sentence is
meant to become normative, but several normative documents also state
mandatory rules in declarative or imperative form without a keyword: "is
invalid", "is rejected", imperative "Reject ...", numbered algorithm steps and
table rows. Phase 1 step 4 requires recording such extractor gaps in
`decisions/` and extending the extractor so the obligation exists.

## Decision

Add `DECLARATIVE_RE` in `scripts/spec_registry.py` (documented in the module
docstring). It applies only to sentences with no uppercase modal keyword and
matches:

- `is/are/be/been/become(s)/remain(s)/make(s) <invalid|rejected|required|forbidden|prohibited|refused|ignored|unreadable>`
- any whole-word `reject`, `rejects`, `rejected` (imperative steps, "rejects
  the Welcome", numbered-step verbs, table cells)
- imperative `Require`

Each matched sentence yields one obligation with `modality: DECLARATIVE`,
`keyword: null`, `modal_count: 1`. `property_checks.py` accepts
`DECLARATIVE` alongside the RFC 2119 classes. Sentences that still match no
pattern are not extracted; lowercase `must`/`should`/`may` prose is still
not extracted, consistent with upstream's keyword rule.

Obligation-id stability: existing modal-sentence ids keep their historical
1..K section numbering. Declarative ids are numbered after K (K+1..), so all
946 pre-existing normative ids and their `sentence_sha256` bindings are
unchanged, and every existing triage record remains valid.

## Measured effect

- Normative obligations: 946 -> 1081 (+135 declarative sentences).
- Draft documents: 524 -> 630 (+106 declarative sentences, still excluded as
  draft-excluded/uncovered and not assurance).
- Total: 1470 -> 1711.
- The 135 new normative obligations were triaged individually by reading each
  sentence in `spec-source/` context: 92 verified, 19 tested (encoding/crypto
  vectors), 24 out-of-scope (deployment rationale, compatibility context,
  meta/ownership statements, profile-choice notes). All records use
  `reviewed: false, agent_checked: true`.

## Alternatives rejected

- Extracting lowercase `must`/`should`/`may`: rejected because upstream
  README "Working Rules" (L71) and `features/agents-in-chats.md` L59 state
  the uppercase forms are the normative keywords; lowercase is prose.
- Hand-editing `spec/obligations.yaml`: rejected; generated files are never
  hand-edited.
- Renumbering all obligations from scratch: rejected because it would break
  every `obligation_id` binding and triage record.

## Consequences

- The denominator is now 1081 normative obligations. Any further keywordless
  form requires a new pattern with its own ADR entry before it is counted.
- `modality: DECLARATIVE` obligations carry no RFC 2119 class; report fields
  show them as their own modality and triage treats them like any normative
  sentence.
- The 106 new draft-document obligations remain draft-excluded and will be
  reviewed in Phase 8.
