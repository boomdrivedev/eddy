# Design

## Context

`.github/workflows/pages.yml` runs on a push to `main` that touches `site/**`, `docs/diagrams/**`, `.vale.ini`, `styles/**` or the workflow itself, and on `workflow_dispatch`. It has three jobs on `ubuntu-latest`, an x86_64 runner:

- `prose` checks out the tree, installs Nix with `cachix/install-nix-action@v31`, takes devenv's cache with `cachix/cachix-action@v16`, adds devenv with `nix profile add nixpkgs#devenv`, and runs `devenv shell -- prose`. That script runs `vale site/src/content/docs` from the root.
- `build`, after `prose`, takes bun 1.4.2 from `oven-sh/setup-bun@v2`, runs `bun install --frozen-lockfile` and then `bun run build` in `site/`, and uploads `site/dist`.
- `deploy` publishes that artifact to `github-pages`.

The devenv shell gives the tools from `devenv.nix`:

- Vale from its own release at `valeVersion`, and the script `prose`, which runs it over the pages.
- bun is `pkgs.bun` of the shell's nixpkgs, 1.4.2 at `devenv.lock`. No line of the tree states its version, and `site/bun.lock` is that bun's lock.
- python3 is `pkgs.python3`, which no line pins.
- The shell holds no Node.js.

`site:prose`, tagged `check-fast`, runs `vale src/content/docs` in `site/`, and Vale finds `/.vale.ini` above it. `site:build` runs `bun run build`. That runs `package.json`'s `prebuild`, `node scripts/diagrams.mjs`, which draws the diagrams with `python3 docs/diagrams/diagrams.py`, and then `astro build`, whose bin starts `#!/usr/bin/env node`. `bun run` runs `node` from `PATH` where one is there, and stands in a `node` of its own only where none is. So in the shell the build runs under bun, and on the runner, which carries a Node.js, the job's build runs under that Node.js. This was checked on 2026-12-16 with a `node` on `PATH` that fails: `bun run build` ran it for `prebuild` and failed, and `bun run --bun build` built every page.

`site/**` is outside treefmt's reach (`treefmt.nix`). A shell script at the root is formatted by shfmt and linted by shellcheck through `root:format`. treefmt's yamlfmt lays out `pages.yml`, so a check can read it line by line.

No clause of eddy's statement, `design/eddy/requirements.md` in boomdrivedev/blueprints, covers the site or its workflow. This design relies on these claims in Boom:

- `nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages`: it names a pages job that installs Nix or enters a shell that Nix builds as a break.
- `no-task-reads-markdown@a25dda6425d7`: it names a task or workflow that runs Vale over the pages as a break, and allows Vale when a writer runs it from the shell, which no task or workflow runs. `site:prose` and the job `prose` break it.
- `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`, which is proposed and waits on a person's accept: a pages job runs the command of the site's task with the shell's tools, and a version that the workflow names is held to the shell's.
- `a-tool-runs-in-a-workflow-only-as-one-step-of-its-own-action`: it binds a family tool. bun is no family tool, so its setup step is `oven-sh/setup-bun`.
- `tools-at-their-pinned-versions`: where two files pin one tool, a check fails when they differ.
- `a-check-runs-at-the-gates-that-require-it`: the gate runs `check-static` alone, and no test and no site build runs in a gate (the user, 2026-12-03, in `.config/sluice.toml`). A check that reads the tree's files and runs no test is in `check-static`: `root:licenses` is, while its cases are in `check-fast` alone, and so is flume's `events:schema-generated` (`flumes-gate-checks-flume-events-generated-rust-with-events-schema-generated@bfcafbfbb765`).

## Goals / Non-Goals

**Goals:**

- The workflow builds the site with the bun that the devenv shell pins, with the command of `site:build`, and with no Nix.
- No job of the workflow and no task of the site runs Vale. Vale stays a writer's command in the shell.
- A check that the gate runs fails where the workflow and the shell's pin or `site:build`'s command differ, or where a job or a task runs Vale.

**Non-Goals:**

- The workflow's permissions and concurrency, its `workflow_dispatch` and its push to `main`, and the job `deploy`, do not change.
- The versions of `actions/checkout`, `oven-sh/setup-bun`, `actions/upload-pages-artifact` and `actions/deploy-pages` do not move.
- `site:install` keeps its command. Vale in `devenv.nix`, the shell's `prose` and `diagrams` scripts, `.vale.ini`'s rules, `styles/`, `devenv.yaml` and `devenv.lock` do not change.
- No test and no site build joins the gate.

## Decisions

### 1. No job or task runs Vale

The job `prose` goes, and so does the task `prose` of `site/moon.yml`. The job `build` has no `needs`. Vale stays in the devenv shell at `devenv.nix`'s pin, and a writer runs it as `devenv shell -- prose`. `no-task-reads-markdown` allows that, and it puts what a page says on its writers. `.vale.ini` and `styles/` stay for them, and their comments say that a writer runs Vale and no job or task does.

