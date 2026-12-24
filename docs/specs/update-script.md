# 仕様: 更新スクリプト

サーバー上のサイドカーと画面（モジュール）を、1 つのコマンドで `main` の最新に更新する。

## 対象ファイル

- `deploy/update.sh`（新規。POSIX sh）
- `README.md`: 更新手順

## 前提

- `docker-compose.yml` のあるフォルダに、`dividend_tracker_yuvomi`（このリポジトリの `git clone`、または ZIP などで置いたもの）、`modules/dividend-tracker`、`dividend-data` がある（`deploy/docker-compose.example.yml` の配置）。
- サービス名は `dividend-tracker`。`server/Dockerfile` からビルドする構成と、リポジトリをマウントして `node` のイメージで直接動かす構成の両方に対応する。

## 動作

`docker-compose.yml` のあるフォルダで `sudo sh dividend_tracker_yuvomi/deploy/update.sh` を実行する。

1. `dividend-data`、`modules/dividend-tracker`、`dividend-tracker` サービスがあるか調べる。無ければ何も変えずに終了コード 1 で止まる。
2. `records.json` があれば `records.json.bak-<日時>` に複製する。古い複製は消さない。
3. 最新の `main` を取得する。
   - `git clone` したもので `git` があれば、`git pull --ff-only`。
   - それ以外は、GitHub の `main.tar.gz` を `curl` で一時フォルダに取得・展開し、終わってから上書きする（`main` で消えたファイルは残る）。
4. モジュールのファイルを `modules/dividend-tracker` に上書きする。既にあるほかのファイル（yuvomi の `.yuvomi-install.json` など）は消さない。
5. サイドカーだけをビルド（必要な構成のみ）・再起動する。yuvomi と Caddy には触らない。

途中で失敗したら、そこで止まる。

## 受け入れ条件

- 成功時に、複製・取得・上書き・再起動が行われる。
- 前提が欠けているときは、何も変えずに止まる。取得が失敗したときは、モジュールの上書きと再起動をしない。
