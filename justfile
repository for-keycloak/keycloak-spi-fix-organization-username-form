set quiet

# Default recipe to display help information
[private]
default:
  just --list --unsorted

# Build the docker image
[private]
[no-exit-message]
build-docker:
    docker build --file="infra/Dockerfile" --tag="keycloak-spi-plugin" .

# Build the project with default Keycloak version
[no-exit-message]
build: build-docker
    docker run --rm --volume="${PWD}:/opt/maven" keycloak-spi-plugin mvn -B clean package

# Build for a specific Keycloak version
build-version VERSION: build-docker
    docker run --rm --volume="${PWD}:/opt/maven" keycloak-spi-plugin mvn -B clean package -Dkeycloak.version={{VERSION}}

# Start Keycloak with the authenticator
up:
    docker compose up

# Stop Keycloak and clean up
down:
    docker compose down

# Watch the Keycloak logs
logs:
    docker compose logs -f keycloak

# Start a shell in the Keycloak container
shell:
    docker compose exec keycloak bash

# Install pre-commit hooks
setup:
    pre-commit install
    pre-commit install --hook-type commit-msg

# List all available Keycloak versions
versions:
    @echo "Supported Keycloak versions:"
    @echo "- 26.8.4 (default)"
    @echo "- 26.7.5"
    @echo "- 26.6.4"
    @echo "- 26.5.7"
    @echo "- 26.4.7"
    @echo "- 26.3.5"
    @echo "- 26.2.5"

# Replace a Keycloak version everywhere it is referenced (e.g. to finish a Dependabot bump)
bump-keycloak OLD NEW:
    perl -pi -e 's/\b\Q{{OLD}}\E\b/{{NEW}}/g' pom.xml justfile README.md docker-compose.yaml e2e/compose.yaml .github/workflows/ci.yaml .github/workflows/release.yaml
    .github/scripts/check-keycloak-versions.sh

# Make a Keycloak version the default, adding its build first if it is new (e.g. to finish a Dependabot minor bump)
add-keycloak NEW:
    .github/scripts/add-keycloak-version.sh {{NEW}}

# Bump one supported minor to its latest patch (e.g. 26.8)
bump-keycloak-minor MINOR:
    .github/scripts/bump-keycloak-minors.sh {{MINOR}}

# Bump every supported minor to its latest patch
bump-keycloak-all:
    .github/scripts/bump-keycloak-minors.sh

# Drop a supported Keycloak version
remove-keycloak VERSION:
    .github/scripts/remove-keycloak-version.sh {{VERSION}}

# Check that every Keycloak version reference matches the CI test matrix
check-keycloak:
    .github/scripts/check-keycloak-versions.sh

# Run E2E tests
[no-exit-message]
e2e: build
    docker compose -f e2e/compose.yaml run --rm playwright
    docker compose -f e2e/compose.yaml down -v

# Run E2E tests for a specific Keycloak version
[no-exit-message]
e2e-version VERSION: (build-version VERSION)
    KC_VERSION={{VERSION}} docker compose -f e2e/compose.yaml run --rm playwright
    KC_VERSION={{VERSION}} docker compose -f e2e/compose.yaml down -v

# Stop E2E environment and clean up
e2e-down:
    docker compose -f e2e/compose.yaml down -v

# Watch E2E environment logs
e2e-logs:
    docker compose -f e2e/compose.yaml logs -f
