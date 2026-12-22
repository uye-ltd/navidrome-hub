#!/usr/bin/env bash
# Start both images the way production does and check what the site depends on.
# Usage: tests/smoke.sh <navidrome image> <static image>
set -euo pipefail

navidrome_image=$1
static_image=$2
id="navidrome-smoke-$$"
# A test subnet stands in for navidrome-net, whose gateway is the trusted proxy.
subnet=172.31.253.0/24

cleanup() {
    docker rm -f "$id-app" "$id-static" >/dev/null 2>&1 || true
    docker network rm "$id" >/dev/null 2>&1 || true
}
trap cleanup EXIT
fail() {
    echo "FAIL: $*" >&2
    docker logs "$id-app" 2>&1 | tail -40 >&2 || true
    exit 1
}
wait_for() {
    for _ in $(seq 60); do
        curl -fs -m 2 -o /dev/null "$1" && return
        sleep 0.5
    done
    fail "$1 did not answer"
}

docker network create --subnet "$subnet" "$id" >/dev/null
docker run -d --name "$id-app" --network "$id" --user 1000:1000 -p 127.0.0.1::4533 \
    --tmpfs /data:uid=1000,gid=1000 --tmpfs /backups:uid=1000,gid=1000 --tmpfs /music:uid=1000,gid=1000 \
    -e ND_EXTAUTH_TRUSTEDSOURCES="$subnet" "$navidrome_image" >/dev/null
docker run -d --name "$id-static" --network "$id" -p 127.0.0.1::80 --read-only \
    --tmpfs /var/cache/nginx --tmpfs /run "$static_image" >/dev/null
app="http://$(docker port "$id-app" 4533/tcp)"
static="http://$(docker port "$id-static" 80/tcp)"
wait_for "$app/ping"
wait_for "$static/app/favicon-32x32.png"

# The container's own wget is the production healthcheck.
docker exec "$id-app" wget -q -O /dev/null http://127.0.0.1:4533/ping || fail 'healthcheck command failed'

type=$(curl -fs -o /dev/null -w '%{content_type}' "$static/static/images_/uye_bg.webp") || fail 'no login background'
[ "$type" = image/webp ] || fail "login background is $type, not image/webp"

# Config options that are outdated or misspelled are only reported in the log.
if docker logs "$id-app" 2>&1 | grep -iE 'deprecated|not available anymore|not recognized'; then
    fail 'navidrome.toml has outdated options'
fi

metrics=$(curl -s "$app/metrics")
[[ "$metrics" != *go_goroutines* ]] || fail '/metrics is public'

curl -fs -o /dev/null -H 'Content-Type: application/json' \
    -d '{"username":"admin","password":"smoke-password"}' "$app/auth/createAdmin" || fail 'could not create the admin'

# Editing transcoding commands means running commands in the container.
token=$(curl -fs -H 'Content-Type: application/json' -d '{"username":"admin","password":"smoke-password"}' \
    "$app/auth/login" | jq -er .token) || fail 'could not log in'
status=$(curl -s -o /dev/null -w '%{http_code}' -X POST -H "X-ND-Authorization: Bearer $token" \
    -H 'Content-Type: application/json' -d '{"name":"x","targetFormat":"mp3","command":"true"}' "$app/api/transcoding")
[[ "$status" = 4* ]] || fail "an admin can add transcoding commands (HTTP $status)"

# A client header must never log anyone in.
for header in Remote-User X-Forwarded-User; do
    body=$(curl -s -H "$header: admin" "$app/rest/ping.view?v=1.16.1&c=smoke&f=json")
    [[ "$body" == *'"status":"failed"'* ]] || fail "$header logs a client in"
    status=$(curl -s -o /dev/null -w '%{http_code}' -H "$header: admin" "$app/api/user")
    [ "$status" = 401 ] || fail "$header opens the API (HTTP $status)"
done

# The login limit counts per client, so one attacker cannot lock everyone out.
login() {
    curl -s -o /dev/null -w '%{http_code}' -H "X-Real-IP: $1" -H "X-Forwarded-For: $1" \
        -H 'Content-Type: application/json' -d "{\"username\":\"admin\",\"password\":\"$2\"}" "$app/auth/login"
}
for _ in $(seq 6); do last=$(login 198.51.100.7 wrong); done
[ "$last" = 429 ] || fail "the login limit did not trigger (HTTP $last)"
status=$(login 198.51.100.8 smoke-password)
[ "$status" = 200 ] || fail "another client is locked out too (HTTP $status)"

echo 'smoke: OK'
