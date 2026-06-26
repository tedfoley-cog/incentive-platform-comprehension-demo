"""Static parser for the legacy COBOL programs.

Extracts the relationships the comprehension report is built from: copybook
includes, program CALLs, CICS LINK/XCTL transfers, SQL table access, MQ queue
usage, file I/O and BMS map usage. Pure regex/static analysis -- no compiler.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

PROGRAM_ID = re.compile(r"PROGRAM-ID\.\s+([A-Z0-9]+)", re.I)
COPY_STMT = re.compile(r"\bCOPY\s+([A-Z0-9]+)", re.I)
SQL_INCLUDE = re.compile(r"EXEC\s+SQL\s+INCLUDE\s+([A-Z0-9]+)", re.I)
CALL_LIT = re.compile(r"\bCALL\s+['\"]([A-Z0-9]+)['\"]", re.I)
CICS_XFER = re.compile(r"EXEC\s+CICS\s+(LINK|XCTL)\s+PROGRAM\('([A-Z0-9]+)'\)", re.I | re.S)
CICS_MAP = re.compile(r"\bMAP\('([A-Z0-9]+)'\)", re.I)
SQL_BLOCK = re.compile(r"EXEC\s+SQL(.*?)END-EXEC", re.I | re.S)
SQL_FROM = re.compile(r"\bFROM\s+([A-Z0-9_]+\.[A-Z0-9_]+)", re.I)
SQL_INSERT = re.compile(r"\bINSERT\s+INTO\s+([A-Z0-9_]+\.[A-Z0-9_]+)", re.I)
SQL_UPDATE = re.compile(r"\bUPDATE\s+([A-Z0-9_]+\.[A-Z0-9_]+)", re.I)
FILE_ASSIGN = re.compile(r"SELECT\s+[A-Z0-9-]+\s+ASSIGN\s+TO\s+([A-Z0-9-]+)", re.I)
MQ_CALL = re.compile(r"\bCALL\s+'(MQ[A-Z0-9]+)'", re.I)
MQ_QUEUE = re.compile(r"VALUE\s+'([A-Z0-9.]+\.[A-Z0-9.]+)'", re.I)


@dataclass
class Program:
    name: str
    path: str
    loc: int = 0
    is_cics: bool = False
    is_batch: bool = False
    copies: list[str] = field(default_factory=list)
    calls: list[str] = field(default_factory=list)
    cics_links: list[str] = field(default_factory=list)
    cics_xctls: list[str] = field(default_factory=list)
    maps: list[str] = field(default_factory=list)
    reads_tables: list[str] = field(default_factory=list)
    writes_tables: list[str] = field(default_factory=list)
    files: list[str] = field(default_factory=list)
    mq_queues: list[str] = field(default_factory=list)
    comment_lines: int = 0

    def as_dict(self) -> dict:
        d = self.__dict__.copy()
        d["comment_ratio"] = round(self.comment_lines / self.loc, 3) if self.loc else 0.0
        return d


def _dedupe(seq: list[str]) -> list[str]:
    seen: dict[str, None] = {}
    for item in seq:
        seen.setdefault(item.upper(), None)
    return list(seen)


def parse_program(path: Path) -> Program:
    text = path.read_text(errors="replace")
    name_match = PROGRAM_ID.search(text)
    name = name_match.group(1).upper() if name_match else path.stem.upper()
    prog = Program(name=name, path=str(path))

    lines = [ln for ln in text.splitlines() if ln.strip()]
    prog.loc = len(lines)
    prog.comment_lines = sum(1 for ln in lines if len(ln) > 6 and ln[6:7] == "*")

    prog.is_cics = bool(re.search(r"EXEC\s+CICS", text, re.I))
    prog.is_batch = "STOP RUN" in text.upper() and not prog.is_cics

    prog.copies = _dedupe(COPY_STMT.findall(text) + SQL_INCLUDE.findall(text))
    # SQLCA is a system include, not an application copybook
    prog.copies = [c for c in prog.copies if c != "SQLCA"]

    mq_targets = {m.upper() for m in MQ_CALL.findall(text)}
    prog.calls = _dedupe([c for c in CALL_LIT.findall(text) if c.upper() not in mq_targets])

    for verb, target in CICS_XFER.findall(text):
        (prog.cics_links if verb.upper() == "LINK" else prog.cics_xctls).append(target.upper())
    prog.cics_links = _dedupe(prog.cics_links)
    prog.cics_xctls = _dedupe(prog.cics_xctls)
    prog.maps = _dedupe(CICS_MAP.findall(text))

    for block in SQL_BLOCK.findall(text):
        upper = block.upper()
        prog.writes_tables += SQL_INSERT.findall(upper) + SQL_UPDATE.findall(upper)
        if "SELECT" in upper or "FETCH" in upper:
            prog.reads_tables += SQL_FROM.findall(upper)
    prog.reads_tables = _dedupe(prog.reads_tables)
    prog.writes_tables = _dedupe(prog.writes_tables)

    prog.files = _dedupe(FILE_ASSIGN.findall(text))
    if mq_targets:
        prog.mq_queues = _dedupe(MQ_QUEUE.findall(text))
    return prog


def parse_all_programs(cbl_dir: Path) -> list[Program]:
    programs = [parse_program(p) for p in sorted(cbl_dir.glob("*.cbl"))]
    return programs


if __name__ == "__main__":
    import json
    import sys

    src = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("legacy/cbl")
    out = [p.as_dict() for p in parse_all_programs(src)]
    print(json.dumps(out, indent=2))
