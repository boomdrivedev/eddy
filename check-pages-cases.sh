#!/bin/sh
# The cases of root:pages, which root:pages-cases runs: each copies the
# tree's .github/workflows/pages.yml, devenv.nix and site/moon.yml into a
# scratch folder of its own, breaks one as a scenario of the spec
# site-pages says, runs check-pages.sh on the copies, and reads its exit
# and its words. The first runs check-pages.sh on the tree's files, as the
# gate runs it. check-licenses-cases.sh is its pattern. It needs no
# network. It prints each failure as one line, check-pages-cases: <case>:
# <what>, exits non-zero where any case fails, and says every case holds
# otherwise.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d "${SLUICE_TMP:-${TMPDIR:-/tmp}}/check-pages.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
failed=0
workflow=$here/.github/workflows/pages.yml
devenv=$here/devenv.nix
moon=$here/site/moon.yml

# The tree's three files, copied into a folder of the case `$1`'s own, and
# $copy, the copy of the tree's file `$2`, which the case breaks.
fresh() {
  named=$1
  cases=$((cases + 1))
  dir=$scratch/$cases
  mkdir -p "$dir"
  cp "$workflow" "$dir/pages.yml"
  cp "$devenv" "$dir/devenv.nix"
  cp "$moon" "$dir/moon.yml"
  case $2 in
  "$workflow") copy=$dir/pages.yml ;;
  "$devenv") copy=$dir/devenv.nix ;;
  *) copy=$dir/moon.yml ;;
  esac
  original=$2
}

# The copy with the lines `$2`, each ended by \n but the last, after the
# first line that is `$1`.
add_after() {
  awk -v at="$1" -v add="$2" '{ print } !done && $0 == at { print add; done = 1 }' "$copy" >"$copy.new"
  mv "$copy.new" "$copy"
}

# The copy with each line that is `$1` as `$2`.
swap() {
  awk -v from="$1" -v to="$2" '{ print ($0 == from ? to : $0) }' "$copy" >"$copy.new"
  mv "$copy.new" "$copy"
}

# The copy without the step that starts at the line `$1` and the lines
# under it.
drop() {
  awk -v at="$1" '
    function indent(s) {
      match(s, /^ */)
      return RLENGTH
    }
    dropping && (indent($0) > depth || $0 ~ /^[[:space:]]*$/) { next }
    { dropping = 0 }
    $0 == at { dropping = 1; depth = indent($0); next }
    { print }
  ' "$copy" >"$copy.new"
  mv "$copy.new" "$copy"
}

# check-pages.sh's exit and its words, run on the files `$@`, or on the
# tree's where none is given, as the gate runs it.
run() {
  status=0
  out=$(sh "$here/check-pages.sh" "$@" 2>&1 </dev/null) || status=$?
}

# A failure of the case, saying `$1`, where the test after it fails.
expect() {
  what=$1
  shift
  if ! "$@"; then
    echo "check-pages-cases: $named: $what"
    printf '%s\n' "$out" | sed 's/^/  /'
    failed=1
  fi
}

# `$1` holds `$2`.
says() {
  case $1 in *"$2"*) ;; *) return 1 ;; esac
}

# check-pages.sh, run on the case's copies, fails with a line holding each
# of the words `$@`.
breaks() {
  if cmp -s "$copy" "$original"; then
    echo "check-pages-cases: $named: the copy is the tree's $original"
    failed=1
    return
  fi
  run "$dir/pages.yml" "$dir/devenv.nix" "$dir/moon.yml"
  expect "check-pages passed it" [ "$status" -ne 0 ]
  for word; do
    expect "check-pages printed no line holding $word" says "$out" "$word"
  done
}

named="the tree's files"
cases=1
run
expect "check-pages refused them" [ "$status" -eq 0 ]
expect "check-pages did not say they hold" says "$out" "check-pages: the Pages workflow and the site's tasks hold site-pages"

checkout='      - uses: actions/checkout@v5'

fresh "a step that installs Nix" "$workflow"
add_after "$checkout" '      - uses: cachix/install-nix-action@v31'
breaks 'holds nix, cachix: - uses: cachix/install-nix-action@v31'

fresh "a step that takes devenv's cache" "$workflow"
add_after "$checkout" '      - uses: cachix/cachix-action@v16'
breaks 'holds cachix: - uses: cachix/cachix-action@v16'

fresh "a step that enters a devenv shell" "$workflow"
add_after "$checkout" '      - run: devenv shell -- prose'
breaks 'holds devenv: - run: devenv shell -- prose'

fresh "a job prose that runs Vale" "$workflow"
add_after 'jobs:' '  prose:\n    runs-on: ubuntu-latest\n    steps:\n      - run: vale src/content/docs\n        working-directory: site'
breaks 'holds vale: - run: vale src/content/docs'

fresh "paths that name .vale.ini" "$workflow"
add_after '      - site/**' '      - .vale.ini'
breaks 'holds vale: - .vale.ini'

fresh "paths that name styles/" "$workflow"
add_after '      - site/**' '      - styles/**'
breaks 'holds styles/: - styles/**'

fresh "a task prose that runs Vale" "$moon"
add_after 'tasks:' "  prose:\n    command: 'vale src/content/docs'"
breaks 'the task prose runs Vale: vale src/content/docs'

fresh "a bun-version that devenv.nix does not assert" "$workflow"
swap "$(grep '^          bun-version: ' "$copy")" '          bun-version: 0.0.1'
breaks \
  "check-pages: bun-version: the job build's step oven-sh/setup-bun@v2 names 0.0.1, devenv.nix asserts"

fresh "no step of oven-sh/setup-bun@v2" "$workflow"
drop '      - uses: oven-sh/setup-bun@v2'
breaks 'oven-sh/setup-bun@v2: the job build has no step that uses it'

fresh "a build step that runs bun run build" "$workflow"
swap '      - run: bun run --bun build' '      - run: bun run build'
breaks \
  "the job build has no step that runs the task build's command, bun run --bun build"

fresh "an install step with no --frozen-lockfile" "$workflow"
swap '      - run: bun install --frozen-lockfile' '      - run: bun install'
breaks \
  'the job build has no step that runs bun install --frozen-lockfile'

fresh "a task build that runs bun run build" "$moon"
swap "    command: 'bun run --bun build'" "    command: 'bun run build'"
breaks \
  'the task build runs bun run build, not bun run --bun build'

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "check-pages-cases: all $cases cases hold"
