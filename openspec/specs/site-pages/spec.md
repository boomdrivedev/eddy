# site-pages Specification

## Purpose
How `.github/workflows/pages.yml` builds eddy's site for GitHub Pages on a GitHub-hosted runner: with no Nix and no Vale, with the bun that the devenv shell pins, and with the command of the site's build task.

## Requirements

### Requirement: The pages workflow installs no Nix

`.github/workflows/pages.yml` SHALL build eddy's site with no Nix. No line of it that is not a comment SHALL hold `nix`, `cachix` or `devenv`, so no step installs Nix, takes a Nix cache, adds devenv, runs a command of Nix or enters a devenv shell (`nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages@0d6f717edaec`).

#### Scenario: The workflow as it lands

- **WHEN** `root:pages` reads `.github/workflows/pages.yml` line by line
- **THEN** no line that is not a comment holds `nix`, `cachix` or `devenv`, and the task reports nothing of it

#### Scenario: A workflow that installs Nix

- **WHEN** `root:pages-cases` runs `check-pages.sh` on, each in place of the tree's `pages.yml`, a copy with a step `uses: cachix/install-nix-action@v31`, one with a step `uses: cachix/cachix-action@v16`, and one with a step `run: devenv shell -- prose`
- **THEN** `check-pages.sh` fails for each copy, with a line naming the line that holds the word

### Requirement: No job or task runs Vale

No job of `.github/workflows/pages.yml` and no task of `site/moon.yml` SHALL run Vale, and the workflow SHALL run on no push that changes only Vale's rules. No line of the workflow that is not a comment SHALL hold `vale` or `styles/`, and no task of `site/moon.yml` SHALL have a command that holds `vale`. Vale reads the site's pages, so only a writer runs it, from the devenv shell (`no-task-reads-markdown@a25dda6425d7`).

#### Scenario: The workflow and the tasks as they land

- **WHEN** `root:pages` reads `pages.yml` and `site/moon.yml`
- **THEN** no line of `pages.yml` that is not a comment holds `vale` or `styles/`, no task of `site/moon.yml` has a command that holds `vale`, and the task reports nothing of them

#### Scenario: A workflow that runs Vale

- **WHEN** `root:pages-cases` runs `check-pages.sh` on, each in place of the tree's `pages.yml`, a copy with a job `prose` whose step runs `vale src/content/docs`, one whose paths name `.vale.ini`, and one whose paths name `styles/**`
- **THEN** `check-pages.sh` fails for each copy, with a line naming the line that holds `vale` or `styles/`

#### Scenario: A task that runs Vale

- **WHEN** `root:pages-cases` runs `check-pages.sh` on a copy of `site/moon.yml` with a task `prose` whose command is `vale src/content/docs`, with the tree's `pages.yml`
- **THEN** `check-pages.sh` fails, with a line naming the task `prose` and its command

### Requirement: The job build takes the bun that devenv.nix asserts

The job `build` SHALL get bun by a step `oven-sh/setup-bun@v2` whose `bun-version` is the version that `devenv.nix` asserts of nixpkgs' bun, and the devenv shell SHALL take its bun through that assert. So the job installs `site/bun.lock` with the bun that wrote it, and `root:pages`, which the gate runs, fails where the two pins differ (`tools-at-their-pinned-versions@274efe1244ff`, `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`).

#### Scenario: The bun pin as it lands

- **WHEN** `root:pages` reads `pages.yml` and `devenv.nix`
- **THEN** the job `build` has a step that uses `oven-sh/setup-bun@v2` with `bun-version` the version of the line `assert pkgs.bun.version == "<version>";` of `devenv.nix`, and the task reports nothing of it

#### Scenario: A bun pin that differs

- **WHEN** `root:pages-cases` runs `check-pages.sh` on, each in place of the tree's `pages.yml`, a copy whose `bun-version` is a version that `devenv.nix` does not assert, and one with no step that uses `oven-sh/setup-bun@v2`
- **THEN** `check-pages.sh` fails for each copy, with a line naming `bun-version` or `oven-sh/setup-bun@v2`

### Requirement: The job build builds the site as site:build does

The job `build` SHALL install `site/bun.lock`'s packages with `bun install --frozen-lockfile` in `site/`, then run in `site/` the command that `site/moon.yml` gives the task `build`, and upload `site/dist`. That command SHALL be `bun run --bun build`, so the build's scripts and Astro run under bun, never under a Node.js on the runner's `PATH` (`a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`).

#### Scenario: The build as it lands

- **WHEN** `root:pages` reads `pages.yml` and `site/moon.yml`
- **THEN** the job `build` runs `bun install --frozen-lockfile` and then the command of the task `build`, `bun run --bun build`, each with `working-directory: site`, and uploads `site/dist`, and the task reports nothing of it

#### Scenario: A build that is not the task's

- **WHEN** `root:pages-cases` runs `check-pages.sh` on, each in place of the tree's `pages.yml`, a copy whose build step runs `bun run build`, and one whose install step runs `bun install` with no `--frozen-lockfile`
- **THEN** `check-pages.sh` fails for each copy, with a line naming the step of the job `build`

#### Scenario: A build under the runner's Node.js

- **WHEN** `root:pages-cases` runs `check-pages.sh` on a copy of `site/moon.yml` whose task `build` runs `bun run build`, with the tree's `pages.yml`
- **THEN** `check-pages.sh` fails, with a line naming the task `build` and `--bun`
