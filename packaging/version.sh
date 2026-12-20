#!/usr/bin/env bash
# Prints which version a checkout is: the last commit and its time, and whether files differ from it.
# Prints nothing outside a git checkout.
cd "${1:-.}" || exit 0
git rev-parse --git-dir > /dev/null 2>&1 || exit 0
version=$(git log -1 --format='%h %cd' --date=format:'%Y-%m-%d %H:%M' 2> /dev/null) || exit 0
git diff --quiet HEAD 2> /dev/null || version="$version + changes"
echo "$version"
