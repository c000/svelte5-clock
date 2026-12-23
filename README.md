# svelte5-clock

1日で針が1周する24時間時計（dayclock）を、Svelte 5 と SvelteKit で SVG に描いたものです。

https://c000.github.io/svelte5-clock/

## 時計の読み方

中央のメインの計器は、0時を真上にして1日で1周します。針は1本で、1分ごとに進みます。

- 目盛りは5分ごとです。長さで区切りを表し、長い順に 1時間・30分・15分・5分 です。
- 0・6・12・18時は、中央まで伸びる十字の線にしています。
- 18時から6時までの夜の時間帯は、斜線の帯で示しています。

四隅の小さな計器は、左上から時計回りに次のとおりです。

| 位置 | 表すもの | 1周   | 真上   | 主目盛り                               |
| ---- | -------- | ----- | ------ | -------------------------------------- |
| 左上 | 秒       | 1分   | 0秒    | 15秒ごと                               |
| 右上 | 分       | 1時間 | 0分    | 15分ごと                               |
| 右下 | 曜日     | 1週間 | 月曜   | 月曜と土曜の始まり                     |
| 左下 | 年の進み | 1年   | 1月1日 | 四半期の始まり（各月の初日にも目盛り） |

ページは `/` と `/dayclock` のどちらでも同じ時計です。

## 開発

Node.js 24 を使います。Nix があれば `nix develop` で同じ環境に入れます。

```sh
npm install
npm run dev      # 開発サーバー
npm run check    # 型チェック（svelte-check）
npm run format   # prettier で整形
```

`nix fmt` でも、prettier と nixfmt でまとめて整形できます。

## ビルドと公開

`@sveltejs/adapter-static` で全ページをプリレンダーし、`build/` に静的ファイルとして書き出します。

```sh
npm run build
npm run preview  # ビルド結果をローカルで確認
```

`main` に push すると、GitHub Actions（`.github/workflows/deploy.yml`）がビルドして GitHub Pages に公開します。サイトは `/svelte5-clock` 以下で配信されるので、ビルド時に環境変数 `BASE_PATH` で `paths.base` を渡しています。

検索エンジンには載せない設定です（`robots.txt` の `Disallow: /` と、各ページの `<meta name="robots" content="noindex">`）。
