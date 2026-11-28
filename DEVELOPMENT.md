# FireStarting 開発方針

[rough.md](rough.md) の走り書きを整理・具体化したもの。設計判断はこの文書を正とし、変更する場合はここを更新する。決めた経緯は [docs/decisions/](docs/decisions/) に、仮決めと未決は [docs/todo.md](docs/todo.md) に残す。

## 決定事項

| 論点 | 決定 | 理由 |
|---|---|---|
| 次元・視点 | 2D 見下ろし(トップダウン)。重力なし、高さ表現なし | 平面を自由に動き回る操作感を優先。rough.md の「テラリア的」は横視点ではなく「掘って集める2Dマップ」の意味と解釈する |
| マップ | ランごとに自動生成 | ローグライクとしてのリプレイ性。ベース版は単純なノイズ地形で十分 |
| アート | ピクセルアート(16px タイル) | タイルマップと相性がよく、少人数でも素材を量産しやすい |
| ローグライク要素 | 死んだらランは最初から。ランを跨いでアンロックが蓄積する | 失敗しても「次は何か増えている」状態にし、3日遊び続ける動機にする |
| ゲームの終わり | ベース版はエンドレス、生存日数がスコア | クリア条件の設計は拡張項目に回し、まずループの手触りを固める |

---

## 1. コンセプト

> 昼に集めて、夜に火を起こす。火がつかなければ、そこで終わり。

### ターゲットと設計原則

ターゲットは「小学生が夏休みにハマって3日くらいやり続ける」。これを次の原則に翻訳する。

- **短いラン、何度も遊ぶ**: 1ラン 15〜30分。1日(昼+夜)は 5〜8分を目安にする(数値は仮。→ 未決事項)
- **ボタンは少なく**: 移動 / 掘る / 攻撃 / 決定 の4操作以内(ジャンプなし)。キーボードとゲームパッドの両方に最初から対応する
- **文字より絵と数字**: 温度ゲージ、炎の大きさ、日没までの空の色など、読まなくてもわかる表現を優先する
- **失敗しても必ず何かが残る**: ラン終了時にメタ通貨を獲得し、次のランで使えるものが1つは増える

### ゲームの柱

1. **追われる採集** — 日没タイマーに追われながら素材を集める緊張感
2. **火起こしの手応え** — 集めた素材の組み合わせで温度を作り、目標を超えたときの達成感
3. **積み上がる強さ** — ラン内の装備強化と、ランを跨ぐアンロックの二層で「強くなった」を感じさせる

---

## 2. コアループ

「昼 → 着火 → 夜 → 自強化」を1日とし、これを繰り返す。設計の元は議事録 火起こし21・22 と設計メモ（[docs/design-memos/](docs/design-memos/)）。用語は [GLOSSARY.md](GLOSSARY.md)。

```mermaid
flowchart TD
    Title[タイトル] --> Day
    Day["昼<br/>素材を集める"] -- "E で着火 / 日没" --> Fire
    Fire["着火<br/>素材を選んで温度を作る"] -- 戻る（昼に自分で開いたときだけ） --> Day
    Fire -- 足切り温度以上 --> Night
    Fire -- 届かない --> Over
    Night["夜<br/>焚火の結界の中で夜明けを待つ"] -- 夜明け --> Upgrade
    Night -- HP 0 --> Over
    Upgrade["自強化<br/>強化して「夜を明かす」"] -- 翌日: 足切り温度↑ --> Day
    Day -- HP 0 --> Over
    Over[ゲームオーバー] -- 灰を獲得 --> Title
```

### 昼

- マップを歩き回り、木・岩・草むらを掘って素材を集める。昼には魔物が出ない
- ときどき色の違うブロック（琥珀の古木・鱗片の岩・灰神楽の草）があり、上位の素材が出る
- E を押せば、いつでもその場で着火画面を開ける。開いているあいだは日没タイマーが止まる
- 日没タイマーが 0 になると、その場で着火画面が開く（戻れない）
- マップは毎日作り直す

### 着火

- 素材は「燃料」（灰被りの薪・陽だまりの枯れ枝）と「着火具」（星屑の火打石）の2分類。残りの3種は P3 で足す
- 持っている素材の種類ごとに、入れる個数を選ぶ（↑ ↓ を長押しすると連続で増減）。`FireCalculator` が温度を出す。陽だまりの枯れ枝と着火具が1つ以上ないと温度は 0
- 温度が足切り温度以上のときだけ火をつけられる。火がつくと、その場所に焚火を置いて夜になる（残りの昼は飛ばす）
- 昼に自分で開いたときは「戻る」で昼に戻れる
- 日没で開いたときは、持っている素材を全部入れても足切り温度に届かなければゲームオーバー
- 足切り温度はマップデータの「基本値 + 1日あたりの上昇 ×（日数 − 1）」。始まりの地は 100 + 30 ×（日数 − 1）

