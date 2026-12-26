# Changelog

All notable changes to `mizchi/astra` are documented here.

## [astra-v0.24.7] - 2026-12-26

- Depend on luna 0.26.7.

## [astra-v0.24.6] - 2026-12-26

- Depend on luna 0.26.6.

## [astra-v0.24.5] - 2026-12-25

- Depend on luna 0.26.5.

## [astra-v0.24.4] - 2026-12-25

- Depend on luna 0.26.4.

## [astra-v0.24.3] - 2026-12-24

- Depend on luna 0.26.3.

## [astra-v0.24.0] - 2026-11-15

- Depend on luna 0.26.0 and migrate to the current MoonBit syntax.

## [astra-v0.23.4] - 2026-10-19

- Render React and MoonBit components asynchronously in build and development.
- Serve sidebar hydration, fail on SSR errors, and refresh component output after source changes.

## [astra-v0.23.3] - 2026-09-16

### Dependencies

- Update JavaScript bindings to 0.13.0 and migrate imports to the split modules.
- Update `mizchi/npm_typed` to 0.1.16 for compatibility with the new JavaScript modules.
- Align dependencies with the workspace patch releases.

## 0.22.1 (2026-05-15)

- Coordinated bump with `mizchi/luna` 0.22.1 and `mizchi/sol` 0.22.2. No
  intentional astra API changes.

## 0.22.0 (2026-05-15)

- Align with `mizchi/luna` 0.22.0 and the Sol 0.22 release line.
- Tighten route/config package metadata and explicit imports used by shared
  Sol/Astra typed-contract checks. No intentional rendering API changes.

## 0.21.0 (2026-05-14)

- Align with `mizchi/luna` 0.21.0 and the Sol 0.21 release line.

## 0.20.1 (2026-05-10)

- Chore: workspace-wide version bump to keep all four mooncakes (luna,
  luna_components, sol, astra) on the same minor line. No API changes —
  astra is unaffected by the `mizchi/luna_components` extraction in
  luna 0.20.1.

## 0.1.0 (2026-05-01)

Initial release. Astra is a Mars middleware for static-site generation,
extracted from `mizchi/sol` 0.15.x's `src/ssg/` subpackage.

### What's in the box

- `Middleware::create(config, cwd~)` returns a value with `handler()` and
  `list_urls()`; mount on any Mars `Server` via `app.all("/*", mw.handler())`.
- `astra dev --port <n>` boots a node:http listener that mounts the
  middleware against the current directory's `docs/` tree.
- `astra build --out <dir>` walks `mw.list_urls()` and dumps every
  response to disk via the in-process `@testing.invoke` driver, so dev
  and build go through one rendering path.
- Asset surface: `/assets/loader.js`, `/assets/style.css` (theme-aware),
  `/assets/github-markdown.css`, `/assets/shiki.css`.
- Configuration via `astra.config.json` or back-compat `sol.config.json`.

### Working example

`astra/examples/sol_docs/` — i18n docs site with blog, MDX, components,
and parity coverage against the pre-extraction `sol --mode ssg` output
(see `astra/docs/parity-notes.md`).

### Tracked gaps (Phase C followup)

`astra/BACK_EDGE_FOLLOWUP.md` lists 7 surviving `astra → mizchi/sol/*`
imports (`adapters`, `routes`, `isr`, `core/env`, `adapters/fs`) that
will be lifted in a future release. They do not affect rendering today.

### Dev-only deps

`mizchi/sol` is declared as `{ "path": "../sol" }` in
`astra/moon.mod.json` for co-development inside the luna.mbt monorepo.
**Before publishing astra to mooncakes**, flip it to a registry version
matching the just-published sol:

```diff
  "deps": {
-    "mizchi/sol": { "path": "../sol" },
+    "mizchi/sol": "0.16.0",
  }
```

(astra and sol form a small mutual dep cycle today; both must be
published in sequence — sol first, then astra with sol pinned.)
