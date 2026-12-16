# Verify

The verify stage checked `change/eddys-pages-build-installs-no-nix` at `d2a8b20` against `bolt/eddys-pages-are-built-without-nix` at `86b19bb`, on 2026-12-16. The checks pass, OpenSpec finds every task done and the change valid, and the work meets each requirement and scenario of the spec `site-pages`.

## The bolt's checks

`sluice exec bolt/eddys-pages-are-built-without-nix` ran the checks that the branch's changes affect, once. Every one passed:

| task | outcome |
|---|---|
| `root:format` | passed: 37 files formatted, 0 changed |
| `root:licenses` | passed |
| `root:pages` | passed: "the Pages workflow and the site's tasks hold site-pages" |
| `site:format` | passed |
| `site:lint` | passed |
| `site:install` | ran as the dependency of `site:typecheck` |
| `site:typecheck` | passed: 0 errors, 0 warnings, 0 hints |

sluice recorded the 6 results under their keys for `d2a8b20`.

## OpenSpec

- `openspec instructions apply --change eddys-pages-build-installs-no-nix --json` reports `all_done`, with 6 of 6 tasks complete.
- `openspec validate eddys-pages-build-installs-no-nix --strict` says that the change is valid.

## The spec site-pages against the work

`root:pages-cases`, which the scenarios name, was run once by hand (`devenv shell -- moon run root:pages-cases`). It said "all 13 cases hold": the tree's files, and the 12 broken copies that the scenarios name.

### The pages workflow installs no Nix

- **The workflow as it lands.** No line of `.github/workflows/pages.yml` that is not a comment holds `nix`, `cachix` or `devenv`. The job `prose` is gone, and with it the Nix install, devenv's cache, `nix profile add` and `devenv shell`. `root:pages` reports nothing.
- **A workflow that installs Nix.** The cases add `cachix/install-nix-action@v31`, `cachix/cachix-action@v16` and `run: devenv shell -- prose`. Each fails with the line that holds the word.

### No job or task runs Vale

- **The workflow and the tasks as they land.** No line of the workflow that is not a comment holds `vale` or `styles/`. The paths `.vale.ini` and `styles/**` are gone. `site/moon.yml` has no task `prose`, and no command of its tasks holds `vale`.
- **A workflow that runs Vale.** The cases add a job `prose` that runs `vale src/content/docs`, a path `.vale.ini` and a path `styles/**`. Each fails with the line that holds `vale` or `styles/`.
- **A task that runs Vale.** The case adds the task `prose` to `site/moon.yml`. It fails with "the task prose runs Vale: vale src/content/docs".

### The job build takes the bun that devenv.nix asserts

- **The bun pin as it lands.** `devenv.nix` binds `bun` through `assert pkgs.bun.version == "1.4.2";`, and `packages` takes that `bun`. The job `build` uses `oven-sh/setup-bun@v2` with `bun-version: 1.4.2`.
- **A bun pin that differs.** The cases change `bun-version` to `0.0.1`, and drop the setup-bun step. Each fails, naming `bun-version` or `oven-sh/setup-bun@v2`.

### The job build builds the site as site:build does

- **The build as it lands.** The job `build` has no `needs`. In `site/`, it runs `bun install --frozen-lockfile` and then `bun run --bun build`. Then it uploads `site/dist` with `actions/upload-pages-artifact@v3`. `site:build` runs `bun run --bun build` with `deps: ['~:install']`.
- **A build that is not the task's.** The cases change the build step to `bun run build`, and remove `--frozen-lockfile` from the install. Each fails, naming the step of the job `build`.
- **A build under the runner's Node.js.** The case changes `site:build` to `bun run build`. It fails with "the task build runs bun run build, not bun run --bun build".

## The tasks and the design against the work

- **1.1.** `devenv.nix`'s binding of `bun`, laid out as nixfmt lays it out, has a comment above it that names `pages.yml`'s `bun-version`, `root:pages` and `tools-at-their-pinned-versions`.
- **2.1.** `site:build`'s comment says why it uses `--bun`, that no layer holds the task, and that it shares the mutex `astro`. `site/README.md` builds with `bun run --bun build`.
- **3.1.** The workflow's permissions, concurrency, `workflow_dispatch` and job `deploy` are as they were. Its head comment and the bun step's comment name the claims that the task names.
- **3.2 and 3.3.** `check-pages.sh` and `check-pages-cases.sh` are at the root, laid out as the design's Decision 6 lays them out. `root:pages` (`check-fast`, `check-static`) and `root:pages-cases` (`check-fast` alone) have the inputs and comments that the tasks give them. `root:format` passed with both scripts in the tree.
- **4.1.** `CLAUDE.md`'s Checks, `.moon/workspace.yml`'s comment, `.vale.ini`'s comment and `site/README.md`'s Vale line name the checks as they are now.

This stage ran no `site:build`. The Pages workflow runs it, and no gate does. Task 2.1 names it as its verify, and the task is ticked.