### 夜

- 昼と同じマップで過ごす。焚火のまわりの円が結界
- 結界の外には出られず、魔物は出ない。60秒で夜明け（P1 の仮の中身。P4 で作る）

### 自強化

- 着火の温度が足切り温度を超えた分に応じたポイントで、HP / 攻撃力 / 採掘速度を強化する（P1 の仮の中身。P5 で素材払いの装備製作に作り替える）
- 「夜を明かす」で次の日の昼へ

### ランの終了と周回

- 終了条件: HP が 0 になる、または着火に失敗する
- 終了時に生存日数と累計温度に応じてメタ通貨「灰」を獲得する
- 灰でアンロックを購入する(開始時の素材ボーナス、新素材の出現、初期 HP など)
- アンロック状況は `user://` に保存し、ランを跨いで引き継ぐ

---

## 3. ベース版 v0.1 "Ember" のスコープ

「様々な方向性に広げられるベース」を作ることが目的なので、ベース版は**ループが一周すること**だけに集中する。

### やる

- ノイズ生成による1バイオームの見下ろしマップ(床: 草地 / 土、障害物: 木 / 岩 / 草むら、外周は掘れない岩壁)
- プレイヤー: 8方向移動、掘る(採取)、近接攻撃
- 素材 3〜4種(例: 薪 = 燃料、枯れ草 = 火口、火打石 = 着火補助)
- ゾンビ 1種
- 日没タイマー
- 火起こし UI と温度計算、成功 / 失敗判定
- 強化 3項目(HP、攻撃力、採掘速度)
- ゲームオーバー画面 → タイトル
- 周回アンロック 1要素(開始素材ボーナス)
- メタ進捗のセーブ / ロード

### やらない(拡張フェーズへ)

- ラン途中のセーブ
- 複数バイオーム、洞窟、天候
- ボス、複数種の敵
- クラフト、装備の付け替え
- ストーリー、NPC
- マルチプレイ、モバイル対応

---

## 4. 拡張の方向性

ベース版は「データを足せば増える」「フェーズを足せば流れが変わる」構造にしておく。拡張軸ごとに触る場所を固定する。

| 拡張したいもの | 触る場所 | 備考 |
|---|---|---|
| 素材・ブロックの追加 | `data/items/*.tres`, `data/blocks/*.tres` | Resource を1つ足すだけ。コード変更なし |
| マップの追加・切り替え | `data/maps/*.tres`, `project.godot` の `astol_sphere/current_map` | 足切り温度や魔物の倍率はマップごとの値 |
| 敵の追加 | `data/enemies/*.tres` + `scenes/enemies/` | 挙動が違う敵はシーンを分ける |
| 火起こしの深化(湿度、風、レシピ) | `scripts/core/fire_calculator.gd` | 純粋関数なので差し替えやすい |
| バイオーム・洞窟・天候 | `scripts/core/map_generator.gd` | パラメータ追加かレイヤー追加で対応 |
| 強化項目・装備 | `data/upgrades/*.tres` | |
| 新フェーズ(例: 夜の襲撃防衛) | `PhaseManager` にフェーズを1つ登録 | 既存フェーズに手を入れない |
| クリア条件(N日目で脱出 等) | `GameState` に勝利判定を追加 | |

大きめの方向性としては、ボス戦、クラフト、協力プレイ、モバイル移植(Compatibility レンダラーへ切替)などが考えられる。いずれもベース版の構造を壊さずに載せられることを設計の判断基準にする。

---

## 5. 技術方針

### 環境

- Godot 4.7.2 stable
- GDScript、静的型付けを必須にする(`var hp: int`、戻り値の型を書く)
- 2D、レンダラーは現状の Forward+ を維持(モバイル展開時に Compatibility へ切替を検討)

### ピクセルアート設定

- タイルサイズ 16px
- 基準解像度 640x360(1080p で整数3倍。→ 480x270 との比較は未決事項)
- `rendering/textures/canvas_textures/default_texture_filter` を Nearest にする
- stretch は現状の `canvas_items` + `expand` を維持し、`scale_mode = integer` を試す
- フォント: `assets/fonts/DotGothic16-Regular.ttf`(OFL 1.1、ドット絵調の日本語対応フォント)を `gui/theme/custom_font` に設定し、全 Control の既定フォントにしている。Godot のデフォルトフォントは日本語グリフを含まないため、これを外すとテキストが豆腐(文字化け)になる

### アーキテクチャ

**Autoload(シングルトン)**

