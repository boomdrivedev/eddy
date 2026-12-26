# Verify

The verify stage checked `change/eddys-site-is-served-at-eddy-boomdrive-dev` at `0919373` against `bolt/eddys-site-is-served-from-cloudflare` at `f2f0aa5`, on 2026-12-25. The bolt's checks pass, OpenSpec finds every task done and the change valid, and the work meets each requirement of the specs `site-release` and `site-links`. Nothing found sends the change back. The findings that wait for someone are under "Findings".

## The bolt's checks

`sluice exec bolt/eddys-site-is-served-from-cloudflare` ran once and exited 0. It recorded 7 results for `0919373`.

| task | outcome |
|---|---|
| `root:format` | passed: 37 files formatted, 0 changed |
| `root:release` | passed, and says what holds |
| `root:commits` | passed |
| `root:openspec` | passed: 1 spec and 1 open change, valid as it would archive |
| `site:format`, `site:lint` | passed |
| `site:typecheck` | passed: 0 errors, 0 warnings, 0 hints, after `site:install` |

`site:release` did not run: it needs the pool, which has never run for this repository.

## OpenSpec

- `openspec instructions apply --change eddys-site-is-served-at-eddy-boomdrive-dev --json` reports `all_done`, 17 of 17 tasks.
- `openspec validate eddys-site-is-served-at-eddy-boomdrive-dev --strict` says that the change is valid.

## The install that runs no package's script

In the gate, `site:install` found its packages installed already and changed nothing, so that run does not show task 2.7. A copy of the tracked files with no `node_modules` does. In sluice's sandbox, with no `node` on `PATH`, `site/scripts/install.sh` installed 447 packages, wrangler among them. In that copy the type check then gave 0 errors, and the site's build made 6 pages.

## The specs against the work

- **The tree as it lands.** `root:release` passed in the gate, which is that scenario of each requirement of `site-release` and of the tracked files in `site-links`.
- **The broken copies.** `check-release-cases.sh` and `links.test.mjs` were read against the scenarios, and have a case for each break that they name. This stage did not run `root:release-cases` or `site:links-test`: neither is in the gate, and the apply stage ticked their tasks on their pass.
- **The built pages.** `links.mjs` passed on the 6 pages of the fresh build above: each is canonical under `https://eddy.boomdrive.dev/`, and none has a link under `/eddy` or to an old address.
- **`site-pages`.** `pages.yml`, its check, its cases and their tasks are gone.

## What the sections below rest on

An earlier verify wrote them, at `160aa08`, and this one did not repeat their work. Since then, outside `openspec/`, only `site/scripts/install.sh` and `CLAUDE.md` changed. `site:release` does not run that script: it has an install of its own. That verify also found that `timber.yml` differs from headwater's at `b08ce81a3` by the head comment and the line `headwater-releases` alone.

## The pool's first run, against headwater's main (`686cadb1`)

| difference | why it does no harm |
|---|---|
| `sluice.yml`: one word of a comment | no step differs |
| `sluice-pr.yml`: one system in the matrix, not three | eddy builds no program |
| `[executor]` is `sandbox` with `network = "localhost"`; headwater names none | on a GitHub-hosted runner sluice's action passes `--own-machine`, and sluice then runs the checks under the open executor, with the network. sluice's, flume's and boom's policies name the same sandbox and the same action, and their sites have versions |
| one pool system, no `pool-macos-arm64` | the pool's one task is `site:release`, on `linux-x64` |
| `require` without `#check-fast`, `nix:build` and the `cli:dist` tasks | eddy has no such output, and no test runs in its gate |
| `parallel = 2`, not 4 | speed alone |
| `.prototools` without rust, zig and cargo-zigbuild | the task runs none of them; moon and bun are pinned, and proto is `0.63.1` in both |
| `site:release` begins with `set -e` | a failed step stops before the pack |
| `site:release` draws the diagrams with python3 | the script imports the standard library alone, and sluice's own site draws its diagrams with the runner's python3 on such a pool |
| `site:release` checks the links before the pack | it imports site-theme's family list, a dependency that `--production` keeps |
| site-theme by a commit, not by the tag `v0.1.3` | the commit is on site-theme's main, and `bun.lock` locks it |
| `docs/diagrams/diagrams.py` among the paths and the inputs | the archive is built from it |
| one component, one verdict, no GitHub release | eddy publishes its site alone |

