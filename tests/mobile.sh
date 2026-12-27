#!/usr/bin/env bash
set -eu
sed -e '/^-- INSERT MOTION/r src/shared/Motion.luau' \
    -e '/^-- INSERT SPACE/r src/shared/Space.luau' \
    -e '/^-- INSERT CONTROLS/r src/client/Controls.luau' \
    -e '/^-- INSERT VIEW/r src/client/View.luau' \
    -e '/^-- INSERT RIG/r src/client/Rig.luau' \
    -e '/^-- INSERT SURVIVOR/r src/client/Clips/Survivor.luau' \
    -e '/^-- INSERT HUNTER/r src/client/Clips/Hunter.luau' \
    -e '/^-- INSERT AIR/r src/client/Clips/Air.luau' \
    -e '/^-- INSERT CONSOLE/r src/client/Clips/Console.luau' \
    -e '/^-- INSERT POSES/r src/client/Poses.luau' \
    -e '/^-- INSERT CLIENT/r src/client/Movement.client.luau' \
    -e '/^-- HACKING RULES/r src/shared/Hacking.luau' \
    -e '/^-- TERMINAL HUD/r src/client/TerminalUI.luau' \
    tests/mobile.luau
