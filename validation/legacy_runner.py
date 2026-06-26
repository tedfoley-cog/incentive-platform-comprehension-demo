"""Runs the *real* legacy COBOL calculators to capture a behavioral baseline.

Compiles RBCALC00 + SUBVCALC + the batch DRIVER with GnuCOBOL, feeds the
scenario corpus through them as a fixed-format mainframe file, and parses the
output. The result is the ground-truth legacy behavior the modernized code must
match -- captured by executing the legacy code, not by paraphrasing it.

On a real engagement this baseline would be captured from the OEM's own
mainframe (or a faithful build of it); GnuCOBOL stands in for that here.
"""

from __future__ import annotations

import csv
import shutil
import subprocess
import tempfile
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
CBL_DIR = REPO / "legacy" / "cbl"
CPY_DIR = REPO / "legacy" / "cpy"
DRIVER = REPO / "validation" / "cobol" / "DRIVER.cob"

# Output record field layout (PIC ... SIGN LEADING SEPARATE, implied decimals).
# (name, start, length, decimals)
OUT_FIELDS = [
    ("deal_id", 0, 12, None),
    ("cust_cash", 12, 10, 2),
    ("dealer_cash", 22, 10, 2),
    ("bonus", 32, 10, 2),
    ("total", 42, 10, 2),
    ("subv_apr", 52, 7, 4),
    ("subv_cost", 59, 10, 2),
    ("resid", 69, 10, 2),
    ("rc", 79, 5, 0),
]


def cobc_available() -> bool:
    return shutil.which("cobc") is not None


def compile_driver(workdir: Path) -> Path:
    exe = workdir / "incdrv"
    cmd = [
        "cobc", "-x", "-std=default", "-I", str(CPY_DIR),
        str(DRIVER), str(CBL_DIR / "RBCALC00.cbl"), str(CBL_DIR / "SUBVCALC.cbl"),
        "-o", str(exe),
    ]
    subprocess.run(cmd, check=True, capture_output=True, text=True)
    return exe


def _fmt_num(value: float, int_digits: int, dec_digits: int) -> str:
    scaled = int(round(value * (10 ** dec_digits)))
    return str(abs(scaled)).zfill(int_digits + dec_digits)


def scenario_to_record(row: dict) -> str:
    rec = (
        f"{row['deal_id']:<12}"
        f"{int(row['model_yr']):04d}"
        f"{row['region_cd']:<3.3}"
        f"{row['cust_type']:<2.2}"
        f"{row['pgm_type']:<2.2}"
        f"{_fmt_num(float(row['msrp']), 7, 2)}"
        f"{_fmt_num(float(row['base_cash']), 7, 2)}"
        f"{_fmt_num(float(row['dlr_part']), 3, 2)}"
        f"{_fmt_num(float(row['pgm_apr']), 2, 4)}"
        f"{int(row['term']):03d}"
        f"{row['loyalty']:<1.1}"
    )
    return rec.ljust(80)


def _parse_field(raw: str, decimals: int | None):
    if decimals is None:
        return raw.strip()
    sign = -1 if raw[0] == "-" else 1
    digits = raw[1:]
    value = sign * int(digits)
    return value / (10 ** decimals) if decimals else value


def parse_output(line: str) -> dict:
    out = {}
    for name, start, length, dec in OUT_FIELDS:
        out[name] = _parse_field(line[start:start + length], dec)
    return out


def load_scenarios(csv_path: Path) -> list[dict]:
    with csv_path.open(newline="") as fh:
        return list(csv.DictReader(fh))


def capture_baseline(scenarios: list[dict]) -> dict[str, dict]:
    """Execute the legacy COBOL over the scenarios; return {deal_id: outputs}."""
    if not cobc_available():
        raise RuntimeError(
            "GnuCOBOL (cobc) not found. Install it (apt-get install gnucobol) to "
            "execute the legacy modules."
        )
    with tempfile.TemporaryDirectory() as tmp:
        workdir = Path(tmp)
        exe = compile_driver(workdir)
        scen_in = workdir / "SCENIN.DAT"
        scen_out = workdir / "SCENOUT.DAT"
        scen_in.write_text("".join(scenario_to_record(r) + "\n" for r in scenarios))
        env = {"SCENIN": str(scen_in), "SCENOUT": str(scen_out), "PATH": "/usr/bin:/bin"}
        subprocess.run([str(exe)], check=True, env=env, capture_output=True, text=True)
        baseline = {}
        for line in scen_out.read_text().splitlines():
            if line.strip():
                rec = parse_output(line)
                baseline[rec["deal_id"]] = rec
    return baseline


if __name__ == "__main__":
    import json

    scns = load_scenarios(REPO / "validation" / "scenarios" / "incentive_scenarios.csv")
    print(json.dumps(capture_baseline(scns), indent=2))