`setup = "proto"`, `[place]` and `systems_for` for `site:release`, the action's commit and the pushing step are headwater's. The name `eddy-site.tar.gz` is one from end to end: the task's `tar` and `outputs`, the component's `outputs` and `projections`, `[build.outputs]`, and the installation's `archive`.

## The archive, as timber reads it

The offline steps of `site:release` ran under `sluice exec main`, and the archive was unpacked as the adapter `cloudflare_workers` of timber v0.24.6, which `timber-action@v1` installs, unpacks it.

- It holds 111 files. The largest is 175 KB.
- `index.html` and `404.html` are at its root, which `404-page` needs.
- It has no absolute path, no `..`, no link, no dotfile, no home path and no mail.
- Unpacked, it equals `dist`.
- The adapter runs in `folder = "site"` of the checkout at the version's revision, where `wrangler.jsonc`, `package.json` and `bun.lock` are, and `bun.lock` locks wrangler `4.176.0`.

The install from the registry, the build on Linux, the push to the store and the deploy were not run.

## One line changed in each file that root:release holds

16 lines were changed, each in a copy of its own: 4 in `timber.toml`, 3 in `sluice.toml`, 1 in `wrangler.jsonc`, 1 in `timber.yml`, 2 in `sluice.yml`, 1 in `sluice-pr.yml`, 1 in `.prototools`, 1 in `devenv.nix` and 2 in `site/moon.yml`. `root:release` failed for all 16 with a line that names the break. For another action's commit in `sluice.toml`, the lines stand under the two workflows and name `sluice.toml` in their words.

10 more changes, which no requirement names, passed unseen (finding 2).

## Findings

None is a break of the specs.

1. **The address in the README does not answer on the day of the landing.** `README.md` gives `https://eddy.boomdrive.dev` as the site, and `site/README.md` and `CLAUDE.md` say that the site is there. It does not resolve today, and the design's Migration Plan has it answer only after the landing that follows the bolt's. Task 4.1 asks for these words. The old Pages address still answers.
2. **`root:release` does not see every line that a deploy needs.** It passes with another credential name in `timber.toml`; `not_found_handling` changed; in `timber.yml`, `contents: read`, `packages: read`, another secret or another branch; in `sluice.yml`, another registry or no `id-token: write`; another runner in `sluice-pr.yml`; and `moon = "latest"`. Each of these lines is right today. `timber.yml`'s comment says "root:release holds this form", which is more than the check does.
3. **`github.com/agentplot/blueprints` is dead (404).** No page and no README links it. It is the `link:` of each rule in `styles/Eddy/*.yml`, 19 files, and a comment of `.vale.ini` names the repository.
4. **"agentplot" where boomdrivedev is meant.** `README.md` ("one of agentplot's tools"), the text `agentplot/eddy` on the design page, and `org` in `.config/kit.toml`. The links to `github.com/agentplot/eddy` on the start page, the design page, the bar's icon and each page's edit link are forwarded and work.
5. **Two descriptions still name the design book**, as a reader of the diagrams: `devenv.nix` (`scripts.diagrams`) and the head of `docs/diagrams/diagrams.py`.

Every other outside link of the built pages answers 200 to a reader who is not signed in, the three pages in boomdrivedev/blueprints among them.

No tracked file holds a client's name, a person's mail, a path of a home folder or an account's number. The commits carry their author's mail in the sign-off that CONTRIBUTING.md asks for.

The environment `live`, its secret and the variables `TIMBER_REGISTRY` and `TIMBER_DRIVE` are on GitHub, and this stage did not read them.
