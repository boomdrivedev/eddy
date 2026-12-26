# The site

eddy's site at https://eddy.boomdrive.dev, an
[Astro](https://astro.build) site with
[Starlight](https://starlight.astro.build). The pool on GitHub's machine
builds its archive, `eddy-site.tar.gz`, by `site:release` for each
landing that changes the site. timber publishes the archive as a version
and deploys each version that the channel `beta` takes to the Worker
`eddy-site` (`.config/timber.toml`, `wrangler.jsonc`).

```sh
devenv shell -- moon run site:build # dist/, with every internal link checked
devenv shell -- moon run site:links # the same, and each address in dist/
cd site
bun install            # the pinned dependencies, from bun.lock
bun run dev            # http://localhost:4321/
bun run shots -- <dir> # every page at 1280 and 390, light and dark, from a
                       # running preview (scripts/shots.mjs)
```

`site:links` refuses a page that links an old address of the family's
sites. It reads the built pages, and no task reads this file, `README.md`
or `CLAUDE.md`, so whoever writes them keeps the old addresses out.

[Vale](https://vale.sh) checks the prose from the repository root, with
the rules in `styles/Eddy` and the settings in `.vale.ini`:
`devenv shell -- prose`. A writer runs it, and no job or task does.

## Where the pages live

`src/content/docs/`, one file per page, in the sidebar order
`astro.config.mjs` sets:

| page | what |
|---|---|
| `index.mdx` | the start page: the hero, why, the four steps, the three ways to run eddy, the services |
| `how-it-works.mdx` | one part per service, what a meeting becomes, how others add a service |
| `how-it-fits.mdx` | eddy beside headwater, millpond, sluice and Boomdrive |
| `design.md` | where the design is written down |
| `roadmap.md` | steps E1 and E2, and the parts that follow |

## The look and the diagrams

The theme comes from GitHub at a commit:
`"@agentplot/site-theme": "github:boomdrivedev/site-theme#f60b55b45709e058a533341c6c2b7f83c9c0ea6d"`
in `package.json`.

| file | what |
|---|---|
| `@agentplot/site-theme` | the family's type, colours, bar, footer and family diagram, and eddy's accent from its list, `--ap-accent` (`astro.config.mjs`) |
| `src/styles/brand.css` | what is eddy's own over the theme: the diagrams' colours, from the theme's tokens |
| `src/components/Hero.astro` | the start page's hero, with the animated diagram; other pages keep Starlight's |
| `src/components/Diagram.astro` | a diagram, inlined: its wide layout, and its narrow one on a phone |
| `src/components/Flow.astro`, `Step.astro` | the start page's four steps; their prose is in `index.mdx` |

`src/generated/` is **generated**, by `scripts/diagrams.mjs` running
`docs/diagrams/diagrams.py --scoped` before every build and dev, and is
not committed. Change a diagram in `diagrams.py`, then regenerate the
README's copies with `devenv shell -- diagrams`.

Every diagram makes one claim, and its loop shows the mechanism behind
it. Under `prefers-reduced-motion` each stops at one frame that holds
the whole claim. No diagram draws a service's logo; services appear by
name.
