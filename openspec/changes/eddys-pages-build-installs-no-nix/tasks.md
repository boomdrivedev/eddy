# Tasks

Each check runs as written from the worktree's root. The verify stage runs the bolt's checks once, after the last task.

## 1. bun's pin in the shell

- [x] 1.1 `devenv.nix` binds `bun` in its `let` to nixpkgs' bun through an assert of its version, the one that `bun --version` gives in the shell at `devenv.lock` (1.4.2), as nixfmt lays it out: `bun =`, then `assert pkgs.bun.version == "1.4.2";` on a line of its own, then `pkgs.bun;`. `packages` takes `bun` in place of `pkgs.bun`. A comment above the binding says that `.github/workflows/pages.yml`'s `bun-version` names the same version, that `root:pages` holds the two equal, and names `tools-at-their-pinned-versions` (design, Decision 2). Verify: `devenv shell -- moon run root:format` passes, which evaluates the shell through the assert and finds `devenv.nix` laid out by nixfmt and clean under deadnix.

## 2. The site's build under bun

- [x] 2.1 The task `build` of `site/moon.yml` runs `bun run --bun build` and takes `deps: ['~:install']`, as `site:typecheck` does. Its comment says that `--bun` runs `package.json`'s `prebuild` and Astro's bin under bun wherever a Node.js is on `PATH`, as the shell, which holds none, runs them, and that the Pages workflow's job `build` runs this command, which `root:pages` holds. The comment keeps that no layer holds the task and that it shares the mutex `astro` with `typecheck`. `site/README.md`'s build line runs `bun run --bun build` (design, Decision 3). Verify: `devenv shell -- moon run site:build` passes, installing the packages and building every page into `site/dist`.

## 3. The Pages workflow and its check

- [x] 3.1 `.github/workflows/pages.yml` builds the site with no Nix and no Vale, as the spec `site-pages` says and the design's Decisions 1 to 5 lay out. Its permissions, concurrency and job `deploy` stay as they are. The job `prose` goes. The push's paths are `site/**`, `docs/diagrams/**` and `.github/workflows/pages.yml`, and `workflow_dispatch` stays. The job `build` has no `needs`, and its steps, in order, are:
  - `actions/checkout@v5`;
  - `oven-sh/setup-bun@v2` with `bun-version: 1.4.2`;
  - `run: bun install --frozen-lockfile` with `working-directory: site`;
  - `run: bun run --bun build` with `working-directory: site`;
  - `actions/upload-pages-artifact@v3` with `path: site/dist`.

  The bun step has a comment above it naming `devenv.nix`'s pin and `tools-at-their-pinned-versions`. The head comment says how the job gets bun, the packages and python3 with no Nix, and that no job runs Vale, which a writer runs from the shell. It names `nix-is-installed-on-a-github-hosted-runner-only-to-build-nix-packages`, `no-task-reads-markdown` and `a-pages-workflow-runs-the-sites-tasks-with-the-shells-tools`, and says that `root:pages` holds the workflow. No line that is not a comment holds `nix`, `cachix`, `devenv`, `vale` or `styles/`. `site/moon.yml` loses the task `prose`, and its head comment names no prose check: it says that a writer runs Vale from the shell and no task does (`no-task-reads-markdown`). Verify: `devenv shell -- moon run root:format` passes, finding `pages.yml` laid out by yamlfmt.
- [ ] 3.2 `check-pages.sh` at the root holds the four requirements of the spec `site-pages`, as the design's Decision 6 lays out. It has one function for each requirement, which takes the paths of a workflow, a `devenv.nix` and a `site/moon.yml` and prints one line for each break. Its cases run each function on the tree's three files, which must print nothing. They also run each on copies in a scratch folder, one for each scenario that breaks a file, and each copy must print the line its scenario names. The copies are:
  - a step `uses: cachix/install-nix-action@v31`, a step `uses: cachix/cachix-action@v16`, and a step `run: devenv shell -- prose`;
  - a job `prose` whose step runs `vale src/content/docs`, paths that name `.vale.ini`, and paths that name `styles/**`;
  - a `site/moon.yml` with a task `prose` whose command is `vale src/content/docs`;
  - a `bun-version` that `devenv.nix` does not assert, and no step of `oven-sh/setup-bun@v2`;
  - a build step `run: bun run build`, and an install step `run: bun install` with no `--frozen-lockfile`;
  - a `site/moon.yml` whose task `build` runs `bun run build`.

  It prints each failing case as `check-pages: <case>: <what>` with the function's words, exits non-zero where any fails, and says that every case holds otherwise. It needs no network, and its head comment says what it holds and names `check-licenses-cases.sh` as its pattern. The root project's `moon.yml` gains the task `pages`. It runs `sh check-pages.sh`, tagged `check-fast` alone, with `runFromWorkspaceRoot: true`. Its inputs are `/check-pages.sh`, `/.github/workflows/pages.yml`, `/devenv.nix`, `/site/moon.yml` and `/devenv.lock`, and a comment names the spec `site-pages` and says why no gate runs it. Verify: `devenv shell -- moon run root:pages` passes and says that every case holds, and `devenv shell -- moon run root:format` passes, finding `check-pages.sh` clean under shellcheck and laid out by shfmt.

## 4. The words that name the checks

- [ ] 4.1 `CLAUDE.md`'s Checks names the checks as they stand. The row of `check-fast` names no prose check of the site, and adds the root's check of the Pages workflow against the shell's pin and the site's tasks (`check-pages.sh`). The paragraph after the table says that the Pages workflow runs `site:build`'s command with bun at the shell's pin and no Nix, held by `root:pages`. It also says that no job or task runs Vale, and that a writer runs it from the shell as `devenv shell -- prose` (`no-task-reads-markdown`). The comment of `.moon/workspace.yml` lists the site's format, lint and type check, with no prose, and the root's `pages` among the tasks of `check-fast`. The comment of `.vale.ini` says that a writer runs the rules from the shell, and that no job or task runs Vale (`no-task-reads-markdown`). `site/README.md`'s Vale line names `devenv shell -- prose` alone, with no moon task. Verify: `devenv shell -- moon run root:format` passes, finding `.moon/workspace.yml` laid out by yamlfmt.