| 名前 | 責務 |
|---|---|
| `GameState` | ラン内の状態: 日数、インベントリ、HP、強化レベル、目標温度 |
| `PhaseManager` | フェーズの状態機械。`Main` 配下のフェーズシーンを差し替える |
| `EventBus` | フェーズやシーンを跨ぐシグナルの集約点 |
| `MetaProgress` | 周回アンロックと灰の残高。`user://meta.json` に保存 |
| `Audio` | 効果音の再生。ベース版は起動時にプロシージャル生成した短い波形を使う(音声ファイル不要) |

**フェーズ = シーン**

`DayPhase` / `FirePhase` / `NightPhase` / `UpgradePhase` をそれぞれ独立したシーンにし、`PhaseManager` が `Main.tscn` の下で入れ替える。フェーズ間の受け渡しは `GameState` 経由で行い、フェーズ同士は互いを知らない。

例外は昼・着火・夜の3つ。着火画面を開くあいだ、`PhaseManager` は昼のシーンを止めて残し、その上に着火画面を重ねる。着火が成功したら、昼のワールドとプレイヤーを夜のシーンへ渡してから昼のシーンを消す。

**データ駆動**

`Resource` のサブクラスでデータを定義し、実体は `.tres` として `res://data/` に置く。

- `ItemData`: 名前、アイコン、着火での役割(`FUEL` / `TINDER` / `IGNITER`。画面では FUEL と TINDER を「燃料」、IGNITER を「着火具」と表示する。TINDER は陽だまりの枯れ枝)、発熱量
- `BlockData`: タイル、硬さ(採掘にかかる時間)、ドロップする `ItemData`
- `EnemyData`: HP、攻撃力、移動速度、出現する最小日数
- `UpgradeData`: 名前、コスト、効果の種類と量
- `UnlockData`: 周回アンロック。灰のコストと、開始時に付与する素材や最大HPボーナス
- `MapData`: マップ（始まりの地など4つ）。名前、足切り温度の基本値と1日あたりの上昇、夜の魔物の数と強さの倍率、雨の降りやすさ、草むらの出やすさ、上位の素材のブロックに置き換わる率。今のマップは `project.godot` の `astol_sphere/current_map` で選ぶ

**マップ**

`TileMapLayer` を2枚使う(`TileMap` は非推奨): `Ground`(床、当たり判定なし)と `Blocks`(木・岩などの障害物、当たり判定あり)。`MapGenerator` はノード非依存の純粋ロジックにして、seed と `MapData` を渡せば同じ配置（`MapLayout`）が出るようにする。

**火起こし計算**

`FireCalculator` は static メソッドだけの純粋関数クラスにする。ゲームの中核であり、テストの主対象。

**通信の原則**

- signal up, call down: 子は親にシグナルで伝え、親は子のメソッドを直接呼ぶ
- 深い `get_node("../../Foo")` は禁止。`@export` で参照を渡すか `%UniqueName` を使う
- フェーズを跨ぐ通知は `EventBus` のシグナルにする

### フォルダ構成

```
res://
├── scenes/
│   ├── main/        Main.tscn, Title.tscn, GameOver.tscn
│   ├── phases/      DayPhase.tscn, FirePhase.tscn, NightPhase.tscn, UpgradePhase.tscn
│   ├── player/
│   ├── enemies/
│   ├── world/       World.tscn(Ground / Blocks の TileMapLayer を持つ)
│   └── ui/
├── scripts/
│   ├── autoload/    game_state.gd, phase_manager.gd, event_bus.gd, meta_progress.gd
│   ├── core/        fire_calculator.gd, map_generator.gd(ノード非依存)
│   └── data/        item_data.gd, block_data.gd, enemy_data.gd, upgrade_data.gd, map_data.gd
├── data/
│   ├── items/
│   ├── blocks/
│   ├── enemies/
│   ├── upgrades/
│   ├── unlocks/
│   └── maps/
├── assets/
│   ├── sprites/
│   ├── audio/
│   └── fonts/
├── tests/           headless で実行する検証スクリプト
└── tools/           gen_placeholder_art.gd(プレースホルダー画像の生成)
```

### コーディング規約

- 公式 GDScript スタイルガイドに従う(snake_case の変数・関数、PascalCase のクラス、インデントはタブ)
- シーンとスクリプトは同名ペアにして同じフォルダに置く(`Player.tscn` と `player.gd`)
- 再利用するスクリプトには `class_name` を付ける
- 1シーン1責務。肥大化したら子シーンに分割する
- コメントは「なぜ」が自明でないときだけ書く

### 入力マップ(M0 で定義)

| アクション | キーボード | ゲームパッド |
|---|---|---|
| `move_left` / `move_right` | A / D、← / → | 左スティック、十字キー |
| `move_up` / `move_down` | W / S、↑ / ↓ | 左スティック、十字キー |
| `dig` | J | X ボタン(左) |
| `attack` | K | B ボタン(右) |
| `interact` | E | Y ボタン(上) |
| `pause` | Esc | Start |