Paths not taken:

- **Vale from its release in the job, checked by its hash.** That job runs Vale over the pages, which `no-task-reads-markdown` names as a break, however it gets Vale.
- **`site:prose` kept in no layer.** It is still a task that runs Vale over the pages.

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

### 5. The workflow runs on a change to what the build reads

The workflow runs on a push to `main` that touches `site/**`, `docs/diagrams/**` or the workflow itself, and on `workflow_dispatch`. `.vale.ini` and `styles/**` leave its paths, since no job reads them. A move of bun's assert in `devenv.nix` also moves `pages.yml`'s `bun-version`, which `root:pages` holds. So the push that moves the pin touches the workflow, and the workflow runs.

### 6. `root:pages` holds the workflow in the gate, and `root:pages-cases` holds the check

A check that the gate runs holds the workflow's `bun-version` to the shell's (`a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`). The 2026-12-03 ruling keeps tests and site builds out of every gate. A check that reads the tree's files against the shell's versions is no test, so it runs in the gate, and its cases, which are tests, run by hand. `root:licenses` and `root:licenses-cases` are split in the same way.

`check-pages.sh` at the root holds the four requirements of the spec `site-pages`. It is at the root so that `root:format`'s shfmt and shellcheck own it. Its parts:

- It takes the paths of a workflow, a `devenv.nix` and a `site/moon.yml`, and the tree's three files where it is given none. It reads those three files alone, writes nothing and needs no network.
- One function for each requirement reads the three files and prints one line for each break, naming what the scenario names.
- The functions read `pages.yml` line by line as yamlfmt lays it out. A line that is not a comment is one whose first character after its indent is not `#`.
- They read `devenv.nix`'s line `assert pkgs.bun.version == "<version>";`.
- They read the `command` of each task in `site/moon.yml`.

It prints each break as `check-pages: <what>`, exits non-zero where there is one, and says that the files hold otherwise.

`check-pages-cases.sh` holds `check-pages.sh`, with `check-licenses-cases.sh` as its pattern. Its first case runs `check-pages.sh` with no paths, as the gate runs it, and it must pass. Each other case copies the tree's three files into a scratch folder of its own, breaks one of them as a scenario says, and runs `check-pages.sh` on the copies. It must fail, with the line that the scenario names. The script prints each failing case as `check-pages-cases: <case>: <what>`, exits non-zero where one fails, and says that every case holds otherwise. It needs no network.

The root project's tasks run from the workspace root:

- `pages` runs `sh check-pages.sh`, tagged `check-fast` and `check-static`. Its inputs are `/check-pages.sh`, `/.github/workflows/pages.yml`, `/devenv.nix`, `/site/moon.yml` and `/devenv.lock`.
- `pages-cases` runs `sh check-pages-cases.sh`, tagged `check-fast` alone. Its inputs are those of `pages` and `/check-pages-cases.sh`.

Paths not taken:

- **`site:test`.** A script under `site/` is outside treefmt's reach, so no formatter would own it.
- **One task for the check and its cases, in `check-fast` alone.** No check that the gate runs would hold the workflow's `bun-version` to the shell's, which `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools` names as a break.
- **One task in `check-static` that also runs the cases.** The cases are tests, and no test runs in a gate (the user, 2026-12-03).
- **actionlint.** It reads a workflow's syntax and holds no pin.

### 7. The claims that the design rests on

This design is `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8` for eddy's site, with Vale left to the writers by `no-task-reads-markdown@a25dda6425d7`. The claim is proposed and waits on a person's accept. The design proposes no claim of its own.

## Risks / Trade-offs

- [Prose that no check reads deploys] → Vale runs only when a writer runs `prose` from the shell. `no-task-reads-markdown` puts what a page says on its writers, and `.vale.ini` and `styles/` stay for them.
- [npm's registry or GitHub's API for `@agentplot/site-theme` does not answer] → The job fails, and the pages that are served stay as they were. A run of `workflow_dispatch` builds again. The gate depends on neither.
- [A move of nixpkgs' bun at `devenv.lock` fails the shell's evaluation at the assert] → The commit that moves `devenv.lock` moves the assert and `bun-version` together, and `root:pages` fails where it moves only one.
- [A pin moved in one file alone] → `root:pages` fails in the gate, naming the workflow's `bun-version` and `devenv.nix`'s assert, so the move does not land.
- [`root:pages` in the gate's sandbox] → It reads three files of the tree with `sh`, `awk` and `sed`, writes nothing and reaches no network.
- [A package or integration of the site that fails under bun] → `site:build` fails in the shell first, which already runs the build under bun, so the job meets no runtime that a host did not.

## Migration Plan

The landing's push to `main` changes `.github/workflows/pages.yml`, so it runs the new workflow at once. To roll back, revert the landing's commit, and the next push that touches the workflow runs the old one.
