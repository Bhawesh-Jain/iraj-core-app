#!/usr/bin/env bash
# Copies the Staff API's OpenAPI description into api/ (committed), so a
# change on the server shows up as a change here. Usage:
#   tool/update_api.sh https://app.irajcore.com
# Generating the Dart client from it (openapi-generator, dart-dio) comes once
# the description with operation ids is live; until then lib/api is by hand.
set -euo pipefail
origin="${1:-https://app.irajcore.com}"
mkdir -p api
curl -fsS "$origin/api/staff/v1/openapi.json" -o api/staff-api.json
echo "Saved api/staff-api.json from $origin"
