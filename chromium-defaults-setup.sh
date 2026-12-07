#!/bin/bash
# Chromium 新規ユーザー向け初期設定
#   - 日本語UI（chromium-l10n）
#   - 検索エンジン: Google（推奨ポリシー＝ユーザーが後から変更可）
#   - ブックマークバー: enoki.xyz / motivnavi.enoki.xyz / blog.caramelos.xyz
# 使い方: sudo bash /motivnavi/motivnavi-chromium-settings/chromium-defaults-setup.sh
set -euo pipefail

if [ "$EUID" -ne 0 ]; then
  echo "sudo で実行してください" >&2
  exit 1
fi

CONF_DIR=/etc/chromium
STAMP=$(date +%Y%m%d%H%M%S)
install -d "$CONF_DIR" "$CONF_DIR/policies/recommended"

backup() {
  [ -e "$1" ] && cp -a "$1" "$1.bak.$STAMP" && echo "バックアップ: $1.bak.$STAMP"
  return 0
}

# ---- 1. 日本語UI ------------------------------------------------------
# Debian系のchromiumは英語以外の言語ファイルが別パッケージ
if apt-get install -y chromium-l10n; then
  echo "chromium-l10n をインストールしました"
else
  echo "注意: chromium-l10n が見つかりませんでした（UI言語はスキップ）" >&2
fi

# ---- 2. 初期ブックマーク ----------------------------------------------
# パッケージ更新で上書きされないよう /etc 側に置く
BOOKMARKS="$CONF_DIR/initial_bookmarks.html"
backup "$BOOKMARKS"
cat > "$BOOKMARKS" <<'EOF'
<!DOCTYPE NETSCAPE-Bookmark-file-1>
<META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
<TITLE>Bookmarks</TITLE>
<H1>Bookmarks</H1>
<DL><p>
    <DT><H3 PERSONAL_TOOLBAR_FOLDER="true">ブックマーク バー</H3>
    <DL><p>
        <DT><A HREF="https://enoki.xyz/">エノキ電気</A>
        <DT><A HREF="https://motivnavi.enoki.xyz/">Motivnavi OS</A>
        <DT><A HREF="https://blog.caramelos.xyz/">エノキ電気ニュース</A>
    </DL><p>
</DL><p>
EOF

# ---- 3. 初期設定（新しいプロファイルの初回起動時だけ適用） -------------
PREFS_JSON=$(cat <<EOF
{
  "distribution": {
    "import_bookmarks_from_file": "$BOOKMARKS",
    "skip_first_run_ui": true,
    "suppress_first_run_default_browser_prompt": true
  },
  "bookmark_bar": {
    "show_on_all_tabs": true
  },
  "intl": {
    "accept_languages": "ja,en-US,en"
  }
}
EOF
)

# 既存の初期設定ファイルがあればそれを置き換え、無ければ /etc/chromium に両方の名前で作る
targets=()
for f in "$CONF_DIR/initial_preferences" "$CONF_DIR/master_preferences" \
         /usr/lib/chromium/initial_preferences /usr/lib/chromium/master_preferences; do
  [ -e "$f" ] && targets+=("$f")
done
if [ ${#targets[@]} -eq 0 ]; then
  targets=("$CONF_DIR/initial_preferences" "$CONF_DIR/master_preferences")
fi
for f in "${targets[@]}"; do
  backup "$f"
  printf '%s\n' "$PREFS_JSON" > "$f"
  echo "書き込み: $f"
done

# ---- 4. 検索エンジン = Google（recommended＝ユーザーが変更可能） --------
cat > "$CONF_DIR/policies/recommended/enoki-search.json" <<'EOF'
{
  "DefaultSearchProviderEnabled": true,
  "DefaultSearchProviderName": "Google",
  "DefaultSearchProviderKeyword": "google.com",
  "DefaultSearchProviderSearchURL": "https://www.google.com/search?q={searchTerms}",
  "DefaultSearchProviderSuggestURL": "https://www.google.com/complete/search?client=chrome&q={searchTerms}",
  "DefaultSearchProviderIconURL": "https://www.google.com/favicon.ico"
}
EOF
echo "書き込み: $CONF_DIR/policies/recommended/enoki-search.json"

# managed（強制）ポリシーで別の検索エンジンが固定されていると recommended は負けるので警告
if [ -d "$CONF_DIR/policies/managed" ] && \
   grep -rl "DefaultSearchProvider" "$CONF_DIR/policies/managed" 2>/dev/null; then
  echo "注意: 上記の managed ポリシーで検索エンジンが固定されています。該当行を削除してください。" >&2
fi

echo
echo "完了。確認するには（既存プロファイルを汚さずに）:"
echo "  chromium --user-data-dir=\$(mktemp -d)"
