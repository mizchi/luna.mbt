---
title: Benchmark Report
sidebar: false
---

# Luna Benchmark Report

Every figure on this page was produced by a script in this repository, and the
command that produces it is printed next to the table. Nothing here is quoted
from memory or from a third-party benchmark.

Numbers are grouped by how much you should trust them:

| Tier | Metric | Varies between machines? |
|------|--------|--------------------------|
| **Exact** | Bundle bytes, propagation counts | No — byte- and count-identical anywhere |
| **Comparative** | Grid benchmarks vs Preact / React | Ratios hold; absolute times do not |
| **Indicative** | Signal throughput, MoonBit micro-benchmarks | Machine- and run-dependent |

## 1. Bundle size

Luna has no single bundle size. The published entry points are tree-shakeable,
so what you ship is what you import — from 351 B for `resource-lite` to 27.5 KB
for the full router + resource surface.

```sh
node luna/scripts/treeshake-size.mjs --check
```

| Entry point | Minified | Gzip |
|-------------|---------:|-----:|
| `resource-lite` | 351 B | 210 B |
| `router-lite` | 2,535 B | 1,147 B |
| `signals-only` | 8,326 B | 2,962 B |
| `raw-signals` | 8,381 B | 3,009 B |
| `memo` | 9,679 B | 3,368 B |
| `signals-effect` | 9,935 B | 3,416 B |
| `resource-index` | 10,031 B | 3,495 B |
| `render` | 10,428 B | 3,660 B |
| `split-signals-shared` | 14,114 B | 4,827 B |
| `split-signals` | 18,876 B | 5,406 B |
| `router-index` | 23,971 B | 6,386 B |
| `router-resource` | 27,528 B | 7,381 B |

These are checked into `luna/scripts/treeshake-baseline.json` and CI fails on a
single byte of drift, so the table above is exact rather than approximate.

### Head to head with Preact

The comparison builds the *same program* twice — once against Luna, once
against Preact — and measures the resulting bundle:

```sh
node luna/scripts/preact-size-compare.mjs --build
```

| Scenario | Luna (min / gzip) | Preact (min / gzip) | Smaller |
|----------|------------------:|--------------------:|---------|
| `signals-only` | 8,326 / 2,962 B | 4,538 / 1,645 B | Preact |
| `signals-effect` | 9,935 / 3,416 B | 4,560 / 1,660 B | Preact |
| `memo` | 9,679 / 3,368 B | 4,604 / 1,673 B | Preact |
| `render-static` | 10,428 / 3,660 B | 10,738 / 4,642 B | **Luna** |
| `render-reactive` | 14,100 / 4,818 B | 20,564 / 8,134 B | **Luna** |
| `context-basic` | 5,849 / 2,120 B | 13,192 / 5,577 B | **Luna** |

**Preact wins 3, Luna wins 3.** Preact's signals core is smaller than Luna's;
Luna's renderer is smaller than Preact's VDOM. Once you render anything, Luna's
total comes out ahead in these cases.

The script reports two recurring contributors to Luna's signal bundles — the
bounds-check panic string and the stack-trace parsing path — both from the
MoonBit runtime rather than from Luna itself.

React is not part of the size harness, so this page makes no claim about React
bundle sizes.

## 2. Reactivity, as exact counts

Timing is noisy; update counts are not. This suite asserts *how many times*
each piece of the graph runs, so a regression in propagation shows up as a
failing test rather than as a slow benchmark.

```sh
moon test --target js -p mizchi/luna/_bench
```

Five signal writes drive every scenario:

| Scenario | Measured | Meaning |
|----------|---------:|---------|
| Effect on an unrelated signal | **0** | No spurious wakeups |
| Effect on the signal it reads | **5** | One run per write |
| Effect behind a diamond (2 paths) | **5** | Glitch-free: no double run |
| Memo bodies in a depth-8 chain | **40** | 8 memos × 5 writes, no redundancy |
| Effect for a batch of 5 writes | **1** | `batch` collapses the flush |
| `watch` on an unchanging value | **0** | Structural equality cuts off |
| Effect behind a value-collapsing memo | **5** | See below |
| Effect behind an `Eq`-aware memo | **0** | |

Rows 7 and 8 are the same derivation under the two cutoffs luna offers.
`memo` cuts off on **identity** (`physical_equal`), so a computation that
allocates — here a formatted `String` — hands back a new object on every run
and wakes its dependents even while the text is unchanged. `memo_eq` compares
with `Eq`:

```moonbit
// 5 effect runs over 5 source updates
let loud = @resource.memo(() => "bucket \{src.get() / 100}")

// 0 effect runs over the same 5 updates
let quiet = @resource.memo_eq(() => "bucket \{src.get() / 100}")
```

Both cost exactly one evaluation of the body per source change; the difference
is only in what they republish.

## 3. Signal throughput

`runtime-bench.mjs` runs each scenario against a **control loop** of pure
integer arithmetic and reports the ratio, so results survive being run on a
different machine better than raw ops/s do.

```sh
node luna/scripts/runtime-bench.mjs
```

Median of five runs on the machine described at the bottom of this page:

| Scenario | ns/op | × control loop |
|----------|------:|---------------:|
| `control-loop` (reference) | 3.68 | 1.00 |
| `signal-set-get` | 10.62 | 2.80 |
| `signal-update-fn` | 15.12 | 4.13 |
| `batch-10-updates` | 30.38 | 8.32 |
| `create-signal` | 38.95 | 10.39 |
| `memo-after-update` | 87.62 | 23.12 |

