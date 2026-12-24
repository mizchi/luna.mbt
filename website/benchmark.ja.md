---
title: Benchmark Report
sidebar: false
---

# Luna Benchmark Report

このページの数値はすべて、このリポジトリ内のスクリプトが出力したものです。各表には、それを再現するコマンドを併記しています。記憶や第三者のベンチマークからの引用は含みません。

数値は「どこまで信用してよいか」で分類しています:

| 分類 | 指標 | マシンによって変わるか |
|------|------|------------------------|
| **厳密** | バンドルサイズ、伝播回数 | 変わらない — どこで測ってもバイト/回数が一致 |
| **相対的** | Preact / React とのグリッドベンチ | 比率は保たれるが、絶対時間は保たれない |
| **参考値** | Signal スループット、MoonBit マイクロベンチ | マシン・実行ごとに変動する |

## 1. バンドルサイズ

Luna に「唯一のバンドルサイズ」はありません。公開エントリポイントは tree-shaking 可能で、import したものだけが出力に入ります — `resource-lite` の 351 B から、router + resource をフルに使う 27.5 KB まで。

```sh
node luna/scripts/treeshake-size.mjs --check
```

| エントリポイント | Minified | Gzip |
|------------------|---------:|-----:|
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

これらは `luna/scripts/treeshake-baseline.json` にコミットされており、CI は 1 バイトのずれでも失敗します。概算ではなく厳密値です。

### Preact との直接比較

**同じプログラム**を Luna 版と Preact 版の 2 通りでビルドし、生成物を計測します:

```sh
node luna/scripts/preact-size-compare.mjs --build
```

| シナリオ | Luna (min / gzip) | Preact (min / gzip) | 小さい方 |
|----------|------------------:|--------------------:|----------|
| `signals-only` | 8,326 / 2,962 B | 4,538 / 1,645 B | Preact |
| `signals-effect` | 9,935 / 3,416 B | 4,560 / 1,660 B | Preact |
| `memo` | 9,679 / 3,368 B | 4,604 / 1,673 B | Preact |
| `render-static` | 10,428 / 3,660 B | 10,738 / 4,642 B | **Luna** |
| `render-reactive` | 14,100 / 4,818 B | 20,564 / 8,134 B | **Luna** |
| `context-basic` | 5,849 / 2,120 B | 13,192 / 5,577 B | **Luna** |

**Preact が 3 勝、Luna が 3 勝**です。Signal 単体は Preact のほうが小さく、レンダラは Luna のほうが小さい。何かを描画し始めた時点で、これらのケースでは Luna が有利になります。

スクリプトは Luna の signal バンドルに繰り返し現れる 2 つの要因も報告します — 範囲外アクセスの panic 文字列と、スタックトレース解析のパス。どちらも Luna 自体ではなく MoonBit ランタイム由来です。

React はサイズ計測ハーネスに含まれていないため、このページは React のバンドルサイズについて何も主張しません。

## 2. リアクティビティを「回数」で測る

時間は揺れますが、更新回数は揺れません。このスイートは各ノードが**何回実行されたか**をアサートするので、伝播の退行は「遅いベンチ」ではなく「失敗するテスト」として現れます。

```sh
moon test --target js -p mizchi/luna/_bench
```

すべてのシナリオを signal への 5 回の書き込みで駆動します:

| シナリオ | 実測 | 意味 |
|----------|-----:|------|
| 無関係な signal に対する effect | **0** | 余計な起床がない |
| 読んでいる signal に対する effect | **5** | 1 書き込みにつき 1 回 |
| ダイヤモンド (2 経路) 越しの effect | **5** | グリッチフリー: 二重実行しない |
| 深さ 8 の memo チェーンの本体 | **40** | 8 memo × 5 書き込み、無駄なし |
| 5 回をまとめた batch での effect | **1** | `batch` が flush を畳む |
| 値が変わらない `watch` | **0** | 構造的等価でカットオフ |
| 値が潰れる memo 越しの effect | **5** | 下記参照 |
| `Eq` を見る memo 越しの effect | **0** | |

