#!/usr/bin/env bash
set -eu
sed -e '/^-- RULES/r src/shared/Hacking.luau' \
    -e '/^-- SERVER/r src/server/Terminals.luau' tests/terminals.luau
