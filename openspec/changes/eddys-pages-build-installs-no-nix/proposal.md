# Proposal

## Why

The job `prose` of `.github/workflows/pages.yml` installs Nix on a GitHub-hosted runner, takes devenv's cache, adds devenv and runs Vale in the devenv shell. The site is no Nix package, and a GitHub-hosted runner gets Nix only in a job that builds Nix packages (`nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages@0d6f717edaec`, which names a pages job that installs Nix or enters a shell that Nix builds as a break). So the pages build gets each of its tools without Nix: Vale and bun by their own releases at the versions the devenv shell pins, and Astro run by bun, as in the shell.

## What Changes

- The job `prose` installs no Nix and enters no devenv shell: no `cachix/install-nix-action`, no `cachix/cachix-action`, no `nix profile add` and no `devenv shell`. It fetches Vale's release for x86_64 Linux at `devenv.nix`'s `valeVersion`, checks the archive against the hash that `devenv.nix` gives that release, and runs the command of `site:prose` in `site/`.
- The job `build` takes bun from `oven-sh/setup-bun@v2` at the version that `devenv.nix` asserts of nixpkgs' bun. `devenv.nix` gains that assert and gives the shell's bun through it.
- The job `build` runs the command of `site:build`, which becomes `bun run --bun build`, so the diagrams' script and Astro run under bun on the runner as they do in the shell, never under the runner's Node.js. `site:build` runs `site:install` first, as `site:typecheck` does.
- A new task, `root:pages` (`check-pages.sh`), tagged `check-fast`, holds the workflow to this: no Nix, Vale's version and hash and bun's version at `devenv.nix`'s pins, and the commands of `site:prose` and `site:build`. Its cases break a copy of the workflow for each requirement.
- The workflow's trigger, permissions and concurrency, and the job `deploy`, do not change. `site:install` in the gate does not change: it installs with no network from the cache that the devenv shell fetched.

## Capabilities

### New Capabilities

- `site-pages`: how `.github/workflows/pages.yml` checks and builds eddy's site for GitHub Pages on a GitHub-hosted runner: with no Nix, with the Vale and the bun that the devenv shell pins, and with the commands of the site's own tasks.

### Modified Capabilities

None.

## Impact

- `.github/workflows/pages.yml`: the steps of the jobs `prose` and `build`, and its head comment.
- `devenv.nix`: an assert of nixpkgs' bun's version, with bun given through it.
- `site/moon.yml`: the task `build`'s command, its dependency on `install` and its comment.
- `check-pages.sh` (new) and the root project's task `pages` in `moon.yml`.
- The words that name the layers and the build: `CLAUDE.md`'s Checks, `.moon/workspace.yml`'s comment, and `site/README.md`'s build line.
- Boom: the decision `eddys-pages-jobs-take-the-shells-vale-and-bun-by-their-releases-and-install-no-nix`, proposed with this change.
- Unchanged: the workflow's trigger, permissions and concurrency, the job `deploy`, `site:install`, `site:prose`, `.vale.ini`, `devenv.yaml`, `devenv.lock` and `.config/sluice.toml`.
