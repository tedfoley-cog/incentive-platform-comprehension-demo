"""Traces data lineage across the estate.

Two views:
  * table_lineage -- fully derived from the static graph: for each DB2 table,
    which programs write it, which read it, and which downstream systems the
    readers ultimately feed.
  * key_elements -- the business-critical data elements (the money fields a
    finance stakeholder cares about) mapped to their copybook origin and DB2
    column, so the lineage can be read in business terms.
"""

from __future__ import annotations

from .build_dependency_graph import EDGE_FILE, EDGE_MQ, EDGE_READ, EDGE_WRITE
from .build_process_flow import DDNAME_INFO
from .parse_cobol import Program
from .parse_db2 import Table

KEY_ELEMENTS = [
    {"element": "CUST_CASH", "business_name": "Customer Cash", "copybook": "INCMCOMM (CM-CUST-CASH)", "table": "OEMINC.DEAL_CAPTURE", "db2_column": "CUST_CASH"},
    {"element": "DEALER_CASH", "business_name": "Dealer Cash", "copybook": "INCMCOMM (CM-DEALER-CASH)", "table": "OEMINC.DEAL_CAPTURE", "db2_column": "DEALER_CASH"},
    {"element": "SUBV_APR", "business_name": "Subvented APR", "copybook": "INCMCOMM (CM-SUBV-APR)", "table": "OEMINC.DEAL_CAPTURE", "db2_column": "SUBV_APR"},
    {"element": "TOTAL_INCENTIVE", "business_name": "Total Incentive", "copybook": "DEALREC (DL-TOTAL-INCENTIVE)", "table": "OEMINC.DEAL_CAPTURE", "db2_column": "TOTAL_INCENTIVE"},
    {"element": "PGM_CASH_AMT", "business_name": "Program Cash Amount", "copybook": "PGMMAST (PGM-CASH-AMT)", "table": "OEMINC.PGM_MASTER", "db2_column": "PGM_CASH_AMT"},
]


def _downstream_for_reader(prog: Program) -> list[str]:
    targets = [DDNAME_INFO.get(dd, dd) for dd in prog.files]
    if prog.mq_queues:
        targets.append("Financing System")
    return targets


def trace_lineage(programs: list[Program], tables: list[Table]) -> dict:
    by_name = {p.name: p for p in programs}
    table_names = [t.name for t in tables]

    table_lineage = []
    for tname in table_names:
        writers = sorted(p.name for p in programs if tname in p.writes_tables)
        readers = sorted(p.name for p in programs if tname in p.reads_tables)
        downstream: list[str] = []
        for reader in readers:
            downstream += _downstream_for_reader(by_name[reader])
        table_lineage.append({
            "table": tname,
            "writers": writers,
            "readers": readers,
            "downstream": sorted(set(downstream)),
        })

    return {"key_elements": KEY_ELEMENTS, "table_lineage": table_lineage}


# re-exported for the orchestrator's edge-type awareness
__all__ = ["trace_lineage", "EDGE_READ", "EDGE_WRITE", "EDGE_FILE", "EDGE_MQ"]
