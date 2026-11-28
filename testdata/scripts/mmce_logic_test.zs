// 逻辑测试机（testdata/modularmachinery/machinery/logic_test.json）的脚本部分：工厂线程、智能接口、机械升级。
// 服务端自测 `mmce-test selftest logic` 检查这些内容是否生效。注意：ZenScript 要求所有 import 写在文件开头。
import mods.modularmachinery.RecipeBuilder;
import mods.modularmachinery.MachineModifier;
import mods.modularmachinery.SmartInterfaceType;
import mods.modularmachinery.MachineUpgradeBuilder;
import mods.modularmachinery.MachineUpgradeHelper;
import mods.modularmachinery.RecipeModifierBuilder;

// 工厂控制器：2 个线程
MachineModifier.setMaxThreads("logic_test", 2);

// 智能接口：类型 mode，默认值 0
MachineModifier.addSmartInterfaceType("logic_test", SmartInterfaceType.create("mode", 0));

// 只有智能接口 mode 在 5–10 之间才运行：泥土 -> 草方块
RecipeBuilder.newBuilder("logic_test_smart", "logic_test", 40)
    .addItemInput(<minecraft:dirt>)
    .addSmartInterfaceDataInput("mode", 5, 10)
    .addItemOutput(<minecraft:grass>)
    .build();

// 机械升级：钻石放进升级总线，配方时间 × 0.5（可叠加：n 个为 0.5^n）
MachineUpgradeBuilder.newBuilder("mmce_test_speed", "测试加速升级", 1.0, 8)
    .addCompatibleMachines("logic_test")
    .addModifier(true, "mmce_test_speed", RecipeModifierBuilder.create("modularmachinery:duration", "input", 0.5, 1, false).build())
    .buildAndRegister();
MachineUpgradeHelper.registerSupportedItem(<minecraft:diamond>);
MachineUpgradeHelper.addFixedUpgrade(<minecraft:diamond>, "mmce_test_speed");