7 行目と 8 行目は、同じ導出を luna の 2 つのカットオフで測ったものです。`memo` は**同一性** (`physical_equal`) で判定するため、毎回新しい値を確保する計算 — ここでは組み立てた `String` — は、内容が変わっていなくても新しいオブジェクトを返し、依存先を起こしてしまいます。`memo_eq` は `Eq` で比較します:

```moonbit
// 5 回のソース更新で effect は 5 回
let loud = @resource.memo(() => "bucket \{src.get() / 100}")

// 同じ 5 回の更新で effect は 0 回
let quiet = @resource.memo_eq(() => "bucket \{src.get() / 100}")
```

ソース 1 変更あたりの本体評価回数はどちらも 1 回で、違うのは「何を再公開するか」だけです。

## 3. Signal のスループット

`runtime-bench.mjs` は、純粋な整数演算の**コントロールループ**と各シナリオを比較して比率を出します。生の ops/s より、別マシンでの再現性が高くなります。

```sh
node luna/scripts/runtime-bench.mjs
```

このページ末尾のマシンでの 5 回の中央値:

| シナリオ | ns/op | コントロール比 |
|----------|------:|---------------:|
| `control-loop` (基準) | 3.68 | 1.00 |
| `signal-set-get` | 10.62 | 2.80 |
| `signal-update-fn` | 15.12 | 4.13 |
| `batch-10-updates` | 30.38 | 8.32 |
| `create-signal` | 38.95 | 10.39 |
| `memo-after-update` | 87.62 | 23.12 |

signal の書き込み + 読み出しで、手書き演算ループ 1 回の約 **2.8 倍**のコストです。この比率もマシン間では動きます — リポジトリにコミットされた `runtime-bench-baseline.json` は、生成元マシンでの `signal-set-get` を 4.41 と記録しています。CI が厳密一致ではなく 20 % の許容幅で検査しているのはそのためです。

## 4. Preact / React との DOM ベンチマーク

```sh
just browser-bench js/luna/benches/grid.bench.ts     # vitest bench、Playwright 経由の実 Chromium
```

これは jsdom ではなく**ヘッドレス Chromium** で実行されます。この違いは重要です。以前のこのページは jsdom の数値を載せていましたが、マウント中心のケースで Luna を 1 桁近く過小評価していました。

5 回実行した p50 の中央値、ミリ秒 (小さいほど速い):

| シナリオ | Luna | Preact | React |
|----------|-----:|-------:|------:|
| 初回マウント、静的 2,500 セル | 1.44 | 3.03 | 1.95 |
| 初回マウント、リアクティブ 2,500 セル | 3.60 | 2.68 | 1.72 |
| 2,500 セルを全更新 | 1.05 | 1.15 | 0.81 |
| 初回マウント、5,000 セル | 3.37 | 6.70 | 3.36 |
| リストに 100 件追加 | 0.54 | 0.59 | 0.50 |

Luna を基準にすると:

| シナリオ | Preact | React |
|----------|-------:|------:|
| 初回マウント、静的 2,500 セル | 2.1 倍遅い | 1.4 倍遅い |
| 初回マウント、リアクティブ 2,500 セル | 1.3 倍速い | 2.1 倍速い |
| 2,500 セルを全更新 | 1.1 倍遅い | 1.3 倍速い |
| 初回マウント、5,000 セル | 2.0 倍遅い | 互角 |
| リストに 100 件追加 | 1.1 倍遅い | 1.1 倍速い |

正直に読むと:

- **静的なマウントでは Luna が最速か互角**ですが、リアクティブなマウントは 3 つの中で最も遅くなります。リアクティブ版は 2,500 セルのそれぞれに effect を作りますが、Preact と React は状態をコンポーネント 1 つに持ちます。
- **「2,500 セル全更新」は、きめ細かいリアクティビティに不利な形**です。グリッド全体を 1 つの signal に持たせ、各セルに動的な `className` バインディングを張るので、1 回の書き込みで 2,500 個のバインディングが再実行されます。それでも Preact と同程度で、React より 1.3 倍遅いだけです。`mizchi/signals` 0.6.7 より前は、このコストがバインディング数の 2 乗で増え、同じマシンで約 49 ms かかっていました。
- **リストへの追加**は 3 つともほぼ同じです。

