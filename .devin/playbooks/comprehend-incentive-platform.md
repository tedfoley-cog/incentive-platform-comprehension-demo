# Playbook — Comprehend & Validate the Incentive Platform

The live demo trigger. Paste this as the opening prompt in a fresh Devin session
pointed at this repo (or install it as a macro). Devin is the runtime: it runs
every step below itself.

---

You are reverse-engineering a large, poorly-documented mainframe **incentive &
subvention platform** (COBOL / CICS / JCL / DB2 / MQ). The SMEs are gone and the
business needs to understand it. Do the following, end to end, yourself:

## Part 1 — Comprehension (headline: cross-system process flow)

1. Read the `legacy/` estate (COBOL programs, copybooks, BMS map, JCL, DB2 DDL).
2. Run the comprehension harness to reconstruct the estate:
   ```
   make report
   ```
   This parses the real source and writes `report/data/report.js`.
3. Open `report/index.html` in the browser and walk the audience through:
   - **Cross-System Process Flow** — the end-to-end transaction journey across
     Online Quoting, Calculation Services, DB2, Nightly Settlement, the Analytics
     feed and Downstream Systems, with every cross-system **handoff** called out.
     This is the view their current tooling cannot produce.
   - **Scale & Complexity**, **Dependency Map**, **Data Lineage**, **Programs**.
4. For the deepest business value, write a short reverse-engineered business-rules
   narrative for one calculator (e.g. `RBCALC00`) by reading its PROCEDURE
   DIVISION — regional uplifts, loyalty bonus, fleet rule, 15% compliance cap.

## Part 2 — Behavioral equivalence (legacy vs modernized)

5. Capture the **legacy** behavior by executing the real COBOL over the scenario
   corpus, then run the parity harness in characterization mode (legacy vs legacy
   = 100%) to prove the harness is sound:
   ```
   make validate
   ```
6. Modernize one calculation module: write `validation/modernized/incentive_calc.py`
   exposing `compute(scenario: dict) -> dict` (same output fields as the legacy
   baseline). Re-read `legacy/cbl/RBCALC00.cbl` and `SUBVCALC.cbl` to get the
   business rules exactly right.
7. Re-run `make validate`. It now runs in **equivalence mode** (legacy vs
   modernized) and prints a field-by-field parity table + writes
   `validation/parity_report.json`. Drive any mismatches to zero by fixing the
   modernized code (never the test).

## Part 3 — Set expectations

8. State clearly: this repo is a faithful *slice*. The **best proof comes from
   running in the OEM environment** against the live estate (thousands of
   programs, real DB2/MQ/CICS), where the same harness scales unchanged and the
   equivalence run can exercise the full transaction set.
