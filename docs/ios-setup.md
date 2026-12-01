# TestFlightでのインストール(BUTSUYOKUと同じ方式)

GitHubのMacサーバーでビルドし、TestFlightに自動でアップロードします。手元のMacは不要です。
**最初に一度だけ**行う作業で、ほとんどはiPhoneのSafariからできます。

## 1. App Group と App ID を登録する
アプリとキーボードで履歴を共有するため、3つ登録します。すべて [developer.apple.com → Identifiers](https://developer.apple.com/account/resources/identifiers/list) の **＋** から。

**① App Group**
- App Groups → Continue
- Description: `Copipe`、Identifier: `group.com.shoshominn.copipe` → Register

**② アプリ本体の App ID**
- App IDs → App → Continue
- Description: `Copipe`、Bundle ID: **Explicit** `com.shoshominn.copipe`
- Capabilities で **App Groups** にチェック → Continue → Register
- 登録後、一覧から開き直して App Groups の **Configure** → `group.com.shoshominn.copipe` を選んで Save
- (すでに登録済みなら、開いて App Groups にチェック → Configure → Save だけでOK)

**③ キーボードの App ID**
- App IDs → App → Continue
- Description: `Copipe Keyboard`、Bundle ID: **Explicit** `com.shoshominn.copipe.keyboard`
- **App Groups** にチェック → Register → 開き直して Configure で同じグループを選んで Save

## 2. App Store Connectでアプリを作る
[App Store Connect](https://appstoreconnect.apple.com/apps) → アプリ → **＋ → 新規App**
- プラットフォーム: iOS
- 名前: `Copipe`(ストア上で他と重複不可。使えなければ「Copipe - コピー履歴」など。ホーム画面の表示名は `Copipe` のままです)
- プライマリ言語: 日本語
- バンドルID: `com.shoshominn.copipe`
- SKU: `copipe`
- ユーザアクセス: 完全アクセス

## 3. GitHub に Secrets を登録する
[このリポジトリの Settings → Secrets and variables → Actions](https://github.com/shoshominn/copipe/settings/secrets/actions) → **New repository secret** で4つ登録します。
値は **BUTSUYOKU に登録したものと同じ** で構いません(Secretsはリポジトリごとなので、もう一度登録が必要です)。

| Name | 値 |
|---|---|
| `ASC_KEY_ID` | App Store Connect APIのキーID |
| `ASC_ISSUER_ID` | Issuer ID |
| `ASC_PRIVATE_KEY` | `.p8` ファイルの中身すべて(`-----BEGIN PRIVATE KEY-----` 〜 `-----END PRIVATE KEY-----`) |
| `APPLE_TEAM_ID` | チームID(英数字10文字) |

> `.p8` が手元に残っていない場合は、App Store Connect → ユーザとアクセス → 統合 → App Store Connect API → チームキー で
> アクセス「Admin」のキーを新しく作ってください(ダウンロードは一度きりです)。

## 4. TestFlight に自分を追加する
App Store Connect → Copipe → **TestFlight → 内部テスト → ＋** でグループを作り、自分を追加します。

## 5. ビルドする
GitHub → **Actions → 「iOS → TestFlight」 → Run workflow**
- ビルド10〜15分 + Appleでの処理5〜15分ほどでTestFlightアプリに届きます

## 6. キーボードを有効にする(iPhone)
設定 → 一般 → キーボード → キーボード → **新しいキーボードを追加** → Copipe
→ 追加された「Copipe」をタップ → **フルアクセスを許可** をオン

入力中に 🌐 キーで切り替えると履歴が並び、タップでその場に入力されます。

## その後
- アプリのコードを変更してpushすると、自動でビルド・配信されます
- TestFlightのビルドは**90日で期限切れ**。近づいたら「Run workflow」で作り直してください
