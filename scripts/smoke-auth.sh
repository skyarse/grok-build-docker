#!/usr/bin/env bash
set -euo pipefail
name="auth-$$"
export PASSWORD
PASSWORD=$(openssl rand -hex 16)
docker run -d --name "$name" -p 127.0.0.1:17682:7681 -e USER=smoke -e PASSWORD "$1" >/dev/null
trap 'docker rm -f "$name" >/dev/null' EXIT
url=http://127.0.0.1:17682
for _ in {1..30}; do
    if [[ $(curl -s -o /dev/null -w '%{http_code}' "$url/") == 401 ]]; then
        curl -fsS -o /dev/null --user "smoke:$PASSWORD" "$url/"
        probe=$(docker inspect --format '{{index .Config.Healthcheck.Test 1}}' "$name")
        docker exec "$name" sh -ec "$probe"
        exit 0
    fi
    sleep 1
done
docker logs "$name" >&2
exit 1
