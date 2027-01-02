#!/usr/bin/env bash
# Keep the immutable local IDs across the database check and registry login.
set -euo pipefail

ids="$RUNNER_TEMP/scanned-images"
platforms=(amd64 arm64)

scan() {
    local arch id
    local ignore=()
    if [[ -f .trivyignore.yaml ]]; then ignore=(--ignorefile .trivyignore.yaml); fi
    : > "$ids"
    for arch in "${platforms[@]}"; do
        id=$(docker image inspect --format '{{.Id}}' "$IMAGE:smoke-$arch")
        [[ "$id" =~ ^sha256:[0-9a-f]{64}$ ]]
        test "$(docker image inspect --format '{{.Architecture}}' "$id")" = "$arch"
        trivy image --image-src docker --platform "linux/$arch" --scanners vuln,misconfig,secret \
            --format sarif --output "$RUNNER_TEMP/$arch.sarif" "$id"
        trivy image --image-src docker --platform "linux/$arch" --scanners vuln,misconfig \
            --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 "${ignore[@]}" "$id"
        trivy image --image-src docker --platform "linux/$arch" --scanners secret \
            --exit-code 1 "${ignore[@]}" "$id"
        echo "$id" >> "$ids"
        echo "Trivy passed for linux/$arch ($id)" >> "$GITHUB_STEP_SUMMARY"
    done
}

current() {
    [[ "${VALID_UNTIL:-}" =~ ^[0-9]+$ ]] && test "$(date +%s)" -lt "$VALID_UNTIL"
}

publish() {
    local i arch stage output digest
    local refs=()
    mapfile -t images < "$ids"
    test "${#images[@]}" = "${#platforms[@]}"
    for i in "${!platforms[@]}"; do
        current
        arch=${platforms[$i]}
        stage="$IMAGE:verified-$GITHUB_RUN_ID-$GITHUB_RUN_ATTEMPT-$arch"
        docker image tag "${images[$i]}" "$stage"
        output=$(docker image push "$stage")
        digest=$(awk '/digest: sha256:/ {print $3}' <<< "$output")
        [[ "$digest" =~ ^sha256:[0-9a-f]{64}$ ]]
        refs+=("$IMAGE@$digest")
    done
    current
    docker buildx imagetools create --tag "$IMAGE:$TAG" "${refs[@]}"
}

case "$1" in
    scan) scan ;;
    publish) publish ;;
    *) exit 2 ;;
esac
