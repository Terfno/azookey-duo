# azookey-duo

`layouts/` の配列データは azooKey の現行 CustardKit 形式に沿っています。`schema/custard.schema.json` は編集補助と JSON 構造の検証のための非公式なプロジェクト用 Schema です。アプリの配列仕様を定める公式資料ではありません。

## スクリーンショット

### キーボード配列

<img src="https://i.gyazo.com/74a2dccb251aac5cfce312051ffb1c46.png" alt="azooKey のキーボード配列（1枚目）" width="240">
<img src="https://i.gyazo.com/c070ee1ed50a994df4cc38c788d8f260.png" alt="azooKey のキーボード配列（2枚目）" width="240">

### 音声入力

<img src="https://i.gyazo.com/ba280f290d8c19ef2ea8e0636d4f733f.png" alt="AssistiveTouch のダブルタップ設定" width="240">
<img src="https://i.gyazo.com/36b81b06b7ddf7f00de295fc62e81943.png" alt="音声入力をクリップボードにコピーするショートカット" width="240">

出典は [iPhone Duo は文字入力が辛いので azooKey で解決する](https://scrapbox.io/terfno/iPhone_Duo_%E3%81%AF%E6%96%87%E5%AD%97%E5%85%A5%E5%8A%9B%E3%81%8C%E8%BE%9B%E3%81%84%E3%81%AE%E3%81%A7_azooKey_%E3%81%A7%E8%A7%A3%E6%B1%BA%E3%81%99%E3%82%8B) です。

## VS Code

`.vscode/settings.json` で `layouts/onishi-*-duo-*.json` に Schema を関連付けています。対象ファイルを開くと入力補完と検証が利用できます。

## Zed

[Zed の JSON 言語設定](https://zed.dev/docs/languages/json)に沿って、`.zed/settings.json` で `layouts/onishi-*-duo-*.json` に Schema を関連付けています。Zed でこのプロジェクトフォルダを開くと、対象ファイルで Schema に基づく補完を利用できます。

## 検証

リポジトリのルートで mise を使って実行します。

```sh
mise trust
mise install ruby
mise run setup
mise run test
```

Ruby は `mise.toml` の `[tools]`、Bundler と gem はチェックサム付きの `Gemfile.lock` で固定しています。セットアップとテストは lockfile を変更せずに実行します。

テストでは `layouts/*.json` をすべて検証します。

## 形式と互換性

Schema は Draft 2020-12 で、参照元は [azooKey の CustardKit](https://github.com/azooKey/azooKey/tree/86320268f3da4740978920d1b19f3a46cab89cce/AzooKeyCore/Sources/CustardKit) です。確認したファイルは `CustardKit.swift`、`CustardActions.swift`、`CustardInterfaceVariation.swift`、`CustardKeyLabelStyle.swift`、`FlickDirection.swift` です。

Swift decoder は未知プロパティを多くの場合無視しますが、この Schema は入力誤りを見つけるため未知プロパティを拒否します。VS Code 上で有効でもアプリの挙動を保証しません。

以下は decoder の形式に合わせています。

- 長押しの `duration` と `replace_default` の `replace_type` / `fallbacks` は省略または `null` を許可します。decoder はそれぞれ既定値（`normal`、`default`、空配列）を使います。`start` と `repeat` は必須です。
- システムタブの既知識別子には `__` 接頭辞付きも許可し、action の `__paste` も許可します。
- QWERTY 専用 system key は `pc_style` かつ `grid_fit` の場合に限ります。Swift decoder はキー配列を specifier ごとの辞書にまとめ、重複 specifier は後の要素で上書きしてから検証します。Schema は配列の各要素を検査するため、上書きされる要素も条件を満たす必要があります。
- label は `text` / `system_image` の旧形式と、4種類の明示的な `type` 形式を扱います。type 省略形式は `text` または `system_image` のどちらか一つだけを持つ場合に限り有効です。`type` が無効・null・未知の場合、Swift decoder は旧形式として再解釈せず拒否します。2つの旧形式フィールドの併記も拒否します。Schema はこれらに加え、明示形式で使われない余分な既知フィールドも拒否します。
- 座標・寸法・grid count は decoder が `Double` として読むため小数を許可します。`grid_fit` の count は Swift 側で整数化され、寸法の負値は絶対値に変換されます。Schema は数値の正負や範囲を制約しません。

この検証では grid bounds、重複配置、レイアウトと各キー specifier の整合性は検査しません。また、アプリ内の動作、実行時データ、SF Symbols の存在や表示は確認しません。
