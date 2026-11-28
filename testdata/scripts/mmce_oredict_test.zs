// 矿物词典输入 / 输出 / 催化剂的回归测试。
// 背景：1.7.10 的 MineTweaker3 里 `<ore:x> * n` 得到的是 IngredientStack，其内部可能是
// IngredientOreDict（只实现 IIngredient，不是 IOreDictEntry），早期只判断一层 instanceof 会报
// "Invalid input type ... IngredientStack" 并丢弃该输入。此脚本覆盖三种写法。
// 挂在内置的 alloy_furnace 上（JSON 默认机器，始终存在）。
import mods.modularmachinery.RecipeBuilder;

// 1) 推荐写法：<ore:x> * n
RecipeBuilder.newBuilder("zs_oredict_mul", "alloy_furnace", 40)
    .addItemInput(<ore:ingotIron> * 2)
    .addItemOutput(<ore:ingotGold> * 1)
    .build();

// 2) 显式重载（deprecated，但功能正常）
RecipeBuilder.newBuilder("zs_oredict_explicit", "alloy_furnace", 40)
    .addItemInput(<ore:ingotIron>, 3)
    .addItemOutput(<ore:ingotGold>, 2)
    .build();

// 3) 不带数量的矿物词典
RecipeBuilder.newBuilder("zs_oredict_bare", "alloy_furnace", 40)
    .addItemInput(<ore:ingotIron>)
    .addItemOutput(<ore:ingotGold>)
    .build();

// 4) 通用 addInput / addOutput 也应识别矿物词典
RecipeBuilder.newBuilder("zs_oredict_generic", "alloy_furnace", 40)
    .addInput(<ore:ingotIron> * 2)
    .addOutput(<ore:ingotGold> * 1)
    .build();

// 5) 催化剂走矿物词典
RecipeBuilder.newBuilder("zs_oredict_catalyst", "alloy_furnace", 40)
    .addItemInput(<minecraft:stone>)
    .addItemOutput(<minecraft:cobblestone>)
    .addCatalystInput(<ore:ingotIron> * 1, ["矿物词典催化剂"], [])
    .build();

print("MMCE_ZS_OREDICT script loaded");
