# eddy

eddy lists and fetches recorded meetings across meeting services, one
part per service, and keeps each transcript whole for a session to read
later. It is designed, not built.

## The design

The design is `design/capture/design.md` in boomdrivedev/blueprints, the
section "Meetings: eddy", with the order of work in `plan.md` beside it
(steps E1 and E2). eddy's own statement of invariants is
`design/eddy/requirements.md` there: this repository cites its clauses by
number and never restates them.

The rules (`docs/architecture/`), the decisions (`docs/adr/`) and the
code follow the statement. Today this repository holds the site
(`site/`), its release (`.config/timber.toml`) and the diagrams it draws
(`docs/diagrams/`).

## Specs

`openspec/specs/` changes only through an OpenSpec change: a proposal,
a delta spec, and tasks, validated with `openspec validate --strict`
and archived with `openspec archive`, so the spec reconciles. This
holds for a fix or a chore too. Never edit a spec file directly.

## Builds are the scarce thing

When to run the checks:

- Not after each edit. Finish a piece that can work, then check it once.
- Before you commit the piece:
  `sluice exec main -- moon run :lint --affected`. It runs only what
  your uncommitted edits touch. After a commit it finds nothing, so
  then add `--base origin/main`.
- Then submit. The merge runs no tests here while the tool is being
  shaped.
- Don't write tests to hold a shape that may still change.

## Checks

Every tool runs through the shell, one command at a time:
`devenv shell -- <command>`. moon runs the checks, tagged by layer
(`.moon/workspace.yml`). `.config/sluice.toml` requires `#check-static`,
`#check-openspec` and `site:release` of main and every `bolt/*`, for the
projects a candidate affects. The pool `forge` runs `site:release` alone,
on GitHub's `linux-x64`. Every other check runs on the hosts, in a sandbox
that reaches nothing past the host. No test runs in a gate (the user,
2026-12-03). The layer `check-fast` is for agents and people to run by
hand:

| tag | what | who requires it |
|---|---|---|
| `check-static` | the site's format and lint (Biome) and typecheck (astro check); the root's format (treefmt), the commits' messages (git-cliff, `cliff.toml`), and what the tree declares of the site's release, `root:release` (`check-release.sh`) | main and `bolt/*` |
| `check-openspec` | the root's specs and open changes, each change validated as it would archive (`check-openspec`, plugin-openspec's program, pinned in `devenv.yaml`) | main and `bolt/*` |
| none: `site:release` | the site's archive, `eddy-site.tar.gz`: the build, the check of its links, and the pack | main and `bolt/*`, on the pool |
| `check-fast` | all of `check-static`, the cases of `root:release` (`check-release-cases.sh`), and the built pages' links (`site:links`) and that check's test (`site:links-test`) | no gate |

The projects are `site` and `root`. The site's packages are installed
with no network, from bun's cache as the devenv shell fetched it
(`site/scripts/install.sh`), so `site:install` runs in the gate.
`site:build` builds the pages on a host and gates nothing; `site:release`
runs the same scripts with an install from the registry, so no host runs
it. bun has one pin, in `.prototools`, which the devenv shell and the
pool both read. No job or task runs Vale: a writer runs it from the shell
as `devenv shell -- prose` (`no-task-reads-markdown`). For the same
reason no task reads a README or this file, so whoever writes one keeps
the family's old addresses, at GitHub's own domain for sites, out of it.
`devenv shell -- moon run :#check-static :#check-openspec` runs what the
gate requires of a host, and `sluice exec main -- moon run
<project>:<task>` runs a task under sluice's bound on this host.

timber publishes the site and deploys it to the Worker `eddy-site` at
https://eddy.boomdrive.dev (`.config/timber.toml`, `site/wrangler.jsonc`).
`sluice init actions` writes `sluice.yml` and `sluice-pr.yml`, but for the
push to timber's store. `timber.yml` is written by hand: nobody runs
`timber init actions` here.

flume launches eddy's work (`.config/flume.toml`): plain git worktrees,
OpenSpec changes, landed through sluice.

## License

eddy is MIT OR Apache-2.0, under MadSwan LLC's copyright line, and each
commit of a contribution carries a DCO sign-off (CONTRIBUTING.md). Each
`package.json` states `"license": "MIT OR Apache-2.0"`. eddy's build
resolves no dependency, so no check reads licenses: the change that
brings eddy's first crate or package brings the read of its licenses,
against the family's list. The site's packages build its pages, and no
binary holds them.

## Commits

Stage by pathspec and commit the paths you wrote: `git add <paths>`,
then `git commit -m "<subject>" -- <paths>`. Never `-a`, never `add .`.
Conventional Commits subjects, scope the part of the tree touched:
`root:commits` refuses any other in the gate.
