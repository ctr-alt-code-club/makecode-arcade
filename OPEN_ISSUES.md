# Open issues

Small known problems and ideas for this repo. Add an entry when you find
one; remove it in the PR that fixes it. See development/WORKFLOW.md.

## Bugs

## Enhancements

- [ ] **A dark theme can still be picked.** `arcade-dark` is offered in
      Settings → Theme, but the style guide says light pages only. Remove
      it, as was done for Microsoft's Tokyo Night. *Found 2026-12-04.*
- [ ] **Stale `*_ORIGINAL` copies.** `pxtarget.json_ORIGINAL`,
      `targetconfig.json_ORIGINAL` and `webmanifest.json_ORIGINAL` are
      Microsoft's 2.x files and nothing uses them; diff against
      `refs/upstream/vX.Y.Z` instead. Delete them. *Found 2026-12-04.*

- [ ] **Fonts are still Segoe UI.** The style guide uses Inter for text and
      Cardo for headings ("My Projects"). Load them (bundled or Google
      Fonts) in `theme/site/globals/site.variables` and check the editor's
      spacing doesn't shift. *Found 2026-12-03.*
- [ ] **The home page banner is dark.** The hero image fades to black on
      the left with white text, but pages should be light. Needs new banner
      artwork (on WordPress), or a light background. *Found 2026-12-03.*

## Security
