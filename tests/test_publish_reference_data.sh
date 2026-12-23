#!/usr/bin/env bash

set -euo pipefail

readonly TEST_DIRECTORY="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
readonly PUBLISH_SCRIPT="$TEST_DIRECTORY/../scripts/publish-reference-data.sh"
readonly DATA_URL="s3://geolang-prod-tiles/reference-data"
temporary_directory="$(mktemp -d)"
readonly temporary_directory
readonly action_log="$temporary_directory/actions.log"
readonly data_directory="$temporary_directory/toronto"

trap 'rm -rf "$temporary_directory"' EXIT

fail() {
  printf '%s\n' "test failed: $1" >&2
  exit 1
}

publish() {
  : >"$action_log"
  PATH="$temporary_directory/bin:$PATH" ACTION_LOG="$action_log" TERRAFORM_OUTPUT="$terraform_output" \
    "$PUBLISH_SCRIPT" "$@" >"$temporary_directory/output.log" 2>&1
}

assert_refused() {
  local reason="$1"
  shift
  if publish "$@"
  then
    fail "$reason was published"
  fi
  if grep -q '^aws ' "$action_log"
  then
    fail "$reason reached aws"
  fi
}

mkdir -p "$temporary_directory/bin" "$data_directory"/{itinera/gtfs,geolang/osm,geolang/population}
touch "$data_directory"/{itinera/graph.bin,geolang/osm/region.gpkg,geolang/population/ghsl_pop.tif}
printf '%s\n' '#!/usr/bin/env bash' 'printf "%s\n" "$TERRAFORM_OUTPUT"' >"$temporary_directory/bin/terraform"
printf '%s\n' '#!/usr/bin/env bash' 'printf "%s\n" "aws $*" >>"$ACTION_LOG"' >"$temporary_directory/bin/aws"
chmod +x "$temporary_directory"/bin/*

terraform_output="\"$DATA_URL\""
publish "$data_directory" toronto-261222 || fail "publish failed: $(cat "$temporary_directory/output.log")"
[[ "$(cat "$action_log")" = "aws s3 sync $data_directory/ $DATA_URL/toronto-261222/ --delete --only-show-errors" ]] \
  || fail "unexpected aws call: $(cat "$action_log")"

assert_refused "a version with a path" "$data_directory" ../toronto
terraform_output=null
assert_refused "a stack without the bucket" "$data_directory" toronto-261222
terraform_output="\"$DATA_URL\""
rm "$data_directory/geolang/osm/region.gpkg"
assert_refused "a directory without the OSM extract" "$data_directory" toronto-261222

printf '%s\n' "publish-reference-data tests passed"
