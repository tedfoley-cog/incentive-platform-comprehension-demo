"""Builds the HEADLINE artifact: the end-to-end, cross-system business process
flow.

Existing knowledge-graph tooling can extract dependencies but cannot show the
*transaction journey across systems* in terms a business stakeholder
understands. This module assembles exactly that: it groups the legacy programs,
data stores and downstream systems into business systems, reconstructs the
control- and data-flow between them from the static edges, and -- critically --
surfaces every point where a transaction hands off from one system to another.
"""

from __future__ import annotations

import re

from .build_dependency_graph import (
    EDGE_CALL,
    EDGE_FILE,
    EDGE_LINK,
    EDGE_MQ,
    EDGE_READ,
    EDGE_RUN,
    EDGE_WRITE,
    EDGE_XCTL,
)
from .parse_cobol import Program
from .parse_jcl import JclJob

SYSTEMS = [
    {"id": "schedule", "label": "Batch Schedule", "description": "z/OS job scheduler that drives the nightly chain."},
    {"id": "online", "label": "Online Quoting (CICS)", "description": "Dealer-facing 3270 quoting transaction."},
    {"id": "calc", "label": "Calculation Services", "description": "Reusable incentive/subvention calculators called online and in batch."},
    {"id": "db2", "label": "Incentive Data (DB2)", "description": "System-of-record tables for programs, deals and GL postings."},
    {"id": "settlement", "label": "Nightly Settlement (Batch)", "description": "Settles booked deals and produces payment / GL output."},
    {"id": "warehouse", "label": "Analytics Feed (Batch)", "description": "Unloads settled deals to the analytics platform."},
    {"id": "downstream", "label": "Downstream Systems", "description": "External consumers reached via files and MQ."},
]

# Business labels (short, for the diagram) + descriptions (for the narrative).
PROGRAM_INFO = {
    "INCQUOT0": ("online", "Dealer Quote Entry", "Dealer keys a VIN-level quote on the IQT0 screen; orchestrates eligibility, calculation and booking."),
    "ELIGCHK0": ("online", "Eligibility Check", "Validates each selected program against model year, region, dealer, customer type and the effective-date window."),
    "PGMRULES": ("online", "Stackability Rules", "Enforces which incentive programs may be combined within a stack group."),
    "RBCALC00": ("calc", "Customer Cash Calc", "Computes customer cash, dealer cash and loyalty bonus with regional uplifts and the 15% compliance cap."),
    "SUBVCALC": ("calc", "Subvention Calc", "Computes the OEM cost of APR rate buy-downs and lease residuals."),
    "DEALCAP0": ("online", "Capture & Book Deal", "Persists the quoted deal to DB2 and publishes a booking message to the financing system over MQ."),
    "SETLBTCH": ("settlement", "Nightly Settlement", "Recomputes open deals to catch mid-day program changes, then marks them settled."),
    "DLRPAYF0": ("settlement", "Dealer Payment File", "Extracts settled dealer cash into the fixed-format dealer payment file."),
    "GLFEED00": ("settlement", "General Ledger Feed", "Summarizes settled incentive cost by region and posts GL journal rows."),
    "CHRGBCK0": ("settlement", "Chargeback Processor", "Reverses dealer payments for deals that unwound after settlement."),
    "DWHEXTR0": ("warehouse", "Data Warehouse Feed", "Unloads settled and charged-back deals to the analytics extract."),
}

DDNAME_INFO = {
    "PAYOUT": "Dealer Payment System",
    "CHGOUT": "Dealer Payment System",
    "GLOUT": "Corporate GL System",
    "DWHOUT": "Enterprise Data Warehouse",
}

CONTROL_EDGES = {EDGE_LINK, EDGE_XCTL, EDGE_CALL, EDGE_RUN}
DATA_EDGES = {EDGE_READ, EDGE_WRITE, EDGE_FILE, EDGE_MQ}

EDGE_VERB = {
    EDGE_LINK: "calls",
    EDGE_XCTL: "transfers to",
    EDGE_CALL: "calls",
    EDGE_RUN: "runs",
    EDGE_READ: "reads",
    EDGE_WRITE: "writes",
    EDGE_FILE: "produces",
    EDGE_MQ: "publishes to",
}


def _slug(text: str) -> str:
    return re.sub(r"[^A-Za-z0-9]", "", text.title())


def _clean(text: str) -> str:
    """Mermaid-safe label: drop parentheses and '&' which break node syntax."""
    return text.replace("&", "and").replace("(", "").replace(")", "").strip()


