# Proposal

## Why

Each tool's site is served at a name of its own under `boomdrive.dev`, from a Cloudflare Worker that timber deploys (`each-tools-site-is-served-at-its-own-name-under-boomdrive-dev@bb6f8621e541`, `boomdrives-own-sites-deploy-to-cloudflare-workers-through-timber@239a34727949`). eddy's site is still built and served by a GitHub Pages workflow of its own, under the path `/eddy`, and its pages link addresses that no longer answer.

## What Changes

- **BREAKING** The site is served at `https://eddy.boomdrive.dev`, at the root of the name. No page, link or script keeps the path `/eddy/`.
- The site is the one component of a new timber policy, `.config/timber.toml`. timber publishes it as `eddy-site.tar.gz`, and the installation `live` follows `beta` and deploys it through `cloudflare_workers` to the Worker `eddy-site`.
- A new task, `site:release`, builds the archive. main and every `bolt/*` require it, and a pool on GitHub's machine runs it on `linux-x64` alone. The other checks stay on the hosts.
- `.github/workflows/` holds `timber.yml`, `sluice.yml` and `sluice-pr.yml`. **BREAKING** `pages.yml` goes, with `check-pages.sh`, `check-pages-cases.sh` and the tasks `root:pages` and `root:pages-cases`.
- bun has one pin, in `.prototools`, which the devenv shell and the pool both read, and bun alone runs the site's build.
- The site takes site-theme at the commit whose family list gives each site its decided address.
- No page, README or `CLAUDE.md` links an address at `github.io` under `boomdrivedev` or `agentplot`, or the old design books. A check refuses such an address in a built page and in each tracked file that is not Markdown.

## Capabilities

### New Capabilities

- `site-release`: how eddy's site becomes a version and reaches its Worker: timber's policy, the pool that builds the archive, the three workflows and bun's one pin.
- `site-links`: the address that the site's pages are built for, and the addresses that they and the tree's files never name.

### Modified Capabilities

- `site-pages`: retired. Each requirement is of `pages.yml`, which goes. What it guarded, a build with the pinned bun, no Nix and no Vale in a job, moves to `site-release`.

## Impact

- New: `.config/timber.toml`, `site/wrangler.jsonc`, the three workflows, `check-release.sh` and its cases, `site/scripts/links.mjs` and its test.
- Changed: `.config/sluice.toml`, `.prototools`, `devenv.nix`, the moon projects `root` and `site`, the site's configuration, packages and pages, `README.md`, `site/README.md` and `CLAUDE.md`.
- Gone: the Pages workflow, its check and its cases.
- eddy's gate gains a build, and eddy uses GitHub's machine for it. The person approves this way before the build of this change starts.
- What must stand outside this change, before and after the bolt goes to main, is in `design.md`, Migration Plan.
