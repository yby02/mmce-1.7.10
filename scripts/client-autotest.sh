#!/usr/bin/env bash
# 客户端自动场景：启动 runClient，由游戏内自动化（DevClientAutomation）执行场景并自动退出，然后输出报告。
# 不注入系统键鼠；运行期间会弹出游戏窗口。
# 用法：scripts/client-autotest.sh <场景名，如 p1 / p2> [超时秒数，默认 900]
# WITH_ANGELICA=1：在装有 Angelica 的环境中运行（gradle -PmmceAngelica=true），截图文件名带 angelica 标记
# SHADERPACK=<run/client/shaderpacks 下的光影包名>：与 WITH_ANGELICA=1 同用，本次运行启用该光影（运行结束后恢复 shaders.properties）
# CLIENT_JAVA=17|21|25：用 runClient17/21/25（现代 Java + lwjgl3ify + Hodgepodge）代替 Java 8 的 runClient，日志名带 -java<N>（截图名自动带 -java<N>）
# WITH_MAGIC=1：加入神秘时代 4、植物魔法、血魔法 1（gradle -PmmceMagic=true）并复制 testdata/scripts_magic，供场景 magic 使用
# SHOT_TAG=<标记>：截图名与日志名再带 -<标记>（例如区分不同光影包）
set -u
cd "$(dirname "$0")/.."

SCENARIO="${1:?scenario}"
TIMEOUT="${2:-900}"
RUNDIR="run/client"
LOG="build/client-autotest-$SCENARIO.log"
GRADLE_PROPS=()
if [ "${WITH_ANGELICA:-0}" = "1" ]; then
  GRADLE_PROPS=(-PmmceAngelica=true)
  LOG="build/client-autotest-$SCENARIO-angelica.log"
fi
if [ -n "${SHADERPACK:-}" ]; then
  [ "${WITH_ANGELICA:-0}" = "1" ] || { echo "SHADERPACK requires WITH_ANGELICA=1"; exit 2; }
  [ -e "$RUNDIR/shaderpacks/$SHADERPACK" ] || { echo "shaderpack not found: $RUNDIR/shaderpacks/$SHADERPACK"; exit 2; }
  SHADERS_CFG="$RUNDIR/config/shaders.properties"
  mkdir -p "$RUNDIR/config"
  if [ -f "$SHADERS_CFG" ]; then
    cp "$SHADERS_CFG" "$SHADERS_CFG.autotest-bak"
    trap 'mv -f "$SHADERS_CFG.autotest-bak" "$SHADERS_CFG"' EXIT
  else
    trap 'rm -f "$SHADERS_CFG"' EXIT
  fi
  printf 'shaderPack=%s\nenableShaders=true\n' "$SHADERPACK" > "$SHADERS_CFG"
  LOG="build/client-autotest-$SCENARIO-shaders.log"
fi

if [ "${WITH_MAGIC:-0}" = "1" ]; then
  GRADLE_PROPS+=(-PmmceMagic=true)
  LOG="${LOG%.log}-magic.log"
fi

RUN_TASK=runClient
if [ -n "${CLIENT_JAVA:-}" ]; then
  case "$CLIENT_JAVA" in 17|21|25) ;; *) echo "CLIENT_JAVA must be 17, 21 or 25"; exit 2 ;; esac
  RUN_TASK="runClient$CLIENT_JAVA"
  LOG="${LOG%.log}-java$CLIENT_JAVA.log"
fi
JVM_EXTRA=()
if [ -n "${SHOT_TAG:-}" ]; then
  JVM_EXTRA=(--mcJvmArgs=-Dmmce.dev.shottag="$SHOT_TAG")
  LOG="${LOG%.log}-$SHOT_TAG.log"
fi

mkdir -p "$RUNDIR" build
rm -f "$RUNDIR/mmce-autotest/$SCENARIO-report.txt" "$RUNDIR/mmce-dev-probe.txt"
# MineTweaker3 测试脚本（P6）
mkdir -p "$RUNDIR/scripts" && cp testdata/scripts/*.zs "$RUNDIR/scripts/"
# ZenScript 气体方法测试脚本（开发环境装有 Mekanism；未装 Mekanism 时该文件会编译失败，所以单独存放）
cp testdata/scripts_mekanism/*.zs "$RUNDIR/scripts/"
# Modular Magic 的 ZenScript 方法只在装有对应模组时存在：WITH_MAGIC=1 时才复制，否则删掉上次留下的副本
if [ "${WITH_MAGIC:-0}" = "1" ]; then
  cp testdata/scripts_magic/*.zs "$RUNDIR/scripts/"
else
  rm -f "$RUNDIR/scripts/mmce_magic_test.zs"
fi
# 测试机器（docs/MIGRATION_PLAN.md 7.2）：只有在配置目录已存在（默认机器已复制过）时才合并，原因同 server-smoke-test.sh
MMDIR="$RUNDIR/config/modularmachinery"
if [ -d "$MMDIR" ]; then
  mkdir -p "$MMDIR/machinery" "$MMDIR/recipes"
  cp testdata/modularmachinery/machinery/*.json "$MMDIR/machinery/"
  cp testdata/modularmachinery/recipes/*.json "$MMDIR/recipes/"
fi

timeout "$TIMEOUT" ./gradlew "${GRADLE_PROPS[@]}" "$RUN_TASK" \
  --mcJvmArgs=-Dmmce.dev.autotest="$SCENARIO" --mcJvmArgs=-Dmmce.dev.autotest.exit=true "${JVM_EXTRA[@]}" \
  --mcArgs=--width --mcArgs=1600 --mcArgs=--height --mcArgs=1000 > "$LOG" 2>&1
GRADLE_EXIT=$?

REPORT="$RUNDIR/mmce-autotest/$SCENARIO-report.txt"
shopt -s nullglob
crashes=("$RUNDIR"/crash-reports/crash*.txt)
if [ ! -f "$REPORT" ]; then
  echo "CLIENT AUTOTEST FAILED: no report (gradle exit $GRADLE_EXIT)"
  [ "${#crashes[@]}" -gt 0 ] && echo "latest crash report: ${crashes[-1]}"
  exit 1
fi
cat "$REPORT"
grep -q '^result PASS' "$REPORT" || { echo "CLIENT AUTOTEST FAILED"; exit 1; }
echo "CLIENT AUTOTEST PASSED (gradle exit $GRADLE_EXIT)"
