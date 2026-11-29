# makecode-arcade

Ctrl Alt Code's fork of Microsoft's MakeCode Arcade target. With
`makecode-core` next to it, it builds the image behind
`arcade.ctrl-alt-code.uk`. Default branch `master`.

- **Check:** `make check` (standard checks, lint of our own scripts, and
  `scripts/release-test.sh`).
- **Run locally:** see `DEVELOPMENT.md`.
- **Release:** `./release.sh --dry-run`, then `./release.sh --yes`, from
  clean, up-to-date `master` here and in `makecode-core`. It pushes
  `ctrlaltcode/makecode-arcade:<date>-<commits>` and `:latest`. The cluster
  runs `:latest`, so then restart the arcade on the server (the script
  prints the command). Needs this repo's build caches from one local
  `npm run build`.
- **Gotchas:**
  - Public repo: security problems go in `development/OPEN_ISSUES.md`.
  - Keep Microsoft's lockfile and workflows; don't update their dependencies.
