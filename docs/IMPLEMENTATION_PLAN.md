# Implementation Plan — Mainframe Incentive Platform Comprehension Demo

> Status: scaffold (the "before" state). The reverse-engineered artifacts, the
> modernized code, and the captured behavioral baselines are **produced live by
> Devin** during the demo — they are intentionally absent from this repo.

## 1. What the demo proves

A large automotive OEM runs its customer/dealer **incentive & subvention
platform** on the mainframe: online quoting (CICS/3270), an eligibility & program
rules engine, rebate and APR/lease subvention calculators, deal capture into DB2,
and a nightly batch chain that settles dealer payments, posts to the general
ledger, and feeds the data warehouse. The platform is decades old, sparsely
documented, and the SMEs who wrote it have retired. The customer's existing
tooling can extract a knowledge graph but **cannot show the end-to-end
transaction/process flow across these systems in a way business stakeholders
understand**. This demo shows Devin comprehending the estate at scale and
producing business- *and* technical-grade artifacts — with the cross-system
process flow as the headline output — then proving, with automated
legacy-vs-modernized equivalence, that a modernized component behaves identically
to the legacy one.

## 2. What Devin does live (one sentence)

Devin reverse-engineers the legacy incentive platform into a business-readable
**cross-system process flow** plus dependency map, data lineage, architecture
views and scale metrics, then characterizes a legacy calculation module's
behavior over a scenario corpus and proves a modernized re-implementation matches
it field-for-field.

## 3. Stack and rationale

| Tool / format | Why it's here | Source confirmed against |
|---|---|---|
| COBOL (fixed + free) | Core business logic of the legacy estate | IBM Enterprise COBOL for z/OS Language Reference |
| CICS (`EXEC CICS`) + BMS maps | Online 3270 quoting front end | IBM CICS TS Application Programming Reference; BMS macro reference |
| JCL + PROC/DD | Nightly batch settlement chain | IBM z/OS MVS JCL Reference |
| DB2 DDL + `EXEC SQL` + DCLGEN copybooks | Program master, deal, payment tables | IBM Db2 for z/OS SQL Reference; DCLGEN |
| IBM MQ (`EXEC CICS … / MQPUT`) | Async hand-off to downstream financing | IBM MQ for z/OS Application Programming |
| GnuCOBOL 3.x (`cobc`) | Actually **compiles & executes** the legacy calc modules so the equivalence harness runs real legacy behavior, not a paraphrase | GnuCOBOL 3.1 manual |
| Python 3.11 + ruff | Comprehension harness + parity harness (the tooling Devin drives) | — |
| Self-contained HTML report | Native, shareable visual artifact (no live server needed) | Step 5a native-artifact tier |

Automotive incentive domain terms used (customer cash / rebate, APR subvention,
lease subvention via money factor & residual, dealer cash, bonus/loyalty cash,
stackability, chargebacks, program eligibility by model year / region / dealer /
customer type) reflect standard OEM incentive-program structures.

## 4. Repo layout

```
legacy/                        # the "before" estate — poorly documented on purpose
  cbl/   INCQUOT0  ELIGCHK0  PGMRULES  RBCALC00  SUBVCALC  DEALCAP0
         SETLBTCH  DLRPAYF0  GLFEED00  DWHEXTR0  CHRGBCK0       (11 COBOL programs)
  cpy/   INCMCOMM  PGMMAST  DEALREC  INCRATES  ERRCODES  PAYEXTR (6 copybooks)
  bms/   INCQT00.bms                                   (3270 quote screen)
  jcl/   SETLNGHT  DLRPAYEX  DWHLOAD                   (batch chain)
  db2/   schema.ddl                                    (DB2 tables)
comprehension/                 # the harness Devin runs live (scaffolding only)
  parse_cobol.py  parse_jcl.py  parse_db2.py
  build_process_flow.py        # HEADLINE: cross-system transaction/process flow
  build_dependency_graph.py  trace_data_lineage.py  scale_metrics.py
  generate_report.py           # orchestrator -> report/data/*.json
report/                        # static self-contained HTML report (data starts empty)
  index.html  css/style.css  js/app.js  data/.gitkeep
validation/                    # legacy-vs-modernized equivalence harness
  cobol/DRIVER.cob             # batch driver: CALLs legacy calc subprograms
  legacy_runner.py             # compiles+runs legacy COBOL via GnuCOBOL -> baseline
  parity_harness.py            # field-by-field diff -> parity report
  scenarios/incentive_scenarios.csv   # deal-scenario corpus
  modernized/.gitkeep          # empty — Devin writes the modern calc here live
.devin/playbooks/comprehend-incentive-platform.md
docs/  IMPLEMENTATION_PLAN.md  flowchart.html  flowchart.png
DEMO_NOTES.md  README.md  Makefile  requirements.txt  .github/workflows/ci.yml
```

## 5. Flowchart outline (demo flow, not architecture)

Nodes: Legacy Estate → Prompt Devin → {Parse COBOL/JCL/DB2} → Build Cross-System
Process Flow (headline) + Dependency Map + Data Lineage + Scale Metrics → Generate
Report → Open Report in Browser → Characterize Legacy Behavior (GnuCOBOL) → Devin
Modernizes Calc Module → Run Parity Harness → Equivalence Report. A side note edge
points to "Run in OEM environment for full-estate scale & live-system validation".

## 6. Runtime plan

- **Comprehension** is genuinely runnable: `make report` parses the real
  `legacy/` source and writes JSON the static report renders. Report ships empty;
  Devin populates it live.
- **Validation** is genuinely runnable: `validation/legacy_runner.py` invokes
  `cobc` to compile `RBCALC00`/`SUBVCALC` + the batch driver and executes them over
  the scenario corpus to capture a behavioral baseline; `parity_harness.py` diffs a
  modernized implementation against that baseline field-by-field and emits a parity
  report. CI runs a **self-characterization** smoke (legacy vs legacy = 100%
  parity) so the harness is green without shipping end-state code.

## 7. Visual artifact plan

Primary visual: the **cross-system process flow** rendered in a static,
self-contained HTML **report** (Step 5a tier-2 native output) — openable by anyone,
no server. Justification against the Dashboard Decision Gate: this is a one-shot
comprehension whose output is a set of artifacts, *not* live monitoring/tracking,
so a live dashboard is **not** used. The repo-level flowchart (Step 7) is the
secondary always-on visual.

## 8. CI plan

GitHub Actions: install Python deps + `gnucobol`, `ruff check`, compile the legacy
calc modules (`cobc -fsyntax-only`-style build), run the validation
self-characterization smoke. < 50 lines.

## 9. Risks / unknowns

- GnuCOBOL cannot execute CICS/DB2/IMS code; only the **pure batch calc modules**
  (`RBCALC00`, `SUBVCALC`) are wired for real execution. The online/batch-chain
  programs are comprehended statically (which is the point of the demo). Called out
  in the README.
- Full-estate scale (thousands of programs) is represented by a faithful
  cross-system *slice*; the harness reports the slice's real counts and the README
  frames how the same automation runs across the full estate. Best proof =
  running in the OEM environment with live system connectivity.
