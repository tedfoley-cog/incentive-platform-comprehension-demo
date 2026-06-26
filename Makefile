.PHONY: report serve validate characterize lint cobol clean

# Run the comprehension harness -> populates report/data for the static report.
report:
	python -m comprehension.generate_report legacy report/data

# Serve the populated report locally (optional; report opens from file:// too).
serve:
	python -m http.server 8000 --directory report

# Legacy-vs-modernized equivalence. With a modernized impl present it runs in
# equivalence mode; otherwise characterization mode (legacy vs legacy).
validate:
	python -m validation.parity_harness

characterize: validate

# Compile-check the legacy calc modules + batch driver with GnuCOBOL.
cobol:
	cobc -x -std=default -I legacy/cpy validation/cobol/DRIVER.cob \
		legacy/cbl/RBCALC00.cbl legacy/cbl/SUBVCALC.cbl -o /tmp/incdrv
	@echo "COBOL calc modules compiled OK"

lint:
	ruff check comprehension validation

clean:
	rm -f report/data/report.js report/data/report.json validation/parity_report.json /tmp/incdrv
	find . -name __pycache__ -type d -exec rm -rf {} +
