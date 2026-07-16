;; guix shell 用の開発環境定義。
;;
;;   guix shell         … このマニフェストの依存を揃えたシェルに入る
;;
;; guile-next: Hoot が要求する新しめの Guile
;; guile-hoot: Scheme -> Wasm コンパイラ本体（guild compile-wasm と reflect 一式）
;; gnu-make:   Makefile 実行用
(use-modules (guix packages)
             (gnu packages base)
             (gnu packages guile)
             (gnu packages guile-xyz))

(packages->manifest (list guile-next guile-hoot gnu-make))
