# ハンズオン課題 — Lisp でフロントエンド

`src/main.scm`（アプリ本体）と `src/dom.scm`（DOM ラッパ）、`public/app.js`（JS からブラウザ機能を貸す層）
の 3 つを行き来しながら、少しずつ機能を足していきます。上から順に進めてください。

各課題を試すたびに:

```sh
make          # 再コンパイル
make serve    # http://localhost:8088 で確認（起動済みなら再読み込みだけでOK）
```

> 💡 **この演習でいちばん大事なスキル**は「**新しいブラウザ機能を Scheme に生やす**」こと。
> やり方は毎回同じ 3 手順です:
> 1. `public/app.js` の `user_imports` に JS の実装を足す（`名前空間.フィールド名`）
> 2. `src/dom.scm` に対応する `define-foreign` を足して `export` する
> 3. `src/main.scm` からその手続きを呼ぶ
>
> Lv.1 でこの流れを丁寧に体験します。以降はこの型の繰り返しです。

---

## Lv.0 — ウォームアップ（既存コードを触るだけ）

新しい概念なし。`src/main.scm` だけをいじって「編集→`make`→再読み込み」の回転に慣れます。

1. カウンターの増分を `+1` から `+5` に変える。
2. 「×2」ボタンと「半分（`quotient` で割る）」ボタンを増やす
   （`index.html` にボタンを足し、`src/main.scm` で `on-click` を追加）。
3. カウンターの初期値を 0 以外にしてみる。

<details><summary>ヒント</summary>

`(quotient *count* 2)` で整数の割り算。`index.html` に
`<button id="double">×2</button>` を足したら、`src/main.scm` に
`(on-click (get-element-by-id "double") (lambda (event) (set! *count* (* *count* 2)) (render-count!)))`。
</details>

---

## Lv.1 — 新しい FFI を 1 つ生やす（★最重要）

**目標**: カウンターの値が**負のとき文字色を赤**にする。
これには「要素の style を変える」というブラウザ機能が新しく要ります。3 手順でやってみましょう。

**手順 1 — JS 側 (`public/app.js`)** の `element` に追加:

```js
setColor: (el, color) => { el.style.color = color; },
```

**手順 2 — Scheme ラッパ (`src/dom.scm`)** に追加し、`export` にも名前を足す:

```scheme
(define-foreign set-color!
  "element" "setColor"
  (ref null extern) (ref string) -> none)
```

**手順 3 — アプリ (`src/main.scm`)** の `render-count!` を書き換える:

```scheme
(define (render-count!)
  (set-text-content! counter-value (number->string *count*))
  (set-color! counter-value (if (< *count* 0) "crimson" "inherit")))
```

これで「Scheme に無かった能力を自分で追加する」感覚が掴めます。以降の課題はこの応用です。

**発展**: `classList.add` / `classList.remove` を同じ手順で生やし、CSS クラスで見た目を切り替える。

---

## Lv.2 — DOM を動的に作る・消す

メモ機能を育てます。DOM の生成・削除と、動的に作った要素へのイベント登録を扱います。

1. 追加したメモ（`<li>`）ごとに「削除」ボタンを付け、押したらその項目を消す。
2. `Enter` キーでも追加できるようにする（`"click"` ではなく input の `"keydown"` を見る）。

必要になる新しい FFI（Lv.1 の 3 手順で追加）:

- `remove-child!` … JS: `(parent, child) => parent.removeChild(child)`
- 親要素の取得 `parent-node` … JS: `(el) => el.parentNode`（結果は `(ref null extern)`）
- `key` イベントのキー名取得 … JS: `(event) => event.key`（結果は `(ref string)`）

<details><summary>削除ボタンの考え方</summary>

`add-note` の中で `<li>` を作るとき、一緒に「削除」`<button>` も作って `append-child!` し、
その button に `on-click` を付けます。ハンドラは**クロージャ**なので、その場の `item`（= 消したい `<li>`）を
そのまま覚えていられます:

```scheme
(let ((item (create-element "li"))
      (del  (create-element "button")))
  (set-text-content! item text)
  (set-text-content! del "削除")
  (on-click del (lambda (event)
                  (remove-child! (parent-node item) item)))
  (append-child! item del)
  (append-child! note-list item))
```
</details>

---

## Lv.3 — ブラウザ API と非同期を Scheme から使う

