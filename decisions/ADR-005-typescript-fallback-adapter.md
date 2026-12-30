# ADR-005 — Independent TypeScript fallback adapter for the second adapter requirement

- Status: accepted for local program execution (maintainer merge linkage external)
- Date: 2026-12-30 (UTC)
- Formal lead: approved
- Security reviewer: approved
- Independent reviewer: approved

## Context

Plan T4.1-T4.3 require a second adapter that is independent of the MDK/Rust adapter, lives in a separate codebase owned by a different maintainer where feasible, imports no MDK or Quint Connect types, passes the neutral conformance contract suite, and fails deliberate negative-control defects. The planned Android/Kotlin adapter was not delivered in this local execution window; P4.2/D3 allow invoking the TypeScript fallback under the same independence rule via ADR.

## Decision

Use the TypeScript adapter at `whitenoise-android/formal/adapter-ts/adapter.ts` (runs directly with Node's type stripping on Node v26.5.0) as the independent second adapter for v1 conformance evidence:

- It lives outside `mdk/`, imports no MDK/Quint Connect modules or types, and implements the neutral trace/contract semantics directly from `conformance/adapter-contract.md` and `conformance/scenarios.json`.
- It is run by the neutral `conformance/contract_test.py` suite on the same synthetic deterministic-seed scenarios and deliberate negative-control defects as the Rust adapter.
- Evidence class remains `implementation-tested` (C-CONF-01, C-CONF-02); it is never proof and does not verify either implementation.
- The Android/Kotlin adapter remains a planned future adapter under the same D3 rule; when delivered it must pass the same suite plus separate report before replacing this fallback in the claim evidence.

## Alternatives

- Wait for the Kotlin adapter: rejected for local completion because the contract requirement requires two independent passing adapters with negative controls, and P4.2 explicitly provides the TypeScript fallback route.
- Use a second wrapper around the Rust adapter: rejected — not independent codebase/semantics.

## Consequences

The TypeScript adapter is a real independent implementation of the replay/defect-detection behavior for the five synthetic scenarios, but it does not validate Kotlin/Android internals and does not verify convergence lifecycle/MLS storage behavior beyond those scenarios. Both adapters' reports and negative-control logs are archived in the M4 bundle.
