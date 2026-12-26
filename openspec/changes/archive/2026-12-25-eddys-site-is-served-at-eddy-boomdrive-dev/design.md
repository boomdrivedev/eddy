# Design

## Context

See `proposal.md` for why. The example is headwater at main `b08ce81a3`: its component `site`, `site/wrangler.jsonc`, the installation `site.live`, its pool and its `check-release.sh`. eddy differs in three ways that shape this design:

- eddy publishes nothing but its site, so its policy has one component, and `timber.yml` passes no GitHub release's token.
- eddy's build draws its diagrams first: `site/scripts/diagrams.mjs` runs `docs/diagrams/diagrams.py` under python3, so the archive is built from a file outside `site/`.
- eddy's checks run in sluice's sandbox with the network of the host alone (`.config/sluice.toml`, `[executor]`).

The statement, `design/eddy/requirements.md` in boomdrivedev/blueprints, has no clause on the site or its deploy, so this design relies on none and departs from none. It relies on the claims of Boom that the specs cite.

What was read and tried on 2026-12-25:

- timber v0.37.0 knows no `setup` on a component, and its publish refuses an output whose task no verdict names. So a check builds the archive.
- `moon run site:build` under `sluice exec` fails today: `bun run` runs `node` by a shim that it writes outside what the sandbox lets it write. `bun scripts/diagrams.mjs`, then `bun ./node_modules/astro/bin/astro.mjs build`, builds every page there.
- `boomdrivedev/timber-action@v1` installs timber 0.24. A newer timber's `timber init actions` writes credential lines that this action refuses, and then the publish stops (boomdrive-ops).
- sluice reads a branch's gate from the branch's current revision, never from the candidate (`a-branchs-gate-is-read-from-its-current-revision@53ce3bf5686b`).

## Goals / Non-Goals

**Goals:**

- A landing on main that changes the site makes a version, and that version goes live at `https://eddy.boomdrive.dev`.
- One check in the static layer reads all that the repository declares of this, with no key and no network.

**Non-Goals:**

- A preview of each bolt. The decision on where the sites deploy names one; neither the example nor the brief has it, and it needs a key and an environment of its own.
- A component, a GitHub release or a changelog for eddy itself, which has no code yet.
- The pages' words beyond the addresses and the old design books, and the links at `github.com`.
- The environment `live`, its key, and the end of GitHub Pages: ops does each (Migration Plan).

## Decisions

### 1. The pool builds the archive, and every other check stays on the hosts

The policy of sluice takes headwater's shape:

- `[systems]` names `macos-arm64` and `linux-x64`, and the signer `sessions` claims `macos-arm64` alone.
- `[signers.forge]` is `sluice.yml` on `refs/heads/main`. `[pools.forge]` names that workflow, the action's commit `75d2ebbfb17e05ddce3367d74c13dc93c9114bbe` (v2.0.0), the runner `ubuntu-24.04` for `linux-x64`, and `setup = "proto"`.
- `[place]` puts `#check-static`, `#check-openspec` and `#check-fast` on the hosts and `"site:release" = ["forge"]`, so the archive is built on `linux-x64` by the pool alone and never on a host.
- main and `bolt/*` add `site:release` to `require`, `forge` to `trust`, `systems = ["macos-arm64"]`, and `systems_for` with `site:release` on `linux-x64`. Their `timeout` goes from 10 to 20 minutes, as headwater's, so the runner has time to install its tools.

This puts a build in a gate that ran none, and uses GitHub's machine for a check, which an earlier choice left out. The person approved it on 2026-12-25.

- Not taken: the publish builds the archive under a `setup` of the component. timber and its action do not have it yet.
- Not taken: deneb builds the archive. Nothing pushes a host's build to timber's store after a landing, so the publish would not find it.

### 2. `site:release` runs each script by bun itself, then the link check, then packs

The task's script stops at the first failure (`set -e`) and runs, in `site/`:

