# Default goal
.DEFAULT_GOAL := help

# Phony targets
.PHONY: help setup clean build test test-ci tail-logs stop local-dev shell admin-shell console admin-db-setup

# --- Docker Compose test pipeline ---
setup: .frontend .authentication-api .logging-api .user-signup-api .admin

# --- Help & cleanup ---
help:
	@echo "  setup              Clone the submodules required by the pipeline"
	@echo "  clean              Remove the submodule checkouts"
	@echo "  build              Build the Docker images"
	@echo "  test               Run the full acceptance test suite (setup + build + test)"
	@echo "  test-ci            Run the test suite for CI / pipelines (build + test)"
	@echo "  tail-logs          Follow the live container logs"
	@echo "  stop               Stop and remove all containers (with volumes)"
	@echo "  local-dev          Start the local development containers"
	@echo "  shell              Open a login shell in the local-dev container"
	@echo "  admin-shell        Open a shell in the admin container"
	@echo "  console            Open a Rails console in the admin container"
	@echo "  admin-db-setup     Initialise the admin database"
	@echo "  help               Show this help message"

 # Usage: make [target]

 # Examples:
	@echo "  make test          Run the acceptance tests"
	@echo "  make test-ci       Run the tests in CI"
	@echo "  make clean         Remove the submodule checkouts"
	@echo "  make build         Build the Docker images"
	@echo "  make tail-logs     Watch the container logs"
	@echo "  make stop          Stop and remove all containers"

clean:
	rm -rf ./.admin ./.frontend ./.authentication-api ./.user-signup-api ./.logging-api

build:
	docker compose down
	docker compose --progress plain build
	docker compose up govwifi-frontend-raddb

test: setup build
	docker compose run --rm govwifi-test

test-ci: build
	docker compose run --rm govwifi-test

tail-logs:
	docker compose logs -f

stop:
	docker compose down --volumes

# --- Local development ---
# Assumes build has been run previously. Used for local development within this environment.
local-dev:
	docker compose up -d local-dev govwifi-developer-helper

shell: local-dev
	docker compose exec local-dev /bin/sh -l

admin-shell: local-dev
	docker compose exec govwifi-admin /bin/sh

console: local-dev
	docker compose exec govwifi-admin /usr/local/bundle/bin/rails console

admin-db-setup: local-dev
	docker compose cp local-dev/admin-db-setup.sh govwifi-admin:/tmp
	docker compose cp local-dev/admin_database_configuration.rb govwifi-admin:/tmp
	docker compose exec govwifi-admin /bin/sh /tmp/admin-db-setup.sh

# --- Submodule dependencies (prerequisites for `setup`) ---
.admin:
	git clone https://github.com/GovWifi/govwifi-admin.git .admin

.frontend:
	git clone https://github.com/GovWifi/govwifi-frontend.git .frontend

.authentication-api:
	git clone https://github.com/GovWifi/govwifi-authentication-api.git .authentication-api

.user-signup-api:
	git clone https://github.com/GovWifi/govwifi-user-signup-api.git .user-signup-api

.logging-api:
	git clone https://github.com/GovWifi/govwifi-logging-api.git .logging-api

