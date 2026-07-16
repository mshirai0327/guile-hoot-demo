# guile-hoot-demo 🐔

**Lisp（Scheme）でフロントエンドを書く**ための、できるだけシンプルなデモです。
[Guile Hoot](https://spritely.institute/hoot/)（Scheme → WebAssembly コンパイラ）を使い、
ページの動作ロジックをすべて Scheme で書いています。**バックエンドはありません**
——ビルドすると静的ファイル（HTML / CSS / JS / .wasm）になり、ただ配信するだけで動きます。

デモの中身:

- **カウンター** — ボタンのクリックで状態を増減し、表示を更新（クリックイベント + `set!` による状態）
- **メモ** — テキスト入力を読んで `<li>` を動的に生成し、リストに追加（DOM 生成）

---

## Scheme 超入門（Lisp が初めての人へ）

Scheme は Lisp の一種で、文法がとても小さいのが特徴です。ポイントは
**「すべてが `(関数 引数 引数 …)` という括弧の並び（S 式）」** という一点だけ。
JavaScript と並べると掴みやすいです。

| やりたいこと | JavaScript | Scheme |
|---|---|---|
| 関数呼び出し | `f(1, 2)` | `(f 1 2)` |
| 足し算 | `1 + 2 * 3` | `(+ 1 (* 2 3))` |
| 変数定義 | `const x = 10;` | `(define x 10)` |
| 再代入 | `x = x + 1;` | `(set! x (+ x 1))` |
| 関数定義 | `const g = (a) => a + 1;` | `(define (g a) (+ a 1))` |
| 無名関数 | `(a) => a + 1` | `(lambda (a) (+ a 1))` |
| ローカル変数 | `{ const y = 5; … }` | `(let ((y 5)) …)` |
| 条件分岐 | `if (c) { A } else { B }` | `(if c A B)` |
| 真 / 偽 | `true` / `false` | `#t` / `#f` |
| コメント | `// …` | `; …` |

演算子も「ただの関数」なので前に出ます（**前置記法**）。`1 + 2 * 3` は
`(+ 1 (* 2 3))` のように、計算の順序が括弧でそのまま見えます。

### デモのコードを読んでみる

`src/main.scm` のカウンターはこれだけです:

```scheme
(define *count* 0)                                   ; 変数（*…* は「状態」の慣習）

(define (render-count!)                              ; 引数なしの関数を定義（! は破壊的操作の慣習）
  (set-text-content! counter-value                   ;   要素のテキストを
    (number->string *count*)))                       ;   数値→文字列にして書き込む

(on-click (get-element-by-id "inc")                  ; "inc" 要素のクリックで…
  (lambda (event)                                    ;   無名関数（event を受け取る）
    (set! *count* (+ *count* 1))                     ;   状態を +1 し
    (render-count!)))                                ;   再描画する
```

- `(define x …)` で名前を束縛、`(set! x …)` で書き換え。
- `(lambda (event) …)` は JS の `(event) => {…}` と同じ。ここではクリックハンドラ。
- `!` や `*…*` は Scheme の**命名の慣習**（文法上の意味はない）。
  `!` = 副作用のある操作、`*foo*` = グローバルな可変状態、`->` = 変換（`number->string`）。
- 関数本体に式を複数並べると、上から順に評価され、最後の式の値が返り値になります。

これだけ分かれば `src/main.scm` は全部読めます。あとは実際に手を動かすのが速いので、
[EXERCISES.md](EXERCISES.md) のハンズオン課題に進んでください。

---

## 仕組み（ここが本題）

ブラウザには JavaScript の世界しかありません。Hoot は Scheme を Wasm にコンパイルし、
必要なブラウザ機能（DOM 操作など）だけを **JS 側から明示的に貸し出す**ことで橋渡しします。

```
┌─────────────────────┐   define-foreign     ┌──────────────────────┐
│  src/main.scm        │  ───────────────▶    │  public/app.js       │
│  src/dom.scm (Scheme)│    輸入する JS 関数   │  user_imports (JS)   │
│  → main.wasm         │  ◀───────────────    │  ブラウザ機能を貸す   │
└─────────────────────┘   これを呼び出す       └──────────────────────┘
```

対応関係の例（`getElementById`）:

```scheme
;; src/dom.scm — Scheme 側: 「document.getElementById という JS 関数を輸入する」
(define-foreign get-element-by-id
  "document" "getElementById"
  (ref string) -> (ref null extern))
```

```js
// public/app.js — JS 側: 同じ名前空間/名前で実体を渡す
user_imports: {
  document: {
    getElementById: (id) => document.getElementById(id),
  },
}
```

`"document"` `"getElementById"` という 2 つの文字列が、JS 側 `user_imports.document.getElementById`
とちょうど対応します。イベントは逆向きで、Scheme の手続きを `procedure->external` で
「JS から呼べる関数」に変換して `addEventListener` に渡します（`src/main.scm` の `on-click` 参照）。

### ファイル構成

| ファイル | 役割 |
|---|---|
| `src/main.scm` | アプリ本体。Lisp で書いた起動ロジック（状態・イベント・DOM 更新） |
| `src/dom.scm` | DOM API の薄いラッパ（`define-foreign` の宣言集） |
| `public/index.html` | 骨組みの HTML。`reflect.js` → `app.js` を読み込む |
| `public/app.js` | `main.wasm` を読み込み、ブラウザ機能を Scheme に渡す層 |
| `public/style.css` | 見た目（Scheme とは無関係） |
| `Makefile` / `manifest.scm` | ビルド環境とコマンド |

`main.wasm` と `reflect.js` / `reflect.wasm` / `wtf8.wasm` はビルド時に生成・コピーされます
（`.gitignore` 済み）。

---

## 使い方

### 1. Hoot を用意する

いずれかの方法で Guile Hoot をインストールします（[公式の案内](https://spritely.institute/hoot/)）。

- **Guix（推奨・一番簡単）**: このリポジトリで `guix shell` を実行すると、
  `manifest.scm` に従って Guile・Hoot・make が揃ったシェルに入れます。
  ```sh
  guix shell        # 依存を揃えたシェルに入る
  ```
- **macOS (Homebrew)**:
  ```sh
  brew tap aconchillo/guile && brew install guile-hoot
  ```
- **ソースから**: リポジトリを clone して `./bootstrap.sh && ./configure && make install`

### 2. ビルドして起動

```sh
make          # reflect 一式をコピー + Scheme を main.wasm にコンパイル
make serve    # 静的サーバ起動 → http://localhost:8088
```

ブラウザ（**Firefox 121+ / Chrome 119+ / Safari 26+**）で開くとデモが動きます。
古いブラウザだと Wasm GC 未対応で動きません（その旨がページに表示されます）。

> `make reflect` が reflect ファイルを見つけられない場合、Hoot の `share` ディレクトリ
> （例: `/usr/share/guile-hoot`）を指定してください:
> ```sh
> make HOOT_SHARE=/usr/share/guile-hoot reflect
> ```
> `guix shell` の中なら `$GUIX_ENVIRONMENT/share/guile-hoot` を自動で探します。

### 3. いじってみる

`src/main.scm` を編集して `make` すれば `main.wasm` が再生成されます。
ブラウザを再読み込みすれば反映されます。まずはカウンターの増分を変える、
新しいボタンを足す、あたりから始めるのがおすすめです。

段階的に学べるハンズオン課題を **[EXERCISES.md](EXERCISES.md)** に用意しました
（Lv.0 ウォームアップ → Lv.4 宣言的 UI）。上から順に進めるのがおすすめです。

---

## メモ

- **`make serve` について**: バックエンドではなく、ただの静的ファイル配信です
  （`python3 -m http.server`）。Python 3 は `.wasm` を `application/wasm` で返すので、
  Hoot の `WebAssembly.instantiateStreaming` がそのまま動きます。
  お好みの静的サーバに置き換えても構いません。
- **このリポジトリの Scheme は、この環境ではコンパイル実行していません**
  （`guild` が無いため、仕様に基づいて記述してあります）。最初の `make` が
  実際のコンパイル確認になります。型注釈やスペルのミスがあればそこで表面化します。

## 参考リンク

- Hoot 公式: <https://spritely.institute/hoot/>
- マニュアル: <https://files.spritely.institute/docs/guile-hoot/latest/>
- 「Building interactive web pages with Hoot」: <https://spritely.institute/news/building-interactive-web-pages-with-guile-hoot.html>
- ソース（GitLab）: <https://gitlab.com/spritely/guile-hoot>
