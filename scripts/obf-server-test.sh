#!/usr/bin/env bash
# 发布 jar 的重混淆专用服务器测试（docs/TEST_LOG.md 的 P7 / B3 节与「重混淆环境中脚本解析不到原版引用」节）。
# prepareObfModsFolder 只放入发布 jar 与必需依赖（GTNHLib、GTNHExtLib、UniMixins、CraftTweaker 3.4.8）；RFG 的 runObfServer 以 run/server
# 为工作目录，因此临时把这些 jar 复制进 run/server/mods、改用独立存档 obf-world，结束后删除复制的 jar 并恢复 server.properties。
# 用法：[OBF_IC2=1] [OBF_SELFTEST=zs-obf | OBF_COMMANDS='mm-syntax'] scripts/obf-server-test.sh [超时秒数，默认 900]
#   OBF_IC2=1       同时放入 IC2 的发布 jar（curse.maven ic2-242638:2353971；构建开发环境时已下载到 Gradle 缓存）。
#                   CraftTweaker 3.4.8 未装 IC2 时原版类注册表 MineTweakerRegistry 加载失败，脚本中所有原版尖括号引用
#                   （<minecraft:...>、<liquid:...>、<ore:...>）都解析不到，因此测试脚本配方时需要它。
#   OBF_SELFTEST    以 -Dmmce.dev.tools=true 启动并执行 `mmce-test selftest <阶段> exit`，要求报告 SELFTEST result PASS；
#                   发布 jar 中的脚本配方用 zs-obf（需 OBF_IC2=1）。
#   OBF_COMMANDS    不做自测时，世界加载后、stop 之前依次执行的控制台命令（分号分隔）。
set -u
cd "$(dirname "$0")/.."

TIMEOUT="${1:-900}"
RUNDIR="run/server"
OUT="build/obf-server"
LOG="$OUT/server.log"
mkdir -p "$OUT" "$RUNDIR/mods"

./gradlew prepareObfModsFolder > "$OUT/prepare.log" 2>&1 || { echo "prepareObfModsFolder failed (see $OUT/prepare.log)"; exit 1; }
jars=(run/obfuscated/mods/*.jar)
if [ "${OBF_IC2:-0}" = "1" ]; then
  ic2=$(ls "${GRADLE_USER_HOME:-$HOME/.gradle}"/caches/modules-2/files-2.1/curse.maven/ic2-242638/2353971/*/ic2-242638-2353971.jar 2>/dev/null | head -1)
  [ -n "$ic2" ] || { echo "IC2 release jar not found in the Gradle cache (run ./gradlew build first)"; exit 1; }
  jars+=("$ic2")
fi

copied=()
cleanup() {
  for f in "${copied[@]}"; do rm -f "$f"; done
  [ -f "$OUT/server.properties.bak" ] && cp "$OUT/server.properties.bak" "$RUNDIR/server.properties"
}
trap cleanup EXIT
for jar in "${jars[@]}"; do
  target="$RUNDIR/mods/$(basename "$jar")"
  cp "$jar" "$target" && copied+=("$target")
done

echo "eula=true" > "$RUNDIR/eula.txt"
[ -f "$RUNDIR/server.properties" ] || printf 'online-mode=false\n' > "$RUNDIR/server.properties"
cp "$RUNDIR/server.properties" "$OUT/server.properties.bak"
if grep -q '^level-name=' "$RUNDIR/server.properties"; then
  sed -i 's/^level-name=.*/level-name=obf-world/' "$RUNDIR/server.properties"
else
  echo "level-name=obf-world" >> "$RUNDIR/server.properties"
fi
# obf-world 只供本脚本使用，每次重建：上一次运行装过的模组（如 OBF_IC2=1 时的 IC2）会记在存档的 ID 表里，
# 这次没装时 FML 会停在 “/fml confirm or /fml cancel” 等待控制台输入，直到超时
rm -rf "$RUNDIR/obf-world"

# 测试脚本与测试机器，同 server-smoke-test.sh（未装 Mekanism 时 mmce_gas_test.zs 整个文件编译失败，不影响其他文件）
mkdir -p "$RUNDIR/scripts" && cp testdata/scripts/*.zs testdata/scripts_mekanism/*.zs "$RUNDIR/scripts/"
MMDIR="$RUNDIR/config/modularmachinery"
if [ -d "$MMDIR" ]; then
  mkdir -p "$MMDIR/machinery" "$MMDIR/recipes"
  cp testdata/modularmachinery/machinery/*.json "$MMDIR/machinery/"
  cp testdata/modularmachinery/recipes/*.json "$MMDIR/recipes/"
fi
{ echo "run/server/mods:"; ls "$RUNDIR/mods"; echo; echo "run/server/scripts:"; ls "$RUNDIR/scripts"; } > "$OUT/mods-listing.txt"

jvmArgs=()
if [ -n "${OBF_SELFTEST:-}" ]; then
  rm -f "$RUNDIR/mmce-test-report.txt"
  echo "mmce-test selftest $OBF_SELFTEST exit" > "$OUT/stdin.txt"
  jvmArgs=(--mcJvmArgs=-Dmmce.dev.tools=true)
else
  { [ -n "${OBF_COMMANDS:-}" ] && printf '%s\n' "$OBF_COMMANDS" | tr ';' '\n'; echo "stop"; } > "$OUT/stdin.txt"
fi
rm -rf "$RUNDIR/crash-reports" "$RUNDIR/logs/minetweaker.log"

timeout "$TIMEOUT" ./gradlew runObfServer "${jvmArgs[@]}" < "$OUT/stdin.txt" > "$LOG" 2>&1
GRADLE_EXIT=$?
cp "$RUNDIR/logs/minetweaker.log" "$OUT/minetweaker.log" 2>/dev/null

fail() { echo "OBF SERVER TEST FAILED: $1"; exit 1; }

shopt -s nullglob
crashes=("$RUNDIR"/crash-reports/crash*.txt)
[ "${#crashes[@]}" -gt 0 ] && { cat "${crashes[-1]}"; fail "crash report ${crashes[-1]}"; }
grep -qF 'Fatal errors were detected' "$LOG" && fail "fatal errors"
grep -qF 'The state engine was in incorrect state ERRORED' "$LOG" && fail "state engine ERRORED"
grep -qF 'Exception stopping the server' "$LOG" && fail "unclean shutdown"
grep -qP 'Done \(.+\)! For help, type "help" or "\?"' "$LOG" || fail "server did not finish startup (gradle exit $GRADLE_EXIT)"
grep -E 'Done \(' "$LOG" | tail -1
if grep -qF 'Classes for registry class minetweaker.mc1710.MineTweakerRegistry not found' "$OUT/minetweaker.log" 2>/dev/null; then
  echo "NOTE: CraftTweaker skipped its vanilla class registry (IC2 is not installed); vanilla bracket references in scripts will not resolve"
fi

if [ -n "${OBF_SELFTEST:-}" ]; then
  grep -E '^(SELFTEST|INFO)' "$RUNDIR/mmce-test-report.txt" 2>/dev/null
  grep -q '^SELFTEST result PASS' "$RUNDIR/mmce-test-report.txt" 2>/dev/null || fail "selftest $OBF_SELFTEST did not pass"
fi

echo "OBF SERVER TEST PASSED (gradle exit $GRADLE_EXIT)"
