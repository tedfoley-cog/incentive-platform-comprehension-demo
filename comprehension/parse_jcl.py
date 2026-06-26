"""Static parser for the JCL batch jobs.

Extracts the job -> step -> program -> dataset chain so the process flow can
show how the nightly batch schedule drives the COBOL programs and which
downstream datasets they produce.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

JOB_NAME = re.compile(r"^//(\S+)\s+JOB", re.I | re.M)
EXEC_STEP = re.compile(r"^//(\S+)\s+EXEC\s+(.*)$", re.I | re.M)
EXEC_PGM = re.compile(r"PGM=([A-Z0-9]+)", re.I)
RUN_PGM = re.compile(r"RUN\s+PROGRAM\(([A-Z0-9]+)\)", re.I)
DD_DSN = re.compile(r"^//(\S+)\s+DD\s+.*?DSN=([A-Z0-9.$+()&]+)", re.I | re.M)
UTILITY_PGMS = {"IKJEFT01", "DMBATCH", "IDCAMS", "SORT", "DFSORT"}


@dataclass
class JclJob:
    name: str
    path: str
    programs: list[str] = field(default_factory=list)
    datasets: list[str] = field(default_factory=list)

    def as_dict(self) -> dict:
        return self.__dict__.copy()


def parse_job(path: Path) -> JclJob:
    text = path.read_text(errors="replace")
    name_match = JOB_NAME.search(text)
    job = JclJob(name=name_match.group(1).upper() if name_match else path.stem.upper(),
                 path=str(path))

    programs: list[str] = []
    for _, body in EXEC_STEP.findall(text):
        pgm = EXEC_PGM.search(body)
        if pgm and pgm.group(1).upper() not in UTILITY_PGMS:
            programs.append(pgm.group(1).upper())
    # TSO/DSN RUN PROGRAM(...) invocations under IKJEFT01
    programs += [p.upper() for p in RUN_PGM.findall(text)]

    job.programs = list(dict.fromkeys(programs))
    job.datasets = list(dict.fromkeys(d for _, d in DD_DSN.findall(text)))
    return job


def parse_all_jcl(jcl_dir: Path) -> list[JclJob]:
    return [parse_job(p) for p in sorted(jcl_dir.glob("*.jcl"))]


if __name__ == "__main__":
    import json
    import sys

    src = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("legacy/jcl")
    print(json.dumps([j.as_dict() for j in parse_all_jcl(src)], indent=2))
