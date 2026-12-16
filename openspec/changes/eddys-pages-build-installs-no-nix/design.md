# Design

## Context

`.github/workflows/pages.yml` has three jobs on `ubuntu-latest`, an x86_64 runner:

- `prose` checks out the tree, installs Nix with `cachix/install-nix-action@v31`, takes devenv's cache with `cachix/cachix-action@v16`, adds devenv with `nix profile add nixpkgs#devenv`, and runs `devenv shell -- prose`. That script runs `vale site/src/content/docs` from the root.
- `build`, after `prose`, takes bun 1.4.2 from `oven-sh/setup-bun@v2`, runs `bun install --frozen-lockfile` and then `bun run build` in `site/`, and uploads `site/dist`.
- `deploy` publishes that artifact to `github-pages`.

The devenv shell gives the tools from `devenv.nix`:

- Vale from its own release at `valeVersion = "3.24.0"`, with one SHA-256 for each of the four release archives. The x86_64 Linux archive is `vale_<version>_Linux_64-bit.tar.gz`, and it holds `vale` at its top.
- bun is `pkgs.bun` of the shell's nixpkgs, 1.4.2 at `devenv.lock`. No line of the tree states its version, and `site/bun.lock` is that bun's lock.
- python3 is `pkgs.python3`, which no line pins.
- The shell holds no Node.js.

`site:build` runs `bun run build`. That runs `package.json`'s `prebuild`, `node scripts/diagrams.mjs`, which draws the diagrams with `python3 docs/diagrams/diagrams.py`, and then `astro build`, whose bin starts `#!/usr/bin/env node`. `bun run` runs `node` from `PATH` where one is there, and stands in a `node` of its own only where none is. So in the shell the build runs under bun, and on the runner, which carries a Node.js, the job's build runs under that Node.js. This was checked on 2026-12-16 with a `node` on `PATH` that fails: `bun run build` ran it for `prebuild` and failed, and `bun run --bun build` built every page. `site:prose` runs `vale src/content/docs` in `site/`, and Vale finds `/.vale.ini` above it.

`site/**` is outside treefmt's reach (`treefmt.nix`). A shell script at the root is formatted by shfmt and linted by shellcheck through `root:format`. treefmt's yamlfmt lays out `pages.yml`, so a check can read it line by line.

No clause of eddy's statement, `design/eddy/requirements.md` in boomdrivedev/blueprints, covers the site or its workflow. This design relies on these claims in Boom:

- `nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages`: it names a pages job that installs Nix or enters a shell that Nix builds as a break.
- `a-tool-runs-in-a-workflow-only-as-one-step-of-its-own-action`: it binds a family tool. Vale and bun are no family tools, so the jobs' setup steps are their own.
- `tools-at-their-pinned-versions`: where two files pin one tool, a check fails when they differ.
- `a-check-runs-at-the-gates-that-require-it`: the gate runs `check-static` alone, and no test runs in a gate (the user, 2026-12-03, in `.config/sluice.toml`).

Boom's pages job builds its site the same way, by its change `booms-pages-build-installs-no-nix` and its decision `booms-pages-job-takes-the-shells-bun-by-setup-bun-and-installs-no-nix`, which is proposed.

## Goals / Non-Goals

**Goals:**

- The jobs check and build the site with the Vale and the bun that the devenv shell pins, with the commands of `site:prose` and `site:build`, and with no Nix.
- One check fails where the workflow and the shell's pins or commands differ.

**Non-Goals:**

- The workflow's trigger, its paths, its permissions and its concurrency, and the job `deploy`, do not change.
- The versions of `actions/checkout`, `oven-sh/setup-bun`, `actions/upload-pages-artifact` and `actions/deploy-pages` do not move.
- `site:install` and `site:prose` keep their commands. `.vale.ini`, the shell's `prose` and `diagrams` scripts, `devenv.yaml` and `devenv.lock` do not change.
- No check of the workflow joins the gate.

## Decisions

### 1. Vale comes from its release at `devenv.nix`'s pin, checked by its hash