1. `bun install --frozen-lockfile --production`, which leaves out Wrangler, since timber's apply installs it from the same lockfile.
2. `bun scripts/diagrams.mjs`.
3. `bun ./node_modules/astro/bin/astro.mjs build`.
4. `bun scripts/links.mjs dist`.
5. `tar -czf eddy-site.tar.gz -C dist .`

Its output is `eddy-site.tar.gz`, it shares the mutex `astro`, and it carries no layer's tag, since each gate names it. python3 is the runner's own: `diagrams.py` imports the standard library alone. `site:build` runs steps 2 and 3 with `~:install` before them, so a host builds the pages with no network.

What `check-pages.sh` guarded, a build with the pinned bun, holds this way: `.prototools` has the one pin, the pool's proto installs it, and `devenv.nix` asserts nixpkgs' bun against it. No `bun run` and no `node` starts a script of the build, so no Node.js of a runner can.

- Not taken: `bun run --bun build`, which the sandbox refuses.
- Not taken: proto's bun in the devenv shell in place of nixpkgs'. The assert keeps the two equal, as headwater does.

### 3. The archive and the Worker carry eddy's name

The archive is `eddy-site.tar.gz`, and the installation names it with `archive`. The drive's repositories publish files under one space of names, and GitHub refused another tool's `site.tar.gz` because a repository held that name already. The Worker is `eddy-site`. Its one route is the custom domain `eddy.boomdrive.dev`, and `assets.not_found_handling` is `404-page`. Wrangler is a development dependency at headwater's version, `4.176.0`.

### 4. sluice writes the pool's workflows, and `timber.yml` is written by hand

`sluice init actions` writes `sluice.yml` and `sluice-pr.yml` in the working copy, at the commit that the pool's `action` names. They name no environment and no secret of sluice's. Two things in the job `checks` of `sluice.yml` are by hand, as in the example:

- `packages: write`;
- between sluice's two lines, the step `boomdrivedev/timber-action/push@v1`, which runs where the checks left a checkout, whatever they came to.

`timber.yml` is a copy of headwater's at main `b08ce81a3`, without the line `headwater-releases` and the comment on it, since eddy makes no GitHub release. It keeps `uses: boomdrivedev/timber-action@v1`, the input `registry`, and `credentials` with the one line `${{ secrets.TIMBER_CREDENTIALS }}`. Its permissions stay too: `contents: write` is what a publish pushes the version's tag with, so `contents: read` would stop it, and the file grants nothing wider. Its head comment says that the file is written by hand and that no one runs `timber init actions` here, and why. `root:release` holds its form, and no check compares it with what `timber init actions` writes.

- Not taken: `timber init actions`. The timber on a host is newer than the one that the action installs, and the file that it writes stops the publish.

### 5. One check reads the declaration, in the static layer

`check-release.sh` takes a folder, the tree unless given, and prints each break as one line, `release: <file>: <what>`. It reads TOML through python3's `tomllib` and jq, both of the devenv shell, `wrangler.jsonc` with its comments taken out, and the workflows line by line as yamlfmt lays them out. It holds every requirement of `site-release`, and of `site-links` the one on the tracked files. `root:release` runs it, tagged `check-static` and `check-fast` (`a-check-that-reads-only-a-changes-declaration-is-in-the-static-layer@853f13563156`). `root:release-cases` runs `check-release-cases.sh`, which plants each break of the specs in a scratch copy, tagged `check-fast` alone, since no test runs in a gate.

- Not taken: headwater's reading of TOML by `nix eval`. It needs a dummy store and four folders of its own, and python3 is in the shell already.

### 6. The link check reads built pages, and no task reads Markdown

`site/scripts/links.mjs` reads the HTML of a folder with bun's `HTMLRewriter`, and eddy's address from site-theme's family list. `site:links` runs it on `dist` after `site:build`. `site:release` runs it before the pack, so each gate refuses a page that links an old address, whether the page or the theme wrote it.

A README and `CLAUDE.md` are Markdown, and `no-task-reads-markdown@a25dda6425d7` lets no task read one for its words. So no check covers those: this change takes their links out, and their writers keep them out. `root:release` refuses an old address in every other tracked file outside `openspec/`, whose archive keeps what past changes said.

