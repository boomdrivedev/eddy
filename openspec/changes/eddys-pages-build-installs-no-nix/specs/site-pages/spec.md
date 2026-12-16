# Spec Delta

## Purpose

How `.github/workflows/pages.yml` checks and builds eddy's site for GitHub Pages on a GitHub-hosted runner: with no Nix, with the Vale and the bun that the devenv shell pins, and with the commands of the site's own tasks.

## ADDED Requirements

### Requirement: The pages workflow installs no Nix

`.github/workflows/pages.yml` SHALL check and build eddy's site with no Nix. No line of it that is not a comment SHALL hold `nix`, `cachix` or `devenv`, so no step installs Nix, takes a Nix cache, adds devenv, runs a command of Nix or enters a devenv shell (`nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages@0d6f717edaec`).

#### Scenario: The workflow as it lands

- **WHEN** `root:pages` reads `.github/workflows/pages.yml` line by line
- **THEN** no line that is not a comment holds `nix`, `cachix` or `devenv`, and the task reports nothing of it

#### Scenario: A workflow that installs Nix

- **WHEN** `root:pages` reads, each in place of the tree's `pages.yml`, a copy with a step `uses: cachix/install-nix-action@v31`, one with a step `uses: cachix/cachix-action@v16`, and one with a step `run: devenv shell -- prose`
- **THEN** it reports a line for each copy, naming the line that holds the word

### Requirement: The job prose takes the Vale that devenv.nix pins

The job `prose` SHALL fetch Vale's release for x86_64 Linux at the version `devenv.nix` gives as `valeVersion`, and SHALL fail before Vale runs where the archive's SHA-256 is not the hash `devenv.nix` gives that release, its `Linux_64-bit` asset, so the job runs the Vale of the devenv shell (`tools-at-their-pinned-versions@274efe1244ff`).

#### Scenario: The pin as it lands

- **WHEN** `root:pages` reads `pages.yml` and `devenv.nix`
- **THEN** the job `prose` names Vale's version as `devenv.nix`'s `valeVersion` and its hash as `devenv.nix`'s hash of the `Linux_64-bit` asset, checks the fetched archive against that hash with `sha256sum`, and the task reports nothing of it

#### Scenario: A pin that differs

- **WHEN** `root:pages` reads, each in place of the tree's `pages.yml`, a copy whose Vale version is not `devenv.nix`'s `valeVersion`, and one whose Vale hash is not `devenv.nix`'s hash of the `Linux_64-bit` asset
- **THEN** it reports a line for each copy, naming Vale's version or Vale's hash, the workflow's value and `devenv.nix`'s

### Requirement: The job prose checks the prose as site:prose does

The job `prose` SHALL run, in `site/`, the command that `site/moon.yml` gives the task `prose`, so the job checks the pages that `site:prose` checks, with the rules of `.vale.ini`.

#### Scenario: The command as it lands

- **WHEN** `root:pages` reads `pages.yml` and `site/moon.yml`
- **THEN** the job `prose` has a step that runs the command of the task `prose` with `working-directory: site`, and the task reports nothing of it

#### Scenario: A check that is not the task's

- **WHEN** `root:pages` reads a copy of `pages.yml` whose job `prose` runs `vale .` in place of the command of the task `prose`
- **THEN** it reports a line naming the job `prose` and the task's command

### Requirement: The job build takes the bun that devenv.nix asserts

The job `build` SHALL get bun by a step `oven-sh/setup-bun@v2` whose `bun-version` is the version that `devenv.nix` asserts of nixpkgs' bun, and the devenv shell SHALL take its bun through that assert. So the job installs `site/bun.lock` with the bun that wrote it, and a check fails where the two pins differ (`tools-at-their-pinned-versions@274efe1244ff`).

#### Scenario: The bun pin as it lands

- **WHEN** `root:pages` reads `pages.yml` and `devenv.nix`
- **THEN** the job `build` has a step that uses `oven-sh/setup-bun@v2` with `bun-version` the version of the line `assert pkgs.bun.version == "<version>";` of `devenv.nix`, and the task reports nothing of it

#### Scenario: A bun pin that differs

- **WHEN** `root:pages` reads, each in place of the tree's `pages.yml`, a copy whose `bun-version` is a version that `devenv.nix` does not assert, and one with no step that uses `oven-sh/setup-bun@v2`
- **THEN** it reports a line for each copy, naming `bun-version` or `oven-sh/setup-bun@v2`

### Requirement: The job build builds the site as site:build does

The job `build` SHALL install `site/bun.lock`'s packages with `bun install --frozen-lockfile` in `site/`, then run in `site/` the command that `site/moon.yml` gives the task `build`, and upload `site/dist`. That command SHALL be `bun run --bun build`, so the build's scripts and Astro run under bun, never under a Node.js on the runner's `PATH`.

#### Scenario: The build as it lands

- **WHEN** `root:pages` reads `pages.yml` and `site/moon.yml`
- **THEN** the job `build` runs `bun install --frozen-lockfile` and then the command of the task `build`, `bun run --bun build`, each with `working-directory: site`, and uploads `site/dist`, and the task reports nothing of it

#### Scenario: A build that is not the task's

- **WHEN** `root:pages` reads, each in place of the tree's `pages.yml`, a copy whose build step runs `bun run build`, and one whose install step runs `bun install` with no `--frozen-lockfile`
- **THEN** it reports a line for each copy, naming the step of the job `build`

#### Scenario: A build under the runner's Node.js

- **WHEN** `root:pages` reads a copy of `site/moon.yml` whose task `build` runs `bun run build`, with the tree's `pages.yml`
- **THEN** it reports a line naming the task `build` and `--bun`
