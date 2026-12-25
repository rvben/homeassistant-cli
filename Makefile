.PHONY: build release test lint msrv fmt check clean install release-patch release-minor release-major nix-fmt-check nix-eval nix-shell-check nix-check nix-ci ci-tools coverage

build:
	cargo build

release:
	cargo build --release

test:
	cargo nextest run --lib --bin ha

lint:
	cargo fmt -- --check
	cargo clippy -- -D warnings

# The rust-version Cargo.toml declares, checked with that exact toolchain.
MSRV := $(shell sed -n 's/^rust-version *= *"\(.*\)"/\1/p' Cargo.toml)

msrv:
	cargo +$(MSRV) check --locked --all-targets

fmt:
	cargo fmt

# Coverage report (cobertura.xml) for Codecov. Requires cargo-tarpaulin.
coverage:
	cargo tarpaulin --out xml

check: lint test

clean:
	cargo clean

install: check release
	cp target/release/ha ~/.local/bin/ha

release-patch:
	vership bump patch

release-minor:
	vership bump minor

release-major:
	vership bump major

# The Nix job of CI, one step per target; `make nix-ci` runs them all.
nix-fmt-check:
	nix fmt -- --check flake.nix nix/*.nix

# Evaluate every supported platform without building during evaluation.
nix-eval:
	nix flake check --all-systems --no-build --no-update-lock-file --option allow-import-from-derivation false

# The development shell provides the tools the Makefile and editors use.
nix-shell-check:
	nix develop --command bash -euc 'cargo --version; rustc --version; cargo nextest --version; test -d "$$RUST_SRC_PATH"'

# Build and test the native packages.
nix-check:
	nix flake check --print-build-logs --no-update-lock-file

nix-ci: nix-fmt-check nix-eval nix-shell-check nix-check

# Runner setup for the dependency-update job: the pinned toolchain from
# rust-toolchain.toml and the cargo-nextest version .mise.toml pins.
ci-tools:
	rustup toolchain install
	cargo install cargo-nextest --version 0.9.143 --locked
