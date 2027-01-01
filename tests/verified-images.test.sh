#!/usr/bin/env bash
# Exercise the release boundary locally. No Docker daemon or registry is used.
set -euo pipefail
export RUNNER_TEMP
RUNNER_TEMP=$(mktemp -d)
trap 'rm -rf "$RUNNER_TEMP"' EXIT
export GITHUB_STEP_SUMMARY="$RUNNER_TEMP/summary" GITHUB_RUN_ID=123 GITHUB_RUN_ATTEMPT=1
export IMAGE=example.invalid/test TAG=stable
export TRACE="$RUNNER_TEMP/trace"
export AMD ARM
AMD=$(printf 'sha256:%064d' 1)
ARM=$(printf 'sha256:%064d' 2)

docker() {
    echo "$*" >> "$TRACE"
    case "$1 $2" in
        'image inspect')
            case "$5" in
                *:smoke-amd64) echo "$AMD" ;;
                *:smoke-arm64) echo "$ARM" ;;
                "$AMD") echo amd64 ;;
                "$ARM") echo arm64 ;;
                *) return 1 ;;
            esac ;;
        'image tag') ;;
        'image push')
            if [[ "$3" == *amd64 ]]; then echo "tag: digest: $AMD size: 10"
            else echo "tag: digest: $ARM size: 20"; fi ;;
        'buildx imagetools') ;;
        *) return 1 ;;
    esac
}
trivy() {
    echo "$*" >> "$TRACE"
    [[ "${BLOCK:-}" != "${!#}" ]]
}
export -f docker trivy
script=scripts/verified-images.sh
if BLOCK="$ARM" bash "$script" scan; then exit 1; fi
if VALID_UNTIL=0 bash "$script" publish; then exit 1; fi
bash "$script" scan
if VALID_UNTIL=0 bash "$script" publish; then exit 1; fi
if grep -q '^image push' "$TRACE"; then exit 1; fi
VALID_UNTIL=$(($(date +%s) + 60)) bash "$script" publish
grep -Fx "image tag $AMD $IMAGE:verified-123-1-amd64" "$TRACE"
grep -Fx "image tag $ARM $IMAGE:verified-123-1-arm64" "$TRACE"
grep -Fx "buildx imagetools create --tag $IMAGE:$TAG $IMAGE@$AMD $IMAGE@$ARM" "$TRACE"

# Workflow inputs must never become part of the shell source.
workflow=.github/workflows/publish-image.yml
if grep -F '${{ inputs.' "$workflow" | grep -vE '^ +([A-Z_]+|ref): \$\{\{ inputs\.[a-z]+ \}\}$'; then
    echo "Unexpected image input interpolation" >&2
    exit 1
fi
version_step=$(sed -n '/^        id: ver$/,/^$/p' "$workflow" | sed '1,/^        run: |$/d')
export GITHUB_OUTPUT="$RUNNER_TEMP/outputs"
INPUT_VERSION= bash -euo pipefail -c "$version_step"
grep -Fx "version=$(tr -d '[:space:]' < VERSION)" "$GITHUB_OUTPUT"
INPUT_VERSION=1.2.3 bash -euo pipefail -c "$version_step"
grep -Fx 'version=1.2.3' "$GITHUB_OUTPUT"
for invalid in $'two\nlines' $'two\rlines'; do
    if INPUT_VERSION="$invalid" bash -euo pipefail -c "$version_step"; then exit 1; fi
done
test "$(wc -l < "$GITHUB_OUTPUT")" -eq 2
