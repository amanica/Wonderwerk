#!/usr/bin/env bash
# Adds Wonderwerk to this user's menu, to play this checkout with bin/play.sh.
set -euo pipefail

cd "$(dirname "$0")/.."
exec packaging/add-to-menu.sh bin/play.sh
