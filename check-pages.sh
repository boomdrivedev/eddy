#!/bin/sh
# root:pages: .github/workflows/pages.yml and the site's tasks hold the
# spec site-pages. The workflow installs no Nix; no job of it and no task
# of site/moon.yml runs Vale (no-task-reads-markdown); its job build takes
# the bun that devenv.nix asserts (tools-at-their-pinned-versions) and runs
# site:build's command, which is `bun run --bun build`
# (a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools). One
# function holds each requirement: it reads a workflow, a devenv.nix and a
# site/moon.yml, the workflow line by line as yamlfmt lays it out, and
# prints one line for each break.
#
# Its cases run each function on the tree's three files, which must print
# nothing, then on copies in a scratch folder, each breaking a file as one
# scenario of the spec says, which must print the line the scenario names.
# check-licenses-cases.sh is its pattern. It needs no network. It prints
# each failure as one line, check-pages: <case>: <what>, exits non-zero
# where any case fails, and says every case holds otherwise.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
cd "$here"
scratch=$(mktemp -d "${SLUICE_TMP:-${TMPDIR:-/tmp}}/check-pages.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
cases=0
failed=0
tab=$(printf '\t')

# The lines of the workflow `$1` that are not comments, each as its number,
# a tab and the line.
code() {
  awk '!/^[[:space:]]*#/ && !/^[[:space:]]*$/ { print NR "\t" $0 }' "$1"
}

# The steps of the job `$2` of the workflow `$1`, one line each: its line
# number, then each key it sets as a tab and `key=value`, the keys of its
# `with` and `env` among them, then a tab. A value of more than one line
# is `|`.
steps() {
  awk -v job="$2" '
    function flush() {
      if (start) print start out "\t"
      start = 0
      out = ""
    }
    function indent(s) {
      match(s, /^ */)
      return RLENGTH
    }
    function unquote(v) {
      if (length(v) >= 2 && substr(v, 1, 1) == substr(v, length(v), 1) && substr(v, 1, 1) ~ /["\047]/)
        return substr(v, 2, length(v) - 2)
      return v
    }
    BEGIN { block = -1 }
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
    {
      n = indent($0)
      if (block >= 0 && n > block) next
      block = -1
      if (n == 0) { flush(); injobs = ($0 ~ /^jobs:/); in_job = 0; insteps = 0; next }
      if (!injobs) next
      if (n == 2) { flush(); in_job = ($0 == "  " job ":"); insteps = 0; next }
      if (!in_job) next
      if (n == 4) { flush(); insteps = ($0 ~ /^    steps:/); next }
      if (!insteps) next
      line = substr($0, n + 1)
      if (line ~ /^- /) { flush(); start = NR; line = substr(line, 3); n += 2 }
      if (!start) next
      key = line
      sub(/:.*/, "", key)
      value = ""
      if (line ~ /: /) { value = line; sub(/^[^:]*: */, "", value) }
      sub(/ +#.*/, "", value)
      if (value ~ /^[|>]/) { value = "|"; block = n }
      out = out "\t" key "=" unquote(value)
    }
    END { flush() }
  ' "$1"
}

# The line of the first step of the steps `$1` that sets each `key=value`
# after it; nothing where none does. A `key=value*` sets a value that
# starts with `value`.
step() {
  _of=$1
  shift
  printf '%s\n' "$_of" | while IFS= read -r _step; do
    _all=1
    for _want; do
      case $_want in
      *'*') _pattern="$tab${_want%?}" ;;
      *) _pattern="$tab$_want$tab" ;;
      esac
      case $_step in *"$_pattern"*) ;; *) _all=0 ;; esac
    done
    if [ "$_all" -eq 1 ]; then
      printf '%s\n' "${_step%%"$tab"*}"
      break
    fi
  done
}

# The value of the first `key=` that the steps `$1` set for the key `$2`.
field() {
  printf '%s\n' "$1" | tr '\t' '\n' | sed -n "s/^$2=//p" | sed -n 1p
}

