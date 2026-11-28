// 用 ZenScript 创建机器（MachineBuilder）。1.7.10 的 MineTweaker3 在服务器启动时才运行脚本，此时方块已注册完，
// 这台机器没有自己的控制器方块：用通用控制器（modularmachinery:blockcontroller）放入这台机器的蓝图使用。
import mods.modularmachinery.MachineBuilder;
import mods.modularmachinery.RecipeBuilder;

MachineBuilder.registerMachine("zs_machine", "Script Machine");
var builder = MachineBuilder.getBuilder("zs_machine");
builder.getBlockArrayBuilder()
    .addBlock(-1, 0, 0, "modularmachinery:blockinputbus")
    .addBlock(1, 0, 0, "modularmachinery:blockoutputbus")
    .addBlock(0, -1, 0, "modularmachinery:blockcasing@0");
builder.setColor(9416783);
builder.build();

RecipeBuilder.newBuilder("zs_machine_iron", "zs_machine", 20)
    .addItemInput(<minecraft:iron_ore>)
    .addItemOutput(<minecraft:iron_ingot> * 2)
    .build();