A signal write plus read costs about **2.8×** a hand-written arithmetic loop
iteration. The ratios still move between machines — the baseline committed in
`runtime-bench-baseline.json` records 4.41 for `signal-set-get` on the machine
that generated it — which is why CI checks these with a 20 % tolerance instead
of exact equality.

## 4. DOM benchmarks against Preact and React

```sh
just browser-bench js/luna/benches/grid.bench.ts     # vitest bench, real Chromium via Playwright
```

This runs in a **headless Chromium**, not jsdom. That distinction matters: an
earlier revision of this page reported jsdom figures, which understated Luna by
roughly an order of magnitude on mount-heavy cases.

Median p50 of five runs, in milliseconds (lower is better):

| Scenario | Luna | Preact | React |
|----------|-----:|-------:|------:|
| Initial mount, 2,500 static cells | 1.44 | 3.03 | 1.95 |
| Initial mount, 2,500 reactive cells | 3.60 | 2.68 | 1.72 |
| Update all 2,500 cells | 1.05 | 1.15 | 0.81 |
| Initial mount, 5,000 cells | 3.37 | 6.70 | 3.36 |
| Append 100 items to a list | 0.54 | 0.59 | 0.50 |

Relative to Luna:

| Scenario | Preact | React |
|----------|-------:|------:|
| Initial mount, 2,500 static cells | 2.1× slower | 1.4× slower |
| Initial mount, 2,500 reactive cells | 1.3× faster | 2.1× faster |
| Update all 2,500 cells | 1.1× slower | 1.3× faster |
| Initial mount, 5,000 cells | 2.0× slower | level |
| Append 100 items to a list | 1.1× slower | 1.1× faster |

Read that honestly:

- **Luna leads or ties on static mounts and is slowest on the reactive one.** The
  reactive grid creates one effect for each of its 2,500 cells, while Preact and
  React keep the state in a single component.
- **"Update all 2,500 cells" is a shape that fine-grained reactivity does not
  favour.** The benchmark holds the whole grid in one signal and gives every
  cell a dynamic `className` binding, so one write re-runs 2,500 bindings. Luna
  still lands level with Preact and 1.3× behind React. Before `mizchi/signals`
  0.6.7 the cost grew with the square of the number of bindings, and this row
  took about 49 ms on the same machine.
- **Appending to a list** is about the same in all three.

An earlier revision of this page put Preact 22.1× ahead on the full update. That
harness did not wait for Preact to commit to the DOM, so its figures cannot be
compared with these.

The run-to-run spread is real: across the five runs, Luna's p50 ranged from 0.94
to 1.41 ms for "update all 2,500 cells" and from 3.19 to 5.20 ms for "initial
mount, 2,500 reactive cells". Treat differences of up to about 30 % on this table
as noise.

## 5. MoonBit-side benchmarks

`moon bench` covers the SSR renderer and the serializer. Wall-clock results in
containerised environments swing far too wide to publish as headline numbers —
the same `core/render` suite has been observed varying by more than 10× on an
unmodified tree — so CI compares against a recorded baseline with a **35 %**
tolerance rather than asserting absolute speed:

```sh
node luna/scripts/moonbench-check.mjs --check
```

The recorded baseline (`luna/scripts/moonbench-baseline.json`):

| Suite | Case | ns/op |
|-------|------|------:|
| `core/render` | list (10 items) | 2,530 |
| `core/render` | page | 2,665 |
| `core/render` | large_list (100 items, escaped) | 63,770 |
| `core/stream_render` | list (10 items) | 2,585 |
| `core/stream_render` | page | 2,980 |
| `core/stream_render` | large_list (100 items, escaped) | 72,740 |
| `core/serialize` | state_value_to_json: large_array | 3,200 |

Streaming render costs 2–14 % more than buffered render on the same input,
which is the trade for emitting the first bytes earlier.

## Where Luna fits

Based on the measurements above rather than on aspiration:

- **A good fit** when pages are mostly static with a few reactive regions
  (documentation, content sites, dashboards with localised updates), when you
  want SSR plus partial hydration, and when you want the UI layer written in
  MoonBit's type system.
- **A poor fit** when most of the screen is reactive and is rebuilt often. Luna
  creates an effect per binding, and the reactive mount above takes 1.3× as long
  as Preact and 2.1× as long as React.
- **Not yet comparable to React/Preact in ecosystem** — component libraries,
  devtools, and hiring pool are all in a different league. Nothing on this page
  measures that, and it usually matters more than any row above.

`Signal`, `render` and hydration compile to every MoonBit backend
(`luna/src` and `luna/src/core` declare `supported_targets = "all"`), but the
DOM layer (`luna/src/dom`) is JS-only, and the published npm package targets JS.
The wasm-gc story is not something this page can benchmark yet.

## Environment

Except for the recorded baseline in section 5, the figures on this page were
measured on:

- Linux x86-64, Intel Xeon @ 2.10 GHz, 4 vCPU (containerised)
- Node.js v22.24.0
- Vitest 5.0.5, headless Chromium via Playwright
- esbuild 0.28.2 (bundle measurements)
- moon 0.1.20261218 / moonc v1.0.0-rc3
- `mizchi/signals` 0.6.7
- React 19.3.1 + ReactDOM 19.3.1, Preact 11.0.1

Re-run everything with:

```sh
node luna/scripts/treeshake-size.mjs --check
node luna/scripts/preact-size-compare.mjs --build
node luna/scripts/runtime-bench.mjs
node luna/scripts/moonbench-check.mjs --check
moon test --target js -p mizchi/luna/_bench
just browser-bench js/luna/benches/grid.bench.ts
```
