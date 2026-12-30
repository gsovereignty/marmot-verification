# Toolchain license and provenance review

Reviewed 2026-12-30 (UTC) against the pinned versions in `toolchain.lock`.

| Tool | Version | License | Provenance | Verdict |
| --- | --- | --- | --- | --- |
| Quint | 0.35.1 | Apache-2.0 | npm registry tarball integrity recorded in lock | acceptable |
| Apalache | 0.62.4 | Apache-2.0 | GitHub release tarball SHA-256 verified | acceptable |
| TLC / TLA+ tools | 1.7.4 | MIT | GitHub release jar SHA-256 verified (`936a...0e88`) | acceptable |
| JDK | 21.0.12 | GPL-2.0 WITH Classpath-exception-2.0 | Homebrew openjdk@21 | acceptable |
| Tamarin | 1.12.0 | GPL-3.0-only | release binary SHA-256 verified | acceptable for verification tooling invoked locally/CI |
| Maude | 3.5.1 | GPL-2.0-or-later | release binary SHA-256 verified | acceptable for verification tooling invoked locally/CI |
| Lean 4 | 4.33.1 | Apache-2.0 | elan toolchain commit pinned | acceptable |
| Kani | 0.68.0 | MIT/Apache-2.0 | implementation-side SHA-256 recorded from marmot-agents CI; not invoked here | acceptable (inventory only) |

No tool or artifact is downloaded from a rolling channel. No license is redistributed in this repository beyond generated proof/check logs and synthetic traces.
