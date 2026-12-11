# GovWifi Acceptance Tests

## What this is

This repository is an **end-to-end acceptance test harness** for GovWifi — the
government WiFi authentication platform. It stands up the entire GovWifi stack in a
local Docker environment and runs the acceptance tests that exercise the full user
journey:

```
SMS / Email signup  →  authentication API  →  FreeRADIUS device authentication  →  session logging
```

Each of the five GovWifi services is a separate repository, cloned in here as a
submodule. This repo orchestrates them: it clones the submodules, builds the Docker
images, starts the stack, and runs the tests.

## The applications under test

### GovWifi User Signup API — `.user-signup-api` (Rails)
Handles incoming sign-up texts and emails. It generates a unique username/password,
stores it, and sends it to the user.
- **Routes**: `GET /healthcheck`; `POST /user-signup/email-notification` (email signup);
  `POST /user-signup/sms-notification/notify` (SMS signup).
- **Journeys**: SMS signup, SMS help routes, Email signup, Sponsor signup.
- **DBs**: writes `userdetails` into `govwifi-user-details-db`; uses `govwifi-sessions-db`.
- This is where the test user is created — the authentication and RADIUS specs rely on
  it.

### GovWifi Authentication API — `.authentication-api` (Sinatra + Sequel)
When a device connection request is made, FreeRADIUS calls this API to check the
username against user details. It returns the cleartext password (or a `404` to deny),
which determines whether the connection is allowed.
- **Route**: `GET /authorize/user/:user_name` → looks up `userdetails`, returns
  `control:Cleartext-Password: <password>`.
- **DB**: `govwifi-user-details-db` (shared with user-signup-api).

### GovWifi Logging API — `.logging-api` (Sinatra + Sequel + OpenSearch)
The FreeRADIUS frontend uses this to record each authentication request. Records are
stored in a database for reporting/debugging, and statistics are sent to a performance
platform.
- **Core**: `lib/logging/post_auth.rb` — handles the RADIUS post-auth events
  (`create_user_session`, `create_cert_session`, `access_accept?`, `access_reject?`).
- **DBs**: writes sessions to `govwifi-sessions-db`; reads `userdetails` from
  `govwifi-user-details-db`.

### GovWifi Frontend — `.frontend` (FreeRADIUS + Ruby healthcheck)
The FreeRADIUS server that authenticates WiFi device connections, plus a small Ruby
healthcheck service.
- **FreeRADIUS**: `radius/radiusd.conf`, `sites-enabled/default` (EAP authenticate),
  `policy.d/filter` (user-name must be 5–6 chars), `mods-enabled` (eap, mschap, rest).
- **Healthcheck service** (`.frontend/healthcheck`, Sinatra/Puma): `GET /` runs
  `eapol_test` against a generated WPA config (PEAP-MSCHAPv2), using the
  `HEALTH_CHECK_SSID` / `HEALTH_CHECK_IDENTITY` / `HEALTH_CHECK_PASSWORD` /
  `HEALTH_CHECK_RADIUS_KEY` env vars. This is how the EAP tests prove RADIUS works.
- **Makefile targets**: `make test` is a no-op here (the tests live in this repo);
  `make lint` runs `rubocop-govuk` on the healthcheck service.

### GovWifi Admin — `.admin` (Rails)
The GovWifi admin platform, where organisations create and manage their GovWifi
installation. It is exercised here via `admin-db-setup` (initialising the admin
database with a test organisation/location), not via the end-to-end flow.
- **Stack**: Rails, Puma, Devise, CanCanCan, Elasticsearch, AWS SDK (S3, Route53),
  Google Drive API, govuk-components.
- **DB**: `admin_govwifi` (`govwifi-admin-db`); reads `userdetails`/`sessions`.

## The flow under test

```
SMS / Email signup (govwifi-user-signup-api)
        │
        └── creates a userdetails record ───────► authentication-api
        │
        ▲
        │  GET /authorize/user/:user_name
        │
        ▼  returns the cleartext password
        │
govwifi-frontend (FreeRADIUS) ──EAP (EAP-TLS / PEAP-MSCHAPv2)──► device
        ▲
        │ reads the password from authentication-api
        │
   healthcheck service ──► eapol_test ──► proves RADIUS auth works
        │
        ▼
   logging-api records the session
```

## Running the acceptance tests

```console
make test
```