「DOM の外」のブラウザ機能に踏み込みます。やり方は同じ FFI の 3 手順です。

1. **永続化**: メモを `localStorage` に保存し、ページを開き直しても復元する。
   - `local-set!` … JS: `(k, v) => localStorage.setItem(k, v)`
   - `local-get` … JS: `(k) => localStorage.getItem(k)`（**戻り型は `(ref null string)`**。無ければ null）
   - まずは **1 件だけ**保存・復元を通すのが簡単。複数件はその後で
     （区切り文字で 1 本の文字列にまとめる。分割・結合の処理は自前で書くのも良い練習になります）。
2. **タイマー**: 「スタート/ストップ」で 1 秒ごとに自動でカウントアップするストップウォッチ。
   - `set-interval` … JS: `(f, ms) => setInterval(f, ms)`、引数の `f` は `(ref extern)`、`ms` は `f64`、戻り `i32`
   - `clear-interval` … JS: `(id) => clearInterval(id)`
   - コールバックは `(procedure->external (lambda () …))` のように渡します（`on-click` と同じ発想）。

<details><summary>localStorage の null の扱い</summary>

`local-get` の戻りが `(ref null string)` なので、Scheme では「値か、空かもしれない」ものとして
受け取ります。無い場合（初回）は空リストから始めればOK。まずは 1 件保存・復元だけを通し、
その後で複数件（区切り文字）に広げると詰まりにくいです。
</details>

---

## Lv.4 — 宣言的 UI（状態 → 再描画）

ここまでは DOM を直接いじってきましたが、フロントエンドの本命の考え方は
**「状態を 1 か所に持ち、状態が変わったら画面を作り直す」**（React 等と同じ発想）です。

**目標**: メモを **Scheme のリスト**として持ち、`render!` 関数がそのリストから `<ul>` の中身を
毎回まるごと描き直す構造にする。

```scheme
(define *notes* '())                       ; 状態はこれ 1 つ（文字列のリスト）

(define (render!)
  (clear-children! note-list)              ; いったん空にして
  (for-each                                ; リストの各要素について <li> を作る
    (lambda (text)
      (let ((item (create-element "li")))
        (set-text-content! item text)
        (append-child! note-list item)))
    *notes*))

(define (add-note event)
  (let ((text (get-value note-input)))
    (unless (string=? text "")
      (set! *notes* (append *notes* (list text)))   ; 状態を更新して
      (set-value! note-input "")
      (render!))))                                   ; 描き直すだけ
```

- 新しい FFI は `clear-children!` くらい（JS: `(el) => { el.replaceChildren(); }`）。
- `for-each` はリストの各要素に関数を適用する（JS の `array.forEach` 相当）。
- **削除も並び替えも「リストをいじって `render!` を呼ぶ」だけ**になり、DOM 操作が激減します。
  これが宣言的 UI の気持ちよさです。

**発展**: 各メモに「完了」フラグを持たせ（`(cons text done?)` のペアのリストに）、
完了は取り消し線で表示する。状態の形を変えるだけで `render!` が対応できることを体感してください。

---

## さらにその先（自由課題）

- **公開 API を叩く**: `fetch` を FFI で生やし、GitHub などの公開 JSON API を取得して表示。
  Hoot は非同期（Promise）に対応しています。バックエンドは自分で持たず、外部 API を読むだけ。
- **ミニ・テンプレート DSL**: `(div (@ (class "card")) (h2 () "…"))` のような S 式から DOM を組み立てる
  小さな関数を書く。Lisp が最も輝く領域です。公式ブログ
  [Building interactive web pages with Hoot](https://spritely.institute/news/building-interactive-web-pages-with-guile-hoot.html)
  が参考になります。
- **簡単なゲーム**: `<canvas>` の API を FFI で生やして、クリックで丸を描く etc.

---

### つまずいたら

- ページが真っ白 → ブラウザの開発者コンソール（F12）を見る。`app.js` で `console.error(e)` を出しています。
- `make` でコンパイルエラー → だいたい `dom.scm` の型注釈（`(ref string)` / `(ref null extern)` / `none`）か、
  `export` への追加忘れ、または `app.js` 側の名前空間・フィールド名の綴り違い。3 手順のどれかが揃っていない、
  というのが定番です。
- 使える型: `i32 i64 f32 f64 (ref string) (ref null string) (ref extern) (ref null extern) none`。
