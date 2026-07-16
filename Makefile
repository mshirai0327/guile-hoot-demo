# guile-hoot-demo
#
#   make          … reflect 一式のコピー + Scheme を Wasm にコンパイル
#   make serve    … ビルドして静的サーバを起動（http://localhost:8088）
#   make reflect  … reflect.js / reflect.wasm / wtf8.wasm を public/ にコピー
#   make clean    … 生成物を削除

GUILD ?= guild
PORT  ?= 8088
WASM  := public/main.wasm

.PHONY: all reflect serve clean

all: reflect $(WASM)

# Scheme (src/) を WebAssembly にコンパイル。-L src で (dom) を解決する。
$(WASM): src/main.scm src/dom.scm
	$(GUILD) compile-wasm -L src -o $@ src/main.scm

# ブラウザ用ランタイム 3 点を Hoot のインストール先からコピー
reflect:
	@scripts/copy-reflect.sh public

# バックエンドなし。ただの静的ファイル配信（Python 3 が .wasm を application/wasm で返す）
serve: all
	@echo "→ ブラウザで http://localhost:$(PORT) を開いてください（Firefox / Chrome 推奨）"
	@cd public && python3 -m http.server $(PORT)

clean:
	rm -f $(WASM) public/reflect.js public/reflect.wasm public/wtf8.wasm
