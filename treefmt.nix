_: {
  settings.excludes = [
    "*.md"
    "*.mdx"
    "*.lock"
    "*.json"
    "*.svg"
    # eddy's two licenses, each license's text as its steward gives it,
    # with MadSwan LLC's copyright line in LICENSE-MIT
    # (each-tool-is-licensed-mit-or-apache-2-0;
    # each-tools-copyright-line-names-madswan-llc).
    "LICENSE-MIT"
    "LICENSE-APACHE"
    # The pool's two workflows, kept as `sluice init actions` writes them:
    # yamlfmt moves the comments that open and close the room for the
    # repository's own steps, and sluice then refuses the workflow.
    ".github/workflows/sluice.yml"
    ".github/workflows/sluice-pr.yml"
    "site/**"
    ".devenv/**"
    ".moon/cache/**"
  ];

  programs.deadnix.enable = true;
  programs.nixfmt.enable = true;
  settings.formatter.deadnix.pipeline = "nix";
  settings.formatter.deadnix.priority = 1;
  settings.formatter.nixfmt.pipeline = "nix";
  settings.formatter.nixfmt.priority = 2;

  # shellcheck lints the shell scripts, then shfmt lays them out.
  programs.shellcheck.enable = true;
  programs.shfmt.enable = true;
  programs.shfmt.indent_size = 2;
  settings.formatter.shellcheck.pipeline = "shell";
  settings.formatter.shellcheck.priority = 1;
  settings.formatter.shfmt.pipeline = "shell";
  settings.formatter.shfmt.priority = 2;

  programs.taplo.enable = true;
  programs.yamlfmt.enable = true;
  programs.yamlfmt.settings.formatter = {
    type = "basic";
    retain_line_breaks_single = true;
  };
}
