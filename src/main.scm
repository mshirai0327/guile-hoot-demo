;;; main.scm — このアプリの本体（すべて Scheme = Lisp）
;;;
;;; guild compile-wasm でこのファイルを WebAssembly にコンパイルすると、
;;; トップレベルの式が「ページ読み込み時に一度だけ」実行される。
;;; つまりこのファイルが「JS でいう起動スクリプト」に相当する。

(import (scheme base)
        (hoot ffi)   ; procedure->external
        (dom))       ; src/dom.scm で定義した DOM ラッパ

;;; ------------------------------------------------------------------
;;; 小さなヘルパ: クリックハンドラを登録する
;;; procedure->external で Scheme の手続きを「JS から呼べる関数」に変換し、
;;; addEventListener に渡す。proc は event 引数を 1 つ受け取る。
;;; ------------------------------------------------------------------
(define (on-click element proc)
  (add-event-listener! element "click" (procedure->external proc)))

;;; ==================================================================
;;; デモ 1: カウンター —— 状態(set!) + クリックイベント + 表示更新
;;; ==================================================================
(define *count* 0)
(define counter-value (get-element-by-id "counter-value"))

(define (render-count!)
  (set-text-content! counter-value (number->string *count*)))

(on-click (get-element-by-id "inc")
          (lambda (event) (set! *count* (+ *count* 1)) (render-count!)))
(on-click (get-element-by-id "dec")
          (lambda (event) (set! *count* (- *count* 1)) (render-count!)))
(on-click (get-element-by-id "reset")
          (lambda (event) (set! *count* 0) (render-count!)))

(render-count!) ; 初期表示

;;; ==================================================================
;;; デモ 2: メモ —— テキスト入力を読み、<li> を動的に生成して追加
;;; ==================================================================
(define note-input (get-element-by-id "note-input"))
(define note-list (get-element-by-id "note-list"))

(define (add-note event)
  (let ((text (get-value note-input)))
    (unless (string=? text "")
      (let ((item (create-element "li")))
        (set-text-content! item text)
        (append-child! note-list item)
        (set-value! note-input "")))))

(on-click (get-element-by-id "add-note") add-note)
