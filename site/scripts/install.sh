#!/bin/sh
# site:install: the packages bun.lock locks, installed with no network from
# bun's cache as flume's site/packages.nix builds it, which the devenv
# shell fetches outside the gate's sandbox and gives as
# EDDY_SITE_PACKAGES (devenv.nix). The store keeps it read-only, and bun
# copies a folder's mode with it, so a package that holds a nested
# node_modules could not take one: bun reads a writable copy, in a scratch
# folder removed after. No package's install script runs: workerd's, which
# wrangler brings, wants a node that the gate's sandbox has not, and the
# type check needs none. boom's site/scripts/install.sh is the pattern this
# one copies.
set -eu

if [ -z "${EDDY_SITE_PACKAGES:-}" ]; then
  echo "site: install: EDDY_SITE_PACKAGES is not set: the devenv shell sets it" >&2
  exit 1
fi

scratch=$(mktemp -d "${TMPDIR:-/tmp}/site-install.XXXXXX")
trap 'chmod -R u+w "$scratch" && rm -rf "$scratch"' EXIT
cp -R "$EDDY_SITE_PACKAGES" "$scratch/cache"
chmod -R u+w "$scratch/cache"
bun install --frozen-lockfile --offline --ignore-scripts --cache-dir "$scratch/cache"
