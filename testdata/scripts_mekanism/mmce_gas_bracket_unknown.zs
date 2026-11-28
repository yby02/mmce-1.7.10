// MMCE 1.7.10 移植测试脚本：未注册的气体名 <gas:...> 与未知物品一样报 “Could not resolve”（服务端自测 zs-gas-bracket 检查 minetweaker.log）。
// 单独放一个文件，避免影响其他测试脚本。
print("MMCE_ZS_GASB unknown " + <gas:mmce_no_such_gas>);
