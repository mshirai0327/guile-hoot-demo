#!/bin/sh
# copy-reflect.sh — Hoot のインストール先から reflect 一式を public/ にコピーする。
#
# reflect.js / reflect.wasm / wtf8.wasm の 3 つは ABI が結合しているので、
# 必ず「同じ Hoot」からまとめてコピーする（バラバラにしない）。
#
# 使い方:   scripts/copy-reflect.sh <コピー先ディレクトリ>
# 明示指定: HOOT_SHARE=/path/to/guile-hoot scripts/copy-reflect.sh public

set -eu

DEST="${1:-public}"
FILES="reflect.js reflect.wasm wtf8.wasm"

# 探索候補（上から順に、reflect.wasm が見つかった最初の場所を採用）
CANDIDATES="
${HOOT_SHARE:-}
${GUIX_ENVIRONMENT:-}/share/guile-hoot
/usr/share/guile-hoot
/usr/local/share/guile-hoot
"
# Homebrew
if command -v brew >/dev/null 2>&1; then
  CANDIDATES="$CANDIDATES $(brew --prefix 2>/dev/null)/share/guile-hoot"
fi
# guild の隣（... /bin/guild -> ... /share/guile-hoot）
if command -v guild >/dev/null 2>&1; then
  GBIN=$(command -v guild)
  CANDIDATES="$CANDIDATES $(dirname "$GBIN")/../share/guile-hoot"
fi

SRC=""
for dir in $CANDIDATES; do
  [ -n "$dir" ] || continue
  if [ -f "$dir/reflect.wasm" ]; then SRC="$dir"; break; fi
  # 念のため配下も検索（share/guile-hoot/... の深い場所に入る配布もある）
  found=$(find "$dir" -name reflect.wasm 2>/dev/null | head -n 1 || true)
  if [ -n "$found" ]; then SRC=$(dirname "$found"); break; fi
done

if [ -z "$SRC" ]; then
  echo "エラー: reflect.wasm を見つけられませんでした。" >&2
  echo "  Hoot をインストールした上で、share ディレクトリを HOOT_SHARE で指定してください。" >&2
  echo "  例: make HOOT_SHARE=/usr/share/guile-hoot reflect" >&2
  echo "  （guix shell の中なら \$GUIX_ENVIRONMENT/share/guile-hoot を自動で探します）" >&2
  exit 1
fi

mkdir -p "$DEST"
for f in $FILES; do
  if [ ! -f "$SRC/$f" ]; then
    echo "エラー: $SRC に $f がありません。" >&2
    exit 1
  fi
  cp -f "$SRC/$f" "$DEST/$f"
done

echo "reflect 一式をコピーしました: $SRC -> $DEST"
