# Proposal

## Why

The job `prose` of `.github/workflows/pages.yml` installs Nix on a GitHub-hosted runner, takes devenv's cache, adds devenv and runs Vale over the site's pages in the devenv shell. The moon task `site:prose` runs Vale over the same pages. Two rules name these as breaks:

- `nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages@0d6f717edaec` names a pages job that installs Nix or enters a shell that Nix builds. The site is no Nix package.
- `no-task-reads-markdown@a25dda6425d7` names a task or workflow that runs Vale over the pages, and allows Vale only when a writer runs it from the shell.

The job `build` runs `bun run build`, which runs Astro under the runner's Node.js where the shell runs it under bun. It also names a bun version that no check holds to the shell's. `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`, which is proposed, holds a pages workflow to the command of the site's task and to the shell's tools. So the pages workflow builds the site with no Nix and no Vale, with the shell's bun, and with the command of `site:build`.

## What Changes

- The job `prose` goes, and so does the task `site:prose`. No job or task runs Vale. Vale stays in the devenv shell as the writers' own command, `devenv shell -- prose`, and `.vale.ini` and `styles/` stay for the writers. The job `build` waits on no job. The workflow no longer runs on a push that changes only `.vale.ini` or `styles/`.
- The job `build` takes bun from `oven-sh/setup-bun@v2` at the version that `devenv.nix` asserts of nixpkgs' bun. `devenv.nix` gains that assert and gives the shell's bun through it.
- The job `build` runs the command of `site:build`, which becomes `bun run --bun build`. So the diagrams' script and Astro run under bun on the runner as they do in the shell, and never under the runner's Node.js. `site:build` runs `site:install` first, as `site:typecheck` does.
- A new task, `root:pages` (`check-pages.sh`), holds the workflow and the site's tasks to these points: no Nix, no Vale, bun's version at `devenv.nix`'s pin, and the command of `site:build`. It reads three files of the tree and runs no test, so it is tagged `check-static` and `check-fast`, and the gate runs it.
- A new task, `root:pages-cases` (`check-pages-cases.sh`), tagged `check-fast` alone, runs `check-pages.sh` on copies of the tree's files, each breaking one file for a requirement.
- The workflow's permissions and concurrency, and the job `deploy`, do not change. `site:install` in the gate does not change: it installs with no network from the cache that the devenv shell fetched.

## Capabilities

### New Capabilities

- `site-pages`: how `.github/workflows/pages.yml` builds eddy's site for GitHub Pages on a GitHub-hosted runner. It builds with no Nix and no Vale, with the bun that the devenv shell pins, and with the command of the site's build task.

### Modified Capabilities

None.

## Impact

- `.github/workflows/pages.yml`: the job `prose` goes. The job `build` loses its `needs` and changes its steps. The push's paths lose `.vale.ini` and `styles/**`, and the head comment changes.
- `devenv.nix`: an assert of nixpkgs' bun's version, with bun given through it.
- `site/moon.yml`: the task `prose` goes. The task `build` changes its command, gains its dependency on `install` and changes its comment. The head comment changes.
- `check-pages.sh` and `check-pages-cases.sh` (new), and the root project's tasks `pages` and `pages-cases` in `moon.yml`.
- The words that name the checks and the site's commands: `CLAUDE.md`'s Checks, `.moon/workspace.yml`'s comment, `.vale.ini`'s comment, and `site/README.md`'s lines for the build and for Vale.
- Boom: the change relies on `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools@94039ee623a8`, which is proposed, and on `no-task-reads-markdown@a25dda6425d7`. It proposes no claim.
- Unchanged: the workflow's permissions and concurrency, the job `deploy`, `site:install`, Vale in `devenv.nix` and the shell's `prose` script, `.vale.ini`'s rules, `styles/`, `devenv.yaml`, `devenv.lock` and `.config/sluice.toml`.
