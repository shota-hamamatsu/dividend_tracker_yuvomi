# 仕様: 月別・年別グラフのツールチップに銘柄の内訳を出す

月別配当額・年別配当額の棒（保有者の色の区間）にカーソルを当てたとき、保有者名と金額の下に、銘柄名と配当額の内訳を出す。
前提: `docs/specs/dividend-tracker-monthly-chart.md` v0.3、`dividend-tracker-currency.md`。

月別は現在の記録から計算する。年別は、年を確定したときに銘柄の内訳も保存し、それを出す。
この変更より前に確定した年には内訳が無いので、保有者名と金額だけを出す（現在の記録から推測して補わない）。同じ年を確定し直すと、現在の記録の内訳が付く。

## 対象ファイル

- `src/logic.ts`、`src/logic.test.ts`、`server/app.test.ts`、`server/store.test.ts`、`src/index.ts`、`modules/dividend-tracker/style.css`
- `modules/dividend-tracker/index.js`: ビルド結果
- `README.md`: グラフの説明

`locales/` と、`server/` のテスト以外のコードは変えない（サーバーは `src/logic.ts` を使うので、サイドカーの更新は必要）。

## `src/logic.ts`

```ts
export interface StockTotal { ticker: string; name: string; total: number }
export function monthlyStocks(records: DividendRecord[], currency: Currency, month: number, ownerId: number): StockTotal[]
```

- 指定した通貨・月・保有者の payments の `amount` を、銘柄コードごとに合計する（`amount` は端数処理済みの整数なので、足すだけで丸めない）。
- 同じ銘柄コードの記録が複数あれば 1 件にまとめる。`name` は最初に見つかった空でない銘柄名（無ければ空文字）。
- 合計が 0 の銘柄は含めない。
- 金額の大きい順。同額は銘柄コードの昇順。
- `total` の和は、`monthlyTotals` の同じ月・保有者の `total` と一致する。引数の配列は変更しない。

### 年別合計の保存

- `OwnerTotal` に `stocks?: StockTotal[]` を追加する。付くのは `buildYearlyTotal` が作る年別合計だけ。`annualTotals`・`monthlyTotals` の結果には付けない。
- `buildYearlyTotal`: 通貨・保有者ごとに、記録の 1 年分の金額（`recordTotal`）を銘柄コードごとに合計した `stocks` を付ける。まとめ方・0 の除外・並び順は `monthlyStocks` と同じ。
- `isValidYearlyTotal`: `stocks` は無くてもよい。あるときは配列で、各要素の `ticker` が空でない文字列（重複なし）、`name` が文字列、`total` が 1 以上の整数、`total` の和が保有者の `total` と一致すること。
- `yearlyChart` は `stocks` があればそのまま返す。
- 保存ファイルは version 4 のまま。省略できる項目を足すだけなので移行は要らず、以前のサイドカーに戻しても読める。

## 画面（`src/index.ts`）

- ツールチップの 1 行目は保有者名、2 行目はその保有者の金額（これまでどおり）。その下に銘柄を 1 行ずつ、左に銘柄名、右に金額で並べる。
- 銘柄名が空なら銘柄コードを出す。銘柄は件数を省略せず全部出す。
- 文字は `textContent` で入れる。`data-tooltip` は廃止し、区間の要素と内容の対応は `WeakMap` で持つ。
- 上にはみ出すときは、ツールチップを画面の上端の内側まで下げる。
- `aria-label` は変えない。

## 見た目（`style.css`）

- ツールチップの幅はグラフの幅まで。長い銘柄名は `…` で省略し、金額は省略しない。
- 内訳の上に区切り線を引く。金額は `tabular-nums`・右揃え。

## 受け入れ条件

- `monthlyStocks` のテスト: 通貨・月・保有者での絞り込み、同じ銘柄の合算、0 円の除外、並び順、該当なしで空配列、`monthlyTotals` との一致。
- `buildYearlyTotal` が内訳を付け、和が保有者の合計と一致する。`isValidYearlyTotal` が内訳なしを受け入れ、不正な内訳を拒否する。
- サイドカーのテスト: 確定の応答に内訳が入り、保存ファイルを開き直しても残る。
- プレビューで、月別の区間に銘柄名と配当額が出る。年別は、確定し直した年に内訳が出て、内訳の無い年は保有者名と金額だけが出る。通貨を切り替えると内訳もその通貨になる。
- 375px 幅でもツールチップがグラフからはみ出さない。
- lint・format:check・typecheck・test・build が通る。
