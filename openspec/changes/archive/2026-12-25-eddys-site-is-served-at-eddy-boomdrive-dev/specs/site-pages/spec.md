# Spec Delta

## REMOVED Requirements

### Requirement: The pages workflow installs no Nix

**Reason**: `pages.yml` goes, since timber deploys the site.

**Migration**: `site-release`, "The workflows are timber's one and the pool's two", refuses Nix in every workflow.

### Requirement: No job or task runs Vale

**Reason**: `pages.yml` goes, since timber deploys the site.

**Migration**: `site-release`, "No job or task runs Vale", holds the rule of every workflow and of the site's tasks.

### Requirement: The job build takes the bun that devenv.nix asserts

**Reason**: `pages.yml`, whose job named a second pin of bun, goes.

**Migration**: `site-release`, "The site is built with one pinned bun", holds the pin in `.prototools`, which the shell and the pool read.

### Requirement: The job build builds the site as site:build does

**Reason**: `pages.yml` goes, and no job builds the site by steps of its own.

**Migration**: `site-release`, "The site is built with one pinned bun", holds the commands of `site:build` and `site:release`.
