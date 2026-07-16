;;; (dom) — ブラウザの DOM API を Scheme から呼ぶための薄いラッパ
;;;
;;; define-foreign は「JS の関数を Scheme の手続きとして輸入する」宣言。
;;;
;;;   (define-foreign 名前 "名前空間" "フィールド名" 引数型 ... -> 戻り型)
;;;
;;; ここで書いた "名前空間"/"フィールド名" は、JS 側 (public/app.js) の
;;; user_imports オブジェクトのキーとちょうど対応する。
;;; 例: "document" "getElementById" -> user_imports.document.getElementById
;;;
;;; 型の意味:
;;;   (ref string)      … 文字列
;;;   (ref extern)      … JS のオブジェクト(非 null)。DOM 要素など
;;;   (ref null extern) … JS のオブジェクト(null かもしれない)
;;;   none              … 戻り値なし

(library (dom)
  (export get-element-by-id
          create-element
          set-text-content!
          append-child!
          get-value
          set-value!
          add-event-listener!)
  (import (scheme base)
          (hoot ffi))

  (define-foreign get-element-by-id
    "document" "getElementById"
    (ref string) -> (ref null extern))

  (define-foreign create-element
    "document" "createElement"
    (ref string) -> (ref extern))

  (define-foreign set-text-content!
    "element" "setTextContent"
    (ref null extern) (ref string) -> none)

  (define-foreign append-child!
    "element" "appendChild"
    (ref null extern) (ref null extern) -> (ref null extern))

  (define-foreign get-value
    "element" "getValue"
    (ref null extern) -> (ref string))

  (define-foreign set-value!
    "element" "setValue"
    (ref null extern) (ref string) -> none)

  (define-foreign add-event-listener!
    "element" "addEventListener"
    (ref null extern) (ref string) (ref null extern) -> none))
