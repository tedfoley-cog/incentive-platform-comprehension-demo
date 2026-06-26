"""Builds the program/copybook/table/file/queue dependency graph.

This is the technical-user view: every static edge discovered across the
estate. The process-flow view (build_process_flow) is the business-user view
layered on top of the same edges.
"""

from __future__ import annotations

from .parse_cobol import Program
from .parse_jcl import JclJob

EDGE_COPY = "copies"
EDGE_CALL = "calls"
EDGE_LINK = "cics-link"
EDGE_XCTL = "cics-xctl"
EDGE_READ = "reads"
EDGE_WRITE = "writes"
EDGE_FILE = "writes-file"
EDGE_MQ = "publishes"
EDGE_RUN = "runs"


def build_graph(programs: list[Program], jobs: list[JclJob]) -> dict:
    nodes: dict[str, dict] = {}
    edges: list[dict] = []

    def add_node(node_id: str, node_type: str) -> None:
        nodes.setdefault(node_id, {"id": node_id, "type": node_type})

    def add_edge(src: str, dst: str, etype: str) -> None:
        edges.append({"source": src, "target": dst, "type": etype})

    for prog in programs:
        add_node(prog.name, "program")
        for cpy in prog.copies:
            add_node(cpy, "copybook")
            add_edge(prog.name, cpy, EDGE_COPY)
        for tgt in prog.calls:
            add_node(tgt, "program")
            add_edge(prog.name, tgt, EDGE_CALL)
        for tgt in prog.cics_links:
            add_node(tgt, "program")
            add_edge(prog.name, tgt, EDGE_LINK)
        for tgt in prog.cics_xctls:
            add_node(tgt, "program")
            add_edge(prog.name, tgt, EDGE_XCTL)
        for tbl in prog.reads_tables:
            add_node(tbl, "table")
            add_edge(prog.name, tbl, EDGE_READ)
        for tbl in prog.writes_tables:
            add_node(tbl, "table")
            add_edge(prog.name, tbl, EDGE_WRITE)
        for ddname in prog.files:
            add_node(ddname, "file")
            add_edge(prog.name, ddname, EDGE_FILE)
        for queue in prog.mq_queues:
            add_node(queue, "queue")
            add_edge(prog.name, queue, EDGE_MQ)

    for job in jobs:
        add_node(job.name, "jcl")
        for pgm in job.programs:
            add_node(pgm, "program")
            add_edge(job.name, pgm, EDGE_RUN)

    return {"nodes": list(nodes.values()), "edges": edges}


def orphan_programs(graph: dict) -> list[str]:
    """Programs never called, linked, xctl'd or run by a job -- candidate entry
    points or dead code worth flagging to the modernization team."""
    referenced = {
        e["target"]
        for e in graph["edges"]
        if e["type"] in (EDGE_CALL, EDGE_LINK, EDGE_XCTL, EDGE_RUN)
    }
    programs = {n["id"] for n in graph["nodes"] if n["type"] == "program"}
    return sorted(programs - referenced)
