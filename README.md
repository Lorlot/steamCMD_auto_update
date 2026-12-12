# steamCMD_auto_update
cron で実行する場合、パーミッション設定で実行ユーザーに「このスクリプトの実行許可」を必ず付与して下さい。

# ---- Sudo User Password ----------------------------------------------------
> sudo 権限が必要な場合、この項目でユーザーパスワードを提示しておく必要があります。
> 必要ない場合は、コメントアウトしてください。

PASSWORD=******
echo $PASSWORD | sudo -S ls
# ---- Configuration (edit these values) -------------------------------------
> Service化している事を前提としていますので、この項目にはサービス名を入力して下さい。
#Service_Name
service_name="******.service"

> バージョンアップ後に、コンフィグを上書きする傾向のある専用サーバーへの対策用の「WAIT」です。
> サーバーを再起動させた後に、指定した秒数待機し、サーバーを再停止し、Confir Copy で指定した Config_master から、server_config へ情報を上書きし、サーバーを再開する事でコンフィグの上書き、を更に上書きする試みです。
#WAIT_TIME
WAIT=**

> 専用サーバーのAppID、及びインストールディレクトリを入力して下さい。SteamCMDは恐らく別のディレクトリになっている事は殆どないでしょうけれども、必要があれば変更して下さい。
#APP Setting
APP_ID=******
INSTALL_DIR="/home/******"
STEAMCMD="/usr/games/steamcmd"

> 利用するバージョンです、ベータ版や、特定のバージョンの指定を行なう場合は変更して下さい。
BRANCH="public"
# Optional beta branch credentials. Leave empty for the public branch.
> ベータ版を指定する場合、パスワードが要求されるはずですので入力して下さい。
BETA_PASSWORD=""

# Add options such as "-beta-password" only if your SteamCMD setup requires it.
> ベータ版を指定する場合、併せて起動オプションとして変更して下さい。
STEAMCMD_EXTRA_ARGS=()

# Config Copy
> サーバーコンフィグの上書き回避（再上書き）を使う場合に指定する項目です。未入力の場合の対処は面倒なのでしていません。
config_master="******"
server_config="******"
