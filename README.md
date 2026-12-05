# FireStarting

火起こしをモチーフにした2Dローグライク。設計の全体像は [DEVELOPMENT.md](DEVELOPMENT.md) を参照してください。

タスクの進捗と、今着手できる Issue は [タスクボード(GitHub Project)](https://github.com/orgs/UseAI-SeaUrchinPlease/projects/1) で管理しています(チームメンバーのみ閲覧可)。先行して終わらせる必要がある Issue は、Issue の「Relationships → Blocked by」に登録してください。

タスクボードの運用ルール:

- 着手するときは、その Issue に自分を担当者(assignee)として付ける。「今着手できる」は `is:issue is:open -is:blocked no:assignee`、「進行中」は `is:issue is:open has:assignee` で見る。PR は別のビュー(`is:pr is:open`)で見る
- 先行 Issue が終わっていない(blocked の)間は、その Issue に担当者を付けず、着手しない。着手済みなのに blocked になっている Issue は、`is:issue is:open is:blocked has:assignee` で見つけられる(出てきたら、担当を外すか、先行を先に終わらせる)
- 先行 Issue をクローズすると、後続の Issue は自動で「着手できる」側に移る。作業が終わる前にクローズしない(PR は `Closes #N` でマージ時に自動でクローズされる)
- 先行 Issue を「やらない(Not planned)」でクローズするときは、後続の Issue の Blocked by を外すか、後続の Issue もまとめてクローズする

## 操作方法

| 操作 | キーボード | ゲームパッド |
|---|---|---|
| 移動(8方向) | WASD / 矢印キー | 左スティック・十字キー |
| 掘る(採取) | J 長押し | X ボタン |
| 攻撃 | K | B ボタン |
| 決定・メニュー操作 | E | Y ボタン |
| オプション | Esc | Start |

- 説明画面: ランを始めるたびに1日の流れが出る。E で昼に進む
- 昼: マップを歩き回り、木・岩・草むらを掘って素材を集める。E でいつでもその場で着火画面を開ける。日没になると着火画面が開く
- 着火: ← → で素材を選択、↑ ↓ で個数変更(長押しで連続)、E で火をつける(足切り温度に届いていないとつけられない)。昼に自分で開いたときは「戻る」を選んで E で昼に戻れる
- 夜: 焚火の結界の中で夜明けを待つ。外に出て虚空の眷属と戦い、眷属の欠片を拾うこともできる
- 自強化: ↑ ↓ で項目選択、E で決定（装備の一覧では「戻る」で4つのボタンに戻る）
- 昼と夜: 画面の左に、そのフェーズで使うキーが出る。Esc でオプション（素材図鑑）を開く。開いているあいだはゲームが止まり、Esc か E で閉じる
- タイトル/ゲームオーバー画面も ↑ ↓ + E で操作

## 開発者へ向けたメモ

- Godot **4.7.2 stable** を使用。バージョン違いだとシーンやプロジェクト設定が壊れる可能性があるため揃えてください
- `class_name` を持つスクリプトを追加/変更した後は、一度 `godot --headless --path . --import` を実行してからでないと `Could not find type X` エラーが出ることがあります(クラスキャッシュの更新タイミングの都合)
- `.mcp.json` は各自のローカル環境(Godotの実行パスなど)に依存するため `.gitignore` 対象です。AI/MCPツールを使う場合は各自で作成してください
- 本プロジェクトの開発には [godot-mcp](https://github.com/LeeSinLiang/godot-mcp)(シーン編集・実行・デバッグ出力取得などをAIから操作するMCPサーバー)を使用しています
- テストは `tests/` にヘッドレスで実行できる形で置いています。`extends SceneTree` のものは `godot --headless --path . --script res://tests/xxx.gd`、Autoload に依存するものは `.tscn` にして `godot --headless --path . res://tests/Xxx.tscn` で実行してください
- 何日目に足切り温度に足りなくなるかは `godot --headless --path . --script res://tools/sim_gather.gd -- start 0.33` で見積もれます（マップの id と、一番近いブロックから掘り続けたときに比べた速さの割合）
- レンダラーはデスクトップ/エディタが Forward+、Web 書き出しのみ `gl_compatibility`(`project.godot` の `renderer/rendering_method.web` で上書き)。Web は Forward+ 非対応なので変更時は注意
- 日本語テキストは `assets/fonts/DotGothic16-Regular.ttf` を `gui/theme/custom_font` に設定して表示しています。外すと日本語が文字化け(豆腐)します
- `main`/`master` に push すると GitHub Actions (`.github/workflows/deploy-web.yml`) が自動でWeb版をビルドし GitHub Pages に公開します
- 設計や仕様に変更がある場合は `DEVELOPMENT.md` を正として更新してください
