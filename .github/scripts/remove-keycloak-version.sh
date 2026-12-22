#!/usr/bin/env bash
# Drops a supported Keycloak version. Usage: remove-keycloak-version.sh 26.2.5
set -euo pipefail
cd "$(dirname "$0")/../.."

export version=$1 oldest
supported=$(grep -oP '^\s+- "\K[0-9.]+(?="$)' .github/workflows/ci.yaml)
default=$(grep -m1 -oP '<keycloak.version>\K[0-9.]+' pom.xml)

if ! grep -qxF "$version" <<<"$supported"; then
  echo "Keycloak $version is not supported, supported versions: "$supported
  exit 1
fi
if [ "$version" = "$default" ]; then
  echo "Keycloak $version is the default, move the default first with: just add-keycloak NEW"
  exit 1
fi
oldest=$(grep -vxF "$version" <<<"$supported" | sort -V | head -1)

perl -ni -e 'print unless /^\s*- "\Q$ENV{version}\E"$/' .github/workflows/ci.yaml .github/workflows/release.yaml
perl -ni -e 'print unless /^\s*\@echo "- \Q$ENV{version}\E"$/' justfile
# The README command examples fall back to the oldest version left
perl -ni -e 'next if /^\| \Q$ENV{version}\E +\|$/; s/(just (?:build|e2e)-version )\Q$ENV{version}\E$/$1$ENV{oldest}/; print' README.md

.github/scripts/check-keycloak-versions.sh
