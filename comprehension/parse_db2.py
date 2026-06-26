"""Static parser for the DB2 DDL.

Extracts table and column definitions so the data-lineage and dependency views
can connect COBOL programs to the data stores they touch.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

CREATE_TABLE = re.compile(
    r"CREATE\s+TABLE\s+([A-Z0-9_]+\.[A-Z0-9_]+)\s*\((.*?)\)\s*IN\s",
    re.I | re.S,
)
COLUMN = re.compile(r"^\s*([A-Z0-9_]+)\s+(CHAR|DECIMAL|SMALLINT|INTEGER|TIMESTAMP)", re.I | re.M)


@dataclass
class Table:
    name: str
    columns: list[str] = field(default_factory=list)

    def as_dict(self) -> dict:
        return {"name": self.name, "columns": self.columns, "column_count": len(self.columns)}


def parse_ddl(path: Path) -> list[Table]:
    text = path.read_text(errors="replace")
    tables: list[Table] = []
    for name, body in CREATE_TABLE.findall(text):
        cols = [c.upper() for c, _ in COLUMN.findall(body)]
        tables.append(Table(name=name.upper(), columns=cols))
    return tables


if __name__ == "__main__":
    import json
    import sys

    src = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("legacy/db2/schema.ddl")
    print(json.dumps([t.as_dict() for t in parse_ddl(src)], indent=2))
