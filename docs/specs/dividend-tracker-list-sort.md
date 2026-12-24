# 仕様: 銘柄一覧の列ソート

銘柄一覧（`table.dt-list`）を、列の見出しを押して並び替えられるようにする。画面だけの機能で、保存データ・API・サイドカーは変えない。
一覧のその他の仕様は `docs/specs/dividend-tracker-ui.md` のまま。

## 対象ファイル

- `src/logic.ts` / `src/logic.test.ts`: 並び替えの関数とテスト
- `src/index.ts`: 見出しのボタンと状態
- `modules/dividend-tracker/style.css`: 見出しのボタンと矢印
- `modules/dividend-tracker/index.js`: ビルド結果

文言は追加しない（`locales/` は変えない）。

## 入出力（`src/logic.ts` に追加）

```ts
export type SortKey = 'owner' | 'ticker' | 'shares' | 'payDates' | 'total';

export interface ListSort {
    key: SortKey;
    descending: boolean;
}

export function nextSort(current: ListSort | null, key: SortKey): ListSort | null;

export function sortRecords(
    records: DividendRecord[],
    sort: ListSort | null,
    compareOwners: (a: number, b: number) => number,
): DividendRecord[];
```

- `nextSort`: 同じ列なら 昇順 → 降順 → 解除（null）。別の列、または null からは、その列の昇順。
- `sortRecords`: 新しい配列を返す（引数は変えない）。`sort` が null なら `sortForList(records)` と同じ。
  - まず `sortForList` で並べ、その結果を下の比較で安定ソートする。値が同じ行は、昇順でも降順でも `sortForList` の順。

| key | 昇順の比較 |
| --- | --- |
| `owner` | `compareOwners(a.ownerId, b.ownerId)` |
| `ticker` | `compareText(a.ticker, b.ticker)` |
| `shares` | `shares` の数値 |
| `payDates` | 受取日の早い順。1 つ目から順に比べ、途中まで同じなら受取日の少ないほうが先 |
| `total` | 同じ通貨の中で `recordTotal` の数値 |

- `total` は通貨が違う金額を比べない（為替換算はしない）。**先に通貨ごとにまとめ**（`CURRENCIES` の順。降順でもこの順は変えない）、その中で金額順にする。

## 画面（`src/index.ts`）

- 状態 `sort: ListSort | null`（初期値 null）。保存はしない。保有者フィルタ・追加・編集・削除・言語の変更では維持する。
- 5 つの列の見出しは `th[scope=col]` > `button.dt-sort[data-action="sort"][data-key="<SortKey>"]`（文字は今の見出し）。削除列はソートできない。
- 並び替え中の列の `th` にだけ `aria-sort="ascending"` / `"descending"` を付ける。
- ボタンを押すと `sort = nextSort(sort, key)` で `draw()` し、描き直した後の同じ列のボタンにフォーカスを戻す。
- 保有者は表示名の順。`Intl.Collator`（表示言語、`numeric: true`）で比べる。
- グラフと合計額には影響しない。

## 見た目（`style.css`）

- ボタンは見出しの文字と同じ見た目（枠線・塗りなし）。数値の列は右寄せのまま。`:focus-visible` で枠を出す。
- 矢印は CSS の `::after`: 昇順 `↑`、降順 `↓`、それ以外は薄い `↕`（押せることがタッチでも分かるように常に出す）。
- 375px 幅でも横にはみ出さない。

## 受け入れ条件

- `sortRecords` のテスト: 5 つの列の昇順・降順、同じ値の並び、null、引数を変えないこと、0 件、通貨の混在。
- `nextSort` のテスト: 3 段階の切り替えと、別の列への移動。
- lint・format:check・typecheck・test が通る。
- プレビューで、見出しのクリックと Enter で並びが変わり、フォーカスが残る。
