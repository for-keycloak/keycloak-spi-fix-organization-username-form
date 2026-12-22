#!/usr/bin/env bash
# Makes NEW the default Keycloak version, adding it as a supported build first when it is new
# (e.g. to finish a Dependabot minor bump). Usage: add-keycloak-version.sh 26.9.0
set -euo pipefail
cd "$(dirname "$0")/../.."

export new=$1 old latest
old=$(grep -m1 -oP '<keycloak.version>\K[0-9.]+' pom.xml)
supported=$(grep -oP '^\s+- "\K[0-9.]+(?="$)' .github/workflows/ci.yaml)
latest=$(sort -V <<<"$supported" | tail -1)

if ! grep -qxF "$new" <<<"$supported"; then
  # Matrices are ascending, version lists descending
  perl -pi -e 's/^(\s*- ")\Q$ENV{latest}\E"$/$1$ENV{latest}"\n$1$ENV{new}"/' .github/workflows/ci.yaml .github/workflows/release.yaml
  perl -pi -e 's/^(\s*\@echo "- )\Q$ENV{latest}\E\b(.*)$/$1$ENV{new}"\n$1$ENV{latest}$2/' justfile
  perl -pi -e 's/^\| \Q$ENV{latest}\E( +)\|$/| $ENV{new}$1|\n| $ENV{latest}$1|/' README.md
fi

# Default version: pom property, "(default)" marker, README snippet, compose files
perl -pi -e 's{(<keycloak.version>)\Q$ENV{old}\E(</keycloak.version>)}{$1$ENV{new}$2}' pom.xml
perl -pi -e 's/ \(default\)"/"/; s/^(\s*\@echo "- \Q$ENV{new}\E)"/$1 (default)"/' justfile
perl -pi -e 's/(KC_VERSION=")\Q$ENV{old}\E"/$1$ENV{new}"/' README.md
perl -pi -e 's/\b\Q$ENV{old}\E\b/$ENV{new}/g' docker-compose.yaml e2e/compose.yaml

.github/scripts/check-keycloak-versions.sh
