# site-release Specification

## Purpose
How eddy's site becomes a version of timber's and reaches its Worker at eddy.boomdrive.dev: the policy that declares it, the pool that builds its archive, the workflows that may run, and the one bun that builds it.

## Requirements

### Requirement: timber's policy declares the site alone

`.config/timber.toml` SHALL declare one component, `site`, whose one output is `eddy-site.tar.gz`, projected as a `file`, with the prefix `site-v`, and `[build.outputs]` SHALL build that output by `site:release` alone. The component SHALL name no `setup`, since the pool builds its output (`a-site-is-a-component-that-timber-publishes-and-applies@49a3c060963d`).

#### Scenario: The policy as it lands

- **WHEN** `root:release` reads `.config/timber.toml`
- **THEN** it finds that one component, output and task, and reports nothing of them

#### Scenario: A policy of another component

- **WHEN** `root:release-cases` gives, each in a copy of the tree, no policy, a file that is not TOML, a second component, the output `site.tar.gz`, the prefix `v`, the archive built by `site:build`, and a component with `setup = "proto"`
- **THEN** `check-release.sh` fails for each, naming `.config/timber.toml` and what differs

### Requirement: The component's paths hold every file its archive is built from

The component's paths SHALL be `site/**`, `docs/diagrams/diagrams.py`, `.moon/**` and `.prototools`, and each file that `site:release` names among its inputs SHALL lie under one of them, so a landing that changes the site makes a version of it and any other landing makes none (`a-components-paths-hold-every-file-its-release-is-built-from@bffd7b8b4ee9`).

#### Scenario: The paths as they land

- **WHEN** `root:release` reads the policy's paths and the inputs of `site:release` in `site/moon.yml`
- **THEN** each input lies under a path, and the task reports nothing of them

#### Scenario: A path left out or added

- **WHEN** `root:release-cases` gives, each in a copy of the tree, the paths without `docs/diagrams/diagrams.py`, the paths with `openspec/**`, and a `site:release` whose inputs leave out `/docs/diagrams/diagrams.py`
- **THEN** `check-release.sh` fails for each, naming the path or the input

### Requirement: A version counts by main's provenance and the pool's verdict

`[signers.main]` SHALL be `timber.yml` on main, for provenance and promotion, and `[signers.forge]` SHALL be `sluice.yml` on main, for the verdict of `site:release` alone. `[acceptance]` SHALL require a provenance that `main` signed and a verdict of `site:release` that `forge` signed (`timber-signs-in-a-ci-job-by-its-workflow-identity@35cbbb36cbfa`).

#### Scenario: The signers as they land

- **WHEN** `root:release` reads the policy's signers and acceptance
- **THEN** it finds those two signers and those two requirements, and reports nothing of them

#### Scenario: Another signer

- **WHEN** `root:release-cases` gives, each in a copy of the tree, a `main` that lists `pages.yml`, a `forge` on `refs/heads/beta`, a `forge` whose checks leave out `site:release`, and an acceptance without each of its two requirements
- **THEN** `check-release.sh` fails for each, naming the signer or the requirement

### Requirement: The site's Worker follows beta at eddy.boomdrive.dev

`[installations.site.live]` SHALL follow `beta`, run by `ci = "github-actions"` with `setup = "proto"`, and deploy `eddy-site.tar.gz` through `cloudflare_workers` from `site/`, whose `wrangler.jsonc` SHALL name the Worker `eddy-site` and the one custom domain `eddy.boomdrive.dev`, and hold no account and no key (`boomdrives-own-sites-deploy-to-cloudflare-workers-through-timber@239a34727949`).

#### Scenario: The installation as it lands

- **WHEN** `root:release` reads the installation and `site/wrangler.jsonc`
- **THEN** it finds that channel, setup, archive, folder, Worker and domain, and reports nothing of them

#### Scenario: Another installation

- **WHEN** `root:release-cases` gives, each in a copy of the tree, an installation that follows `stable`, one with no `setup`, one with no `archive`, a Worker named `site`, a route of `boomdrive.dev`, and a `wrangler.jsonc` with an `account_id`
- **THEN** `check-release.sh` fails for each, naming the file and what differs

### Requirement: The pool builds the archive for each gate

`.config/sluice.toml` SHALL name one pool, `forge`, with a runner for `linux-x64` alone and `setup = "proto"`. main and `bolt/*` SHALL each require `site:release` on `linux-x64`, placed on `forge` alone, and trust `forge` beside `sessions`. Every other check that they require SHALL be placed on the hosts (`a-policy-lists-where-a-check-may-run@840893b4924b`).

