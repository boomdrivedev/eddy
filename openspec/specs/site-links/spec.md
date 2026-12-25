# site-links Specification

## Purpose
The address that eddy's site is built for, and the addresses that its pages and the tree's files never name: the old ones at `github.io`, and the path that the site was served under there.

## Requirements

### Requirement: The site is built for the root of eddy.boomdrive.dev

Every built page SHALL name its canonical address under `https://eddy.boomdrive.dev/`, and that origin SHALL be the address that site-theme's family list gives eddy. No link or asset of a built page SHALL be under `/eddy/` (`each-tools-site-is-served-at-its-own-name-under-boomdrive-dev@bb6f8621e541`, `a-family-site-links-another-only-at-site-themes-address-for-it@566502be506b`).

#### Scenario: The pages as they land

- **WHEN** `site:links` reads each page that `site:build` builds
- **THEN** each page's canonical address is under `https://eddy.boomdrive.dev/`, the family list gives eddy that address, no `href` or `src` is `/eddy` or under it, and the task passes

#### Scenario: A page of another address

- **WHEN** `site:links-test` gives the check a page whose canonical address is `https://boomdrive.dev/eddy/`, one with no canonical address, one that links `/eddy/roadmap/`, and one whose image is under `/eddy/`
- **THEN** the check fails for each, naming the page and the address

### Requirement: No built page links an old address

No link of a built page SHALL be to `boomdrivedev.github.io` or `agentplot.github.io`, where the family's old sites and design books were. `site:release` SHALL run this check on the pages it built before it packs them, so a page that links one makes no archive and fails the gate.

#### Scenario: The family's bar and footer

- **WHEN** `site:links` reads each page that `site:build` builds, with the bar and the footer that site-theme draws
- **THEN** no link of any page is to either host, and the task passes

#### Scenario: A page that links an old address

- **WHEN** `site:links-test` gives the check a page that links the design book at `agentplot.github.io`, and one that links a site at `boomdrivedev.github.io`
- **THEN** the check fails for each, naming the page and the link

#### Scenario: The gate's build runs the check

- **WHEN** `root:release-cases` gives a copy of the tree whose `site:release` packs the archive without the check, and one whose check comes after the pack
- **THEN** `check-release.sh` fails for each, naming `site:release`

### Requirement: No tracked file that is not Markdown names an old address

No file that git tracks SHALL name `boomdrivedev.github.io` or `agentplot.github.io`, but for a Markdown file and a file under `openspec/`, which this check never reads (`no-task-reads-markdown@a25dda6425d7`).

#### Scenario: The tree as it lands

- **WHEN** `root:release` reads the tracked files that are not Markdown and not under `openspec/`
- **THEN** none names either host, and the task reports nothing of them

#### Scenario: A file that names an old address

- **WHEN** `root:release-cases` gives a copy of the tree whose `site/astro.config.mjs` names `https://agentplot.github.io`, and one whose `README.md` alone does
- **THEN** `check-release.sh` fails for the first, naming the file and its line, and says nothing of the second