### 物理レイヤー名

| 番号 | 名前 |
|---|---|
| 1 | world |
| 2 | player |
| 3 | enemy |
| 4 | item |
| 5 | player_hitbox |
| 6 | enemy_hitbox |

### セーブ

- メタ進捗(灰の残高、アンロック状況、最高生存日数)のみ `user://meta.json` に JSON で保存する
- ラン途中のセーブは非対応。必要になったら `GameState` をシリアライズする方針で拡張する

### テスト

- `FireCalculator` と `MapGenerator` はノード非依存にし、スクリプトから直接呼んで検証できるようにする
- テストフレームワーク(GUT 等)の導入は M2 で温度計算が固まった時点で判断する

### MCP 駆動の開発ワークフロー

godot-mcp が接続されているので、Godot エディタの操作は原則 MCP ツールで行う。

| やりたいこと | 使うツール |
|---|---|
| シーンの新規作成、ノード追加 | `create_scene`, `add_node`, `save_scene` |
| スプライトの配置 | `load_sprite` |
| プロジェクトの実行・停止 | `run_project`, `stop_project` |
| 実行中のログ・エラー確認 | `connect_remote_debugger` → `get_remote_debug_output` |
| 見た目の確認 | `capture_screenshot` |
| プロジェクト情報の確認 | `get_project_info`, `get_godot_version` |

MCP ツールで扱えないもの(`.tres` の中身、`project.godot` の細かい設定、スクリプト本文、TileSet の定義)はファイルを直接編集する。どちらで作ったかに関わらず、動作確認は必ず `run_project` + リモートデバッガで行う。

### バージョン管理

`git init` 済み。マイルストーンごとに区切りのコミットを作る。

### Web 公開(GitHub Pages)

- `main`/`master` への push で `.github/workflows/deploy-web.yml` が動き、Godot の Web(HTML5)エクスポートを行って GitHub Pages にデプロイする(`actions/upload-pages-artifact` + `actions/deploy-pages`)。リポジトリの Settings → Pages で Source を「GitHub Actions」にする必要がある
- Web エクスポートは Forward+ が使えないため、`project.godot` の `[rendering]` に `renderer/rendering_method.web="gl_compatibility"` を追加し、Web だけ Compatibility レンダラーを使うようにしている(デスクトップ / エディタは Forward+ のまま)
- スレッド機能(`variant/thread_support`)は無効にしている。GitHub Pages はスレッド実行に必要な COOP/COEP ヘッダーをカスタム設定できないため
- `export_presets.cfg` の `exclude_filter` で `tests/`, `tools/` を公開ビルドから除外している
- ローカルで試す場合は Godot エディタの Export Templates を該当バージョン分インストールした上で `godot --headless --path . --export-release "Web" build/web/index.html`(`build/` は `.gitignore` 済み、CI が毎回作り直す)
- `.mcp.json` はローカル環境固有のパス(Godot 実行ファイル、godot-mcp のインストール場所)を含むため `.gitignore` 対象。リポジトリに公開しない

---

## 6. ロードマップ

| M | 内容 | 完了条件 |
|---|---|---|
| M0 | 土台: `git init`、入力マップ、物理レイヤー名、テクスチャフィルタ、フォルダ骨格、Autoload 4つ、`Main.tscn` とフェーズ切替のスタブ、`run/main_scene` の設定 | 空のフェーズが 昼 → 夜 → 強化 → 昼 とループする |
| M1 | 昼フェーズ: `MapGenerator` + `TileMapLayer`、プレイヤーの8方向移動 / 掘る、アイテム拾得、日没タイマー | 素材を集めて日没を迎えられる |
| M2 | 火起こし: `FirePhase` UI、`FireCalculator`、成功 / 失敗判定、ゲームオーバー画面 | 集めた素材で火がつく / つかないが決まる |
| M3 | ゾンビと戦闘: 敵 1種、近接攻撃、HP、被ダメージ、死亡 | 昼に「追われている」緊張感がある |
| M4 | 強化と複数日: `UpgradePhase`、日ごとの目標温度とゾンビ数のスケーリング | 3日以上のランが成立する |
| M5 | 周回とタイトル: `MetaProgress`、灰の獲得とアンロック、タイトル画面、セーブ / ロード | ゲームとして一周でき、2周目に変化がある |
| M6 | 見た目と音: ピクセルアートの差し替え、SE / BGM、炎の演出 | v0.1 "Ember" として人に渡せる |

M6 完了後、できれば実際に小学生に遊んでもらってプレイテストし、次の拡張軸を決める。

---

## 7. 未決事項

[docs/todo.md](docs/todo.md) に移した。
