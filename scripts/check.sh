#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
export PYTHONDONTWRITEBYTECODE=1

# actionlint 1.7.12 predates the ubuntu-26.04 runner.
SHELLCHECK_OPTS='--severity=warning' actionlint -ignore '^label "ubuntu-26\.04" is unknown\.'

for script in ./*.sh scripts/*.sh tests/*.sh; do
    bash -n "$script"
done
bash tests/bump-version.test.sh
bash tests/verified-images.test.sh
node --test tests/i18n.test.mjs
