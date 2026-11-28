// MMCE 1.7.10 移植测试脚本：与上游相同的 <gas:...> 写法（只在装有 Mekanism 时使用）。服务端自测 `mmce-test selftest zs-gas-bracket` 检查这些配方。
// 注意：ZenScript 要求所有 import 写在文件开头。
import mods.modularmachinery.RecipeBuilder;
import mods.modularmachinery.MMEvents;
import mods.modularmachinery.MachineTickEvent;
import mods.modularmachinery.RecipeModifierBuilder;

// 以下配方都挂在气体修改器测试机上（不改变其他测试机器在 NEI 中的配方数）；带下界之星输入的只检查注册结果，不会运行。

// addGasInput(<gas:x> * n)
RecipeBuilder.newBuilder("zs_gasb_input", "gas_modifier_test", 50)
    .addItemInput(<minecraft:nether_star>)
    .addGasInput(<gas:oxygen> * 100)
    .addEnergyPerTickOutput(25)
    .build();

// addInputs / addOutput 自动识别气体（与物品 / 流体混写）
RecipeBuilder.newBuilder("zs_gasb_auto", "gas_modifier_test", 20)
    .addInputs(<minecraft:nether_star>, <liquid:lava> * 100, <gas:chlorine> * 50)
    .addOutput(<gas:oxygen> * 100)
    .build();

// 复数形式
RecipeBuilder.newBuilder("zs_gasb_plural", "gas_modifier_test", 20)
    .addItemInput(<minecraft:nether_star>)
    .addGasPerTickInputs(<gas:chlorine> * 2, <gas:hydrogen>)
    .addGasOutputs(<gas:oxygen> * 10, <gas:hydrogen> * 5)
    .build();

// 气体修改器测试机：木棍 + 100 mB 氧气 -> 10 RF/t × 20 t；机器每 tick 加一个“气体输入 × 2”的修改器，实际消耗 200 mB
RecipeBuilder.newBuilder("zs_gasb_modifier", "gas_modifier_test", 20)
    .addItemInput(<minecraft:stick>)
    .addGasInput(<gas:oxygen> * 100)
    .addEnergyPerTickOutput(10)
    .build();

// 气体几率 0：纸 + 100 mB 氧气（几率 0，不消耗）-> 10 RF/t × 20 t
RecipeBuilder.newBuilder("zs_gasb_chance", "gas_modifier_test", 20)
    .addItemInput(<minecraft:paper>)
    .addGasInput(<gas:oxygen> * 100).setChance(0)
    .addEnergyPerTickOutput(10)
    .build();

MMEvents.onMachinePreTick("gas_modifier_test", function(event as MachineTickEvent) {
    event.controller.addModifier("mmce_gas_x2", RecipeModifierBuilder.create("modularmachinery:gas", "input", 2.0, 1, false).build());
});

print("MMCE_ZS_GASB script loaded " + <gas:oxygen>.name + " " + (<gas:oxygen> * 3).amount);
