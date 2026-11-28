#!/usr/bin/env bash
# 专用服务器冒烟测试：启动 runServer，世界加载完成后自动执行 stop，然后检查崩溃报告与日志。
# 判定规则沿用 GTNH CI（GTNH-Actions-Workflows/scripts/test_no_error_reports），另外检查 MMCE 开发探针结果。
# 用法：[SMOKE_COMMANDS=...] scripts/server-smoke-test.sh [超时秒数，默认 900]
# WITH_COFH=1：开发环境加入 CoFHCore、热力基础、热力膨胀（gradle -PmmceCoFH=true，见 dependencies.gradle 与 addon.gradle）
set -u
cd "$(dirname "$0")/.."

TIMEOUT="${1:-900}"
RUNDIR="run/server"
LOG="build/server-smoke.log"

mkdir -p "$RUNDIR" build
echo "eula=true" > "$RUNDIR/eula.txt"
# 固定种子，便于复现
LEVEL_NAME=world
# WITH_GT=1 时使用单独的存档 gt-world（GT5 带的 EndlessIDs 会改写存档格式），每次重建
if [ "${WITH_GT:-0}" = "1" ]; then
  LEVEL_NAME=gt-world
  rm -rf "$RUNDIR/gt-world"
fi
printf 'level-seed=-6202107849386030209\nonline-mode=false\nlevel-name=%s\n' "$LEVEL_NAME" > "$RUNDIR/server.properties"
# SMOKE_COMMANDS：世界加载后、stop 之前依次执行的控制台命令（用分号分隔），例如 SMOKE_COMMANDS='mm-syntax;mm-performance_report'
# SMOKE_SELFTEST=<阶段>：执行 `mmce-test selftest <阶段> exit`（由自测结束后自行关服，不追加 stop），并要求报告 SELFTEST result PASS
if [ -n "${SMOKE_SELFTEST:-}" ]; then
  rm -f "$RUNDIR/mmce-test-report.txt"
  echo "mmce-test selftest $SMOKE_SELFTEST exit" > build/server-stdin.txt
else
  { [ -n "${SMOKE_COMMANDS:-}" ] && printf '%s\n' "$SMOKE_COMMANDS" | tr ';' '\n'; echo "stop"; } > build/server-stdin.txt
fi
rm -rf "$RUNDIR/crash-reports" "$RUNDIR/mmce-dev-probe.txt"
# MineTweaker3 测试脚本（P6）
mkdir -p "$RUNDIR/scripts" && cp testdata/scripts/*.zs "$RUNDIR/scripts/"
# ZenScript 气体方法测试脚本（开发环境装有 Mekanism；未装 Mekanism 时该文件会编译失败，所以单独存放）
cp testdata/scripts_mekanism/*.zs "$RUNDIR/scripts/"
# Modular Magic 的脚本方法只在装有对应模组时存在（WITH_MAGIC=1）；否则删除上次复制的脚本
if [ "${WITH_MAGIC:-0}" = "1" ]; then
  cp testdata/scripts_magic/*.zs "$RUNDIR/scripts/"
else
  rm -f "$RUNDIR/scripts/mmce_magic_test.zs"
fi
# 测试机器与配方（docs/MIGRATION_PLAN.md 7.2）。配置目录不存在时 MMCE 会先复制默认机器，所以先建目录再放测试数据会跳过默认机器；
# 因此只有在配置目录已存在（默认机器已复制过）时才合并测试数据，首次运行由 MMCE 复制默认机器后在下一次运行合并。
MMDIR="$RUNDIR/config/modularmachinery"
if [ "${SMOKE_FRESH_CONFIG:-0}" = "1" ]; then
  rm -rf "$MMDIR"
fi
if [ -d "$MMDIR" ]; then
  mkdir -p "$MMDIR/machinery" "$MMDIR/recipes"
  cp testdata/modularmachinery/machinery/*.json "$MMDIR/machinery/"
  cp testdata/modularmachinery/recipes/*.json "$MMDIR/recipes/"
fi

GRADLE_PROPS=()
[ "${WITH_COFH:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceCoFH=true)
# WITH_BC=1：开发环境加入 BuildCraft 7.1（GTNH）
[ "${WITH_BC:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceBC=true)
# WITH_EXU=1：开发环境加入 Extra Utilities 1.2.12
[ "${WITH_EXU:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceExU=true)
# WITH_RAILCRAFT=1：开发环境加入 Railcraft 9.17（GTNH）
[ "${WITH_RAILCRAFT:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceRailcraft=true)
# WITH_GT=1：开发环境加入 GregTech 5（GTNH）及其依赖
[ "${WITH_GT:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceGT=true)
# WITH_MAGIC=1：开发环境加入神秘时代 4、植物魔法（GTNH）、血魔法 1（GTNH）与 Baubles-Expanded
[ "${WITH_MAGIC:-0}" = "1" ] && GRADLE_PROPS+=(-PmmceMagic=true)
# 测试存档在模组组合变化（如 WITH_COFH 开关）后会含有缺失模组的方块 / 物品 ID，FML 会停下来等待控制台输入 /fml confirm；
# 这是测试专用存档，直接确认
# SMOKE_JVM_ARG：再加一个游戏 JVM 参数（如 -Dmmce.test.xxx=true）
JVM_ARGS=(--mcJvmArgs=-Dfml.queryResult=confirm)
[ -n "${SMOKE_JVM_ARG:-}" ] && JVM_ARGS+=(--mcJvmArgs="$SMOKE_JVM_ARG")
timeout "$TIMEOUT" ./gradlew "${GRADLE_PROPS[@]}" runServer "${JVM_ARGS[@]}" < build/server-stdin.txt > "$LOG" 2>&1
GRADLE_EXIT=$?

fail() { echo "SMOKE TEST FAILED: $1"; exit 1; }

shopt -s nullglob
crashes=("$RUNDIR"/crash-reports/crash*.txt)
[ "${#crashes[@]}" -gt 0 ] && { cat "${crashes[-1]}"; fail "crash report ${crashes[-1]}"; }
grep -qF 'Fatal errors were detected' "$LOG" && fail "fatal errors"
grep -qF 'The state engine was in incorrect state ERRORED' "$LOG" && fail "state engine ERRORED"
grep -qF 'Exception stopping the server' "$LOG" && fail "unclean shutdown"
grep -qP 'Done \(.+\)! For help, type "help" or "\?"' "$LOG" || fail "server did not finish startup (gradle exit $GRADLE_EXIT)"

if [ -f "$RUNDIR/mmce-dev-probe.txt" ]; then
  cat "$RUNDIR/mmce-dev-probe.txt"
  grep -q '^result PASS' "$RUNDIR/mmce-dev-probe.txt" || fail "dev probe reported missing mods/items"
else
  fail "dev probe file not written"
fi

if [ -n "${SMOKE_SELFTEST:-}" ]; then
  grep '^SELFTEST' "$RUNDIR/mmce-test-report.txt" 2>/dev/null
  grep -q '^SELFTEST result PASS' "$RUNDIR/mmce-test-report.txt" 2>/dev/null || fail "selftest $SMOKE_SELFTEST did not pass"
fi

echo "SMOKE TEST PASSED (gradle exit $GRADLE_EXIT)"
