# Motivnavi Chromium Settings

Motivnavi OS の Chromium を、**新しく作られたユーザー** が次の状態で使い始められるようにする初期設定スクリプトです。

- 表示言語: 日本語
- 検索エンジン: Google
- ブックマークバー:
  - [エノキ電気](https://enoki.xyz)
  - [Motivnavi OS](https://motivnavi.enoki.xyz)
  - [エノキ電気ニュース](https://blog.caramelos.xyz)

製作: **エノキ電気 ENOKI ELECTRONICS** — https://enoki.xyz

## 使い方

`/motivnavi/motivnavi-chromium-settings` に置いて、root で実行します。

```bash
sudo git clone https://github.com/jikantoki/motivnavi-chromium-settings /motivnavi/motivnavi-chromium-settings
sudo bash /motivnavi/motivnavi-chromium-settings/chromium-defaults-setup.sh
```

- 何度実行しても問題ありません。内容が変わるファイルだけ、元のファイルを `.bak.<日時>` で残してから書き換えます。
- `chromium-l10n` を apt で入れるため、ネットにつながった状態で実行してください。

### オプション

| オプション | 内容 |
|---|---|
| `--no-install` | apt を使いません（`chromium-l10n` を入れない）。インストーラー（Calamares）やライブ環境の組み立てなど、ネットが無い場面用 |

### 確認

今のユーザーの設定を変えずに、新規ユーザーと同じ状態で起動できます。

```bash
chromium --user-data-dir=$(mktemp -d)
```

ポリシーが効いているかは、Chromium で `chrome://policy` を開くと確認できます。

## 設定する内容

| 項目 | ファイル | 内容 |
|---|---|---|
| 日本語UI | （パッケージ `chromium-l10n`） | Debian 系の Chromium は英語以外の言語ファイルが別パッケージのため、これが無いとシステムが日本語でも英語表示になります |
| ブックマーク | `/etc/chromium/initial_bookmarks.html` | 初回起動時にブックマークバーへ読み込むブックマーク（ファビコン入り） |
| 初期設定 | `/etc/chromium/initial_preferences`（`master_preferences`） | ブックマークの読み込み元、ブックマークバーを常に表示、Webページの優先言語（`ja,en-US,en`） |
| 検索エンジン | `/etc/chromium/policies/recommended/enoki-search.json` | Google を既定の検索エンジンにする（recommended なので、ユーザーは後から変更できます） |

`/usr/share/chromium/` ではなく `/etc/chromium/` に置くので、Chromium を更新しても上書きされません。

## Motivnavi OS との連携

- **ISO 作成（penguins-eggs）**: マスター環境で一度実行しておけば、`/etc/chromium` がそのまま ISO に入るので、ライブ環境とインストール後の両方に反映されます。
  さらに [motivnavi-penguins-eggs-d](https://github.com/jikantoki/motivnavi-penguins-eggs-d) の `install-chromium-defaults` で、Calamares でのインストール時にも `--no-install` 付きで実行します。
- **アップデート（[Motivnavi Updater](https://github.com/jikantoki/motivnavi-updater)）**: 「Motivnavi Chromium Settings」として登録されていて、アップデート後にこのスクリプトを自動で実行します。

## 注意事項

- 反映されるのは **Chromium のプロファイルがまだ無いユーザー（初回起動）だけ** です。すでに Chromium を使っているユーザーのブックマークや言語設定は変わりません。
  試すときは `~/.config/chromium` を退避するか、上の「確認」の方法で起動してください。
  - `eggs tools skel` などで `/etc/skel/.config/chromium` ができていると、新規ユーザーも「初回起動」にならず反映されません。
- 検索エンジンの設定は、ほかのファイルで managed（強制）ポリシーが設定されていると、そちらが優先されます。その場合はスクリプトが警告を出します。
- UI が英語のままのときは、`/etc/chromium.d/` に `export LANGUAGE=ja` と書いたファイルを置くと日本語になります（`/usr/bin/chromium` の起動時に読み込まれます）。
- Windows で編集して改行が CRLF になると、`$'\r': command not found` のエラーになります。`sed -i 's/\r$//' chromium-defaults-setup.sh` で直せます（`.gitattributes` で LF に固定しています）。

## ブックマークを変更する

`chromium-defaults-setup.sh` の「2. 初期ブックマーク」にある `BOOKMARK_LIST` に、`"URL|名前|ファビコンのファイル名"` の形で追加・変更して、もう一度実行します。

ファビコンは `favicons/` に PNG（32×32 推奨）で置きます。実行時に base64 にしてブックマークファイルに埋め込むので、初回起動時から（サイトを開く前から）アイコンが表示されます。ファイルが無い場合は、アイコンなしで登録します。

| ファイル | サイト |
|---|---|
| `favicons/enoki.xyz.png` | https://enoki.xyz |
| `favicons/motivnavi.enoki.xyz.png` | https://motivnavi.enoki.xyz |
| `favicons/blog.caramelos.xyz.png` | https://blog.caramelos.xyz |

---

© エノキ電気 ENOKI ELECTRONICS — https://enoki.xyz
