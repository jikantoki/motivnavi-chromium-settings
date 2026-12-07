#!/bin/bash
# Motivnavi Chromium Settings
# Chromium 新規ユーザー向け初期設定
#   - 日本語UI（chromium-l10n）
#   - 検索エンジン: Google（推奨ポリシー＝ユーザーが後から変更可）
#   - ブックマークバー: enoki.xyz / motivnavi.enoki.xyz / blog.caramelos.xyz
#
# 使い方: sudo bash /motivnavi/motivnavi-chromium-settings/chromium-defaults-setup.sh [--no-install]
#   --no-install  apt を使わない（chromium-l10n を入れない）。
#                 インストーラーやライブ環境の組み立てなど、ネットが無い場面用。
set -euo pipefail

NO_INSTALL=0
for arg in "$@"; do
  case "$arg" in
    --no-install) NO_INSTALL=1 ;;
    -h|--help)
      sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
      exit 0 ;;
    *) echo "不明なオプション: $arg" >&2; exit 1 ;;
  esac
done

if [ "$EUID" -ne 0 ]; then
  echo "sudo で実行してください" >&2
  exit 1
fi

CONF_DIR=/etc/chromium
STAMP=$(date +%Y%m%d%H%M%S)
install -d "$CONF_DIR" "$CONF_DIR/policies/recommended"

# 内容が変わるときだけ、元のファイルをバックアップしてから書き込む
# 使い方: printf '%s\n' "$内容" | write_file パス
write_file() {
  local dest=$1 tmp
  tmp=$(mktemp)
  cat > "$tmp"
  if [ -e "$dest" ] && cmp -s "$tmp" "$dest"; then
    rm -f "$tmp"
    echo "変更なし: $dest"
    return 0
  fi
  if [ -e "$dest" ]; then
    cp -a "$dest" "$dest.bak.$STAMP"
    echo "バックアップ: $dest.bak.$STAMP"
  fi
  cat "$tmp" > "$dest"
  chmod 644 "$dest"
  rm -f "$tmp"
  echo "書き込み: $dest"
}

# ---- 1. 日本語UI ------------------------------------------------------
# Debian系のchromiumは英語以外の言語ファイルが別パッケージ
if dpkg -s chromium-l10n >/dev/null 2>&1; then
  echo "chromium-l10n はインストール済みです"
elif [ "$NO_INSTALL" -eq 1 ]; then
  echo "注意: chromium-l10n が未インストールです（--no-install のためスキップ。UIは英語のままです）" >&2
elif DEBIAN_FRONTEND=noninteractive apt-get install -y chromium-l10n; then
  echo "chromium-l10n をインストールしました"
else
  echo "注意: chromium-l10n をインストールできませんでした（UI言語はスキップ）" >&2
fi

# ---- 2. 初期ブックマーク ----------------------------------------------
# パッケージ更新で上書きされないよう /etc 側に置く
BOOKMARKS="$CONF_DIR/initial_bookmarks.html"

# ブックマークバーに入れるもの: "URL|名前|ファビコン（favicons/ 内のファイル名）"
# ファビコンは base64 にしてブックマークファイルに埋め込む（初回起動時から表示される）
BOOKMARK_LIST=(
  "https://enoki.xyz/|エノキ電気|enoki.xyz.png"
  "https://motivnavi.enoki.xyz/|Motivnavi OS|motivnavi.enoki.xyz.png"
  "https://blog.caramelos.xyz/|エノキ電気ニュース|blog.caramelos.xyz.png"
)
FAVICON_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)/favicons"

{
  cat <<'EOF'
<!DOCTYPE NETSCAPE-Bookmark-file-1>
<META HTTP-EQUIV="Content-Type" CONTENT="text/html; charset=UTF-8">
<TITLE>Bookmarks</TITLE>
<H1>Bookmarks</H1>
<DL><p>
    <DT><H3 PERSONAL_TOOLBAR_FOLDER="true">ブックマーク バー</H3>
    <DL><p>
EOF
  for entry in "${BOOKMARK_LIST[@]}"; do
    IFS='|' read -r url name icon <<< "$entry"
    icon_attr=""
    if [ -n "$icon" ] && [ -f "$FAVICON_DIR/$icon" ]; then
      icon_attr=" ICON=\"data:image/png;base64,$(base64 -w0 "$FAVICON_DIR/$icon")\""
    elif [ -n "$icon" ]; then
      echo "注意: ファビコンが見つかりません: $FAVICON_DIR/$icon（アイコンなしで登録）" >&2
    fi
    echo "        <DT><A HREF=\"$url\"$icon_attr>$name</A>"
  done
  cat <<'EOF'
    </DL><p>
</DL><p>
EOF
} | write_file "$BOOKMARKS"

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
  printf '%s\n' "$PREFS_JSON" | write_file "$f"
done

# ---- 4. 検索エンジン = Google（recommended＝ユーザーが変更可能） --------
write_file "$CONF_DIR/policies/recommended/enoki-search.json" <<'EOF'
{
  "DefaultSearchProviderEnabled": true,
  "DefaultSearchProviderName": "Google",
  "DefaultSearchProviderKeyword": "google.com",
  "DefaultSearchProviderSearchURL": "https://www.google.com/search?q={searchTerms}",
  "DefaultSearchProviderSuggestURL": "https://www.google.com/complete/search?client=chrome&q={searchTerms}",
  "DefaultSearchProviderIconURL": "https://www.google.com/favicon.ico"
}
EOF

# managed（強制）ポリシーで別の検索エンジンが固定されていると recommended は負けるので警告
if [ -d "$CONF_DIR/policies/managed" ] && \
   grep -rl "DefaultSearchProvider" "$CONF_DIR/policies/managed" 2>/dev/null; then
  echo "注意: 上記の managed ポリシーで検索エンジンが固定されています。該当行を削除してください。" >&2
fi

echo
echo "完了。確認するには（既存プロファイルを汚さずに）:"
echo "  chromium --user-data-dir=\$(mktemp -d)"
