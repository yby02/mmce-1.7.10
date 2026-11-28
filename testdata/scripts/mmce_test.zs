// MMCE 1.7.10 移植测试脚本（MineTweaker3 / ZenScript）。服务端自测 `mmce-test selftest zs` 会检查这些内容是否注册并实际运行。
// 注意：ZenScript 要求所有 import 写在文件开头。
import mods.modularmachinery.RecipeBuilder;
import mods.modularmachinery.MMEvents;
import mods.modularmachinery.MachineStructureFormedEvent;

// Mek-EIO 装配机：1 钢锭 + 2 红石 + 20 RF/t × 80 t -> 1 EnderIO 充能合金（itemAlloy:1）
RecipeBuilder.newBuilder("zs_energetic_alloy", "mek_eio_assembler", 80)
    .addEnergyPerTickInput(20)
    .addItemInput(<Mekanism:Ingot:4>)
    .addItemInput(<minecraft:redstone> * 2)
    .addItemOutput(<EnderIO:itemAlloy:1>)
    .build();

// 燃料发电机：烈焰粉 -> 60 RF/t × 100 t
RecipeBuilder.newBuilder("zs_blaze_power", "fuel_generator", 100)
    .addItemInput(<minecraft:blaze_powder>)
    .addEnergyPerTickOutput(60)
    .build();

// 机器事件：装配机结构形成时输出一行日志（服务端自测检查 logs/minetweaker.log 中的这一行）
MMEvents.onStructureFormed("mek_eio_assembler", function(event as MachineStructureFormedEvent) {
    print("MMCE_ZS_EVENT structure formed: " ~ event.controller.formedMachineName);
});
