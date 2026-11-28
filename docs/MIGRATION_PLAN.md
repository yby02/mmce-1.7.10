# MMCE 1.12.2 → 1.7.10 移植：项目分析与迁移计划

> 状态：**计划阶段，未修改任何代码**。分析对象为压缩包 `ModularMachinery-Community-Edition-master.zip`（MMCE 2.3.2），已解压到 `E:\claude\mmce-port\upstream\`，作为只读参考。
> 计划中的新工程目录：`E:\claude\mmce-port\mmce-1.7.10\`（待确认后创建）。
> 分析日期：2026-10-18。下文依赖版本均已在 GTNH Maven 或 GitHub 实际查询过，不是凭记忆写的。

---

## 0. 结论摘要

- 规模：Java 文件 702 个，约 7.5 万行；Kotlin 10 个文件 366 行（没有被 Java 引用，属于死代码，可以直接删除）。资源约 470 个，其中贴图 155 张、1.12 模型和 blockstate JSON 约 280 个、语言文件 4 个。
- 耦合情况：425/700 个文件只依赖 MC/Forge/JDK，属于“核心逻辑 + API 适配”；约 275 个文件依赖第三方 Mod。按引用文件数排序：CraftTweaker 85、ZenScript 65、AE2 52、JEI 49、Mekanism 27、Thaumcraft 15、AstralSorcery 11、BloodMagic 11、GTCEu 10、GeckoLib 9。
- 1.12 专有 API 的使用密度很高：`BlockPos` 719 处、`IBlockState` 551 处、`ResourceLocation` 599 处、`isEmpty()` 355 处、`GlStateManager` 396 处。所以这是一次**全量 API 迁移**，不是改几个文件能解决的。
- 推荐技术路线：
  - 构建用 GTNH 规范构建脚本（gtnhconvention 2.0.34 + RetroFuturaGradle 2.0.6，Gradle 9.7.1），Forge 10.13.4.1614，MCP stable_12。
  - 用 Jabel 支持 Java 17 语法，输出 Java 8 字节码。
  - 前置库：GTNHLib（必需）、CraftTweaker GTNH 版，即 MineTweaker3（必需，与原版“必需 CraftTweaker”一致）、NEI GTNH 版（可选，推荐安装）。
  - 结构预览的 3D 渲染器参考 BlockRenderer6343 的 1.7.10 实现（LGPL-3.0，与本项目 GPL-3.0 兼容）。
- 已检索到一个现成的 1.7.10 移植仓库 `TRLWeiss/ModularMachinery-1.7.10`。它只有 61 个 Java 文件，没有许可证，还把 MineTweaker 和 CoFH 的 API 桩代码直接写进了源码。功能覆盖不到原版一成，**不采用**作为基础。

---

## 1. 原项目分析

### 1.1 构建现状

| 项 | 1.12.2 原工程 |
|---|---|
| 构建 | Gradle 8.2（Kotlin DSL）+ RetroFuturaGradle 1.4.0，`mcVersion=1.12.2` |
| Java | toolchain 17 + Jabel，`release=8`；但源码有 **19 个 record**，Jabel 本身不支持 record |
| 语法 | switch 表达式 43 个文件，`instanceof` 模式匹配 78 个，`var` 13 个 |
| Mixin | MixinBooter 8.9；早期 coremod `MMCEEarlyMixinLoader`；4 份 mixin 配置（minecraft、ae2、nae2、jei_hacky） |
| Kotlin | Forgelin + kotlinx-serialization，仅 `src/main/kotlin/common/serialize`，未被使用 |
| 运行时库 | fastutil（66 处 import，1.12 环境自带，1.7.10 没有）、Guava 21 API（`MoreObjects` 等）、Gson |
| 硬依赖 | Forge ≥14.21、**CraftTweaker ≥4.0.4**（必需）；其余都是 `after:` 软依赖 |

### 1.2 源码模块（按代码量）

| 模块 | 文件数 | 行数 | 说明 |
|---|---:|---:|---|
| `hellfirepvp/.../common/crafting` | 78 | 8.5k | 配方模型、需求类型（item/fluid/gas/energy/fuel/ingredient-array/catalyst/duration/durability/接口数字）、上下文匹配、适配器 |
| `hellfirepvp/.../common/integration` | 46 | 6.7k | CraftTweaker（RecipePrimer 等）、JEI 配方/结构分类、TOP、FluxNetworks |
| `hellfirepvp/.../common/tiles` | 25 | 5.4k | 控制器（`TileMultiblockMachineController` 64KB）、工厂控制器、各种仓、并行控制器、升级总线、智能接口 |
| `hellfirepvp/.../common/util` | 37 | 4.8k | **BlockArray（结构）**、方块描述符、IO 库存、NBT 匹配、Hybrid 流体/气体罐 |
| `hellfirepvp/.../client` | 23 | 4.1k | 控制器/工厂 GUI、结构预览与世界投影渲染、蓝图界面 |
| `hellfirepvp/.../common/block` + `registry` | 36 | 3.5k | 方块定义与注册（`RegistryBlocks` 30KB） |
| `hellfirepvp/.../common/machine` | 13 | 2.4k | DynamicMachine、MachineLoader、配方线程、工厂线程 |
| `github/kasuminova/mmce/common` | 132 | 12.0k | 并发调度、事件（CrT）、ME 部件（AE2）、升级系统、GTCEu 代理、工具类 |
| `github/kasuminova/mmce/client` | 78 | 10.2k | 自研 Widget GUI 框架、结构预览面板、GeckoLib 控制器模型渲染 |
| `com/cleanroommc/client` | 22 | 2.7k | WorldSceneRenderer（3D 场景渲染，源自 GTCE/LDLib） |
| `kport/modularmagic` | 135 | 8.5k | Modular Magic 魔法附属（星辉、血魔法、神秘 6、植物魔法、自然灵气、ExU2） |
| `ink/ikx/mmce` | 8 | 1.1k | 机械自动组装 |
| `youyihj/mmce` | 2 | 0.1k | 机械投影仪 |
| `github/kasuminova/mmce/mixin` | 9 | 0.5k | RenderGlobal/TESR 钩子（服务 GeckoLib 与模型隐藏）、AE2、JEI hack |

### 1.3 数据格式（必须保持兼容）

资料来源：mcmod 教程 2963、3794，以及 `assets/modularmachinery/default_*`。

- **机器**：`config/modularmachinery/machinery/*.json`。字段包括 `registryname`、`localizedname`、`requires-blueprint`、`color`、`failure-action`、`has-factory`、`factory-only`、`modifiers`、`dynamic-patterns`、`parts`。
  - 方块写成 `modid:block@meta`，写 `elements` 数组表示可替选方块，也可以引用变量名（如 `casings_all`）。
  - 坐标支持数组形式，用于批量填充长方体，例如 `"x":[-1,0,1]`。
- **变量**：`config/modularmachinery/variables/*.var.json`。
- **配方**：`config/modularmachinery/recipes/*.json`。字段包括 `machine`、`registryName`、`recipeTime`、`requirements[]`。
  - 需求字段：`type`、`io-type`、`item`（可写 `ore:xxx`，或 `any:fuel` 加 `time`）、`amount`、`chance`、`nbt`、`fluid`、`energyPerTick`。
  - 也可以写 `adapter` 加 `modifiers`。
- **ZenScript**：`mods.modularmachinery.RecipeBuilder.newBuilder(name, machine, time)`，链式调用 `.addItemInputs/.addEnergyPerTickOutput/.addFluidInput/.addCatalystInput/...`，以及 `RecipeModifierBuilder`。
- **工具链**：建造选择工具选中方块后，潜行右键控制器即可导出 JSON。`/mm-syntax` 检查加载结果。蓝图右键可以预览结构并投影到世界。

1.7.10 本身就是“方块 + meta”体系，所以 `@meta` 写法能原样保留，是天然契合的。

---

## 2. 1.12.2 与 1.7.10 的关键 API 差异（含本项目命中数）

| 领域 | 1.12.2 | 1.7.10 | 本项目命中 | 处理方式 |
|---|---|---|---|---|
| 包名 | `net.minecraftforge.fml.*` | `cpw.mods.fml.*` | ~280 import | 机械替换 |
| 坐标 | `BlockPos`、`MutableBlockPos` | `int x,y,z`（GTNHLib 提供 `BlockPos` 值类） | 107 文件 / 719 | 内部继续用值对象，与 World 交互处拆成 xyz |
| 方块状态 | `IBlockState`、`IProperty`、`getStateFromMeta` | `Block` + `meta` (0–15) | 99 / 551 | 描述符改成 `(Block, metaSet)`；控制器朝向和 formed 状态编码进 meta |
| 旋转 | `IBlockState.withRotation(Rotation)` | 没有纯数据的旋转 API | 2 | 自建 meta 旋转表，覆盖原版及 MM 自身可旋转方块；其他模组方块按原 meta 匹配 |
| 朝向 | `EnumFacing` | `ForgeDirection` / int side | 72 / 315 | 适配枚举 |
| Capability | `getCapability`、`IItemHandler`、能力式 `IFluidHandler`、`IEnergyStorage`(FE) | `IInventory/ISidedInventory`、旧 `IFluidHandler(ForgeDirection)`、RF API、IC2 API | 约 70 文件 | TE 直接实现接口；内部保留一层自有物品/流体抽象 |
| 物品栈 | `ItemStack.EMPTY`、`isEmpty()`、`getCount/grow/shrink`、`NonNullList` | `null` 表示空，`stackSize` 字段 | 98 + 355 + 187 + 42 | 统一 `ItemStacks` 工具类，逐处审查（NPE 高发区） |
| 注册 | `RegistryEvent`、`getRegistryName`、`ForgeRegistries` | preInit 中调用 `GameRegistry.registerBlock/Item`；`GameRegistry.findUniqueIdentifierFor` | 16 + 88 + 13 | 重写注册流程 |
| **ResourceLocation** | 两端通用 | **1.7.10 中带 `@SideOnly(CLIENT)`，专用服务器上不存在** | 122 文件 / 599 | 新建服务端安全的键类型（如 `MMKey`），纹理处仍用 RL；每阶段做 runServer 冒烟测试 |
| 模型 | blockstates、模型 JSON、`IBakedModel` | `IIcon` + `registerBlockIcons` + `ISimpleBlockRenderingHandler` / `IItemRenderer` | 约 280 资源 | 用 ISBRH 双层渲染：底层是着色外壳，上层是不着色的 overlay；贴图和 `.mcmeta` 动画沿用 |
| 渲染 | `BufferBuilder`、`VertexFormat`、`GlStateManager`、`BlockRenderLayer` | `Tessellator` + GL11、`renderPass`、TESR（1.7.10 也有） | 169 + 396 + 115 | 写一层 GL 状态薄封装；场景渲染器重写 |
| 文本 | `ITextComponent`、`TextFormatting`、`I18n` | `IChatComponent`、`EnumChatFormatting`、`StatCollector`/客户端 `I18n` | 85 + 134 + 306 | 机械替换 |
| 副手 | `EnumHand`、`EnumActionResult` | 不存在 | 29 / 69 | 删除 |
| 声音 | `SoundEvent`、`SoundType` | `Block.SoundType`、字符串 | 30 / 92 | 替换 |
| Tick | `ITickable.update()` | `TileEntity.updateEntity()` | 5 | 替换 |
| 事件总线 | `MinecraftForge.EVENT_BUS` | **两条总线**：FML 总线（Tick/玩家/网络）和 Forge 总线 | 全局 | 适配层统一注册（注册错总线的话事件不会触发，且不报错） |
| 配置 | `@Config` | `Configuration`（或 GTNHLib 注解配置） | 12 | 使用 GTNHLib 配置注解 |
| 合成表 | `assets/recipes/*.json` | 代码注册 `ShapedOreRecipe` | 17 | 重写 |
| 网络 | `SimpleNetworkWrapper` | 同名（cpw 包） | 少量 | 基本直接移植 |
| 流体 | 能力式 | `FluidStack`、`FluidTank`、`IFluidHandler`、`FluidContainerRegistry` | 31 / 150 | 适配 |
| 运行库 | Guava 21、新版 Gson、自带 fastutil | Guava 17、Gson 2.2.4、**没有 fastutil** | — | 把 fastutil 重定位后打进 jar；替换 Guava 新 API |
| 配方显示 | JEI | NEI | 49 | 重写为 NEI handler |
| 探针 | TheOneProbe | Waila | 3 | 重写为 Waila provider |
| 脚本 | `crafttweaker.*`、ZenUtils | `minetweaker.*`（MT3，GTNH 版 3.4.8）+ `stanhebben.zenscript` | 85 + 65 | 写一层适配；`@ZenRegister` 改为 `MineTweakerAPI.registerClass`；热重载改用 `onReloadEvent` |
| ID 名称 | 全小写 | 区分大小写，例如 `Mekanism:Ingot@4`、`EnderIO:itemBasicCapacitor` | — | MM 自身和原版 ID 保持不变；其他模组 ID 需按 1.7.10 名称书写（写进文档） |

---

## 3. 依赖分析（目标环境）

| 组件 | 版本（已核实） | 作用 | 依赖类型 | 来源与许可 |
|---|---|---|---|---|
| Minecraft / Forge | 1.7.10 / **10.13.4.1614** | — | 必需 | — |
| 构建脚本 | gtnhconvention **2.0.34**（RFG 2.0.6），Gradle **9.7.1**，MCP stable_12 | 构建、runClient/runServer、混淆 | 构建期 | GTNH Maven |
| JDK | Gradle 用本机 Microsoft JDK 21；编译 toolchain 由 foojay 自动下载 | — | 构建期 | — |
| 字节码 | Java 8 字节码（Jabel）。19 个 record 改写成 final 类 | jar 可在 Java 8 和 Java 17–25（配合 lwjgl3ify）上运行 | — | — |
| **GTNHLib** | **0.11.54** | 配置注解、BlockPos、杂项工具 | 必需 | GTNH Maven，LGPL-3.0 |
| **CraftTweaker（MineTweaker3，GTNH）** | **3.4.8** | ZenScript 配方与事件 | 必需（与原版一致） | GTNH Maven |
| NotEnoughItems（GTNH） | **2.8.162-GTNH** | 配方页、结构预览页 | 可选（推荐） | GTNH Maven，LGPL-3.0 |
| CodeChickenCore（GTNH） | 1.4.22 | NEI 前置 | 随 NEI | GTNH Maven |
| Waila（GTNH） | 1.19.34 | 代替 TOP 显示机器状态 | 可选 | GTNH Maven |
| UniMixins | 0.3.1 | 只有确实需要 Mixin 时才引入；目前计划不需要 | 暂不引入 | GTNH Maven |
| RF API（CoFH） | 1.7.10 版 `cofh.api.energy` | RF 能量接口 | 内嵌 API 包（1.7.10 通行做法） | curse cofh-lib 2388748 |
| IC2 Experimental | 2.2.828-experimental | EU 能量 | 可选（`@Optional`） | IC2 Maven |
| Mekanism CE 1.7.10 | **9.10.51**：编译用 API.jar，测试用 DEV.jar（22.2MB） | 气体需求；测试素材 | 可选 | GitHub Releases（Thorfusion） |
| ForgeMultipart（GTNH） | 1.7.18 | Mekanism 1.7.10 的电缆和管道是 FMP 部件 | 仅测试 | GTNH Maven |
| EnderIO（GTNH） | **2.10.49** + EnderCore 0.5.15 | 测试素材、导管 | 仅测试 | GTNH Maven |
| AE2（GTNH） | rv3-beta-1089-GTNH + AE2FC 1.5.115-gtnh（实际使用；计划时为 rv3-beta-999） | ME 总线、样板供应器 | 可选 | GTNH Maven |
| GT5-Unofficial | 5.09.54.238（实际使用） | EU 直连（能量仓实现 `IEnergyConnected`）与实测 | 可选（编译期）；运行时仅测试（`-PmmceGT=true`） | GTNH Maven |
| BuildCraft / Railcraft（GTNH） | 7.1.64 / 9.17.34 | 管道和能量测试 | 仅测试 | GTNH Maven |
| Thermal Expansion 4 / CoFHCore 3.1.4 / Extra Utilities 1.2.12 | 待核实 CurseMaven file id | RF 和物流测试 | 仅测试 | CurseMaven |
| fastutil | 8.5.x | MMCE 内部集合 | 重定位后 shade 进 jar | Maven Central，Apache-2.0 |
| BlockRenderer6343 | 1.4.25 | **代码参考**：1.7.10 版 WorldSceneRenderer、TrackedDummyWorld、NEI 多方块页的输入处理 | 不作为运行依赖 | LGPL-3.0，保留署名 |

已核实的物品 ID（测试用）：

- Mekanism CE 1.7.10：
  - `Mekanism:Ingot`：0 黑曜石、1 锇、2 青铜、3 荧石、**4 钢**、5 铜、6 锡
  - `Mekanism:EnrichedAlloy`
  - `Mekanism:ControlCircuit@0`：基础电路
  - `Mekanism:BasicBlock`：**@5 钢块**、**@8 钢制机壳**
- EnderIO（GTNH）：
  - `EnderIO:itemBasicCapacitor@0`：基础电容
  - `EnderIO:itemAlloy@0`：导电铁合金，即 Electrical Steel
- MMCE 外壳 meta：0 plain、1 vent、2 firebox、3 gearbox、4 reinforced、5 circuitry。
- 仓等级：能量仓 8 级，物品仓 7 级，流体仓 8 级，都在 meta 0–15 的范围内。

---

## 4. 功能分类

### 4.1 可以直接移植（逻辑不变，只替换 API）
- 机器、配方、变量、适配器的 JSON 解析，包括 `dynamic-patterns`、`modifiers` 和坐标数组语法。
- 配方模型与匹配：`MachineRecipe`、`ComponentRequirement` 体系、`RecipeCraftingContext`、几率、NBT 匹配、催化剂、配方修改器、失败动作、优先级。
- 工厂、并行、升级总线、智能接口的数据逻辑；网络包；命令（`/mm-syntax`、`/mm-hand` 等）；`.lang` 语言文件（格式与 1.7.10 相同）；贴图与 `.mcmeta` 动画。

### 4.2 必须重写
- 方块和物品的注册、渲染（ISBRH 双层、着色、物品渲染）、朝向与 formed 状态的 meta 编码。
- TE 能力层：物品、流体、能量、气体接口改为直接实现接口。
- 结构 3D 预览（WorldSceneRenderer → Tessellator/RenderBlocks + FBO）、世界投影、选区高亮。
- JEI → NEI：配方 handler 和结构预览 handler。TOP → Waila。CrT → MT3 适配。
- AE2 ME 部件（rv3 API 与 1.12 的 AE2-UEL 有差异）。合成表改为代码注册。自研 Widget GUI 的底层绘制。

### 4.3 受 1.7.10 限制，或不移植
| 功能 | 原因 | 处理 |
|---|---|---|
| GeckoLib 控制器动画模型、Lumenized 泛光、Alfheim | 没有 1.7.10 版本 | 不移植；控制器使用静态渲染；CrT 中相关接口保留为空实现，并输出警告日志 |
| Multiblocked、MekEng（ME 气体）、NAE2、StellarCore、ConfigAnytime、FluxNetworks、NuclearCraft Overhauled、HEI 专属功能 | 没有 1.7.10 对应版本 | 不移植 |
| Modular Magic：星辉、自然灵气、ExU2 Grid / Rainbow、神秘增强 Impetus、血魔法 2 恶魔意志 | 没有 1.7.10 版本 | 不移植 |
| Modular Magic：神秘 4 源质、植物魔法魔力、血魔法 1.7.10 LP | API 不同 | 已按 1.7.10 的 API 移植并实测（2026-10-19，见 TEST_LOG「Modular Magic 1.7.10 子集」） |
| ZenUtils 的 `#reloadable` 等特性 | 1.7.10 没有 ZenUtils | 使用 MT3 自带的 reload 事件；脚本差异写进文档 |
| 方块旋转 | 没有 `withRotation` | 只对已知可旋转方块做 meta 映射，可能与 1.12 行为有细微差异 |
| 方块 ID 上限 4096 | 没装 NEID/EndlessIDs 时存在 | 每台带独立控制器的机器都会占用 ID；文档提示 |
| 异步配方搜索 | 1.7.10 的 World/TE 访问不是线程安全的 | 异步只用于纯数据匹配，访问世界的操作回主线程；性能上限可能下降 |
| 其他模组物品 ID | 1.7.10 名称不同且区分大小写 | 1.12 的脚本和配置不能原样照搬（MM 自身与原版 ID 除外） |

---

## 5. 架构与适配层

```
mmce-1.7.10/
  src/main/java/
    hellfirepvp/modularmachinery/...      # 保留原包结构，便于对照上游 diff
    github/kasuminova/mmce/...
    github/kasuminova/mmce/compat/        # 新增：版本适配层
      MMKey                 # 服务端安全的命名空间键，替代 ResourceLocation 的非渲染用途
      Facing / BlockMeta    # 朝向与 (Block, meta) 描述
      ItemStacks            # null 安全的物品栈工具
      Gl                    # GlStateManager 薄封装（GL11）
      EventBuses            # 统一事件注册，自动区分 FML 总线和 Forge 总线
      energy/               # RF / EU / Mekanism J / GT5 适配，统一换算到 RF（与原版一致，EU:RF = 1:4）
    .../integration/nei/                  # 配方 handler、结构 handler
    .../integration/waila/
    .../integration/minetweaker/
  src/api/java/cofh/api/energy/           # 内嵌 RF API
  src/dev/                                # 仅开发环境：自动化测试命令与测试场景（不进入发布 jar）
```

- 可选 Mod 统一用 `@Optional.Interface/@Optional.Method`，再配合 `Loader.isModLoaded` 门控；集成类只在门控之后才加载。**不直接引用**未安装模组的类。
- 每个集成类都单独放在 `integration/<mod>` 下面，核心代码不 import 第三方包（MT3 除外，它是必需依赖）。

---

## 6. 阶段划分（每阶段都必须能构建并实际运行）

| 阶段 | 内容 | 验收门槛（实际执行） |
|---|---|---|
| **P0 环境验证** | 按 GTNH 规范新建工程，先做一个空 Mod；把依赖矩阵接入 runClient：NEI+CCC、GTNHLib、MT3、Waila、EnderIO（+EnderCore）、**Mekanism CE DEV + FMP** | `gradlew build` 通过；runClient 能进入新世界，并且 Mek/EIO 物品可见；runServer 能启动。**这一步提前验证 Mekanism CE 与 GTNH 依赖栈能否共存**（最大的环境风险） |
| **P1 适配层 + 数据层** | compat 层；配方和结构的数据模型；JSON 加载（机器、配方、变量、适配器）；需求类型；修改器；BlockArray 加 meta 旋转；CrT 耦合的事件类按 MT3 编译通过 | 编译通过；JUnit 解析全部 default_* 文件和测试机器 JSON；runServer 下 `/mm-syntax` 报告加载成功 |
| **P2 方块、物品、TE、GUI** | 外壳、控制器、各级物品/流体/能量仓、蓝图、建造选择工具（含导出 JSON）、ISBRH 渲染、物品渲染、创造标签、合成表、网络包、容器和 GUI、语言文件 | runClient：全部方块和物品注册且有贴图；GUI 能打开；结构能形成和拆解；物品、流体、能量能进出 |
| **P3 运行逻辑完整性** | 配方线程、失败动作、工厂、并行、升级总线、智能接口、红石控制、数据持久化、区块卸载、命令、Waila | 自动化场景测试全部通过；退出重进存档后进度、能量、物品不丢；runServer 无仅客户端类的加载错误 |
| **P4 NEI 集成** | 每台机器一个配方 handler；**结构预览 handler**（3D 渲染、拖拽旋转、滚轮缩放、分层显示、方块清单、替选方块轮换、升级方块提示、投影按钮）；催化剂；R/U 查询；蓝图右键预览与世界投影 | 第 7.3 节 N1–N6 全部通过并截图 |
| **P5 能源与科技 Mod 兼容** | RF、EU（IC2/GT5）、Mekanism 气体与 J、适配器（熔炉、IC2 压缩机/打粉机、匠魂熔炉等）、AE2 ME 物品/流体总线、样板供应器 | 第 7.4 节兼容矩阵逐项实测 |
| **P6 ZenScript 完整 API** | RecipeBuilder/RecipePrimer/IngredientArrayBuilder/RecipeModifierBuilder/机器事件/升级；reload | 教程脚本（改成 1.7.10 ID 后）和 `example_script.zs` 能实际执行并产出配方 |
| **P7 收尾** | Modular Magic 可行子集（可选）；obf jar 在独立的非开发 1.7.10 实例中测试（runObfClient）；文档和交付物 | 交付清单第 1–10 项齐全 |

优先级按“先能稳定编译启动，再核心功能，再客户端，再兼容”排列。P0–P4 是你这次测试需求的必经路径。

**P1 实际范围说明（2026-10-19）**：P1 收敛为“公共代码全部编译通过 + 服务端加载 JSON”。以下模块移到 `src/deferred/java`，在对应阶段接回：
自动组装（ink.ikx assembly 核心、`PktAutoAssemblyRequest`、`PktAssemblyReport`）→ P3；投影仪与结构预览（youyihj）→ P4；
CrT 重载命令 → P6；客户端处理器 `ClientHandler` → P2。JSON 解析的验收改为在 runServer 中由开发探针逐台核对（原因见 TEST_LOG P1 节），
JUnit 覆盖 compat 几何/旋转、NBT JSON、物品处理器等纯逻辑。

---

## 7. 测试方案

### 7.1 自动化测试
- 只在开发环境注册命令 `/mmce-test run <scenario|all>`：
  1. 在玩家附近按 DynamicMachine 定义自动放置结构；
  2. 向各仓注入输入、设定能量；
  3. 推进 N 个 tick；
  4. 断言输出、能量、流体，以及形成/拆解状态。
- 结果写入 `run/mmce-test-report.json` 和日志。客户端和 runServer 都能运行，结果可以复现。
- 视觉相关的检查（贴图、GUI、NEI、投影）在 runClient 窗口中用 Windows MCP 截图并发送按键完成。**这会占用键鼠**，测试时段需要你避开操作电脑。

### 7.2 用户指定的测试机器

#### A. Mek-EIO 装配机 `mek_eio_assembler`

3×3×3 结构，底层是 Mekanism 钢制机壳，耗电，合成 EnderIO 物品。

`config/modularmachinery/machinery/mek_eio_assembler.json`（草案）：
```json
{
  "registryname": "mek_eio_assembler",
  "localizedname": "Mek-EIO 装配机",
  "requires-blueprint": false,
  "color": "8A9BA8",
  "modifiers": [
    {
      "elements": "Mekanism:BasicBlock@5",
      "x": 0, "y": 1, "z": 0,
      "description": "顶部前方换成钢块：配方耗时减半",
      "modifier": { "target": "modularmachinery:duration", "io": "input", "operation": 1, "multiplier": 0.5 }
    }
  ],
  "parts": [
    { "x": [-1, 0, 1], "y": -1, "z": [0, 1, 2], "elements": "Mekanism:BasicBlock@8" },

    { "x": -1, "y": 0, "z": 0, "elements": "modularmachinery:blockinputbus" },
    { "x":  1, "y": 0, "z": 0, "elements": "modularmachinery:blockoutputbus" },
    { "x": -1, "y": 0, "z": 1, "elements": "modularmachinery:blockfluidinputhatch" },
    { "x": [0, 1], "y": 0, "z": 1, "elements": "modularmachinery:blockcasing@5" },
    { "x": [-1, 0, 1], "y": 0, "z": 2, "elements": "modularmachinery:blockcasing@0" },

    { "x": 0, "y": 1, "z": 1, "elements": "modularmachinery:blockenergyinputhatch" },
    { "x": 0, "y": 1, "z": 0, "elements": ["modularmachinery:blockcasing@0", "Mekanism:BasicBlock@5"] },
    { "x": [-1, 1], "y": 1, "z": [0, 1], "elements": "modularmachinery:blockcasing@0" },
    { "x": [-1, 0, 1], "y": 1, "z": 2, "elements": "modularmachinery:blockcasing@0" }
  ]
}
```

配方：

| 配方 | 输入 | 能量 | 时间 | 输出 | 覆盖的功能点 |
|---|---|---|---|---|---|
| A1 `mek_eio_basic_capacitor` | 2× `Mekanism:Ingot@4`（钢锭）、1× `Mekanism:EnrichedAlloy`、1× `Mekanism:ControlCircuit@0` | 输入 40 RF/t | 100 t（共 4000 RF） | 2× `EnderIO:itemBasicCapacitor@0` | 跨模组物品识别、耗电、输出 |
| A2 `mek_eio_electrical_steel` | 1× `ore:ingotSteel`、1× `ore:dustRedstone`、250 mB `water` | 输入 20 RF/t | 60 t | 1× `EnderIO:itemAlloy@0` | 矿物词典、流体输入 |

A1 的配方文件示例：
```json
{
  "machine": "mek_eio_assembler",
  "registryName": "mek_eio_basic_capacitor",
  "recipeTime": 100,
  "requirements": [
    { "type": "modularmachinery:energy", "io-type": "input",  "energyPerTick": 40 },
    { "type": "modularmachinery:item",   "io-type": "input",  "item": "Mekanism:Ingot@4", "amount": 2 },
    { "type": "modularmachinery:item",   "io-type": "input",  "item": "Mekanism:EnrichedAlloy", "amount": 1 },
    { "type": "modularmachinery:item",   "io-type": "input",  "item": "Mekanism:ControlCircuit@0", "amount": 1 },
    { "type": "modularmachinery:item",   "io-type": "output", "item": "EnderIO:itemBasicCapacitor@0", "amount": 2 }
  ]
}
```
P6 阶段再写一份等价的 ZenScript 版 A1，用于验证 MT3 路径。

#### B. 燃料发电机 `fuel_generator`

3×3×3 结构，消耗燃料，产出电能；`requires-blueprint: true`，顺带测试蓝图槽。

- 底层：外壳 plain，中心是 firebox。
- 中层：
  - 控制器在 (0,0,0)，两侧是 vent 外壳；
  - (-1,0,1) 是物品输入仓，放燃料；
  - (1,0,1) 是流体输入仓，放岩浆；
  - (0,0,1) 是 firebox；
  - (0,0,2) 是**能量输出仓**，后排其余位置是 plain 外壳。
- 顶层：3×3 vent 外壳。

| 配方 | 输入 | 输出 | 时间 | 覆盖的功能点 |
|---|---|---|---|---|
| B1 `fuel_generator_solid` | `"item": "any:fuel", "time": 1600`，按熔炉燃烧值消耗；1 个煤即满足，木板需要 6 块 | 40 RF/t | 400 t（共 16000 RF） | 燃料识别、发电 |
| B2 `fuel_generator_lava` | 100 mB `lava` | 20 RF/t | 200 t | 流体燃料 |
| B3（可选，P5） | Mekanism 氢气 `modularmachinery:gas` | 30 RF/t | 100 t | Mekanism 气体兼容 |

#### 能量链路测试（发电机 → 装配机）

| 编号 | 链路 | 预期 |
|---|---|---|
| E1 | 能量输出仓与能量输入仓直接相邻 | （2026-10-19 更正）上游设计：RF 路径下输出仓不向其他 MMCE 能量仓推送；装了 IC2 时两者经 IC2 能量网交换 EU。本端口与上游一致；两台测试机器的仓位也无法直接相邻，实际用电缆 / 导管连接（E2、E3） |
| E2 | 经过 EnderIO 能量导管 | 同上 |
| E3 | 经过 Mekanism 通用电缆（需要 FMP） | 同上 |
| E4 | 中间串一个 Mekanism 能量立方 | 能量立方先充电，再供电 |
| E5（装了 IC2 时） | IC2 发电机输出 EU → 能量输入仓 | 按 1 EU = 4 RF 计入 |
| E6 | 只放木板，或燃料不足 | 发电机按 failure-action 暂停；装配机显示能量不足的错误提示 |

### 7.3 结构与 NEI 测试

| 编号 | 测试内容 |
|---|---|
| S1 | 按教程流程操作：用建造选择工具选中方块 → 潜行右键控制器 → 导出 JSON；`/mm-syntax` 显示加载成功 |
| S2 | 四个朝向分别搭建，都能形成；拆掉任意一块后解除形成，GUI 提示缺失的方块；放回后恢复 |
| S3 | 蓝图右键预览 → 投影到世界，辅助搭建；自动组装（ink.ikx assembly） |
| S4 | 把顶部前方换成钢块后，修改器生效，A1 耗时变为 50 t；GUI 和 NEI 都显示升级说明 |
| S5 | 运行中途退出并重进存档，进度、能量、物品、流体保持不变 |
| S6 | 区块卸载再重载后，机器恢复运行 |
| **N1** | NEI 搜索“装配机/发电机”，对蓝图或控制器按 **R** → 打开**结构预览页**：3D 结构、拖拽旋转、滚轮缩放、分层切换、方块清单（含数量）、替选方块轮换显示、升级方块提示、投影按钮 |
| N2 | 对 EnderIO 基础电容按 R → 显示“Mek-EIO 装配机”配方页：输入、40 RF/t、5 s、×2 输出 |
| N3 | 对 Mekanism 钢锭按 U → 用途中出现 A1；对钢制机壳按 U → 列出用到它的机器结构页 |
| N4 | 发电机配方页：any:fuel 轮播显示燃料物品，熔岩显示为流体格，能量产出带 tooltip |
| N5 | 配方页的催化剂栏显示控制器和蓝图；点击机器图标能跳转到结构页 |
| N6 | 移除 NEI 后启动不崩溃；移除 Mek/EIO 后启动不崩溃（测试机器 JSON 报加载错误，但不崩溃） |

### 7.4 兼容矩阵（P5）
| 方面 | 实现途径 | 实测对象 |
|---|---|---|
| 物品输入/输出 | 仓实现 `ISidedInventory` | 漏斗、EIO 物品导管、BC 管道、TE 物流导管、AE2 输入/输出总线 |
| 流体输入/输出 | `IFluidHandler` | 桶、EIO 流体导管、Mek 管道、BC 流体管、GT5 管道、AE2FC |
| 能量 | RF `IEnergyReceiver/Provider`；IC2 `IEnergySink/Source`（`@Optional`） | EIO、TE、Mekanism、BC7、ExU、IC2、GT5（通过 IC2 sink；可选原生接口） |
| 矿物词典 | `ore:` 前缀 | Mek 钢锭、GT 钢锭等多来源互认 |
| NEI | 配方页、结构页、催化剂 | 见 7.3 |

---

## 8. 风险评估

| # | 风险 | 概率 | 影响 | 缓解 |
|---|---|---|---|---|
| R1 | 工程量大：7.5 万行，约 60% 的文件需要改 | 高 | 高 | 分阶段推进，每阶段都能构建和运行；先核心后兼容；不删核心功能 |
| R2 | Mekanism CE 1.7.10 与 GTNH 依赖栈（NEI 2.8 / CCC 1.4.22 / FMP 1.7.18）的兼容性未知，而测试场景依赖它 | 中 | 高 | **P0 先验证**；失败则改用 EnderIO 自身编译期引用的 Mekanism 1.7.10 版（curse 2475797），或单独建一个测试配置 |
| R3 | ResourceLocation 在 1.7.10 中只存在于客户端，导致专用服务器崩溃 | 高（不处理时） | 高 | 自建 MMKey；每阶段都跑 runServer 冒烟测试 |
| R4 | 渲染层（ISBRH 双层、3D 预览、FBO、投影）工作量大 | 中 | 中 | 复用 BR6343 的 1.7.10 渲染实现（LGPL，保留署名） |
| R5 | NEI 自定义的大尺寸交互页面（拖拽、滚轮需要输入钩子） | 中 | 中 | 参照 BR6343 `MultiblockHandler/InputHandler` 的做法 |
| R6 | 异步配方线程在 1.7.10 下访问世界不安全，可能导致 CME 或数据损坏 | 中 | 高 | 审计所有并发入口；默认只做数据快照匹配 |
| R7 | MT3 与 CrT 1.12 的 API 差异（IIngredient/IData/事件/扩展） | 中 | 中 | 写适配层；在文档里列出脚本差异 |
| R8 | 1.7.10 用 null 表示空 ItemStack，大量 NPE 隐患 | 高 | 中 | 统一工具类；用 grep 规则检查；自动化场景测试 |
| R9 | 两条事件总线容易注册错，事件静默失效 | 中 | 中 | EventBuses 统一注册，并在测试中断言事件会触发 |
| R10 | AE2 ME 部件移植量大（52 个文件） | 高 | 中 | 放在 P5 末尾，可以分批交付 |
| R11 | GT5 开发环境依赖多、启动慢 | 中 | 低 | EU 走 IC2 接口；GT5 只在单独配置中做冒烟测试 |
| R12 | 许可证 | 低 | 中 | 移植版继续使用 GPL-3.0；引用 LGPL 代码时保留署名；RF API 按惯例随 Mod 内嵌 |
| R13 | GUI 视觉测试需要占用键鼠 | 中 | 低 | 以自动化测试为主，视觉检查集中在约定时段执行 |

---

## 9. 需要你确认的决定

1. **路线**：GTNH 构建脚本 + Jabel（Java 8 字节码），19 个 record 改写成类。必需依赖为 GTNHLib 和 MineTweaker3（与原版“必需 CraftTweaker”一致），NEI 可选。
2. **不移植清单**：第 4.3 节（GeckoLib 动画、泛光、Multiblocked、MekEng、星辉/自然灵气/ExU2 等）。
3. **范围优先级**：先完成 P0–P4（覆盖你的两台测试机器和 NEI 结构显示），再做 P5–P7。
4. **下载许可**：
   - Gradle 9.7.1 发行包（约 150MB）；
   - GTNH Maven 上的依赖；
   - Minecraft 1.7.10 资源；
   - JDK toolchain（Zulu 8 和 17，各约 100MB）；
   - Mekanism CE 9.10.51 的 DEV.jar（22.2MB）和 API.jar（167KB），来自 GitHub Releases；
   - 测试用的 CurseMaven 模组（TE、CoFHCore、ExU）。
   
   合计约 1.5–2.5GB。下载位置：`~/.gradle` 和工程目录。E 盘剩余 420GB。
5. **版本管理**：是否允许在新工程里 `git init`，并在每个阶段结束时做**本地提交**（不推送），方便回滚。
6. **GUI 测试时段**：runClient 视觉检查需要通过 Windows MCP 操作游戏窗口。
