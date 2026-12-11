#!/usr/bin/env bash
# Fast tests (no real service): each bad fixture must fail with the text on its "# expect:" line;
# each good fixture must plan to exactly its golden JSON, which must pass `tofu validate`.
# UPDATE=1 rewrites the golden files. The harness is bedrock's (bedrock-fixtures, in the dev shell).
# The bootstrap image is only evaluated to a derivation path, not built: a build takes minutes.
set -euo pipefail
cd "$(dirname "$0")/.."

bedrock-fixtures '(builtins.getFlake (toString ./.)).lib' tests/fixtures tests/golden

drv=$(nix eval --raw .#packages.x86_64-linux.bootstrap-image.drvPath)
[[ $drv == /nix/store/*.drv ]] || { echo "FAIL bootstrap-image: no drvPath: $drv"; exit 1; }
echo "ok   packages.bootstrap-image evaluates to $drv"