- Not taken: a check that greps the Markdown files, which breaks that rule.

### 7. The old design books go, and the design is linked at its public repository

The start page's action "Read the design" goes to the site's own page `/design/`. That page, `README.md` and `CLAUDE.md` name boomdrivedev/blueprints, where `design/capture/design.md`, `design/capture/plan.md` and the statement `design/eddy/requirements.md` are, and link no book.

### 8. site-theme is pinned by its commit

`package.json` names `github:boomdrivedev/site-theme#f60b55b45709e058a533341c6c2b7f83c9c0ea6d`, which is on site-theme's main. The theme's banner then links no design book, and its list gives eddy `https://eddy.boomdrive.dev/`.

## Risks / Trade-offs

- [No task on a host can run `site:release`, since its install reaches the registry] → `site:build` and `site:links` run the same scripts on a host, `root:release` holds the task's text, and the first run on the pool is the proof of the rest.
- [Once the bolt holds this change, its gate asks for `site:release`, and nothing can start it: GitHub starts `sluice.yml` by dispatch only once the file stands on main] → no further change and no fix goes to the bolt. What the change needs is fixed in its own place before it lands on the bolt, and the bolt goes to main whole, in one landing.
- [The key in `live` can change every Worker of production's account] → the environment admits main alone, and no job of a bolt names it.
- [A flood or an outage of GitHub's runners stops landings that change the site] → sluice blames no submission and tries again; landings that change nothing of the site need no pool.

## Migration Plan

Before the build of this change starts:

1. The person approves the pool of Decision 1. Done: the person said yes on 2026-12-25.

Before the bolt goes to main. The person does steps 3 and 4 together, from one card of ops':

2. The commit of site-theme that Decision 8 pins is on its main. Done.
3. boomdrivedev/eddy has the GitHub environment `live`, which admits main alone, with the secret `TIMBER_CREDENTIALS` holding the line `cloudflare-sites=<the key>`. Today it has no such environment.
4. boomdrivedev/eddy has a variable `TIMBER_REGISTRY` of its own, `ghcr.io/boomdrivedev/timber/boomdrive`, as headwater and millpond have since 2026-12-22. Without it eddy's jobs read the organization's, `ghcr.io/boomdrivedev/timber`, where the store refused the first site version of both (`DENIED`, runs 50633200646 and 50530353957).

The two landings on main:

5. The bolt lands on main whole, in one landing. main's gate of before judges it, and that gate does not ask for `site:release`. So no verdict covers the archive, and the run of `timber.yml` fails: the publish refuses the site, naming `eddy-site.tar.gz` and `site:release`. Until the first version, a run that `timber.yml` gets by dispatch can fail too, since the channel is empty. These failures are expected, and the address does not answer yet.
6. The next landing on main is the first that main's new gate judges. The pool builds the archive, timber publishes the first version, and the installation deploys it. That landing is the chore `eddys-pages-say-team-where-they-said-partition`, which waits for this change to be on main. It changes the words of pages, which are inputs of `site:release`, so sluice asks the pool for the build.

The proof that this change works, `https://eddy.boomdrive.dev` answering with the site, comes after the landing of step 6, never after that of step 5.

headwater and millpond went the same way. Their changes landed whole, as #44 (`06fd50a4`) and #31 (`39a17b47`), under gates that asked for `#check-static` alone, and both publishes refused the site for want of the verdict. The tag `site-v0.1.0` of each is on the next landing, #45 (`0ce8b48f`) and #33 (`3b707ad6`), which each changed `.config/sluice.toml` alone. The store then refused the files of both, as step 4 says.

After `https://eddy.boomdrive.dev` answers:

7. Ops turns GitHub Pages off in the repository's settings. `https://boomdrivedev.github.io/eddy/` still answers today, and the end of `pages.yml` does not take it down. `https://agentplot.github.io/eddy/` answers 404 already.

To go back: a person moves the channel `beta` of `site` to the version before. Before the first version there is nothing to go back to, and the old address answers until step 7.
