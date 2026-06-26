# Demo Cheat Sheet — Incentive Platform Comprehension

## Setup (do this before joining the call)
- [ ] Open a fresh Devin session on this repo with the prompt from `.devin/playbooks/comprehend-incentive-platform.md`.
- [ ] Have two browser tabs ready: the repo, and (once generated) `report/index.html`.

## Demo Flow
1. Frame the problem: a decades-old mainframe incentive platform, SMEs gone, and existing tooling that extracts a knowledge graph but **can't show the transaction flow across systems** in business terms.
2. Let Devin run the comprehension harness, then open the report and lead with the **Cross-System Process Flow** tab — walk the dealer-quote-to-settlement journey and the highlighted cross-system handoffs (the gap their tooling leaves).
3. Show the supporting tabs — Scale & Complexity, Dependency Map, Data Lineage, Programs — as evidence the artifacts are strong enough to stand in for missing SMEs, for both business and technical viewers.
4. Pivot to validation: Devin executes the **real legacy COBOL** to capture a behavioral baseline, then runs the parity harness in characterization mode (legacy vs legacy = 100%) to prove the method is sound.
5. Devin writes a modernized calculator and re-runs the parity harness — the field-by-field table goes green (legacy vs modernized = 100%). This is the "prove the new system behaves the same" story, not generic coverage.
6. Close on scale: this is a faithful slice; the **best proof comes from running in your environment** against the live estate, where the same harness scales unchanged and validation uses real system connectivity.
