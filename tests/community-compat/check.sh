#!/bin/sh
# Build an independent Nelua application through C object generation.
set -eu

if [ "$#" -ne 2 ]; then
  echo "Usage: $0 /absolute/path/to/baseline/nelua /absolute/path/to/candidate/nelua" >&2
  exit 2
fi

baseline=$1
candidate=$2
cc=${CC:-cc}
project_url=https://github.com/LucasTavaresA/nelua-cellular-automata.git
project_rev=498cfcb8112c91df018b13a6329d45393ec0d0e0
raylib_rev=c1ab645ca298a2801097931d1079b10ff7eb9df8
stage=$(mktemp -d "${TMPDIR:-/tmp}/nelua-community-compat.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT

git init -q "$stage/project"
git -C "$stage/project" fetch --quiet --depth=1 "$project_url" "$project_rev"
git -C "$stage/project" checkout --quiet --detach FETCH_HEAD
# The pinned project uses an SSH URL for its public binding submodule.
git -C "$stage/project" -c 'url.https://github.com/.insteadOf=git@github.com:' submodule update --init --depth=1

mkdir "$stage/include"
for header in raylib.h raymath.h; do
  curl --fail --silent --show-error --location --retry 2 \
    "https://raw.githubusercontent.com/raysan5/raylib/$raylib_rev/src/$header" \
    -o "$stage/include/$header"
done

check_compiler() {
  label=$1
  nelua=$2
  echo "Compiling cellular automata $project_rev with $label"
  "$nelua" --version
  "$nelua" --cc "$cc" --cache-dir "$stage/$label-cache" -c -o "$stage/$label.c" src/main.nelua
  "$cc" -std=gnu11 -I "$stage/include" -c "$stage/$label.c" -o "$stage/$label.o"
  test -s "$stage/$label.o"
}

cd "$stage/project"
check_compiler baseline "$baseline"
check_compiler candidate "$candidate"