def _infer_system(prog: Program) -> str:
    if prog.is_cics:
        return "online"
    if not prog.is_batch:
        return "calc"
    return "settlement"


def build_process_flow(programs: list[Program], jobs: list[JclJob], graph: dict) -> dict:
    by_name = {p.name: p for p in programs}

    # Resolve every graph node id -> (system, business label)
    resolved: dict[str, tuple[str, str]] = {}
    for prog in programs:
        system, label, _ = PROGRAM_INFO.get(
            prog.name, (_infer_system(prog), prog.name, "")
        )
        resolved[prog.name] = (system, label)
    for node in graph["nodes"]:
        nid, ntype = node["id"], node["type"]
        if nid in resolved:
            continue
        if ntype == "table":
            resolved[nid] = ("db2", nid.split(".")[-1])
        elif ntype == "file":
            resolved[nid] = ("downstream", DDNAME_INFO.get(nid, nid))
        elif ntype == "queue":
            resolved[nid] = ("downstream", "Financing System")
        elif ntype == "jcl":
            resolved[nid] = ("schedule", nid)
        elif ntype == "program":
            resolved[nid] = ("calc", nid)

    # Business stages (ordered narrative for business users)
    order = ["INCQUOT0", "ELIGCHK0", "PGMRULES", "RBCALC00", "SUBVCALC",
             "DEALCAP0", "SETLBTCH", "DLRPAYF0", "GLFEED00", "CHRGBCK0", "DWHEXTR0"]
    stages = []
    for seq, name in enumerate([n for n in order if n in by_name], start=1):
        system, label, desc = PROGRAM_INFO.get(name, (_infer_system(by_name[name]), name, ""))
        stages.append({"seq": seq, "program": name, "system": system,
                       "label": label, "description": desc})

    # Flow edges + cross-system handoffs
    flow_edges = []
    handoffs = []
    seen_handoff = set()
    for edge in graph["edges"]:
        src, dst, etype = edge["source"], edge["target"], edge["type"]
        if src not in resolved or dst not in resolved:
            continue
        s_sys, s_lbl = resolved[src]
        d_sys, d_lbl = resolved[dst]
        kind = "control" if etype in CONTROL_EDGES else "data"
        flow_edges.append({
            "source": s_lbl, "source_system": s_sys,
            "target": d_lbl, "target_system": d_sys,
            "type": etype, "kind": kind,
        })
        if s_sys != d_sys and s_sys != "schedule" and etype in DATA_EDGES:
            key = (s_sys, d_sys, d_lbl)
            if key not in seen_handoff:
                seen_handoff.add(key)
                handoffs.append({
                    "from_system": s_sys, "to_system": d_sys,
                    "via": d_lbl, "mechanism": etype,
                    "description": f"{s_lbl} {EDGE_VERB[etype]} {d_lbl}, "
                                   f"handing the transaction from "
                                   f"{_system_label(s_sys)} to {_system_label(d_sys)}.",
                })

    return {
        "systems": SYSTEMS,
        "stages": stages,
        "flow_edges": flow_edges,
        "handoffs": handoffs,
        "mermaid": _render_mermaid(SYSTEMS, resolved, graph),
    }


def _system_label(system_id: str) -> str:
    for sysrec in SYSTEMS:
        if sysrec["id"] == system_id:
            return sysrec["label"]
    return system_id


def _render_mermaid(systems, resolved, graph) -> str:
    members: dict[str, dict[str, str]] = {s["id"]: {} for s in systems}
    for nid, (system, label) in resolved.items():
        members.setdefault(system, {})[_slug(label)] = label

    lines = ["flowchart LR"]
    for sysrec in systems:
        sid = sysrec["id"]
        if not members.get(sid):
            continue
        lines.append(f'  subgraph {sid.upper()}[{_clean(sysrec["label"])}]')
        lines.append("    direction TB")
        for node_id, label in members[sid].items():
            lines.append(f"    {node_id}[{_clean(label)}]")
        lines.append("  end")

    drawn = set()
    for edge in graph["edges"]:
        src, dst = edge["source"], edge["target"]
        if src not in resolved or dst not in resolved:
            continue
        a = _slug(resolved[src][1])
        b = _slug(resolved[dst][1])
        if a == b:
            continue
        cross = resolved[src][0] != resolved[dst][0]
        arrow = "==>" if cross else "-->"
        key = (a, b, arrow)
        if key in drawn:
            continue
        drawn.add(key)
        lines.append(f"  {a} {arrow} {b}")
    return "\n".join(lines)
