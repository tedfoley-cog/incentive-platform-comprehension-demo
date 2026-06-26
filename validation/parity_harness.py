"""Proves legacy-vs-modernized behavioral equivalence over the scenario corpus.

Captures the legacy behavioral baseline (by executing the COBOL), then runs the
*same* scenarios through a modernized implementation and diffs the results
field-by-field. Reports parity, not coverage: the question answered is "does the
modernized system behave exactly like the legacy one?".

Modes:
  * equivalence    -- a modernized implementation exists at
                      validation/modernized/incentive_calc.py exposing
                      compute(scenario: dict) -> dict. Legacy vs modernized.
  * characterization -- no modernized code yet (initial state). Legacy vs a
                      second legacy run, proving the baseline is deterministic
                      and the harness is wired end-to-end. This is what Devin
                      runs first, before modernizing.

Usage:
    python -m validation.parity_harness
"""

from __future__ import annotations

import argparse
import importlib.util
import json
from pathlib import Path

from .legacy_runner import REPO, capture_baseline, load_scenarios

NUMERIC_FIELDS = ["cust_cash", "dealer_cash", "bonus", "total",
                  "subv_apr", "subv_cost", "resid", "rc"]
TOLERANCE = 0.005
MODERNIZED = REPO / "validation" / "modernized" / "incentive_calc.py"
SCENARIOS = REPO / "validation" / "scenarios" / "incentive_scenarios.csv"


def _load_modernized():
    if not MODERNIZED.exists():
        return None
    spec = importlib.util.spec_from_file_location("incentive_calc", MODERNIZED)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return getattr(module, "compute", None)


def _candidate(scenarios: list[dict], compute) -> dict[str, dict]:
    if compute is None:
        # characterization: deterministic re-run of the legacy baseline
        return capture_baseline(scenarios)
    out = {}
    for scn in scenarios:
        result = compute(dict(scn))
        result.setdefault("deal_id", scn["deal_id"])
        out[scn["deal_id"]] = result
    return out


def compare(baseline: dict, candidate: dict) -> dict:
    deals = []
    fields_total = 0
    fields_matched = 0
    for deal_id, base in baseline.items():
        cand = candidate.get(deal_id, {})
        mismatches = []
        for field in NUMERIC_FIELDS:
            fields_total += 1
            bv = float(base.get(field, 0))
            cv = float(cand.get(field, 0))
            if abs(bv - cv) <= TOLERANCE:
                fields_matched += 1
            else:
                mismatches.append({"field": field, "legacy": bv, "modernized": cv})
        deals.append({"deal_id": deal_id, "passed": not mismatches, "mismatches": mismatches})
    passed = sum(1 for d in deals if d["passed"])
    return {
        "deal_count": len(deals),
        "deals_passed": passed,
        "deals_failed": len(deals) - passed,
        "field_parity_pct": round(100 * fields_matched / fields_total, 2) if fields_total else 0.0,
        "deals": deals,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description="Legacy-vs-modernized parity harness")
    parser.add_argument("--out", default=str(REPO / "validation" / "parity_report.json"))
    args = parser.parse_args()

    scenarios = load_scenarios(SCENARIOS)
    compute = _load_modernized()
    mode = "characterization" if compute is None else "equivalence"

    baseline = capture_baseline(scenarios)
    candidate = _candidate(scenarios, compute)
    result = compare(baseline, candidate)
    result["mode"] = mode

    print(f"\nLegacy-vs-modernized equivalence  [mode: {mode}]")
    print("=" * 60)
    print(f"{'DEAL':<14}{'RESULT':<10}{'DETAIL'}")
    print("-" * 60)
    for deal in result["deals"]:
        status = "PASS" if deal["passed"] else "FAIL"
        detail = "" if deal["passed"] else ", ".join(
            f"{m['field']} {m['legacy']}->{m['modernized']}" for m in deal["mismatches"]
        )
        print(f"{deal['deal_id']:<14}{status:<10}{detail}")
    print("-" * 60)
    print(f"Deals: {result['deals_passed']}/{result['deal_count']} match  |  "
          f"Field parity: {result['field_parity_pct']}%")

    Path(args.out).write_text(json.dumps(result, indent=2))
    print(f"Report written to {args.out}")
    return 0 if result["deals_failed"] == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main())
