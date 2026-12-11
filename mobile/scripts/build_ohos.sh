#!/usr/bin/env bash
set -euo pipefail

# 稼先社区 HarmonyOS 零污染构建与真机部署脚本
# - 自动加载 ~/sdk/flutter_ohos/env.sh（隔离 Flutter 3.47.7+ohos，不动官方 3.47.6）
# - 构建前备份 mobile/pubspec.lock 并写入临时 mobile/pubspec_overrides.yaml
# - trap EXIT 自动还原 mobile/pubspec.lock 并删除 mobile/pubspec_overrides.yaml

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MOBILE_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
APP_DIR="${MOBILE_ROOT}/apps/jiaxian"
LOCK_FILE="${MOBILE_ROOT}/pubspec.lock"
OVERRIDES_FILE="${MOBILE_ROOT}/pubspec_overrides.yaml"
TPL_FILE="${APP_DIR}/pubspec_ohos_overrides.yaml.tpl"
LOCK_BACKUP="$(mktemp -t jiaxian_pubspec_lock.XXXXXX)"

BUILD_MODE="release"
DO_INSTALL=1

for arg in "$@"; do
  case "$arg" in
    --debug) BUILD_MODE="debug" ;;
    --release) BUILD_MODE="release" ;;
    --no-install) DO_INSTALL=0 ;;
    *)
      echo "Unknown option: $arg" >&2
      echo "Usage: $0 [--debug|--release] [--no-install]" >&2
      exit 1
      ;;
  esac
done

cp "${LOCK_FILE}" "${LOCK_BACKUP}"

cleanup() {
  rm -f "${OVERRIDES_FILE}"
  if [[ -f "${LOCK_BACKUP}" ]]; then
    cp "${LOCK_BACKUP}" "${LOCK_FILE}"
    rm -f "${LOCK_BACKUP}"
  fi
}
trap cleanup EXIT

if [[ ! -f "${HOME}/sdk/flutter_ohos/env.sh" ]]; then
  echo "❌ 缺少 ${HOME}/sdk/flutter_ohos/env.sh，请先完成鸿蒙 Flutter SDK 安装。" >&2
  exit 1
fi

# shellcheck disable=SC1090
source "${HOME}/sdk/flutter_ohos/env.sh"

cp "${TPL_FILE}" "${OVERRIDES_FILE}"

echo "▶ [1/3] 使用 Flutter OHOS 拉取鸿蒙临时依赖..."
cd "${APP_DIR}"
flutter pub get

HAP_PATH="${APP_DIR}/ohos/entry/build/default/outputs/default/entry-default-signed.hap"
rm -f "${HAP_PATH}"

echo "▶ [2/3] 编译 HarmonyOS .hap (${BUILD_MODE})..."
if [[ "${BUILD_MODE}" == "debug" ]]; then
  flutter build hap --debug || true
else
  flutter build hap --release || true
fi

if [[ ! -f "${HAP_PATH}" ]]; then
  echo "⚠️ 未找到已签名 HAP（${HAP_PATH}）。请先在 DevEco Studio 中打开 ${APP_DIR}/ohos 并完成一次 Automatically generate signature 自动签名。" >&2
  exit 2
fi

echo "✅ 已生成签名包：${HAP_PATH}"

if [[ "${DO_INSTALL}" -eq 1 ]]; then
  DEVICE_ID="${OHOS_DEVICE_ID:-$(hdc list targets | head -n 1 | tr -d '\r\n')}"
  if [[ -z "${DEVICE_ID}" || "${DEVICE_ID}" == "[Empty]" ]]; then
    echo "⚠️ 未检测到在线 HarmonyOS 真机，跳过安装（可稍后连接后用 hdc install 安装）。"
    exit 0
  fi
  echo "▶ [3/3] 推装到 HarmonyOS 真机 (${DEVICE_ID})..."
  hdc -t "${DEVICE_ID}" install -r "${HAP_PATH}"
  echo "🚀 正在拉起「稼先社区」..."
  hdc -t "${DEVICE_ID}" shell aa start -a EntryAbility -b com.jiaxian.community
fi
