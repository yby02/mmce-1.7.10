// Modular Magic（1.7.10 子集）的 ZenScript 方法：只在装有神秘时代 4、植物魔法、血魔法 1 时可用，所以单独放在 scripts_magic 中
import mods.modularmachinery.RecipeBuilder;

RecipeBuilder.newBuilder("zs_magic_mana", "magic_test", 10)
    .addItemInput(<minecraft:wheat_seeds>)
    .addManaInput(500, false)
    .addItemOutput(<minecraft:wheat>)
    .build();

RecipeBuilder.newBuilder("zs_magic_aspect", "magic_test", 10)
    .addItemInput(<minecraft:feather>)
    .addAspectInput("ignis", 4)
    .addItemOutput(<minecraft:arrow>)
    .build();

RecipeBuilder.newBuilder("zs_magic_lp", "magic_test", 10)
    .addItemInput(<minecraft:bone>)
    .addLifeEssenceInput(200, false)
    .addItemOutput(<minecraft:dye:15>)
    .build();