# The command that the site/moon.yml `$1` gives its task `$2`.
command_of() {
  awk -v task="$2" '
    function unquote(v) {
      if (length(v) >= 2 && substr(v, 1, 1) == substr(v, length(v), 1) && substr(v, 1, 1) ~ /["\047]/)
        return substr(v, 2, length(v) - 2)
      return v
    }
    /^[[:space:]]*#/ { next }
    /^[^ ]/ { intasks = ($0 ~ /^tasks:/); in_task = 0; next }
    intasks && /^  [^ ]/ { in_task = ($0 == "  " task ":"); next }
    in_task && /^    command:/ {
      value = $0
      sub(/^    command:[[:space:]]*/, "", value)
      print unquote(value)
      exit
    }
  ' "$1"
}

# Each task of the site/moon.yml `$1` with a command, one line each: its
# name, a tab and its command.
commands() {
  awk '
    function unquote(v) {
      if (length(v) >= 2 && substr(v, 1, 1) == substr(v, length(v), 1) && substr(v, 1, 1) ~ /["\047]/)
        return substr(v, 2, length(v) - 2)
      return v
    }
    /^[[:space:]]*#/ { next }
    /^[^ ]/ { intasks = ($0 ~ /^tasks:/); task = ""; next }
    intasks && /^  [^ ]/ { task = $0; sub(/^  /, "", task); sub(/:.*/, "", task); next }
    task != "" && /^    command:/ {
      value = $0
      sub(/^    command:[[:space:]]*/, "", value)
      print task "\t" unquote(value)
    }
  ' "$1"
}

# The version devenv.nix `$1` asserts of nixpkgs' bun.
bun_version() {
  sed -n 's/^[[:space:]]*assert pkgs\.bun\.version == "\([^"]*\)";[[:space:]]*$/\1/p' "$1" | sed -n 1p
}

# The pages workflow installs no Nix: no line of the workflow `$1` that is
# not a comment holds nix, cachix or devenv, in any case.
installs_no_nix() {
  code "$1" | awk -F '\t' '
    {
      line = $0
      sub(/^[^\t]*\t/, "", line)
      lower = tolower(line)
      words = ""
      if (index(lower, "nix")) words = words ", nix"
      if (index(lower, "cachix")) words = words ", cachix"
      if (index(lower, "devenv")) words = words ", devenv"
      if (words != "") {
        sub(/^[[:space:]]*/, "", line)
        print "the workflow'\''s line " $1 " holds " substr(words, 3) ": " line
      }
    }
  '
}

# No job of the workflow `$1` and no task of the site/moon.yml `$3` runs
# Vale: no line of the workflow that is not a comment holds vale, in any
# case, or styles/, and no task's command holds vale.
runs_no_vale() {
  code "$1" | awk -F '\t' '
    {
      line = $0
      sub(/^[^\t]*\t/, "", line)
      words = ""
      if (index(tolower(line), "vale")) words = words ", vale"
      if (index(line, "styles/")) words = words ", styles/"
      if (words != "") {
        sub(/^[[:space:]]*/, "", line)
        print "the workflow'\''s line " $1 " holds " substr(words, 3) ": " line
      }
    }
  '
  commands "$3" | awk -F '\t' 'index(tolower($2), "vale") { print "the task " $1 " runs Vale: " $2 }'
}

# The job build gets bun by a step oven-sh/setup-bun@v2 whose bun-version
# is the version devenv.nix `$2` asserts of nixpkgs' bun.
takes_devenvs_bun() {
  _steps=$(steps "$1" build)
  _pinned=$(bun_version "$2")
  if [ -z "$_pinned" ]; then
    echo "bun-version: devenv.nix asserts no version of pkgs.bun"
  fi
  _line=$(step "$_steps" uses=oven-sh/setup-bun@v2)
  if [ -z "$_line" ]; then
    echo "oven-sh/setup-bun@v2: the job build has no step that uses it"
  elif [ -n "$_pinned" ] && [ -z "$(step "$_steps" uses=oven-sh/setup-bun@v2 "bun-version=$_pinned")" ]; then
    _named=$(field "$(printf '%s\n' "$_steps" | grep "^$_line$tab")" bun-version)
    echo "bun-version: the job build's step oven-sh/setup-bun@v2 names ${_named:-none}, devenv.nix asserts $_pinned"
  fi
}

# The job build installs with bun install --frozen-lockfile, then runs the
# command that the site/moon.yml `$3` gives its task build, which is
# `bun run --bun build`, each with working-directory site, then uploads
# site/dist.
builds_as_site_build() {
  _steps=$(steps "$1" build)
  _command=$(command_of "$3" build)
  if [ "$_command" != 'bun run --bun build' ]; then
    echo "the task build runs ${_command:-nothing}, not bun run --bun build: without --bun, its scripts run under the Node.js on PATH"
  fi
  _install=$(step "$_steps" 'run=bun install --frozen-lockfile' working-directory=site)
  _build=
  if [ -n "$_command" ]; then
    _build=$(step "$_steps" "run=$_command" working-directory=site)
  fi
  _upload=$(step "$_steps" 'uses=actions/upload-pages-artifact@*' path=site/dist)
  if [ -z "$_install" ]; then
    echo "the job build has no step that runs bun install --frozen-lockfile with working-directory site"
  fi
  if [ -z "$_build" ]; then
    echo "the job build has no step that runs the task build's command, ${_command:-none}, with working-directory site"
  fi
  if [ -z "$_upload" ]; then
    echo "the job build has no step that uploads site/dist with actions/upload-pages-artifact"
  fi
  if [ -n "$_install" ] && [ -n "$_build" ] && [ "$_install" -gt "$_build" ]; then
    echo "the job build runs the task build's command at line $_build, before bun install --frozen-lockfile at line $_install"
  fi
  if [ -n "$_build" ] && [ -n "$_upload" ] && [ "$_build" -gt "$_upload" ]; then
    echo "the job build uploads site/dist at line $_upload, before the task build's command at line $_build"
  fi
}

requirements='installs_no_nix runs_no_vale takes_devenvs_bun builds_as_site_build'
workflow=.github/workflows/pages.yml
devenv=devenv.nix
moon=site/moon.yml

# Each requirement on the tree's files prints nothing.
for requirement in $requirements; do
  cases=$((cases + 1))
  out=$("$requirement" "$workflow" "$devenv" "$moon")
  if [ -n "$out" ]; then
    printf '%s\n' "$out" | sed "s/^/check-pages: the tree's files, $requirement: /"
    failed=1
  fi
done

# A copy of the tree's file `$2` for the case `$1`, in a folder of its
# own: $copy.
fresh() {
  named=$1
  cases=$((cases + 1))
  mkdir -p "$scratch/$cases"
  copy=$scratch/$cases/$(basename "$2")
  cp "$2" "$copy"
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

# The requirement `$1` on the copy, in place of the tree's file `$2`, prints
# a line holding each of the words after them.
breaks() {
  requirement=$1
  file=$2
  shift 2
  if cmp -s "$copy" "$file"; then
    echo "check-pages: $named: the copy is the tree's $file"
    failed=1
    return
  fi
  case $file in
  "$workflow") out=$("$requirement" "$copy" "$devenv" "$moon") ;;
  "$devenv") out=$("$requirement" "$workflow" "$copy" "$moon") ;;
  *) out=$("$requirement" "$workflow" "$devenv" "$copy") ;;
  esac
  for word; do
    case $out in
    *"$word"*) ;;
    *)
      echo "check-pages: $named: $requirement printed no line holding $word"
      printf '%s\n' "$out" | sed 's/^/  /'
      failed=1
      ;;
    esac
  done
}

