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

## Updating from Microsoft

1. Fetch Microsoft's release tag:
   `git fetch --no-tags https://github.com/microsoft/pxt-arcade.git 'refs/tags/vX.Y.Z:refs/upstream/vX.Y.Z'`.
   Its `package.json` names the pxt-core it needs: update makecode-core
   to that first (its `CLAUDE.md`, "Updating from Microsoft").
2. On a `chore/upstream-X.Y` branch, `git merge refs/upstream/vX.Y.Z`.
   Keep our settings in clashes, and check settings Microsoft changed
   that we relied on (in 4.2 they switched the default theme to light).
   Remove any new dark colour theme (style guide: light pages only).
3. `npm install --registry=https://registry.npmjs.org --package-lock=false`
   replaces our `node_modules/pxt-core` link: put it back with
   `rm -rf node_modules/pxt-core && ln -s "$PWD/../makecode-core" node_modules/pxt-core`.
   Then `npm run serve`, try it, and commit the regenerated `libs/*/shims.d.ts`.
4. Merge the PR with **"Create a merge commit", not squash**, so git keeps
   Microsoft's history.