以前のこのページは、全更新で Preact が 22.1 倍速いとしていました。当時の計測は Preact が DOM に反映するのを待っていなかったため、上の数値とは比較できません。

実行ごとのばらつきも実在します。5 回の p50 は、Luna の「2,500 セルを全更新」で 0.94〜1.41 ms、「初回マウント、リアクティブ 2,500 セル」で 3.19〜5.20 ms でした。この表の 30 % 程度までの差はノイズとして扱ってください。

## 5. MoonBit 側のベンチマーク

`moon bench` は SSR レンダラとシリアライザを対象にします。コンテナ環境の実時間は公開できるほど安定しません — 無変更のツリーで同じ `core/render` スイートが 10 倍以上ぶれることが観測されています。そのため CI は絶対速度ではなく、記録済みベースラインに対する **35 %** の許容幅で比較します:

```sh
node luna/scripts/moonbench-check.mjs --check
```

記録されているベースライン (`luna/scripts/moonbench-baseline.json`):

| スイート | ケース | ns/op |
|----------|--------|------:|
| `core/render` | list (10 items) | 2,530 |
| `core/render` | page | 2,665 |
| `core/render` | large_list (100 items, escaped) | 63,770 |
| `core/stream_render` | list (10 items) | 2,585 |
| `core/stream_render` | page | 2,980 |
| `core/stream_render` | large_list (100 items, escaped) | 72,740 |
| `core/serialize` | state_value_to_json: large_array | 3,200 |

同じ入力に対して、ストリーミング描画はバッファ描画より 2〜14 % 高コストです。これは最初のバイトを早く送り出すための対価です。

## Luna が向いている場面

願望ではなく、上記の実測に基づくと:

- **向いている**: ページの大半が静的で、リアクティブな領域が限られる場合 (ドキュメント、コンテンツサイト、局所更新のダッシュボード)。SSR と部分ハイドレーションが欲しい場合。UI 層を MoonBit の型システムで書きたい場合。
- **向いていない**: 画面の大半がリアクティブで、しかも頻繁に作り直される場合。バインディングごとに effect を作るため、上の計測ではリアクティブなマウントが Preact の 1.3 倍、React の 2.1 倍の時間がかかっています。
- **エコシステムは React/Preact と比較にならない** — コンポーネントライブラリ、devtools、採用のしやすさ、どれも別次元です。このページはそれを一切測っていませんが、実務では上のどの行より効いてくることが多い要素です。

`Signal`・`render`・ハイドレーションは MoonBit の全バックエンド向けにコンパイルできます (`luna/src` と `luna/src/core` は `supported_targets = "all"`)。ただし DOM 層 (`luna/src/dom`) は JS 専用で、公開している npm パッケージも JS 向けです。wasm-gc については、このページはまだ何もベンチマークできていません。

## 実行環境

このページの数値は、5 章の記録済みベースラインを除き、次の環境で計測しました:

- Linux x86-64、Intel Xeon @ 2.10 GHz、4 vCPU (コンテナ)
- Node.js v22.24.0
- Vitest 5.0.5、Playwright 経由のヘッドレス Chromium
- esbuild 0.28.2 (バンドル計測)
- moon 0.1.20261218 / moonc v1.0.0-rc3
- `mizchi/signals` 0.6.7
- React 19.3.1 + ReactDOM 19.3.1、Preact 11.0.1

すべて再実行するには:

```sh
node luna/scripts/treeshake-size.mjs --check
node luna/scripts/preact-size-compare.mjs --build
node luna/scripts/runtime-bench.mjs
node luna/scripts/moonbench-check.mjs --check
moon test --target js -p mizchi/luna/_bench
just browser-bench js/luna/benches/grid.bench.ts
```