checkout='      - uses: actions/checkout@v5'

fresh "a step that installs Nix" "$workflow"
add_after "$checkout" '      - uses: cachix/install-nix-action@v31'
breaks installs_no_nix "$workflow" 'holds nix, cachix: - uses: cachix/install-nix-action@v31'

fresh "a step that takes devenv's cache" "$workflow"
add_after "$checkout" '      - uses: cachix/cachix-action@v16'
breaks installs_no_nix "$workflow" 'holds cachix: - uses: cachix/cachix-action@v16'

fresh "a step that enters a devenv shell" "$workflow"
add_after "$checkout" '      - run: devenv shell -- prose'
breaks installs_no_nix "$workflow" 'holds devenv: - run: devenv shell -- prose'

fresh "a job prose that runs Vale" "$workflow"
add_after 'jobs:' '  prose:\n    runs-on: ubuntu-latest\n    steps:\n      - run: vale src/content/docs\n        working-directory: site'
breaks runs_no_vale "$workflow" 'holds vale: - run: vale src/content/docs'

fresh "paths that name .vale.ini" "$workflow"
add_after '      - site/**' '      - .vale.ini'
breaks runs_no_vale "$workflow" 'holds vale: - .vale.ini'

fresh "paths that name styles/" "$workflow"
add_after '      - site/**' '      - styles/**'
breaks runs_no_vale "$workflow" 'holds styles/: - styles/**'

fresh "a task prose that runs Vale" "$moon"
add_after 'tasks:' "  prose:\n    command: 'vale src/content/docs'"
breaks runs_no_vale "$moon" 'the task prose runs Vale: vale src/content/docs'

fresh "a bun-version that devenv.nix does not assert" "$workflow"
swap "          bun-version: $(bun_version "$devenv")" '          bun-version: 0.0.1'
breaks takes_devenvs_bun "$workflow" \
  "bun-version: the job build's step oven-sh/setup-bun@v2 names 0.0.1, devenv.nix asserts $(bun_version "$devenv")"

fresh "no step of oven-sh/setup-bun@v2" "$workflow"
drop '      - uses: oven-sh/setup-bun@v2'
breaks takes_devenvs_bun "$workflow" 'oven-sh/setup-bun@v2: the job build has no step that uses it'

fresh "a build step that runs bun run build" "$workflow"
swap '      - run: bun run --bun build' '      - run: bun run build'
breaks builds_as_site_build "$workflow" \
  "the job build has no step that runs the task build's command, bun run --bun build"

fresh "an install step with no --frozen-lockfile" "$workflow"
swap '      - run: bun install --frozen-lockfile' '      - run: bun install'
breaks builds_as_site_build "$workflow" \
  'the job build has no step that runs bun install --frozen-lockfile'

fresh "a task build that runs bun run build" "$moon"
swap "    command: 'bun run --bun build'" "    command: 'bun run build'"
breaks builds_as_site_build "$moon" \
  'the task build runs bun run build, not bun run --bun build'

if [ "$failed" -ne 0 ]; then
  exit 1
fi
echo "check-pages: all $cases cases hold"
