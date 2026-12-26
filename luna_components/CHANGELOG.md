# Changelog

All notable changes to this project will be documented in this file.

## [luna_components-v0.24.7] - 2026-12-26

- Depend on luna 0.26.7.

## [luna_components-v0.24.6] - 2026-12-26

- Depend on luna 0.26.6.

## [luna_components-v0.24.5] - 2026-12-25

- Depend on luna 0.26.5 and signals 0.6.8, which dispose content built while its root is being disposed.

## [luna_components-v0.24.4] - 2026-12-25

- Depend on luna 0.26.4.

## [luna_components-v0.24.3] - 2026-12-24

- Depend on luna 0.26.3 and signals 0.6.7, which make updating many subscribers of one signal linear.
- Export the styled JavaScript API with `#export_name`.

## [luna_components-v0.24.0] - 2026-11-15

- Depend on luna 0.26.0 and migrate to the current MoonBit syntax.

## [luna_components-v0.23.4] - 2026-10-19

- Update dependencies and explicit derived method declarations for compiler compatibility.

## [luna_components-v0.23.3] - 2026-09-16

### Dependencies

- Update JavaScript bindings to 0.13.0 and migrate imports to the split modules.
- Align dependencies with the workspace patch releases.

## [luna_components-v0.22.0] - 2026-05-15

### Changed

- Align with `mizchi/luna` 0.22.0.
- Tighten generated package/interface metadata and explicit imports. No
  intentional component API changes.

## [luna_components-v0.21.0] - 2026-05-14

### Changed

- Align with `mizchi/luna` 0.21.0.

## [luna_components-v0.20.1] - 2026-05-10

### Initial release

Spun out from `mizchi/luna` 0.20.0. Files moved verbatim from the
former `luna/src/x/components/` tree, with import paths rewritten to
the new mooncake namespace and the apg-playground demo carried along
under `src/examples/`.

Contents:

- `src/`           — top-level pattern modules (alert, breadcrumb, button,
  checkbox, combobox, dialog, disclosure, landmarks, link, listbox,
  menu_button, meter, radio, slider, spinbutton, switch, table, tabs,
  toolbar, tooltip, treeview, accordion, …)
- `src/aria/`      — ARIA attribute primitives
- `src/headless/`  — logic-only state machines (no DOM styling)
- `src/styled/`    — default-styled wrappers over `headless`
- `src/apg/`       — APG-pattern reference docs
- `src/examples/apg-playground/` — full demo
