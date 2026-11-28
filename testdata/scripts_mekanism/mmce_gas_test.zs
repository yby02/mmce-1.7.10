// MMCE 1.7.10 移植测试脚本：ZenScript 的 Mekanism 气体方法（只在装有 Mekanism 时使用）。服务端自测 `mmce-test selftest zs-gas` 检查这些配方。
// 未装 Mekanism 时 addGas* 方法不存在，本文件会整个编译失败（其他脚本文件不受影响），因此与 testdata/scripts/mmce_test.zs 分开存放。
// 1.7.10 的 Mekanism 没有 MineTweaker 集成（没有 <gas:...>），气体用注册名 + 数量表示。
import mods.modularmachinery.RecipeBuilder;

// 燃料发电机：100 mB 氧气（addGasInput，配方开始时一次取走）-> 25 RF/t × 50 t
RecipeBuilder.newBuilder("zs_gas_oxygen_power", "fuel_generator", 50)
    .addGasInput("oxygen", 100)
    .addEnergyPerTickOutput(25)
    .build();

// 气体电解槽：100 mB 熔岩 + 10 RF/t × 20 t -> 100 mB 氧气（addGasOutput，配方结束时放入流体输出仓）
RecipeBuilder.newBuilder("zs_gas_oxygen_out", "gas_electrolyzer", 20)
    .addFluidInput(<liquid:lava> * 100)
    .addEnergyPerTickInput(10)
    .addGasOutput("oxygen", 100)
    .build();

// 气体电解槽：每 tick 4 mB 氯气（addGasPerTickInput）+ 10 RF/t × 100 t -> 每 tick 2 mB 氧气（addGasPerTickOutput）
RecipeBuilder.newBuilder("zs_gas_pertick", "gas_electrolyzer", 100)
    .addGasPerTickInput("chlorine", 4)
    .addEnergyPerTickInput(10)
    .addGasPerTickOutput("oxygen", 2)
    .build();

// 写错的气体名：minetweaker.log 报 “GasStack not found/unknown gas” 并忽略这一项，配方本身照常注册（下界之星输入保证它不会运行）
RecipeBuilder.newBuilder("zs_gas_unknown", "fuel_generator", 20)
    .addItemInput(<minecraft:nether_star>)
    .addGasInput("mmce_no_such_gas", 10)
    .addEnergyPerTickOutput(1)
    .build();

print("MMCE_ZS_GAS script loaded");