This runs `setup` (clone the submodules), `build` (build the Docker images), then
`docker compose run --rm govwifi-test`, which runs `bundle exec rspec`. Each spec
truncates the `sessions` and `userdetails` tables first, so the state is clean.

To tear the environment down after use:

```console
make stop
```

`make test` **reuses** any already-checked-out submodules and only rebuilds the Docker
images, so you can safely rerun it after editing an app. To force a completely fresh
checkout of every submodule first (for example, after switching a repo to a different
branch):

```console
make clean test
```

## Make targets

Run `make help` for the complete list. The main targets are:

- `make test` — full acceptance suite (setup + build + test)
- `make test-ci` — CI / pipeline variant (build + test, for custom branches)
- `make build` — build the Docker images
- `make clean` — remove the submodule checkouts (for a fresh checkout)
- `make stop` — stop and remove all containers (with volumes)
- `make tail-logs` — follow the live container logs
- `make shell` — open a login shell in the local-dev container
- `make admin-shell` — open a shell in the admin container
- `make console` — open a Rails console in the admin container
- `make admin-db-setup` — initialise the admin database
- `make help` — show the help message

## Local development

### Getting started

```console
make test
```

This clones the submodules, builds the images, and runs the full suite.

### Admin database setup

Set up a test organisation and location ready to begin. This uses
`local-dev/admin-db-setup.sh` + `admin_database_configuration.rb` inside the admin
container:

```console
make admin-db-setup
```

After `make shell` has started the system, open `http://127.0.0.1:38080` in your
browser. (Test admin credentials: `admin@example.com` / `tagged-amount-gotcha`.)

### Radius testing with eapol_test

`eapol_test` lets you manually exercise EAP authentication against the local RADIUS
server — useful for learning and for debugging the EAP-TLS / PEAP flows that the
acceptance specs cover. The eap configuration files live in `local-dev/`, and
`local-dev/setup.sh` sets `RADIUS_SERVER_IP` (the FreeRADIUS server IP) and copies the
certificates into the container.

```shell
# From the CLI
make shell

# Recover the test user we can use (DSLPR / SharpRegainDetailed)
echo "select username, password, email, mobile from userdetails;" | \
 mariadb --skip-ssl --host=govwifi-user-details-db --password=testpassword -u root govwifi_local

# Configure the environment for testing
source ./local-dev/setup.sh

# EAP-PEAP: a correct password (should succeed) and an incorrect one (should fail)
eapol_test -a $RADIUS_SERVER_IP -c local-dev/eap-peap-password-ok.conf -s testingradiussecret
eapol_test -a $RADIUS_SERVER_IP -c local-dev/eap-peap-incorrect-password.conf -s testingradiussecret

# EAP-TLS
eapol_test -a $RADIUS_SERVER_IP -c local-dev/eap-tls.conf -s testingradiussecret

# CBA fail testing (client key not found / key mismatch)
eapol_test -a $RADIUS_SERVER_IP -c local-dev/eap-tls-reject-client-key-not-found.conf -s testingradiussecret
eapol_test -a $RADIUS_SERVER_IP -c local-dev/eap-tls-mismatch-key.conf -s testingradiussecret
```

## Developer helper web app

A web interface is available to assist with local development tasks. It starts
automatically when you run `make shell`.

- **URL**: <http://localhost:4567>
- **Features**:
  - **Service Status**: view the health of the running Docker services.
  - **SMS Testing**: send "GO" SMS messages to the Signup API.
  - **Verification**: run EAP-PEAP tests with custom credentials.
  - **Quick Links**: access GovWifi Admin and Notify Pit.

## CI/CD

- The **GitHub action** runs `make test` when a PR is created.
- The **AWS CodeBuild** job runs `make test-ci` when building images for the tested
  apps, and can be pointed at a custom branch so that branch can be tested.

## Notes

- **Requirements**: a laptop with 16 GB of RAM. The environment will not run on 8 GB.
- **VPN**: turn the VPN off when `docker compose` builds the images (`make test`
  triggers a build). The VPN blocks the Ruby gem downloads and the build fails.
- **Submodules**: `make test` reuses existing checkouts; `make clean test` forces a
  fresh checkout of every submodule.
- **Fake S3** (`govwifi-fake-s3`): a localstack mock S3 bucket used to distribute
  certificates and allowlists, so the tests don't depend on real S3.
