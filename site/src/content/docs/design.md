---
title: Design
description: Where eddy's design is written down, and what follows it.
---

eddy is designed, not built. Its design lives in
[boomdrivedev/blueprints](https://github.com/boomdrivedev/blueprints),
the repository that holds the family's designs.

## The capture design

eddy is one part of the
[capture design](https://github.com/boomdrivedev/blueprints/blob/main/design/capture/design.md),
`design/capture/design.md`: every program that notices an event outside
a repository and hands it to millpond. Its section "Meetings: eddy" sets
what eddy does.
[The plan](https://github.com/boomdrivedev/blueprints/blob/main/design/capture/plan.md)
beside it, `design/capture/plan.md`, orders the work (steps E1 and E2,
on the [roadmap](/roadmap/)).

## The statement

eddy's
[statement of invariants](https://github.com/boomdrivedev/blueprints/blob/main/design/eddy/requirements.md)
is written there, in `design/eddy/requirements.md`: numbered clauses,
each one a thing eddy must always do or never do. This repository cites
the statement's clauses by number and never restates them, and its
rules, decisions and code follow from it.

## This site's diagrams

Each diagram on this site is drawn by `docs/diagrams/diagrams.py` in
[agentplot/eddy](https://github.com/agentplot/eddy). The README
shows the same drawings.
