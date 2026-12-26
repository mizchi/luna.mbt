# Changelog

## 0.24.1 (2026-12-26)

This version bundles the CLI of Sol 0.24.7.

### Changed

- New projects use Sol 0.24.7 and Luna 0.26.7. In Luna 0.26.6, a row removed from an `index_each` list kept its effects running until the parent was disposed (#152)

## 0.24.0 (2026-12-26)

This version bundles the CLI of Sol 0.24.6. 0.23.3 bundled the CLI of Sol 0.23.5.

### Fixed

- `sol new` creates projects that work again. 0.23.3 pins Sol 0.23.5, and MoonBit now fails to resolve its dependencies (#150)
- `sol new` and `sol doctor` tell you to run `moon update && moon check --target js` to fetch MoonBit dependencies. They used to name `moon install` without an argument, which current MoonBit rejects (#149)

### Changed

- New projects use Sol 0.24.6, Luna 0.26.6 and signals 0.6.8. With them, `serve_static` no longer corrupts binary files, and API handlers can set the HTTP status (#134, #145)
- `sol generate` and the project templates write `#export_name`, `pkgtype` and `#derive(...)`, which current MoonBit accepts without warnings. `sol generate` also finds islands exported with `#export_name` (#129, #139)

## 0.23.3 (2026-10-20)

- Refresh bundled island hydration, form, navigation, and cleanup runtime.

## 0.23.2 (2026-10-19)

- Fix generated starter JSON methods and exclude associated methods from island entry points.
- Ship current MoonBit dependencies and updated typed route, action, and hydration generation.

## [0.23.0](https://github.com/mizchi/luna.mbt/compare/sol-v0.22.1...sol-v0.23.0) (2026-07-10)


### Features

* **npm:** add [@luna](https://github.com/luna)_ui/sol and [@luna](https://github.com/luna)_ui/astra CLI wrappers ([eb97017](https://github.com/mizchi/luna.mbt/commit/eb97017cf4a1deed3d9c90ff7694e3a7a3572bef))


### Bug Fixes

* align all [@luna](https://github.com/luna)_ui npm package versions at 0.20.0 ([0d5f727](https://github.com/mizchi/luna.mbt/commit/0d5f7273fd5c3daa1f6f0854ae0cb04c4eee84fd))
* align all [@luna](https://github.com/luna)_ui npm package versions at 0.20.0 ([87d6672](https://github.com/mizchi/luna.mbt/commit/87d6672038730544716ff07406368c0a61070c02))
* **npm:** bundle sol/astra CLI into dist/ for npm distribution ([1068695](https://github.com/mizchi/luna.mbt/commit/1068695c333200e238322d715d1e2aef810110ba))
* **npm:** bundle sol/astra CLI into dist/ for npm distribution ([64ebb32](https://github.com/mizchi/luna.mbt/commit/64ebb329790b94283e317e8cbf131fa3719adf7c))
* **sol:** make moon install use native shim ([f94b6f1](https://github.com/mizchi/luna.mbt/commit/f94b6f1070ac1273ba55a8bfba12948bbbdae840))
* **sol:** release cloudflare adapter template deps ([4f9ca51](https://github.com/mizchi/luna.mbt/commit/4f9ca5192bf4d4ecf3bca48d57148ca58f92955a))
* **sol:** slider hydration using CSS custom property ([fcd20be](https://github.com/mizchi/luna.mbt/commit/fcd20beeaf09aa23970fb24f8500905550129ea5))

## [0.22.1](https://github.com/mizchi/luna.mbt/compare/sol-v0.21.1-npm...sol-v0.22.1-npm) (2026-05-15)


### Bug Fixes

* publish the npm Sol CLI wrapper for the 0.22.1 version output fix

## [0.21.1](https://github.com/mizchi/luna.mbt/compare/sol-v0.21.0-npm...sol-v0.21.1-npm) (2026-05-14)


### Bug Fixes

* publish Sol CLI templates with Cloudflare adapter deps and the 0.21 release version

## [0.21.0](https://github.com/mizchi/luna.mbt/compare/sol-v0.20.2-npm...sol-v0.21.0-npm) (2026-05-14)


### Features

* add Sol route asset helpers, runtime adapters, Cloudflare starter support, typed action/API helpers, and `sol doctor`

## [0.20.2](https://github.com/mizchi/luna.mbt/compare/sol-v0.20.0...sol-v0.20.2-npm) (2026-05-13)


### Bug Fixes

* publish the npm Sol CLI wrapper for the Mooncake 0.20.2 install fix
* remove the unused `colorette` runtime dependency from `@luna_ui/sol`

## [0.20.0](https://github.com/mizchi/luna.mbt/compare/sol-v0.18.0...sol-v0.20.0) (2026-05-10)


### Bug Fixes

* align all [@luna](https://github.com/luna)_ui npm package versions at 0.20.0 ([0d5f727](https://github.com/mizchi/luna.mbt/commit/0d5f7273fd5c3daa1f6f0854ae0cb04c4eee84fd))
* align all [@luna](https://github.com/luna)_ui npm package versions at 0.20.0 ([87d6672](https://github.com/mizchi/luna.mbt/commit/87d6672038730544716ff07406368c0a61070c02))

## [0.18.0](https://github.com/mizchi/luna.mbt/compare/sol-v0.17.0...sol-v0.18.0) (2026-05-10)


### Features

* **luna:** add dangerouslySetInnerHTML and reactive props support ([e26d7a6](https://github.com/mizchi/luna.mbt/commit/e26d7a6f4cb28c7aba29b9da09e232de4a15d794))
* **npm:** add [@luna](https://github.com/luna)_ui/sol and [@luna](https://github.com/luna)_ui/astra CLI wrappers ([eb97017](https://github.com/mizchi/luna.mbt/commit/eb97017cf4a1deed3d9c90ff7694e3a7a3572bef))


### Bug Fixes

* **npm:** bundle sol/astra CLI into dist/ for npm distribution ([1068695](https://github.com/mizchi/luna.mbt/commit/1068695c333200e238322d715d1e2aef810110ba))
* **npm:** bundle sol/astra CLI into dist/ for npm distribution ([64ebb32](https://github.com/mizchi/luna.mbt/commit/64ebb329790b94283e317e8cbf131fa3719adf7c))
* **sol:** externalize shiki to reduce bundle size ([34c7548](https://github.com/mizchi/luna.mbt/commit/34c754831546903548bb129782e071ee71831f44))
* **sol:** slider hydration using CSS custom property ([fcd20be](https://github.com/mizchi/luna.mbt/commit/fcd20beeaf09aa23970fb24f8500905550129ea5))
