#!/bin/sh
# root:pages: .github/workflows/pages.yml holds the spec site-pages. It
# installs no Nix; its job prose takes the Vale that devenv.nix pins and
# runs site:prose's command; its job build takes the bun that devenv.nix
# asserts and runs site:build's command, which is `bun run --bun build`
# (tools-at-their-pinned-versions). One function holds each requirement:
# it reads a workflow, a devenv.nix and a site/moon.yml, the workflow line
# by line as yamlfmt lays it out, and prints one line for each break.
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

# The lines of the job `$2` of the workflow `$1` that are not comments, as
# `code` gives them.
job() {
  awk -v job="$2" '
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { next }
    /^[^ ]/ { injobs = ($0 ~ /^jobs:/); in_job = 0; next }
    injobs && /^  [^ ]/ { in_job = ($0 == "  " job ":"); next }
    in_job { print NR "\t" $0 }
  ' "$1"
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

# devenv.nix `$1`'s valeVersion.
vale_version() {
  sed -n 's/^[[:space:]]*valeVersion = "\([^"]*\)";[[:space:]]*$/\1/p' "$1" | sed -n 1p
}

# devenv.nix `$1`'s sha256 of Vale's Linux_64-bit asset: the first that
# follows the line `os = "Linux_64-bit";`.
vale_linux_sha256() {
  awk '
    /^[[:space:]]*#/ { next }
    /^[[:space:]]*os = "Linux_64-bit";/ { found = 1; next }
    found && /^[[:space:]]*sha256 = "/ {
      value = $0
      sub(/^[[:space:]]*sha256 = "/, "", value)
      sub(/".*/, "", value)
      print value
      exit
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

# The job prose takes the Vale that devenv.nix `$2` pins: the Linux_64-bit
# release at its valeVersion, checked by sha256sum against its hash.
takes_devenvs_vale() {
  _steps=$(steps "$1" prose)
  _lines=$(job "$1" prose)
  _pinned=$(vale_version "$2")
  _hash=$(vale_linux_sha256 "$2")
  _named=$(field "$_steps" VALE_VERSION)
  _named_hash=$(field "$_steps" VALE_SHA256)
  if [ -z "$_pinned" ]; then
    echo "Vale's version: devenv.nix gives no valeVersion"
  elif [ "$_named" != "$_pinned" ]; then
    echo "Vale's version: the job prose names ${_named:-none} as VALE_VERSION, devenv.nix's valeVersion is $_pinned"
  fi
  if [ -z "$_hash" ]; then
    echo "Vale's hash: devenv.nix gives no sha256 of the Linux_64-bit asset"
  elif [ "$_named_hash" != "$_hash" ]; then
    echo "Vale's hash: the job prose names ${_named_hash:-none} as VALE_SHA256, devenv.nix's sha256 of the Linux_64-bit asset is $_hash"
  fi
  # The URL holds the step's own variables, as the shell expands them.
  # shellcheck disable=SC2016
  _url='https://github.com/errata-ai/vale/releases/download/v$VALE_VERSION/vale_${VALE_VERSION}_Linux_64-bit.tar.gz'
  if ! printf '%s\n' "$_lines" | grep -qF "$_url"; then
    echo "Vale's release: the job prose fetches no $_url"
  fi
  if ! printf '%s\n' "$_lines" | grep -F 'sha256sum --check' | grep -qF 'VALE_SHA256'; then
    echo "Vale's hash: the job prose checks no archive with sha256sum --check against VALE_SHA256"
  fi
}

# The job prose runs, with working-directory site, the command that the
# site/moon.yml `$3` gives its task prose.
checks_prose_as_site_prose() {
  _command=$(command_of "$3" prose)
  if [ -z "$_command" ]; then
    echo "the task prose: site/moon.yml gives it no command"
    return
  fi
  if [ -z "$(step "$(steps "$1" prose)" "run=$_command" working-directory=site)" ]; then
    echo "the job prose runs no step of the task prose's command, $_command, with working-directory site"
  fi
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

requirements='installs_no_nix takes_devenvs_vale checks_prose_as_site_prose takes_devenvs_bun builds_as_site_build'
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

# The copy with the step `$2` after the first line that is `$1`.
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

fresh "a Vale version that is not valeVersion" "$workflow"
swap "          VALE_VERSION: $(vale_version "$devenv")" '          VALE_VERSION: 0.0.1'
breaks takes_devenvs_vale "$workflow" \
  "Vale's version: the job prose names 0.0.1 as VALE_VERSION, devenv.nix's valeVersion is $(vale_version "$devenv")"

fresh "a Vale hash that is not the Linux_64-bit asset's" "$workflow"
other=0000000000000000000000000000000000000000000000000000000000000000
swap "          VALE_SHA256: $(vale_linux_sha256 "$devenv")" "          VALE_SHA256: $other"
breaks takes_devenvs_vale "$workflow" \
  "Vale's hash: the job prose names $other as VALE_SHA256, devenv.nix's sha256 of the Linux_64-bit asset is $(vale_linux_sha256 "$devenv")"

fresh "a job prose that runs vale ." "$workflow"
swap "      - run: $(command_of "$moon" prose)" '      - run: vale .'
breaks checks_prose_as_site_prose "$workflow" \
  "the job prose runs no step of the task prose's command, $(command_of "$moon" prose)"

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
