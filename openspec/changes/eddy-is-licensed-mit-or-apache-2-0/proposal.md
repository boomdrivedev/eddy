# Proposal

## Why

Each tool of the family is licensed MIT OR Apache-2.0, and each user
chooses one of the two licenses
(`each-tool-is-licensed-mit-or-apache-2-0@8a2fd4e35b19`). eddy's tree
holds the MIT license alone, in `LICENSE`, under a copyright line that
names agentplot, which is not a legal person
(`each-tools-copyright-line-names-madswan-llc@f5f6a713e4c7`). No file of
eddy's says that a contribution comes in with a Developer Certificate of
Origin sign-off (`a-contribution-comes-in-with-a-dco-sign-off@5e27eb48c1c2`).
And no gate reads the license of a dependency, so the first crate or
package that eddy's build takes under GPL-3.0, or with no license, could
bind eddy's license unseen
(`a-tools-dependencies-leave-its-license-free@76620f367e51`).

boom made this change first, and the family's other tools took it. This
change takes boom's two license files and its contribution terms.

eddy is designed, not built: its tree holds the site and its diagrams,
and no crate. The family's tools read their crates' licenses with
cargo-deny and a `deny.toml` list, and their sites' packages not at all:
those packages build pages, and no binary holds them. eddy's build
resolves no dependency, so `root:licenses` has no tree to read. It holds
the invariant by refusing each manifest or lockfile of Cargo or of
npm's family that the tree tracks outside the site, so the change that
brings eddy's first crate or package also brings the read of its
licenses (`eddys-license-check-fails-each-dependency-tree-it-does-not-read`,
proposed).

## What Changes

- `LICENSE` becomes `LICENSE-MIT`, the MIT license under the line
  `Copyright (c) 2026 MadSwan LLC`, 2026 the year of the tree's first
  commit; `LICENSE-APACHE` holds the Apache License, Version 2.0, as the
  Apache Software Foundation gives it. Both are boom's files byte for
  byte, and `treefmt.nix` excludes both by name.
- `site/package.json`, the tree's one manifest, states
  `"license": "MIT OR Apache-2.0"`. The tree has no Cargo manifest and no
  Nix package.
- The README's license section names the two licenses and MadSwan LLC,
  and `CONTRIBUTING.md` states the Developer Certificate of Origin 1.1,
  byte for byte boom's, and `git commit -s`.
- `check-licenses.sh` fails each tracked `package.json` that states
  another license than `MIT OR Apache-2.0`, and each tracked manifest or
  lockfile of Cargo or of npm's family outside `site/`. It reads no
  package of `site/bun.lock`. `root:licenses` runs it with git and jq
  from the devenv shell, tagged `check-fast` and `check-static`, so each
  branch's gate runs it. `root:licenses-cases` runs its cases in scratch
  git repositories, tagged `check-fast`.

## Capabilities

### New Capabilities

- `dependency-licenses`: the gate fails a `package.json` that states
  another license than eddy's, and a dependency tree of eddy's build
  whose licenses it does not read.

### Modified Capabilities

None.

## Out of scope

Each waits on no later change:

- The site's packages: they build its pages, and no binary of eddy's
  holds them. The invariant names a tool that the gate runs and the
  binary does not link as no break of it.
- `.claude/skills/openspec-*`, OpenSpec's own skills as the pinned
  OpenSpec writes them, keep the `license: MIT` that OpenSpec gives them.
- A notice of each dependency's license beside a released binary: no
  tool of the family ships one, and no claim asks for it.
- The README's and the site's addresses that name agentplot: they are
  addresses, not a copyright line.

The change that brings eddy's first crate or package brings the read of
its licenses, the family's list and the tool that reads it, in place of
the refusal. A Cargo workspace states `license = "MIT OR Apache-2.0"`,
and a Nix package of eddy's lists `mit` and `asl20` in its
`meta.license`.

## Impact

- `LICENSE` to `LICENSE-MIT`, `LICENSE-APACHE`, `README.md`,
  `CONTRIBUTING.md`, `CLAUDE.md`.
- `site/package.json`.
- `check-licenses.sh`, `check-licenses-cases.sh`, `moon.yml`,
  `.moon/workspace.yml`, `treefmt.nix`.
- No change to the site's pages or its build.