The job `prose` names Vale's version and the hash of its x86_64 Linux archive in the step's `env`, `VALE_VERSION` and `VALE_SHA256`. These are `devenv.nix`'s `valeVersion` and its `sha256` of the `Linux_64-bit` asset. The step runs these commands:

- it fetches `https://github.com/errata-ai/vale/releases/download/v$VALE_VERSION/vale_${VALE_VERSION}_Linux_64-bit.tar.gz` with `curl --fail --silent --show-error --location --retry 3` into `$RUNNER_TEMP`;
- it checks the archive with `sha256sum --check --strict` against `VALE_SHA256`;
- it extracts `vale` into `$RUNNER_TEMP/vale` and adds that folder to `$GITHUB_PATH`.

A later step runs `site:prose`'s command, `vale src/content/docs`, with `working-directory: site`. So the job runs the bytes the shell runs and checks what `site:prose` checks. An archive whose hash differs fails the job before Vale runs, and nothing deploys.

Paths not taken:

- **`errata-ai/vale-action`.** It runs Vale through reviewdog to annotate a pull request, adds a tool the shell lacks, and checks no download by its digest.
- **No job `prose`, leaving Vale to `site:prose` by hand.** The workflow would deploy prose that no check read, which is more than this change's brief asks.
- **The step reads `devenv.nix`'s pins when it runs.** That would keep one pin, but the workflow would parse a Nix file, and a line that is not a comment would name `devenv`.
- **Vale from the runner's package manager.** It pins no version.

### 2. bun comes from `oven-sh/setup-bun` at the version that `devenv.nix` asserts

`devenv.nix` binds `bun` to `pkgs.bun` through `assert pkgs.bun.version == "1.4.2";`, a line of its own as nixfmt lays it out, and `packages` takes `bun` in place of `pkgs.bun`. A comment names the `bun-version` of `pages.yml` and `tools-at-their-pinned-versions`. The job `build` keeps `oven-sh/setup-bun@v2` with `bun-version: 1.4.2`. A nixpkgs whose bun moves fails the shell's evaluation at the assert, so the shell's bun is the assert's.

Paths not taken:

- **bun's pin in `.prototools`.** bun would leave the shell's nixpkgs, which changes how every host's shell gets bun, and the change does not need that.
- **`bun-version-file`.** setup-bun does not read `devenv.nix`, and a third file of pins would need its own check.
- **A `bun-version` with no check.** Two files would pin bun and nothing would fail when they differ.

### 3. `site:build` runs under bun, and the job runs its command

`site:build`'s command becomes `bun run --bun build`, and the job `build` runs that command in `site/`. `--bun` puts bun first on the scripts' `PATH` as `node`, so `prebuild` and Astro run under bun in the shell and on the runner alike. `site:build` gains `deps: ['~:install']`, as `site:typecheck` has, so `moon run site:build` installs the packages first. The task's comment says why `--bun`.

Paths not taken:

- **`bun ./node_modules/astro/bin/astro.mjs build`, as boom's `site:build` runs.** It skips `package.json`'s `prebuild`, which draws the diagrams, so the job and the task would need a second command.
- **`actions/setup-node`.** The shell holds no Node.js, so the job would run a Node.js that no pin of the tree names.
- **`bun run build` as it is.** The build would run under whichever Node.js is on `PATH`, the runner's on GitHub, and no check runs that one.

### 4. The job installs `site/bun.lock` from the registry, and python3 is the runner's

The job keeps `bun install --frozen-lockfile` in `site/`, with the runner's network. `bun.lock` fixes each package by its integrity, and `--frozen-lockfile` fails the job where `package.json` and `bun.lock` disagree. `site:install`'s install with no network exists for the gate's sandbox. A GitHub-hosted runner is no gate, and has no bun cache from the shell without Nix.

`docs/diagrams/diagrams.py` imports only `re`, `sys` and `pathlib`, so the job runs it under the runner's python3. The shell's python3 has no pin to hold the runner's to.

Path not taken: **`actions/setup-python` at a version.** It would add a pin that the shell does not have.

### 5. The workflow's paths do not change

