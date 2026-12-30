#!/bin/sh
# root:release: what the tree at <root>, the folder of this script unless
# given, declares of the site's release holds the spec site-release, and
# its tracked files the one of site-links on old addresses. One part below
# holds each requirement:
#   the policy     .config/timber.toml: the one component, site, its archive,
#                  its paths against the inputs of site:release, the signers
#                  and what they must sign, and the installation live;
#   the Worker     site/wrangler.jsonc;
#   the gates      .config/sluice.toml: the pool forge, where each check
#                  runs, and what main and bolt/* require;
#   the workflows  .github/workflows: the three files, timber's one step,
#                  the commit of sluice's action, and the push of the
#                  archive to timber's store;
#   the build      the one pin of bun, and the commands of site:build and
#                  site:release;
#   no Vale        in a workflow or a task;
#   old addresses  in no tracked file but Markdown and openspec/.
# It reads the TOML and wrangler.jsonc as JSON through python3, the JSON
# through jq, and the workflows and moon.yml line by line, as yamlfmt lays
# them out. It needs no key and no network, and writes in a scratch folder
# alone. Each break is one line, release: <file>: <what>, and it exits
# non-zero where there is one. check-release-cases.sh holds it.
set -u
root=${1:-$(cd "$(dirname "$0")" && pwd)}
cd "$root" || {
  echo "release: $root: there is no such folder" >&2
  exit 1
}

archive=eddy-site.tar.gz
policy=.config/timber.toml
gates=.config/sluice.toml
worker=site/wrangler.jsonc
tasks=site/moon.yml
workflows=.github/workflows
repository=https://github.com/boomdrivedev/eddy
status=0
fail() {
  echo "release: $1: $2" >&2
  status=1
}

scratch=$(mktemp -d "${SLUICE_TMP:-${TMPDIR:-/tmp}}/eddy-release.XXXXXX") || exit 1
trap 'rm -rf "$scratch"' EXIT

# The file $1, TOML or JSON with comments, as JSON into $2.
json() {
  if [ ! -f "$1" ]; then
    fail "$1" "there is none"
    return 1
  fi
  python3 -I - "$1" >"$2" 2>"$scratch/said" <<'EOF' && return 0
import json, re, sys, tomllib

text = open(sys.argv[1], encoding="utf-8").read()
try:
    if sys.argv[1].endswith(".jsonc"):
        token = r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/'
        read = json.loads(re.sub(token, lambda m: m[1] or " ", text, flags=re.S))
    else:
        read = tomllib.loads(text)
except ValueError as why:
    sys.exit(str(why))
json.dump(read, sys.stdout, default=str)
EOF
  case $1 in *.jsonc) kind=JSON ;; *) kind=TOML ;; esac
  fail "$1" "cannot be read as $kind: $(tail -n 1 "$scratch/said")"
  return 1
}

# Each line that the jq program on stdin prints of the JSON $2, as a break
# of the file $1. The arguments after them are jq's.
judge() {
  _file=$1
  _json=$2
  shift 2
  cat >"$scratch/program"
  jq -r "$@" -f "$scratch/program" "$_json" >"$scratch/found" 2>"$scratch/said" ||
    fail "$_file" "is not of the form this check reads: $(tail -n 1 "$scratch/said")"
  while IFS= read -r line; do
    fail "$_file" "$line"
  done <"$scratch/found"
}

# The lines of the file $1 that are not comments, each as its number, a
# colon and the line.
code() {
  grep -nv -e '^[[:space:]]*#' -e '^[[:space:]]*$' "$1"
}

