#!/bin/sh
# The cases of root:licenses, which root:licenses-cases runs: each writes
# the files of its tree into a scratch git repository of its own, tracks
# them with git add, runs check-licenses.sh there as the gate runs it,
# and reads its exit and its words (dependency-licenses). It needs no
# network. It prints each failure as one line, check-licenses-cases:
# <case>: <what>, exits non-zero where any case fails, and says every
# case holds otherwise.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d "${SLUICE_TMP:-${TMPDIR:-/tmp}}/check-licenses.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
cases=0
failed=0
own='MIT OR Apache-2.0'

# A scratch git repository of its own for the case `$1`: $dir.
fresh() {
  named=$1
  cases=$((cases + 1))
  dir=$scratch/$cases
  mkdir -p "$dir"
  git -C "$dir" init -q
}

# A package.json at `$1` in $dir whose license field is `$2`, JSON:
# `"MIT"`, or `null` for none.
manifest() {
  mkdir -p "$dir/$(dirname "$1")"
  printf '{"name": "pkg", "license": %s, "dependencies": {"dep": "1.0.0"}}\n' "$2" >"$dir/$1"
}

# A file at each path `$@` in $dir, which no case reads for its content.
file() {
  for path; do
    mkdir -p "$dir/$(dirname "$path")"
    echo "# $path" >"$dir/$path"
  done
}

# git tracks each file in $dir.
track() {
  git -C "$dir" add -A
}

# check-licenses.sh's exit and its words, in $dir.
run() {
  status=0
  out=$(cd "$dir" && sh "$here/check-licenses.sh" 2>&1 </dev/null) || status=$?
}

# A failure of the case, saying `$1`, where the test after it fails.
expect() {
  what=$1
  shift
  if ! "$@"; then
    echo "check-licenses-cases: $named: $what"
    printf '%s\n' "$out" | sed 's/^/  /'
    failed=1
  fi
}

# `$1` holds `$2`.
says() {
  case $1 in *"$2"*) ;; *) return 1 ;; esac
}

passes() {
  expect "check-licenses refused it" [ "$status" -eq 0 ]
}

fails() {
  expect "check-licenses passed it" [ "$status" -ne 0 ]
}

# check-licenses names each file `$@`.
names() {
  for path; do
    expect "check-licenses did not name $path" says "$out" "check-licenses: $path:"
  done
}

fresh "the site's package.json under eddy's license"
manifest site/package.json "\"$own\""
file site/bun.lock
track
run
passes
expect "check-licenses did not say the build resolves no dependency" \
  says "$out" "eddy's build resolves no dependency"

fresh "a tree with no package file"
file README.md
track
run
passes

fresh "a package.json under MIT alone"
manifest site/package.json '"MIT"'
file site/bun.lock
track
run
fails
names site/package.json
expect "check-licenses did not name the license that is due" says "$out" "$own"

fresh "a package.json under no license"
manifest site/package.json null
track
run
fails
names site/package.json

fresh "a package.json under a license that is not a string"
manifest site/package.json "{\"type\": \"$own\"}"
track
run
fails
names site/package.json

fresh "a package.json jq cannot read"
file site/package.json
track
run
fails
names site/package.json

fresh "a Cargo workspace"
manifest site/package.json "\"$own\""
file Cargo.toml Cargo.lock
track
run
fails
names Cargo.toml Cargo.lock

fresh "a package outside the site"
manifest site/package.json "\"$own\""
manifest plugin/package.json "\"$own\""
file plugin/bun.lock
track
run
fails
names plugin/package.json plugin/bun.lock

# Each manifest and lockfile name, one case for each, at the root and in
# a folder outside the site.
for name in Cargo.toml Cargo.lock package-lock.json npm-shrinkwrap.json \
  bun.lock bun.lockb pnpm-lock.yaml yarn.lock; do
  fresh "a $name outside the site"
  file "$name" "crates/a/$name"
  track
  run
  fails
  names "$name" "crates/a/$name"

  fresh "a $name in the site"
  file "site/$name" "site/docs/$name"
  track
  run
  passes
done

fresh "a manifest git does not track"
manifest site/package.json "\"$own\""
track
file Cargo.toml
run
passes

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "check-licenses-cases: all $cases cases hold"
