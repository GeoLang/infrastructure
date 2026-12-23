#!/usr/bin/env bash

set -euo pipefail

readonly VERSION_PATTERN='^[A-Za-z0-9][A-Za-z0-9._-]{0,127}$'
readonly REQUIRED_FILES=(
  itinera/graph.bin
  geolang/osm/region.gpkg
  geolang/population/ghsl_pop.tif
)
readonly SCRIPT_DIRECTORY="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"

fail() {
  printf '%s\n' "$1" >&2
  exit 1
}

[[ $# -eq 2 ]] || fail "usage: $(basename -- "$0") <data-directory> <version>"
[[ "$2" =~ $VERSION_PATTERN ]] || fail "version must be letters, digits, dots, dashes and underscores: $2"
for required_file in "${REQUIRED_FILES[@]}"
do
  [[ -f "$1/$required_file" ]] || fail "$1 has no $required_file"
done

readonly DATA_DIRECTORY="$(cd -- "$1" && pwd)"

cd -- "$SCRIPT_DIRECTORY/.."
if ! REFERENCE_DATA_URL="$(terraform output -json reference_data_url | jq -er 'strings | select(startswith("s3://"))')"
then
  fail "terraform output reference_data_url has no S3 prefix, apply with enable_s3_tiles = true first"
fi

aws s3 sync "$DATA_DIRECTORY/" "$REFERENCE_DATA_URL/$2/" --delete --only-show-errors

printf '%s\n' "published $DATA_DIRECTORY to $REFERENCE_DATA_URL/$2/"
