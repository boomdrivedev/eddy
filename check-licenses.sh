#!/bin/sh
# root:licenses: the license that each package.json of the tree states,
# and each dependency tree of eddy's build
# (a-tools-dependencies-leave-its-license-free;
# each-tool-is-licensed-mit-or-apache-2-0;
# eddys-license-check-fails-each-dependency-tree-it-does-not-read).
#
# It reads the files that git tracks under the current folder. Each
# package.json states MIT OR Apache-2.0. Each manifest or lockfile of
# Cargo or of npm's family outside site/ fails: the check reads the
# license of no dependency of such a tree, so a crate or a package of
# eddy's build fails the gate until a read of its license replaces this
# refusal. The site's packages, which site/bun.lock resolves, build its
# pages, and no binary of eddy's holds them, so the check reads none of
# them.
#
# It prints each failure as one line, check-licenses: <file>: <what>,
# and exits non-zero where any fails; otherwise it says what it read.
set -eu

own='MIT OR Apache-2.0'

# The manifests and lockfiles of Cargo and of npm's family, the two the
# family builds with, as git pathspecs: `**/` matches the root too.
set -- Cargo.toml Cargo.lock package.json package-lock.json \
  npm-shrinkwrap.json bun.lock bun.lockb pnpm-lock.yaml yarn.lock
for name; do
  shift
  set -- "$@" ":(glob)**/$name"
done

# One path to a line: no path of the tree holds a line break.
tracked=$(git ls-files -- "$@")

status=0
manifests=0
fail() {
  echo "check-licenses: $1: $2" >&2
  status=1
}

while IFS= read -r file; do
  [ -n "$file" ] || continue
  case $file in
  package.json | */package.json)
    manifests=$((manifests + 1))
    if ! license=$(jq -c '.license' "$file" 2>/dev/null); then
      fail "$file" "jq cannot read it as JSON"
    elif [ "$license" != "\"$own\"" ]; then
      fail "$file" "states the license $license, where eddy's, $own, is due"
    fi
    ;;
  esac
  case $file in
  site/*) ;;
  *) fail "$file" "a dependency tree of eddy's build, and root:licenses reads the license of none of its dependencies" ;;
  esac
done <<EOF
$tracked
EOF

if [ "$status" -eq 0 ]; then
  echo "check-licenses: eddy's build resolves no dependency; $manifests package.json state $own; the site's packages build its pages, and no binary holds them"
fi
exit "$status"