The workflow still runs on a push to `main` that touches `site/**`, `docs/diagrams/**`, `.vale.ini`, `styles/**` or the workflow itself, and on `workflow_dispatch`. A move of `valeVersion`, its hashes or bun's assert in `devenv.nix` also moves `pages.yml`, which `root:pages` holds. So the push that moves a pin touches the workflow, and the workflow runs.

### 6. `root:pages` holds the workflow

`check-pages.sh` at the root holds the five requirements of the spec `site-pages`. It is at the root so that `root:format`'s shfmt and shellcheck own it. Its parts:

- One function for each requirement takes the paths of a workflow, a `devenv.nix` and a `site/moon.yml`. It prints one line for each break, naming what the scenario names.
- The functions read `pages.yml` line by line as yamlfmt lays it out, and a line that is not a comment is one whose first character after its indent is not `#`.
- They read `devenv.nix`'s lines `valeVersion = "<version>";` and `assert pkgs.bun.version == "<version>";`, and the `sha256` that follows `os = "Linux_64-bit";`.
- They read the `command` of the tasks `prose` and `build` in `site/moon.yml`.

The cases run each function on the tree's files, which must print nothing. They then run it on copies in a scratch folder, one for each scenario that breaks a file, each of which must print the line its scenario names. The script prints each failing case as `check-pages: <case>: <what>` with the function's words, exits non-zero where one fails, and says that every case holds otherwise. It needs no network. `check-licenses-cases.sh` is its pattern.

The task `pages` of the root project runs `sh check-pages.sh` from the workspace root, tagged `check-fast` alone. Its inputs are `/check-pages.sh`, `/.github/workflows/pages.yml`, `/devenv.nix`, `/site/moon.yml` and `/devenv.lock`.

Paths not taken:

- **`site:test`.** A script under `site/` is outside treefmt's reach, so no formatter would own it.
- **`check-static`.** The check is a test of a file against its pins, and no test runs in a gate (the user, 2026-12-03).
- **actionlint.** It reads a workflow's syntax and holds no pin.

### 7. The decision goes to Boom

This design makes one decision for eddy: `eddys-pages-jobs-take-the-shells-vale-and-bun-by-their-releases-and-install-no-nix`. It is a decision bound to eddy, caused by `nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages`, with the sources `a-tool-runs-in-a-workflow-only-as-one-step-of-its-own-action` and `tools-at-their-pinned-versions`. It is proposed with this change, and it waits on a person's accept. It and boom's `booms-pages-job-takes-the-shells-bun-by-setup-bun-and-installs-no-nix` are one design: each site's job takes its shell's pins by their own releases, and a check of its own holds them. They differ only in eddy's Vale and in the two sites' build commands.

## Risks / Trade-offs

- [GitHub's release download, npm's registry or GitHub's API for `@agentplot/site-theme` does not answer] → The job fails, and the pages that are served stay as they were. A run of `workflow_dispatch` builds again. The gate depends on none of them.
- [A move of nixpkgs' bun at `devenv.lock` fails the shell's evaluation at the assert] → The commit that moves `devenv.lock` moves the assert and `bun-version` together, and `root:pages` fails where it moves only one.
- [A move of `valeVersion` that leaves the workflow's version or hash behind] → `root:pages` fails, naming the workflow's value and `devenv.nix`'s. If such a move lands, the job's hash check fails before Vale runs.
- [`root:pages` is in no gate, so a pin can land moved in one file alone] → The job then fails at its hash check or builds with another bun, and nothing that is wrong deploys unseen. The next run of `check-fast` names the file.
- [A package or integration of the site that fails under bun] → `site:build` fails in the shell first, which already runs the build under bun, so the job meets no runtime that a host did not.
- [`ubuntu-latest` moves to another architecture] → The `Linux_64-bit` archive does not run, and the job fails. The job's `runs-on` and the asset it fetches move together.

## Migration Plan

The landing's push to `main` changes `.github/workflows/pages.yml`, so it runs the new workflow at once. To roll back, revert the landing's commit, and the next push that touches the workflow runs the old one.
