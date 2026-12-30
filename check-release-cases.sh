#!/bin/sh
# shellcheck disable=SC2016 # the cases quote commands and GitHub's expressions
# The cases of root:release, which root:release-cases runs: check-release.sh
# on the tree, which passes, and on a scratch copy of it for each break that
# a scenario of the specs site-release and site-links names, which fails
# with a line naming the file and the break. A case that plants nothing
# fails too, so a break that no longer matches the tree's files says so. It
# needs no network. Each failure is one line, release-cases: <case>: <what>,
# with what check-release.sh said beneath it.
set -u
here=$(cd "$(dirname "$0")" && pwd)
scratch=$(mktemp -d "${SLUICE_TMP:-${TMPDIR:-/tmp}}/eddy-release-cases.XXXXXX") || exit 1
trap 'rm -rf "${scratch:?}"' EXIT

policy=.config/timber.toml
gates=.config/sluice.toml
worker=site/wrangler.jsonc
tasks=site/moon.yml
workflows=.github/workflows
timber=$workflows/timber.yml
sluice=$workflows/sluice.yml
status=0
cases=0
fail() {
  echo "release-cases: $name: $1" >&2
  status=1
}

# The tracked files, as they are on the disk, in a repository of their own,
# which each case copies: check-release.sh asks git for the tracked files.
name="the copy of the tree"
tree=$scratch/tree
mkdir "$tree"
(cd "$here" && git ls-files -z | tar --null -T - -cf -) | tar -xf - -C "$tree"
if ! git -C "$tree" init -q || ! git -C "$tree" add -A; then
  fail "cannot be made"
  exit 1
fi

# A new case, named $1, in a copy of its own.
fresh() {
  name=$1
  cases=$((cases + 1))
  case=$scratch/$cases
  cp -R "$tree" "$case"
}

# The first $2 of the case's file $1 made $3, after the line $4 where it is
# given. An empty $2 is the end of the file.
swap() {
  if [ -z "$2" ]; then
    printf '%s\n' "$3" >>"$case/$1"
    return
  fi
  from=$2 to=$3 at=${4:-} awk '
    BEGIN { from = ENVIRON["from"]; to = ENVIRON["to"]; at = ENVIRON["at"]; on = (at == "") }
    on && !done && (i = index($0, from)) {
      $0 = substr($0, 1, i - 1) to substr($0, i + length(from))
      done = 1
    }
    $0 == at { on = 1 }
    { print }
  ' "$case/$1" >"$case.planted"
  cmp -s "$case/$1" "$case.planted" && fail "plants nothing in $1: no line holds $2"
  mv "$case.planted" "$case/$1"
}

# check-release.sh, run on the case, fails with a line that names the file
# $1 and holds the words $2.
breaks() {
  if sh "$here/check-release.sh" "$case" >"$case.said" 2>&1; then
    fail "check-release.sh passed it"
  elif ! grep -F "release: $1: " "$case.said" | grep -qF -- "$2"; then
    fail "check-release.sh said nothing of $1 that holds: $2"
    sed 's/^/  /' "$case.said" >&2
  fi
}

# check-release.sh, run on the folder $1, passes and says what holds.
holds() {
  if ! sh "$here/check-release.sh" "$1" >"$scratch/said" 2>&1 ||
    ! grep -q "^release: $policy declares the site alone" "$scratch/said"; then
    fail "check-release.sh refused it, or did not say what holds"
    sed 's/^/  /' "$scratch/said" >&2
  fi
}

name="the tree"
cases=1
holds "$here"

fresh "the copy as it lands"
holds "$case"

# timber's policy declares the site alone.
fresh "no policy"
rm "${case:?}/.config/timber.toml"
breaks $policy "there is none"

fresh "a policy that is not TOML"
swap $policy "" "this is not TOML"
breaks $policy "cannot be read as TOML"

fresh "a second component"
swap $policy "" '[[component]]
name = "eddy"
outputs = []
paths = ["crates/**"]
prefix = "v"'
breaks $policy 'declares the components ["site","eddy"]'

fresh "the output site.tar.gz"
swap $policy 'outputs = ["eddy-site.tar.gz"]' 'outputs = ["site.tar.gz"]'
breaks $policy 'outputs is ["site.tar.gz"]'

fresh "the prefix v"
swap $policy 'prefix = "site-v"' 'prefix = "v"'
breaks $policy 'prefix is "v"'

fresh "the archive built by site:build"
swap $policy 'task = "site:release"' 'task = "site:build"'
breaks $policy '[build.outputs] is {"eddy-site.tar.gz":{"task":"site:build"}}'

