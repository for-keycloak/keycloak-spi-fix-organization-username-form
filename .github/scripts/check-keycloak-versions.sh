#!/usr/bin/env bash
# Fails when a Keycloak version in the repo is not in the CI test matrix,
# e.g. after a Dependabot bump that only touched one file. Fix with `just bump-keycloak` or `just add-keycloak`.
set -euo pipefail
cd "$(dirname "$0")/../.."

files=(pom.xml justfile README.md docker-compose.yaml e2e/compose.yaml
  .github/workflows/ci.yaml .github/workflows/release.yaml)
version_re='\b[0-9]{2}\.[0-9]+\.[0-9]+\b'

supported=$(grep -oP '^\s+- "\K[0-9.]+(?="$)' .github/workflows/ci.yaml)
default=$(grep -m1 -oP '<keycloak.version>\K[0-9.]+' pom.xml)
errors=0

while IFS=: read -r file line version; do
  if ! grep -qxF "$version" <<<"$supported"; then
    echo "::error file=$file,line=$line::Keycloak $version is not in the ci.yaml test matrix"
    errors=1
  fi
done < <(grep -noE "$version_re" "${files[@]}")

for file in docker-compose.yaml e2e/compose.yaml; do
  while IFS=: read -r line version; do
    if [ "$version" != "$default" ]; then
      echo "::error file=$file,line=$line::Keycloak $version should be the pom.xml default $default"
      errors=1
    fi
  done < <(grep -noE "$version_re" "$file")
done

for version in $supported; do
  if ! grep -qwF "$version" .github/workflows/release.yaml; then
    echo "::error file=.github/workflows/release.yaml::Keycloak $version (ci.yaml matrix) is missing from the release matrix"
    errors=1
  fi
done

if [ "$errors" -ne 0 ]; then
  echo "Keycloak versions are out of sync. Run: just bump-keycloak OLD NEW (patch) or just add-keycloak NEW (new minor or major)"
  exit 1
fi
echo "Keycloak versions in sync, default $default"