# Each line of the file $1 that is not a comment and holds the pattern $2,
# in any case, as a break that says $3.
refuse() {
  code "$1" | grep -iE "^[0-9]+:.*($2)" >"$scratch/lines"
  while IFS= read -r line; do
    fail "$1" "line ${line%%:*} $3: $(printf '%s\n' "${line#*:}" | sed 's/^ *//')"
  done <"$scratch/lines"
}

# The lines of the entry $2, a key two spaces in, of the YAML file $1.
entry() {
  awk -v key="  $2:" '
    /^[[:space:]]*#/ || /^[[:space:]]*$/ { if (on) print; next }
    /^  [^ ]/ || /^[^ ]/ { on = ($0 == key); next }
    on { print }
  ' "$1"
}

# The commands of the task $1 of the site, one a line.
commands() {
  entry "$tasks" "$1" | awk '
    /^    script: \|/ { on = 1; next }
    /^    command:/ {
      sub(/^    command:[[:space:]]*/, "")
      gsub(/^["\047]|["\047]$/, "")
      print
      next
    }
    /^    [^ ]/ { on = 0 }
    on && !/^[[:space:]]*(#|$)/ { sub(/^ */, ""); print }
  '
}

# The list $2, written on one line, of the site's task $1, one item a line.
list() {
  entry "$tasks" "$1" | sed -n "s/^    $2: *\[\(.*\)\] *$/\1/p" | tr ',' '\n' |
    sed -e "s/^ *['\"]\{0,1\}//" -e "s/['\"]\{0,1\} *$//" -e '/^$/d'
}

# The task $1 of the site runs the lines on stdin, in their order, and
# nothing else.
runs() {
  cat >"$scratch/want"
  commands "$1" >"$scratch/runs"
  cmp -s "$scratch/want" "$scratch/runs" && return
  grep -vxF -f "$scratch/want" "$scratch/runs" >"$scratch/more"
  grep -vxF -f "$scratch/runs" "$scratch/want" >"$scratch/less"
  while IFS= read -r line; do
    fail "$tasks" "site:$1 runs \`$line\`, which is no step of it"
  done <"$scratch/more"
  while IFS= read -r line; do
    fail "$tasks" "site:$1 does not run \`$line\`"
  done <"$scratch/less"
  [ -s "$scratch/more" ] || [ -s "$scratch/less" ] ||
    fail "$tasks" "site:$1 runs its steps in another order: $(paste -sd ';' "$scratch/runs")"
}

for file in "$tasks" moon.yml devenv.nix; do
  [ -f "$file" ] || {
    fail "$file" "there is none"
    exit 1
  }
done

# The policy.
inputs=$(list release inputs | jq -R -s -c 'split("\n") | map(select(. != ""))')
if json "$policy" "$scratch/policy.json"; then
  judge "$policy" "$scratch/policy.json" --arg archive "$archive" --arg at "$repository/$workflows" \
    --argjson inputs "$inputs" <<'EOF'
def is($what; $got; $want): if $got == $want then empty else "\($what) is \($got | tojson), not \($want | tojson)" end;
def lies($paths): . as $input | $paths | any(
  if endswith("/**") then .[:-2] as $folder | $input | startswith($folder) else . == $input end);
["site/**", "docs/diagrams/diagrams.py", ".moon/**", ".prototools"] as $want
| (.component // []) as $components
| if ($components | map(.name)) != ["site"] then
    "declares the components \($components | map(.name) | tojson), where it declares [\"site\"] alone"
  else
    $components[0] as $site
    | ($site.paths // []) as $paths
    | is("the component site's outputs"; $site.outputs; [$archive]),
      is("the component site's projections"; $site.projections; {($archive): "file"}),
      is("the component site's prefix"; $site.prefix; "site-v"),
      (if $site | has("setup") then "the component site names setup, where the pool builds its output" else empty end),
      (($want - $paths)[] | "the component site's paths leave out \(.)"),
      (($paths - $want)[] | "the component site's paths hold \(.), which its archive is not built from"),
      ($inputs[] | select(startswith("!") | not)
        | (if startswith("/") then .[1:] else "site/" + . end)
        | select(lies($paths) | not)
        | "the component site's paths do not hold \(.), an input of site:release")
  end,
is("[build.outputs]"; .build.outputs; {($archive): {task: "site:release"}}),
is("[signers]' names"; .signers // {} | keys; ["forge", "main"]),
is("[signers.main]'s workflow"; .signers.main.workflow; $at + "/timber.yml@refs/heads/main"),
is("[signers.main]'s kinds"; .signers.main.kinds // [] | sort; ["promotion", "provenance"]),
is("[signers.forge]'s workflow"; .signers.forge.workflow; $at + "/sluice.yml@refs/heads/main"),
is("[signers.forge]'s kinds"; .signers.forge.kinds; ["verdict"]),
is("[signers.forge]'s checks"; .signers.forge.checks; ["site:release"]),
((.acceptance.require // []) as $require
  | {kind: "provenance", signers: ["main"]} as $provenance
  | {kind: "verdict", check: "site:release", signers: ["forge"]} as $verdict
  | (if $require | any(. == $provenance) then empty else "[acceptance] requires no provenance that main alone signed" end),
    (if $require | any(. == $verdict) then empty else "[acceptance] requires no verdict of site:release that forge alone signed" end),
    (($require - [$provenance, $verdict])[] | "[acceptance] requires \(tojson) too")),
is("[installations]"; .installations // {} | map_values(keys); {site: ["live"]}),
(.installations.site.live as $live
  | is("[installations.site.live]'s channel"; $live.channel; "beta"),
    is("[installations.site.live]'s runs"; $live.runs; {ci: "github-actions"}),
    is("[installations.site.live]'s setup"; $live.setup; "proto"),
    is("[installations.site.live]'s targets"; $live.target // {} | keys; ["cloudflare_workers"]),
    is("[installations.site.live]'s folder"; $live.target.cloudflare_workers.folder; "site"),
    is("[installations.site.live]'s archive"; $live.target.cloudflare_workers.archive; $archive))
EOF
fi

# The Worker.
if json "$worker" "$scratch/worker.json"; then
  judge "$worker" "$scratch/worker.json" <<'EOF'
(if .name == "eddy-site" then empty else "names the Worker \(.name | tojson), not \"eddy-site\"" end),
([.. | objects | (.route, .routes) | values] as $routes
  | if $routes == [[{pattern: "eddy.boomdrive.dev", custom_domain: true}]] then empty
    else "its routes are \($routes | tojson), not the one custom domain eddy.boomdrive.dev" end),
([.. | objects | keys[] | select(test("account|token|secret|key"; "i"))] | unique[]
  | "holds \(.), where it names no account and no key")
EOF
fi

# The gates.
action=
if json "$gates" "$scratch/gates.json"; then
  action=$(jq -r '.pools.forge.github.action? // ""' "$scratch/gates.json")
  judge "$gates" "$scratch/gates.json" --arg workflow "$workflows/sluice.yml" <<'EOF'
def is($what; $got; $want): if $got == $want then empty else "\($what) is \($got | tojson), not \($want | tojson)" end;
is("[pools]' names"; .pools // {} | keys; ["forge"]),
is("[pools.forge]'s systems with a runner"; .pools.forge.runners // {} | keys; ["linux-x64"]),
is("[pools.forge]'s setup"; .pools.forge.setup; "proto"),
is("[pools.forge]'s signer"; .pools.forge.signer; "forge"),
is("[pools.forge]'s workflow"; .pools.forge.github.workflow; $workflow),
(if .pools.forge.github.action // "" | test("^[0-9a-f]{40}$") then empty else "[pools.forge]'s action is no commit" end),
is("[signers.forge]"; .signers.forge; {github: {workflow: $workflow, ref: "refs/heads/main"}}),
(.place // {}) as $place
| is("[place]'s \"site:release\""; $place["site:release"]; ["forge"]),
  ($place | del(.["site:release"]) | to_entries[] | is("[place]'s \(.key | tojson)"; .value; ["hosts"])),
  (("main", "bolt/*") as $name
    | "[branches.\($name | if . == "main" then . else tojson end)]" as $table
    | .branches[$name] as $branch
      # Off since 30 December 2026, until GitHub's jobs run the newer Sluice.
      # Then it comes back with the builds, all together
      # (the-builds-come-back-on-every-bolt-in-one-sweep).
      # (if $branch.require // [] | any(. == "site:release") then empty else "\($table)'s require leaves out site:release" end),
    | is("\($table)'s trust"; $branch.trust // [] | sort; ["forge", "sessions"]),
      is("\($table)'s systems_for \"site:release\""; $branch.systems_for["site:release"]; ["linux-x64"]),
      (($branch.require // []) - ["site:release"] | .[] | select($place[.] == null)
        | "\($table) requires \(.), which [place] puts nowhere"))
EOF
fi

# The workflows.
for name in timber.yml sluice.yml sluice-pr.yml; do
  [ -f "$workflows/$name" ] || fail "$workflows/$name" "there is none"
done
for file in "$workflows"/* "$workflows"/.[!.]*; do
  [ -e "$file" ] || continue
  case ${file#"$workflows/"} in
  timber.yml | sluice.yml | sluice-pr.yml) ;;
  *) fail "$file" "is a workflow beside timber.yml, sluice.yml and sluice-pr.yml" ;;
  esac
  [ -f "$file" ] || continue
  refuse "$file" 'nix|cachix|devenv' 'installs Nix, or runs a tool of its shell'
  refuse "$file" 'SLUICE_APP_(ID|KEY)' "names a credential of sluice's app"
  refuse "$file" vale 'runs Vale'
  case $file in "$workflows/timber.yml") continue ;; esac
  code "$file" | sed -n 's/^\([0-9]*\):.*uses: *boomdrivedev\/sluice-action\([^@ ]*\)@\([^ ]*\).*/\1 \3/p' >"$scratch/uses"
  [ -s "$scratch/uses" ] || fail "$file" "has no step of sluice's action"
  while read -r line ref; do
    [ "$ref" = "$action" ] ||
      fail "$file" "line $line uses sluice's action at $ref, where [pools.forge] of $gates names ${action:-no commit}"
  done <"$scratch/uses"
done

file=$workflows/timber.yml
if [ -f "$file" ]; then
  jobs=$(code "$file" | sed 's/^[0-9]*://' | awk '/^[^ ]/ { on = ($0 ~ /^jobs:/) } on && /^  [^ ]/' | tr -d ' :' | paste -sd ' ' -)
  [ "$jobs" = timber ] || fail "$file" "holds the jobs ${jobs:-none}, where it holds the one job timber"
  steps=$(code "$file" | sed -n 's/^[0-9]*: *- //p')
  case $steps in
  *"
"* | '') fail "$file" "holds the steps $(printf '%s\n' "$steps" | paste -sd ',' -), where it holds the one step of timber's action" ;;
  'uses: boomdrivedev/timber-action@'*) ;;
  *) fail "$file" "its step is $steps, not timber's action" ;;
  esac
  refuse "$file" ' run:' 'runs a command of its own'
fi

# The push of the archive to timber's store, in the job checks.
file=$workflows/sluice.yml
if [ -f "$file" ]; then
  entry "$file" checks >"$scratch/checks"
  sed -n '/^    permissions:/,/^    [^ p]/p' "$scratch/checks" | grep -qx '      packages: write' ||
    fail "$file" "the job checks has no packages: write"
  sed -n '/^ *# sluice: your own steps/,/^ *# sluice: end of your own steps/p' "$scratch/checks" |
    grep -v '^ *#' >"$scratch/own"
  # shellcheck disable=SC2016 # GitHub's expression, not the shell's
  checkout='          checkout: ${{ steps.sluice.outputs.checkout }}'
  if [ "$(grep -c '^ *- ' "$scratch/own")" -ne 1 ] ||
    ! grep -q '^ *- uses: boomdrivedev/timber-action/push@' "$scratch/own"; then
    fail "$file" "the job checks does not run boomdrivedev/timber-action/push as its one step between sluice's two lines"
  elif ! grep -qxF "$checkout" "$scratch/own"; then
    fail "$file" "the job checks pushes from another checkout than the one the checks ran in"
  fi
  [ "$(grep -c '^      - ' "$scratch/checks")" -le 2 ] ||
    fail "$file" "the job checks holds a step beside sluice's and the push"
fi

# The build.
if json .prototools "$scratch/pins.json"; then
  judge .prototools "$scratch/pins.json" <<'EOF'
if .bun == null then "pins no bun"
elif .bun | tostring | test("^[0-9]+\\.[0-9]+\\.[0-9]+$") then empty
else "pins bun at \(.bun | tojson), which is no one version" end
EOF
fi
grep -qE '^ *pins = lib\.importTOML \./\.prototools;$' devenv.nix ||
  fail devenv.nix "reads no pins from .prototools with lib.importTOML"
asserts=$(sed -n 's/^ *\(assert pkgs\.bun\.version .*\)$/\1/p' devenv.nix)
[ "$asserts" = 'assert pkgs.bun.version == pins.bun;' ] ||
  fail devenv.nix "holds bun by \`${asserts:-no assert}\`, not \`assert pkgs.bun.version == pins.bun;\`"

runs build <<'EOF'
set -e
bun scripts/diagrams.mjs
bun ./node_modules/astro/bin/astro.mjs build
EOF
runs release <<EOF
set -e
bun install --frozen-lockfile --production
bun scripts/diagrams.mjs
bun ./node_modules/astro/bin/astro.mjs build
bun scripts/links.mjs dist
tar -czf $archive -C dist .
EOF
[ "$(list release outputs)" = "$archive" ] ||
  fail "$tasks" "site:release's outputs are $(list release outputs | paste -sd ',' -), not $archive"
for input in '/site/**/*' /docs/diagrams/diagrams.py /.prototools; do
  list release inputs | grep -qxF "$input" ||
    fail "$tasks" "site:release's inputs leave out $input"
done
list release inputs | grep '^!' | grep -vxF \
  -e '!/site/node_modules/**/*' -e '!/site/dist/**/*' -e '!/site/.astro/**/*' \
  -e '!/site/src/generated/**/*' -e "!/site/$archive" >"$scratch/lines"
while IFS= read -r line; do
  fail "$tasks" "site:release's inputs take out ${line#!}, which its archive may be built from"
done <"$scratch/lines"

# No Vale in a task.
for file in "$tasks" moon.yml; do
  refuse "$file" vale 'runs Vale'
done

# Old addresses.
git grep -niE '(boomdrivedev|agentplot)\.github\.io' -- ':!*.md' ':!*.mdx' ':!openspec/' >"$scratch/lines" 2>"$scratch/said"
[ $? -le 1 ] || fail "$root" "git cannot list the tracked files: $(tail -n 1 "$scratch/said")"
while IFS= read -r line; do
  rest=${line#*:}
  fail "${line%%:*}" "line ${rest%%:*} names an old address: $(printf '%s\n' "${rest#*:}" | sed 's/^ *//')"
done <"$scratch/lines"

[ "$status" -ne 0 ] ||
  echo "release: $policy declares the site alone, $archive by site:release, over the files it is built from, signed by timber.yml and sluice.yml on main; live follows beta to the Worker eddy-site at eddy.boomdrive.dev; the pool forge builds it for main and bolt/*, and the hosts run every other check; the workflows are timber's one and the pool's two; one bun builds the site; and no job or task runs Vale, and no tracked file names an old address"
exit "$status"