fresh "a component with setup"
swap $policy 'prefix = "site-v"' 'prefix = "site-v"
setup = "proto"'
breaks $policy "the component site names setup"

# The component's paths hold every file its archive is built from.
fresh "the paths without diagrams.py"
swap $policy '"docs/diagrams/diagrams.py", ' ''
breaks $policy "paths leave out docs/diagrams/diagrams.py"

fresh "the paths with openspec/**"
swap $policy 'paths = [' 'paths = ["openspec/**", '
breaks $policy "paths hold openspec/**"

fresh "a site:release whose inputs leave out diagrams.py"
swap $tasks "'/docs/diagrams/diagrams.py', " '' '  release:'
breaks $tasks "site:release's inputs leave out /docs/diagrams/diagrams.py"

# A version counts by main's provenance and the pool's verdict.
fresh "a main that lists pages.yml"
swap $policy 'workflows/timber.yml@' 'workflows/pages.yml@'
breaks $policy "[signers.main]'s workflow is \"https://github.com/boomdrivedev/eddy/.github/workflows/pages.yml@refs/heads/main\""

fresh "a forge on refs/heads/beta"
swap $policy 'sluice.yml@refs/heads/main' 'sluice.yml@refs/heads/beta'
breaks $policy "[signers.forge]'s workflow is"

fresh "a forge whose checks leave out site:release"
swap $policy 'checks = ["site:release"]' 'checks = []'
breaks $policy "[signers.forge]'s checks is []"

fresh "an acceptance without the provenance"
swap $policy 'kind = "provenance"' 'kind = "promotion"'
breaks $policy "[acceptance] requires no provenance"

fresh "an acceptance without the verdict"
swap $policy 'check = "site:release"' 'check = "site:build"'
breaks $policy "[acceptance] requires no verdict of site:release"

# The site's Worker follows beta at eddy.boomdrive.dev.
fresh "an installation that follows stable"
swap $policy 'channel = "beta"' 'channel = "stable"'
breaks $policy "[installations.site.live]'s channel is \"stable\""

fresh "an installation with no setup"
swap $policy 'setup = "proto"' ''
breaks $policy "[installations.site.live]'s setup is null"

fresh "an installation with no archive"
swap $policy 'archive = "eddy-site.tar.gz"' ''
breaks $policy "[installations.site.live]'s archive is null"

fresh "a Worker named site"
swap $worker '"name": "eddy-site"' '"name": "site"'
breaks $worker 'names the Worker "site"'

fresh "a route of boomdrive.dev"
swap $worker '"pattern": "eddy.boomdrive.dev"' '"pattern": "boomdrive.dev"'
breaks $worker 'its routes are [[{"pattern":"boomdrive.dev"'

fresh "a wrangler.jsonc with an account_id"
swap $worker '"name": "eddy-site",' '"name": "eddy-site", "account_id": "0",'
breaks $worker "holds account_id"

# The pool builds the archive for each gate.
fresh "a pool with a macOS runner"
swap $gates 'linux-x64 = "ubuntu-24.04"' 'linux-x64 = "ubuntu-24.04", macos-arm64 = "macos-15"'
breaks $gates "[pools.forge]'s systems with a runner is [\"linux-x64\",\"macos-arm64\"]"

fresh "a pool with no setup"
swap $gates 'setup = "proto"' ''
breaks $gates "[pools.forge]'s setup is null"

fresh "site:release placed on the hosts"
swap $gates '"site:release" = ["forge"]' '"site:release" = ["hosts"]'
breaks $gates "[place]'s \"site:release\" is [\"hosts\"]"

fresh "#check-static placed on forge"
swap $gates '"#check-static" = ["hosts"]' '"#check-static" = ["forge"]'
breaks $gates "[place]'s \"#check-static\" is [\"forge\"]"

for table in '[branches."bolt/*"]' '[branches.main]'; do
  # Off since 30 December 2026, until GitHub's jobs run the newer Sluice.
  # Then it comes back with the builds, all together
  # (the-builds-come-back-on-every-bolt-in-one-sweep).
  # fresh "$table without site:release"
  # swap $gates ', "site:release"]' ']' "$table"
  # breaks $gates "$table's require leaves out site:release"

  fresh "$table without forge in its trust"
  swap $gates 'trust = ["sessions", "forge"]' 'trust = ["sessions"]' "$table"
  breaks $gates "$table's trust is [\"sessions\"]"
done

