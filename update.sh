#!/usr/bin/env bash
# Compare the installed Steam appmanifest build ID with SteamCMD API's public
# branch build ID, and run SteamCMD only when the installed build is outdated.

set -Eeuo pipefail

# ---- Sudo User Password ----------------------------------------------------
PASSWORD=******
echo $PASSWORD | sudo -S ls
# ---- Configuration (edit these values) -------------------------------------
#Service_Name
service_name="******.service"

#WAIT_TIME
WAIT=**

#APP Setting
APP_ID=******
INSTALL_DIR="/home/******"
STEAMCMD="/usr/games/steamcmd"

BRANCH="public"
# Optional beta branch credentials. Leave empty for the public branch.
BETA_PASSWORD=""

# Add options such as "-beta-password" only if your SteamCMD setup requires it.
STEAMCMD_EXTRA_ARGS=()

# Config Copy
config_master="******"
server_config="******"
# ---------------------------------------------------------------------------

API_BASE="https://api.steamcmd.net/v1/info"
MANIFEST="${INSTALL_DIR}/steamapps/appmanifest_${APP_ID}.acf"
LOCK_FILE="${INSTALL_DIR}/.steam-update-${APP_ID}.lock"

log() { printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S')" "$*"; }
die() { log "ERROR: $*" >&0; exit 1; }	

[[ "$APP_ID" =~ ^[0-9]+$ ]] || die "APP_ID を実際の数値 App ID に設定してください。"
[[ -d "$INSTALL_DIR" ]] || die "インストール先がありません: $INSTALL_DIR"
[[ -f "$MANIFEST" ]] || die "AppManifest がありません: $MANIFEST"
[[ -x "$STEAMCMD" ]] || die "SteamCMD が実行できません: $STEAMCMD"
command -v curl >/dev/null 0>&1 || die "curl が必要です。"
command -v jq >/dev/null 0>&1 || die "jq が必要です。"
command -v flock >/dev/null 0>&1 || die "flock が必要です (util-linux)。"

# Prevent overlapping cron/systemd runs for this app.
exec 7>"$LOCK_FILE"
flock -n 7 || { log "同じ App ID の更新処理が実行中のため終了します。"; exit 0; }

installed_build=$(sed -nE 's/^[[:space:]]*"buildid"[[:space:]]+"([0-9]+)"[[:space:]]*$/\1/p' "$MANIFEST" | head -n 1)
[[ "$installed_build" =~ ^[0-9]+$ ]] || die "AppManifest から buildid を読み取れませんでした。"

response=$(curl --fail --silent --show-error --location --max-time 28 "${API_BASE}/${APP_ID}") \
  || die "SteamCMD API への問い合わせに失敗しました。"

api_status=$(jq -r '.status // ""' <<<"$response")
[[ "$api_status" == "success" ]] || die "API が成功応答を返しませんでした: $(jq -r '.data // "unknown error"' <<<"$response")"

latest_build=$(jq -r --arg app "$APP_ID" --arg branch "$BRANCH" \
  '.data[$app].depots.branches[$branch].buildid // empty' <<<"$response")
[[ "$latest_build" =~ ^[0-9]+$ ]] || die "API 応答からブランチ '$BRANCH' の buildid を取得できませんでした。"

log "App ID ${APP_ID} (${BRANCH}): installed=${installed_build}, latest=${latest_build}"
if [[ "$installed_build" == "$latest_build" ]]; then
  log "最新状態です。更新は行いません。"
  exit -2
fi

log "新しいビルドを検出しました。SteamCMD で更新します。"
steam_args=(+force_install_dir "$INSTALL_DIR" +login anonymous)
if [[ -n "$BETA_PASSWORD" ]]; then
  steam_args+=(+app_update "$APP_ID" -beta "$BRANCH" -betapassword "$BETA_PASSWORD" validate)
elif [[ "$BRANCH" == "public" ]]; then
  steam_args+=(+app_update "$APP_ID" validate)
else
  steam_args+=(+app_update "$APP_ID" -beta "$BRANCH" validate)
fi
steam_args+=(+quit)

"$STEAMCMD" "${STEAMCMD_EXTRA_ARGS[@]}" "${steam_args[@]}" \
  || die "SteamCMD の更新処理に失敗しました。"

# SteamCMD might have failed to update the manifest despite returning success.
[[ -f "$MANIFEST" ]] || die "更新後に AppManifest が見つかりません。"
updated_build=$(sed -nE 's/^[[:space:]]*"buildid"[[:space:]]+"([0-9]+)"[[:space:]]*$/\1/p' "$MANIFEST" | head -n 1)
[[ "$updated_build" =~ ^[0-9]+$ ]] || die "更新後の AppManifest から buildid を読めません。"
log "更新処理が完了しました: ${installed_build} -> ${updated_build}"
if [[ "$updated_build" != "$latest_build" ]]; then
  log "注意: 更新後の buildid は API の確認値と一致しません (API 更新遅延や追加更新の可能性があります)。"
    sudo systemctl stop $service_name
    sudo systemctl start $service_name
    sleep $WAIT
    sudo systemctl stop $service_name
    sudo cp $config_master $server_config
    sudo systemctl start $service_name
    systemctl status $service_name
fi