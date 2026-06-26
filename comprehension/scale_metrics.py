"""Computes scale & complexity metrics for the comprehension report.

`slice` figures are the real, parsed counts of the representative codebase in
this repo. `estate` figures are clearly-labelled, illustrative figures for a
full OEM incentive platform -- the point being that the *same* automation runs
unchanged from the slice to the full estate. The `documentation` block is the
evidence that the estate is poorly documented (very low comment coverage).
"""

from __future__ import annotations

from pathlib import Path

from .build_dependency_graph import (
    EDGE_CALL,
    EDGE_LINK,
    EDGE_XCTL,
)
from .parse_cobol import Program
from .parse_db2 import Table
from .parse_jcl import JclJob

# Illustrative figures for a full OEM incentive platform engagement.
# Representative, not measured -- labelled as such in the report.
ESTATE_PROJECTION = {
    "programs": 2847,
    "copybooks": 6120,
    "jcl_jobs": 1240,
    "db2_tables": 410,
    "total_loc": 4720000,
    "call_edges": 38400,
    "downstream_systems": 17,
}


def scale_metrics(programs: list[Program], jobs: list[JclJob],
                  tables: list[Table], graph: dict, cpy_dir: Path) -> dict:
    total_loc = sum(p.loc for p in programs)
    comment_loc = sum(p.comment_lines for p in programs)
    call_like = sum(
        1 for e in graph["edges"] if e["type"] in (EDGE_CALL, EDGE_LINK, EDGE_XCTL)
    )
    sql_ops = sum(len(p.reads_tables) + len(p.writes_tables) for p in programs)
    copybook_files = len(list(cpy_dir.glob("*.cpy"))) if cpy_dir.exists() else 0

    slice_metrics = {
        "programs": len(programs),
        "copybook_files": copybook_files,
        "jcl_jobs": len(jobs),
        "db2_tables": len(tables),
        "total_loc": total_loc,
        "call_edges": call_like,
        "sql_operations": sql_ops,
        "cics_programs": sum(1 for p in programs if p.is_cics),
        "batch_programs": sum(1 for p in programs if p.is_batch),
    }

    doc_ratio = round(comment_loc / total_loc, 3) if total_loc else 0.0
    documentation = {
        "comment_coverage_pct": round(doc_ratio * 100, 1),
        "programs_with_no_business_comments": sum(
            1 for p in programs if p.comment_lines <= 2
        ),
        "note": "Comment lines are banner blocks, not business documentation; "
                "the original specifications were lost.",
    }

    return {
        "slice": slice_metrics,
        "estate": ESTATE_PROJECTION,
        "estate_note": "Illustrative figures for a full incentive platform "
                       "engagement. The comprehension harness runs unchanged at "
                       "this scale; best proof comes from running in the OEM "
                       "environment against the live estate.",
        "documentation": documentation,
    }
