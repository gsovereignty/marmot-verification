# Evaluation probe evidence (provenance limits)

These files are historical supporting evidence captured for the 2026-12-30
`reports/independent-evaluation-report.md`:

- `eval_probe_missing_parent.rs` — temporary MDK integration probe copied before cleanup.
- `eval_probe_missing_parent_output.txt` — captured output of the ordered run.

Provenance limits:

- The captured output and probe source do not record the MDK repository commit or
  command environment needed for exact reproduction; the baseline table in the
  evaluation report lists `a6431708cad3` separately, but this directory cannot be
  reproduced from this repository alone and no commit is embedded in the files.
- The probe is a temporary file removed from MDK after capture and is not part of
  `verify_all.py`. These files are not active evidence in the offline pipeline and
  do not count as assurance.
- The corresponding regression fixtures live under `conformance/corpus/regressions/`
  and are labelled synthetic fixtures, not implementation captures.