#### Scenario: The gates as they land

- **WHEN** `root:release` reads `.config/sluice.toml`
- **THEN** it finds that pool, those places and both gates, and reports nothing of them

#### Scenario: A gate that builds elsewhere

- **WHEN** `root:release-cases` gives, each in a copy of the tree, a pool with a macOS runner, a pool with no `setup`, `site:release` placed on the hosts, `#check-static` placed on `forge`, and each branch without `site:release` in turn and without `forge` in its `trust` in turn
- **THEN** `check-release.sh` fails for each, naming `.config/sluice.toml` and the table

### Requirement: The workflows are timber's one and the pool's two

`.github/workflows/` SHALL hold `timber.yml`, `sluice.yml` and `sluice-pr.yml` and no other file. `timber.yml` SHALL hold one job of one step, timber's action. Each step of sluice's action SHALL name the commit that the pool's `action` names. No line that is not a comment SHALL install Nix or name `SLUICE_APP_ID` or `SLUICE_APP_KEY` (`every-merge-and-each-deploy-runs-one-timber-workflow@285f9e892b47`).

#### Scenario: The workflows as they land

- **WHEN** `root:release` reads `.github/workflows/`
- **THEN** it finds those three files in that form, and reports nothing of them

#### Scenario: Another workflow or another step

- **WHEN** `root:release-cases` gives, each in a copy of the tree, a `pages.yml`, no `sluice-pr.yml`, a `timber.yml` with a second job, one with a step that runs a command, a `sluice.yml` whose action is at `v1`, one that names `secrets.SLUICE_APP_KEY`, and one with a step `cachix/install-nix-action@v31`
- **THEN** `check-release.sh` fails for each, naming the file and what it holds

### Requirement: The pool's build reaches timber's store

The job `checks` of `sluice.yml` SHALL run one step of the repository's own after sluice's, `boomdrivedev/timber-action/push`, on the checkout that the checks ran in, with `packages: write`, so a publish finds the archive that the verdict names and builds nothing (`a-publish-with-verdicts-asks-the-build-seam-for-nothing@6c7560548546`).

#### Scenario: The push as it lands

- **WHEN** `root:release` reads the job `checks`
- **THEN** it finds that one step between the two lines that `sluice init actions` keeps for it, and reports nothing of it

#### Scenario: No push

- **WHEN** `root:release-cases` gives a copy of the tree whose `sluice.yml` has no such step, and one whose job `checks` has no `packages: write`
- **THEN** `check-release.sh` fails for each, naming `sluice.yml` and the job

### Requirement: The site is built with one pinned bun

`.prototools` SHALL pin bun to one version, and `devenv.nix` SHALL take nixpkgs' bun through an assert of the version that it reads from `.prototools`, naming none itself. `site:build` and `site:release` SHALL run each script of the build by `bun <file>`, never through `bun run` or a `node` on `PATH` (`tools-at-their-pinned-versions@274efe1244ff`).

#### Scenario: The pin as it lands

- **WHEN** `root:release` reads `.prototools`, `devenv.nix` and `site/moon.yml`
- **THEN** it finds one exact version, the assert that reads it, and those commands, and reports nothing of them

#### Scenario: A second pin or another runtime

- **WHEN** `root:release-cases` gives, each in a copy of the tree, a `.prototools` with no bun, one with `bun = "latest"`, a `devenv.nix` whose assert names a version, a `site:release` that runs `bun run build`, and a `site:build` that runs `node scripts/diagrams.mjs`
- **THEN** `check-release.sh` fails for each, naming the file and the pin or the command

### Requirement: No job or task runs Vale

No workflow and no task of `site/moon.yml` or `moon.yml` SHALL run Vale. Vale reads the site's pages, so only a writer runs it, from the devenv shell (`no-task-reads-markdown@a25dda6425d7`).

#### Scenario: The jobs and tasks as they land

- **WHEN** `root:release` reads the workflows and both `moon.yml` files
- **THEN** no line that is not a comment holds `vale`, in any case, and the task reports nothing of them

#### Scenario: A task that runs Vale

- **WHEN** `root:release-cases` gives a copy of the tree whose `site/moon.yml` has a task `prose` that runs `vale src/content/docs`, and one whose `sluice.yml` has a step that runs `vale`
- **THEN** `check-release.sh` fails for each, naming the file and the line