# The workflows are timber's one and the pool's two.
fresh "a pages.yml"
cp "$case/$timber" "$case/$workflows/pages.yml"
breaks $workflows/pages.yml "is a workflow beside"

fresh "no sluice-pr.yml"
rm "${case:?}/.github/workflows/sluice-pr.yml"
breaks $workflows/sluice-pr.yml "there is none"

fresh "a timber.yml with a second job"
swap $timber "" '  prose:
    runs-on: ubuntu-latest'
breaks $timber "holds the jobs timber prose"

fresh "a timber.yml with a step that runs a command"
swap $timber "" '      - run: bun install'
breaks $timber "runs a command of its own: - run: bun install"

fresh "a sluice.yml whose action is at v1"
swap $sluice 'sluice-action@b82aaa5baf80ff032b1fff0ff209e8b90b35089d' 'sluice-action@v1'
breaks $sluice "uses sluice's action at v1"

fresh "a sluice.yml that names SLUICE_APP_KEY"
swap $sluice '        id: sluice' '        id: sluice
        env:
          KEY: ${{ secrets.SLUICE_APP_KEY }}'
breaks $sluice "names a credential of sluice's app: KEY:"

fresh "a sluice.yml with a step that installs Nix"
swap $sluice '      # sluice: end of your own steps' '      - uses: cachix/install-nix-action@v31
      # sluice: end of your own steps'
breaks $sluice "installs Nix, or runs a tool of its shell: - uses: cachix/install-nix-action@v31"

# The pool's build reaches timber's store.
fresh "a sluice.yml with no push"
swap $sluice '- uses: boomdrivedev/timber-action/push@v1' '- uses: actions/checkout@v5'
breaks $sluice "the job checks does not run boomdrivedev/timber-action/push"

fresh "a job checks with no packages: write"
swap $sluice '      packages: write' ''
breaks $sluice "the job checks has no packages: write"

# The site is built with one pinned bun.
fresh "a .prototools with no bun"
swap .prototools 'bun = "1.4.2"' ''
breaks .prototools "pins no bun"

fresh "a .prototools with the latest bun"
swap .prototools 'bun = "1.4.2"' 'bun = "latest"'
breaks .prototools 'pins bun at "latest"'

fresh "a devenv.nix whose assert names a version"
swap devenv.nix '== pins.bun;' '== "1.4.2";'
breaks devenv.nix 'assert pkgs.bun.version == "1.4.2";'

fresh "a site:release that runs bun run build"
swap $tasks 'bun ./node_modules/astro/bin/astro.mjs build' 'bun run build' '  release:'
breaks $tasks 'site:release runs `bun run build`'

fresh "a site:build that runs node"
swap $tasks 'bun scripts/diagrams.mjs' 'node scripts/diagrams.mjs' '  build:'
breaks $tasks 'site:build runs `node scripts/diagrams.mjs`'

# No built page links an old address: the gate's build runs the check.
fresh "a site:release that packs without the check"
swap $tasks '      bun scripts/links.mjs dist' '' '  release:'
breaks $tasks 'site:release does not run `bun scripts/links.mjs dist`'

fresh "a site:release whose check comes after the pack"
swap $tasks '      bun scripts/links.mjs dist' '' '  release:'
swap $tasks '      tar -czf eddy-site.tar.gz -C dist .' '      tar -czf eddy-site.tar.gz -C dist .
      bun scripts/links.mjs dist'
breaks $tasks "site:release runs its steps in another order"

# No job or task runs Vale.
fresh "a task prose that runs Vale"
swap $tasks 'tasks:' "tasks:
  prose:
    command: 'vale src/content/docs'"
breaks $tasks "runs Vale: command: 'vale src/content/docs'"

fresh "a sluice.yml with a step that runs Vale"
swap $sluice '      # sluice: end of your own steps' '      - run: vale site/src/content/docs
      # sluice: end of your own steps'
breaks $sluice "runs Vale: - run: vale site/src/content/docs"

# No tracked file that is not Markdown names an old address. This file
# composes the address, since the check reads it too.
old=https://agentplot.github
old=$old.io
fresh "an astro.config.mjs that names an old address"
swap site/astro.config.mjs 'https://eddy.boomdrive.dev",' "$old\","
breaks site/astro.config.mjs "line $(grep -n '^  site: ' "$here/site/astro.config.mjs" | cut -d: -f1) names an old address"

fresh "a README.md that alone names an old address"
swap README.md "" "$old/eddy"
holds "$case"

[ "$status" -eq 0 ] || exit 1
echo "release-cases: all $cases cases hold"
