// gugu-utils 环境传感器的 ZenScript 方法（随 MMCE 1.7.10 移植版提供，不依赖其他模组）
import mods.modularmachinery.RecipeBuilder;

RecipeBuilder.newBuilder("zs_env_dim", "env_test", 10)
    .addItemInput(<minecraft:redstone>)
    .addItemOutput(<minecraft:glowstone_dust>)
    .setDimension([0])
    .build();

RecipeBuilder.newBuilder("zs_env_weather", "env_test", 10)
    .addItemInput(<minecraft:coal>)
    .addItemOutput(<minecraft:diamond>)
    .setWeather("thundering")
    .build();

RecipeBuilder.newBuilder("zs_env_biome", "env_test", 10)
    .addItemInput(<minecraft:sugar>)
    .addItemOutput(<minecraft:cake>)
    .setBiome(["Desert", "minecraft:ice_flats", "12"])
    .build();

RecipeBuilder.newBuilder("zs_env_misc", "env_test", 10)
    .addItemInput(<minecraft:paper>)
    .addItemOutput(<minecraft:book>)
    .setTime(13000, 23000)
    .setAltitude(1, 250)
    .setMoonPhase([0, 1, 2, 3, 4, 5, 6, 7])
    .build();
