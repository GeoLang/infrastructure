#!/bin/sh

set -eu

readonly PROXY_PORT=18080
readonly PTOLEMY_PORT=18081
readonly TILETOPIA_PORT=18082
readonly VIEWTOPIA_PORT=18083
readonly ITINERA_PORT=18084
directory="$(mktemp -d)"
readonly directory
export HOME="$directory" SERVICE_DISCOVERY_NAMESPACE=test
proxy_process=

stop_servers() {
  kill $proxy_process $upstream_process 2>/dev/null || true
  rm -rf "$directory"
}
trap stop_servers EXIT

sed -e "s/^:8080 {/:$PROXY_PORT {/" \
  -e "s/ptolemy\.{\$SERVICE_DISCOVERY_NAMESPACE}:3000/127.0.0.1:$PTOLEMY_PORT/" \
  -e "s/tiletopia\.{\$SERVICE_DISCOVERY_NAMESPACE}:3000/127.0.0.1:$TILETOPIA_PORT/" \
  -e "s/itinera\.{\$SERVICE_DISCOVERY_NAMESPACE}:3000/127.0.0.1:$ITINERA_PORT/" \
  -e "s/viewtopia\.{\$SERVICE_DISCOVERY_NAMESPACE}:5174/127.0.0.1:$VIEWTOPIA_PORT/" \
  -e "s/^{\$/{\n\tadmin off/" \
  containers/platform-proxy/Caddyfile > "$directory/proxy"

cat > "$directory/upstreams" <<UPSTREAMS
{
	admin off
}
:$PTOLEMY_PORT {
	respond "ptolemy {uri}"
}
:$TILETOPIA_PORT {
	respond "tiletopia {uri}"
}
:$VIEWTOPIA_PORT {
	respond "viewtopia {uri}"
}
:$ITINERA_PORT {
	respond "itinera {uri}"
}
UPSTREAMS

caddy run --adapter caddyfile --config "$directory/upstreams" 2> "$directory/upstreams.log" &
upstream_process=$!

start_proxy() {
  if [ -n "$proxy_process" ]
  then
    kill "$proxy_process"
    wait "$proxy_process" || true
  fi
  ENABLE_PTOLEMY="$1" ENABLE_TILETOPIA="$2" ENABLE_ITINERA="$3" \
    caddy run --adapter caddyfile --config "$directory/proxy" 2> "$directory/proxy.log" &
  proxy_process=$!
  for _ in $(seq 50)
  do
    wget -q -O /dev/null "http://127.0.0.1:$PROXY_PORT/health" 2>/dev/null && return
    sleep 0.2
  done
  cat "$directory/proxy.log" >&2
  exit 1
}

assert_route() {
  path="$1"
  expected="$2"
  upstream_path="${3:-$path}"
  answer="$(wget -q -O - "http://127.0.0.1:$PROXY_PORT$path" 2>&1 || true)"
  case "$expected" in
    501) printf '%s' "$answer" | grep -q ' 501 ' && return ;;
    *) [ "$answer" = "$expected $upstream_path" ] && return ;;
  esac
  printf 'test failed: %s answered "%s", expected %s\n' "$path" "$answer" "$expected" >&2
  exit 1
}

start_proxy true true true
assert_route '/api/v1/catalog/search?q=toronto' ptolemy
assert_route /api/v1/catalog tiletopia
assert_route /api/v1/catalog/osm-buildings tiletopia
assert_route /api/v1/auth/login tiletopia
assert_route /api/v1/assets tiletopia
assert_route /api/v1/datasets ptolemy
assert_route '/api/transit/plan?from=43.6,-79.3' itinera '/transit/plan?from=43.6,-79.3'
assert_route /api/transit/feeds itinera /transit/feeds
assert_route /api/match itinera /match
assert_route /tiles/v1/scenes tiletopia /api/v1/scenes
assert_route /v1/archives tiletopia
assert_route /v1/archives/7/download tiletopia
assert_route /v2/tokens/default tiletopia

start_proxy false true false
assert_route '/api/v1/catalog/search?q=toronto' 501
assert_route /api/v1/catalog/osm-buildings tiletopia

start_proxy true false false
assert_route '/api/v1/catalog/search?q=toronto' ptolemy
assert_route /api/v1/catalog 501
assert_route /api/v1/catalog/osm-buildings 501
assert_route /api/transit/feeds 501
assert_route /api/match 501
assert_route /v1/archives 501
assert_route /v2/tokens 501

echo 'platform proxy route tests passed'
