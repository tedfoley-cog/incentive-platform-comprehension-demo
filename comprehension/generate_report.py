"""Orchestrator: runs the full comprehension harness and writes the report data.

This is the entry point Devin runs live:

    python -m comprehension.generate_report legacy report/data

It parses the legacy estate and writes `report/data/report.js`, a single
self-contained JS file the static report loads directly from the filesystem
(no server required). The report ships empty; this populates it.
"""

from __future__ import annotations

import datetime as dt
import json
import sys
from pathlib import Path

from .build_dependency_graph import build_graph, orphan_programs
from .build_process_flow import build_process_flow
from .parse_cobol import parse_all_programs
from .parse_db2 import parse_ddl
from .parse_jcl import parse_all_jcl
from .scale_metrics import scale_metrics
from .trace_data_lineage import trace_lineage


def generate(legacy_dir: Path, out_dir: Path) -> dict:
    cbl_dir = legacy_dir / "cbl"
    jcl_dir = legacy_dir / "jcl"
    cpy_dir = legacy_dir / "cpy"
    ddl_path = legacy_dir / "db2" / "schema.ddl"

    print(f"Parsing COBOL programs in {cbl_dir} ...")
    programs = parse_all_programs(cbl_dir)
    print(f"  {len(programs)} programs")

    print(f"Parsing JCL jobs in {jcl_dir} ...")
    jobs = parse_all_jcl(jcl_dir)
    print(f"  {len(jobs)} jobs")

    print(f"Parsing DB2 DDL {ddl_path} ...")
    tables = parse_ddl(ddl_path)
    print(f"  {len(tables)} tables")

    print("Building dependency graph ...")
    graph = build_graph(programs, jobs)
    graph["orphans"] = orphan_programs(graph)

    print("Building cross-system process flow ...")
    process_flow = build_process_flow(programs, jobs, graph)

    print("Tracing data lineage ...")
    lineage = trace_lineage(programs, tables)

    print("Computing scale metrics ...")
    metrics = scale_metrics(programs, jobs, tables, graph, cpy_dir)

    report = {
        "meta": {
            "generated_at": dt.datetime.now(dt.timezone.utc).isoformat(timespec="seconds"),
            "source": str(legacy_dir),
            "program_count": len(programs),
        },
        "scale": metrics,
        "process_flow": process_flow,
        "dependency": graph,
        "lineage": lineage,
        "programs": [p.as_dict() for p in programs],
        "jobs": [j.as_dict() for j in jobs],
        "tables": [t.as_dict() for t in tables],
    }

    out_dir.mkdir(parents=True, exist_ok=True)
    payload = json.dumps(report, indent=2)
    (out_dir / "report.js").write_text(f"window.REPORT_DATA = {payload};\n")
    (out_dir / "report.json").write_text(payload)
    print(f"\nWrote {out_dir/'report.js'} and report.json")
    print(f"Process-flow handoffs across systems: {len(process_flow['handoffs'])}")
    return report


def main() -> None:
    legacy_dir = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("legacy")
    out_dir = Path(sys.argv[2]) if len(sys.argv) > 2 else Path("report/data")
    generate(legacy_dir, out_dir)


if __name__ == "__main__":
    main()
