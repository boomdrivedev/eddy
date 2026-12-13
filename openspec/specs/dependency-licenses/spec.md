# dependency-licenses Specification

## Purpose
The gate's read of the license each `package.json` of eddy's tree states, and of each dependency tree of eddy's build, so that no dependency binds eddy's own license, MIT OR Apache-2.0, as the family's other tools' gates read theirs.

## Requirements

### Requirement: Each package.json states eddy's license

`root:licenses` SHALL fail each `package.json` that git tracks whose `license` is not `MIT OR Apache-2.0`, and name the file and the license that is due. The task SHALL be tagged `check-static`, so each branch's gate runs it.

#### Scenario: The site's package.json under eddy's license

- **WHEN** the one tracked `package.json` is `site/package.json`, and it states `"license": "MIT OR Apache-2.0"`
- **THEN** the task passes

#### Scenario: A package.json under MIT alone, or under no license

- **WHEN** a tracked `package.json` states `"license": "MIT"`, or no license
- **THEN** the task fails, naming the file and `MIT OR Apache-2.0`

### Requirement: The gate fails a dependency tree whose licenses it does not read

`root:licenses` SHALL fail each `Cargo.toml`, `Cargo.lock`, `package.json`, `package-lock.json`, `npm-shrinkwrap.json`, `bun.lock`, `bun.lockb`, `pnpm-lock.yaml` and `yarn.lock` that git tracks outside `site/`, and name the file. It reads the license of no dependency of such a tree, so a crate or a package of eddy's build fails the gate until a read of its license replaces the refusal.

#### Scenario: A Cargo workspace

- **WHEN** git tracks `Cargo.toml` and `Cargo.lock` at the root
- **THEN** the task fails, naming each file

#### Scenario: A package outside the site

- **WHEN** git tracks `plugin/package.json` and `plugin/bun.lock`, the manifest under eddy's license
- **THEN** the task fails, naming each file

#### Scenario: A manifest git does not track

- **WHEN** a `Cargo.toml` is on disk outside `site/` and git does not track it
- **THEN** the task does not read it

### Requirement: The site's packages are no dependency of eddy's build

`root:licenses` SHALL read no package that `site/bun.lock` resolves: the site's packages build its pages, and no binary of eddy's holds them. Where the tree tracks no manifest or lockfile outside `site/`, the task SHALL pass and say that eddy's build resolves no dependency.

#### Scenario: The tree with the site alone

- **WHEN** git tracks `site/package.json` under eddy's license and `site/bun.lock`, and no other manifest or lockfile
- **THEN** the task passes, and says that eddy's build resolves no dependency

### Requirement: The check's cases hold

`root:licenses-cases` SHALL run `check-licenses.sh` in a scratch git repository for each scenario of `dependency-licenses`, and SHALL fail where the script passes a tree that these requirements fail, or fails a tree that they pass.

#### Scenario: The cases with the script as it is

- **WHEN** `root:licenses-cases` runs
- **THEN** every case holds, and the task passes
