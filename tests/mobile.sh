#!/usr/bin/env bash
set -eu
sed -e '/^-- INSERT MOTION/r src/shared/Motion.luau' \
    -e '/^-- INSERT SPACE/r src/shared/Space.luau' \
    -e '/^-- INSERT CONTROLS/r src/client/Controls.luau' \
    -e '/^-- INSERT VIEW/r src/client/View.luau' \
    -e '/^-- INSERT POSES/r src/client/Poses.luau' \
    -e '/^-- INSERT CLIENT/r src/client/Movement.client.luau' \
    tests/mobile.luau
