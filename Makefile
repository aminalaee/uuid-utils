.DEFAULT_GOAL := all

.PHONY: build
build:
	maturin develop --release

.PHONY: format
format:
	ruff format python/ tests/
	ruff check --fix python/ tests/
	cargo fmt

.PHONY: lint
lint:
	ruff check python/ tests/
	ruff format --check --diff python/ tests/
	ty check python/ tests/
.PHONY: test
test:
	pytest tests -vvv

.PHONY: bench
bench:
	benchdiff benchmarks/ --repeat 10 --times 100000

.PHONY: bench-report
bench-report:
	benchdiff benchmarks/bench_report.py --repeat 10 --times 100000 --svg docs/benchmarks.svg
	benchdiff benchmarks/bench_report.py --repeat 10 --times 100000

.PHONY: docs_build
docs_build:
	zensical build

.PHONY: docs_serve
docs_serve:
	zensical serve --dev-addr localhost:8080

# Windows signing: `signing-unpack` copies the extension modules out of the wheels in
# target/signing/unsigned, and `signing-repack` puts the signed ones back.
.PHONY: signing-unpack
signing-unpack:
	set -e; cd target/signing; mkdir -p unsigned-pyd; \
	for whl in unsigned/*.whl; do \
		name=$$(basename "$$whl" .whl); \
		wheel unpack "$$whl" --dest "unpacked/$$name"; \
		cp unpacked/"$$name"/*/uuid_utils/*.pyd "unsigned-pyd/$$name.pyd"; \
	done

.PHONY: signing-repack
signing-repack:
	set -e; cd target/signing; mkdir -p signed; \
	for whl in unsigned/*.whl; do \
		name=$$(basename "$$whl" .whl); \
		if cmp -s "unsigned-pyd/$$name.pyd" "signed-pyd/$$name.pyd"; then \
			echo "$$name was not signed"; exit 1; \
		fi; \
		cp "signed-pyd/$$name.pyd" unpacked/"$$name"/*/uuid_utils/*.pyd; \
		wheel pack unpacked/"$$name"/* --dest-dir signed; \
		test -f "signed/$$name.whl"; \
	done

.PHONY: all
all: format build lint test
