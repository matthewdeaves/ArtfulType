#!/bin/sh
# Everything that must pass before a commit: host tests, cppcheck, the 68k build.
# Each part runs in a container without network, on a copy of this folder.
#   RETRO68_IMAGE  a Retro68 image with Apple's Universal Interfaces
#   TOOLS_IMAGE    an image with cc, make and cppcheck
# The program is left in app/build/ArtfulType.bin.
set -eu
cd "$(dirname "$0")"
retro=${RETRO68_IMAGE:-home-server/retro68:1}
tools=${TOOLS_IMAGE:-home-server/retro-ci:3-council}
mkdir -p app/build

run() {
    docker run --rm --init --network none --user "$(id -u):$(id -g)" -e HOME=/tmp \
        -v "$PWD:/src:ro" -v "$PWD/app/build:/out" --tmpfs "/w:exec,uid=$(id -u)" \
        --entrypoint sh "$1" -ec "cp -r /src /w/a; cd /w/a; rm -rf app/build; $2"
}

run "$tools" 'make -C tests check
    cppcheck --enable=warning,performance,portability --inline-suppr --quiet \
        --suppress=missingIncludeSystem --suppress=missingInclude \
        --suppress=normalCheckLevelMaxBranches \
        --error-exitcode=1 -I app app/*.c'
run "$retro" 'cmake -S app -B app/build -DCMAKE_TOOLCHAIN_FILE=/Retro68-build/toolchain/m68k-apple-macos/cmake/retro68.toolchain.cmake
    cmake --build app/build
    cp app/build/ArtfulType.bin /out/'
echo "check: all passed"
