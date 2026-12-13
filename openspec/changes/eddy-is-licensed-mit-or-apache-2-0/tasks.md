# Tasks

Work in the place on `chore/eddy-is-licensed-mit-or-apache-2-0`, cut
from `bolt/eddy-is-licensed`. Every command runs inside the devenv
shell. The license files and the contribution terms are boom's.

## 1. The licenses

- [ ] 1.1 `LICENSE` becomes `LICENSE-MIT`, the MIT license under the line `Copyright (c) 2026 MadSwan LLC`, and `LICENSE-APACHE` holds the Apache License, Version 2.0, each byte for byte boom's; `treefmt.nix` excludes both by name, with its reason. Check: `devenv shell -- moon run root:format`.
- [ ] 1.2 `site/package.json` states `"license": "MIT OR Apache-2.0"`. Check: `devenv shell -- moon run site:format site:typecheck`.

## 2. The license check

- [ ] 2.1 `check-licenses.sh` fails each tracked `package.json` under another license, and each tracked manifest or lockfile of Cargo or of npm's family outside `site/`, as `dependency-licenses` says. `root:licenses` runs it, its inputs each such file outside `node_modules/` and what git ignores, tagged `check-fast` and `check-static`. Check: `devenv shell -- moon run root:licenses` passes on the tree.
- [ ] 2.2 `check-licenses-cases.sh` holds the scenarios of `dependency-licenses`, each in a scratch git repository, and `root:licenses-cases` runs it, tagged `check-fast`. Check: `devenv shell -- moon run root:licenses-cases` passes.
- [ ] 2.3 The decision that eddy's check refuses each dependency tree it does not read is proposed to Boom, `eddys-license-check-fails-each-dependency-tree-it-does-not-read`, caused by `a-tools-dependencies-leave-its-license-free`. Check: `devenv shell -- moon run root:changes`; no moon task reads Boom.

## 3. The words

- [ ] 3.1 The README's license section names the two licenses and MadSwan LLC; `CONTRIBUTING.md` states the Developer Certificate of Origin 1.1 and `git commit -s`; `CLAUDE.md` and `.moon/workspace.yml` name `root:licenses` among the static tasks. Check: `devenv shell -- moon run root:format`; no task reads Markdown for its words (`no-task-reads-markdown@a25dda6425d7`).

## 4. The spec and the checks

- [ ] 4.1 `dependency-licenses` as this change gives it. Check: `devenv shell -- moon run root:changes`.
- [ ] 4.2 The checks of the projects this change touches. Check: `devenv shell -- moon run root:format root:licenses root:licenses-cases root:changes site:format site:lint site:typecheck`.
