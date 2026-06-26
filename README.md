# Incentive Platform Comprehension Demo

Reverse-engineering a large, poorly-documented mainframe **incentive & subvention platform** into business-readable artifacts — with an end-to-end **cross-system process flow** as the headline — and proving **legacy-vs-modernized behavioral equivalence** by executing real COBOL.

```mermaid
%%{init: {'flowchart': {'useMaxWidth': false, 'htmlLabels': false, 'nodeSpacing': 35, 'rankSpacing': 45}}}%%
flowchart TD
  ESTATE[Legacy Incentive Platform]
  PROMPT[Prompt Devin]
  subgraph COMPREHEND [Comprehension]
    direction TB
    PARSE[Parse COBOL JCL DB2]
    FLOW[Cross-System Process Flow]
    DEPS[Dependency Map]
    LINEAGE[Data Lineage]
    SCALE[Scale Metrics]
    REPORT[Generate Report]
  end
  OPEN[Open Report in Browser]
  subgraph VALIDATE [Equivalence Validation]
    direction TB
    BASELINE[Characterize Legacy Behavior]
    MODERNIZE[Devin Modernizes Module]
    PARITY[Run Parity Harness]
    EQUIV[Equivalence Report]
  end
  OEM[Run in OEM Environment]
  ESTATE --> PROMPT
  PROMPT --> PARSE
  PARSE --> FLOW
  PARSE --> DEPS
  PARSE --> LINEAGE
  PARSE --> SCALE
  FLOW --> REPORT
  DEPS --> REPORT
  LINEAGE --> REPORT
  SCALE --> REPORT
  REPORT --> OPEN
  OPEN --> BASELINE
  BASELINE --> MODERNIZE
  MODERNIZE --> PARITY
  PARITY --> EQUIV
  EQUIV -.-> OEM
```

A standalone, shareable version lives at [`docs/flowchart.html`](docs/flowchart.html).

<details>
<summary>Flowchart (PNG)</summary>

![Demo flow](docs/flowchart.png)

</details>

## What this demo shows

A large automotive OEM runs its customer/dealer incentive platform on the mainframe: online quoting (CICS/3270), an eligibility & stackability engine, rebate and APR/lease subvention calculators, deal capture into DB2, and a nightly batch chain that settles dealer payments, posts to the general ledger, processes chargebacks and feeds the data warehouse. It is decades old, sparsely documented, and the SMEs have retired. Existing tooling can extract a knowledge graph but **cannot show the end-to-end transaction flow across these systems in business terms** — this demo's headline artifact. It then proves, by executing real COBOL, that a modernized calculation component behaves **identically** to the legacy one.

## What Devin does live

Devin reads the `legacy/` estate and runs the **comprehension harness** to reconstruct it into a self-contained HTML report: the cross-system process flow (with every system-to-system handoff surfaced), a dependency map, data lineage from copybook field to DB2 column to downstream system, scale/complexity metrics, and a per-program inventory. It then runs the **equivalence harness** — compiling and executing the legacy calculators with GnuCOBOL to capture a behavioral baseline over a scenario corpus, writing a modernized re-implementation, and diffing the two field-by-field until parity is 100%. The audience watches the report render in the browser and the parity table go green.

## How the demo runs

The trigger is the in-session prompt in [`.devin/playbooks/comprehend-incentive-platform.md`](.devin/playbooks/comprehend-incentive-platform.md) (paste it into a fresh Devin session or install it as a macro). Devin then:

1. `make report` — parses the real legacy source and populates the report; opens `report/index.html` in the browser.
2. `make validate` — characterization mode first (legacy vs legacy = 100% parity, proving the harness is sound).
3. Writes `validation/modernized/incentive_calc.py`, then `make validate` again — now equivalence mode (legacy vs modernized), driving the field-by-field parity to 100%.

Everything runs **inside the Devin session**; the presenter narrates and the audience watches the report and parity output. The repo ships in its "before" state — the report data and the modernized module are produced live.

> **Best proof comes from running in the OEM environment.** This repo is a faithful cross-system *slice*. Against the live estate (thousands of programs, real DB2/MQ/CICS), the same harness runs unchanged and the equivalence run can exercise the full transaction set.

### Local development

```bash
pip install -r requirements.txt          # ruff (harnesses use only the stdlib)
sudo apt-get install -y gnucobol          # to execute the legacy calculators
make report      # parse legacy/ -> report/data, then open report/index.html
make validate    # legacy-vs-(legacy|modernized) parity
make cobol       # compile-check the COBOL calc modules
make lint        # ruff
```

## Repo layout

```
legacy/                  the "before" estate — poorly documented on purpose
  cbl/                   11 COBOL programs (CICS online, batch chain, calculators)
  cpy/                   6 copybooks (COMMAREA, DCLGENs, rate tables, error codes)
  bms/                   3270 quote screen map
  jcl/                   nightly batch chain (settlement, payment extract, DWH load)
  db2/                   DB2 DDL (program master, deal capture, GL journal)
comprehension/           the harness Devin runs live to reverse-engineer the estate
  build_process_flow.py  HEADLINE: cross-system transaction/process flow
  build_dependency_graph.py  trace_data_lineage.py  scale_metrics.py
  parse_cobol.py  parse_jcl.py  parse_db2.py  generate_report.py
report/                  static, self-contained HTML report (data starts empty)
validation/              legacy-vs-modernized equivalence harness
  cobol/DRIVER.cob       batch driver that CALLs the legacy calculators
  legacy_runner.py       compiles + runs legacy COBOL via GnuCOBOL -> baseline
  parity_harness.py      field-by-field diff -> parity report
  scenarios/             deal-scenario corpus
  modernized/            empty — Devin writes the modern calc here live
docs/                    flowchart + implementation plan
DEMO_NOTES.md            presenter cheat sheet
```

## Key concepts

| Term | Meaning |
|---|---|
| **CICS / BMS** | IBM online transaction monitor; BMS defines the 3270 screen (`INCQUOT0` + `INCQT00`). |
| **COMMAREA** | Shared communication area passed between CICS programs (`INCMCOMM`); tight coupling — changing it touches every quote program. |
| **Copybook / DCLGEN** | Reusable COBOL data definitions; DCLGEN copybooks mirror DB2 table rows (`PGMMAST`, `DEALREC`). |
| **COMP-3** | Packed-decimal numeric format used for the money fields; executed faithfully by GnuCOBOL. |
| **Customer cash** | Consumer rebate; here with regional uplifts, loyalty bonus, fleet rule and a 15% compliance cap. |
| **Subvention** | OEM-funded buy-down of APR (rate) or lease (residual / money factor). |
| **Stackability** | Rules for which incentive programs may be combined within a stack group (`PGMRULES`). |
| **Settlement / chargeback** | Nightly batch finalizes dealer payments and reverses deals that unwind (`SETLBTCH`, `CHRGBCK0`). |
| **Behavioral equivalence** | Proving modernized output matches legacy output field-by-field over a scenario corpus — not generic test coverage. |
