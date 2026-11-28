# 测试记录

所有结果均为实际执行所得；命令在 Windows 11 + Git Bash 下运行，Gradle 启动 JDK 为 Microsoft JDK 21，游戏运行 JDK 为 Temurin 8（toolchain 自动下载）。

## P0 环境验证（2026-10-18）

### 依赖矩阵（runClient / runServer 实际加载的 29 个模组）
NotEnoughItems 2.8.162-GTNH、CodeChickenCore 1.4.22、GTNHLib 0.11.54、MineTweaker3 3.4.8、Waila 1.19.34、
ForgeMultipart / ForgeMicroblock / McMultipart 1.7.18、Mekanism / MekanismGenerators / MekanismTools / DefenseTech / MekanismUltimate 9.10.51、
EnderIO 2.10.49、EnderCore 0.5.15、CoFHLib（API）、UniMixins 0.3.1 全家、GTNHExtLib 1.0.5、本 Mod。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 构建 | `./gradlew build` | 退出码 0；产出 `build/libs/modularmachinery-2.3.2-mc1.7.10-p0.jar` |
| 专用服务器冒烟 | `scripts/server-smoke-test.sh` | PASS：`Done (2.141s)`，无崩溃报告，开发探针 `result PASS` |
| 客户端自动场景 p0 | `./gradlew runClient --mcJvmArgs=-Dmmce.dev.autotest=p0 --mcJvmArgs=-Dmmce.dev.autotest.exit=true --mcArgs=--width --mcArgs=1600 --mcArgs=--height --mcArgs=1000` | PASS（报告 `run/client/mmce-autotest/p0-report.txt`） |

客户端场景内容与观测：
- 自动新建超平坦创造世界并进入；`/give` 发放 Mek 钢锭、富集合金、基础电路、钢制机壳、EIO 基础电容、导电铁合金、煤，快捷栏贴图均正常渲染（`p0-world-hotbar.png`）。
- NEI 物品总数 4024；搜索 `@Mekanism` 得到 507 项（`p0-nei-mekanism.png`），搜索 `capacitor` 得到 18 项（`p0-nei-capacitor.png`）。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P0-1 | 专用服务器启动崩溃：`NoSuchMethodError: ItemMekanism.func_77637_a` | Mekanism CE 发布的 `DEV.jar` 实际仍是 SRG 名 | 改用 `ALL.jar` 并经 `rfg.deobf` 反混淆 |
| P0-2 | 开发探针报 `CoFHLib MISSING` | CoFHLib 以 `@API` 注册，不是 ModContainer | 探针同时查询 `ModAPIManager` |
| P0-3 | Windows MCP 注入的按键无法被游戏识别 | LWJGL 2 依赖扫描码识别按键 | 改为游戏内开发期自动化（`DevClientAutomation`），测试不再占用系统键鼠 |
| P0-4 | 创造物品栏中 NEI 物品面板为空 | NEI 在创造物品栏下不显示物品面板（NEI 自身行为） | 自动场景切换到生存背包后检查 |

### 已知的开发环境噪声（不影响运行，发布环境不会出现）
- `The binary patch set is missing` / `FML appears to be missing any signature data`：开发环境固有。
- `Unable to read a class file correctly`（joml、antlr4 的 Java 9+ 类）：FML 扫描器不认识新版本 class，跳过即可。
- `Coremod LoadingHook: Unable to class load the plugin mekanism.common.asm.LoadingHook`：Mekanism CE 9.10.51 发布包本身缺少该类。

## P1 适配层 + 数据层（2026-10-19）

### 范围
compat 适配层（坐标/朝向/旋转、方块状态 = block+meta、物品/流体/能量处理器接口、注册表、NBT 访问器、CrT→MT3 门面）；
机器/配方/变量/适配器 JSON 加载；需求类型与修改器；TileEntity 与方块的 1.7.10 接口；网络包；命令。
375 个源文件参与编译；推迟到后续阶段的 11 个文件放在 `src/deferred/java`（自动组装、投影仪/结构预览、CrT 重载命令、客户端处理器）。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 编译 | `./gradlew compileJava` | 退出码 0；375 个源文件全部产出 class（编译错误 933 → 0） |
| 单元测试 | `./gradlew test` | 25 个测试，0 失败（`CompatGeometryTest` 5、`BlockStateRotationTest` 6、`InventoryItemHandlerTest` 6、`NBTJsonTest` 8） |
| 构建 | `./gradlew build` | 退出码 0；重混淆后 `IOInventoryTile` 的接口默认方法为 SRG 名（`func_70302_i_` 等），class 版本 52（Java 8）；jar 内含 default_* 与语言文件 |
| 专用服务器冒烟 | `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS：变量 5、机器 6、JSON 配方 13、熔炉适配配方 41，全部 0 失败；`/mm-syntax` 在控制台输出同样结果 |
| 客户端自动场景 p1 | `./gradlew runClient --mcJvmArgs=-Dmmce.dev.autotest=p1 --mcJvmArgs=-Dmmce.dev.autotest.exit=true ...` | PASS：NEI 物品总数 4100，`@Modular` 检索到 76 项（`p1-nei-mmce.png`）；集成服务器端探针 PASS |

服务器开发探针（`run/server/mmce-dev-probe.txt`）中与 MMCE 相关的部分：
```
machines loaded 6
machine OK      modularmachinery:iron_centrifuge parts=26 recipes=6
machine OK      modularmachinery:transformer parts=32 recipes=1
machine OK      modularmachinery:alloy_furnace parts=26 recipes=43
machine OK      modularmachinery:assembly_line parts=8 recipes=0
machine OK      modularmachinery:fuel_generator parts=26 recipes=2
machine OK      modularmachinery:mek_eio_assembler parts=26 recipes=2
test   OK      mek_eio_assembler parts=26/26 recipes=2/2
test   OK      fuel_generator parts=26/26 recipes=2/2
```
测试机器与配方在 `testdata/modularmachinery/`（Mekanism 钢制机壳/钢块、Mek 钢锭/富集合金/基础电路 → EIO 基础电容；燃料与熔岩发电），
冒烟脚本在配置目录已存在时把它们合并进 `run/server/config/modularmachinery/`。

与计划的差异：计划写的是“JUnit 解析全部 default_* 文件和测试机器 JSON”。机器 JSON 的解析要查 Forge 方块/物品注册表，
且注册表里必须已有 MMCE、Mekanism、EnderIO 的方块，只有在真正启动的 FML 环境里才成立，所以 JSON 解析改在 runServer 中验证
（探针逐台核对结构方块数和配方数）；JUnit 只覆盖不依赖注册表的纯逻辑。

当前客户端所有 MMCE 方块/物品显示缺失贴图（紫黑格），贴图、ISBRH 渲染和 GUI 属于 P2。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P1-1 | 熔炉适配器 41 条配方中 1 条加载失败（`smelting_..._1xtile.log@32767_... already exists`） | 上游用 `ItemStack#toString` 拼配方名；1.7.10 的 log 与 log2 未本地化名都是 `tile.log` | 改用注册名 + meta 拼名；复测 41/41 |
| P1-2 | NBT 导出 JSON（`NBTJsonSerializer`）第 1、2 个元素之间缺逗号，导出的结构/物品 NBT 无法再读回 | 上游分隔符判断写错（列表和复合标签都有） | 修正；`NBTJsonTest.serializerSeparatesEveryListElement` 覆盖 |
| P1-3 | 矿辞 ID 缓存永不命中 | 上游 `OredictCache` 以物品 ID 存、以 ID+meta 取 | 统一以 ID+meta 作键 |
| P1-4 | 配料组（ingredient array）中写 `modid:item@meta` 的条目找不到物品 | 上游把带 `@meta` 的整串当注册名查找 | 查找前去掉 `@meta` |
| P1-5 | 流体仓 GUI 中手持一叠满容器点击储罐，整叠被替换为 1 个空容器 | 上游只处理单个容器却覆盖整个光标物品 | 只倒空 1 个，空容器放回背包（满了掉落） |
| P1-6 | compat `canItemStacksStack` 与 `canItemStacksStackRelaxed` 语义与 Forge 1.12.2 相反 | 移植初稿写反 | 按 Forge 1.12.2 重写；`InventoryItemHandlerTest.stackingRulesMatchForge112` 覆盖 |
| P1-7 | 公共代码调用 `Item#getSubItems` / `getCreativeTab`（燃料列表、矿辞展开、耐久判断），专用服务器上会 `NoSuchMethodError` | 1.7.10 中这两个方法仅客户端存在 | 只在客户端展开；服务端保留原始条目，判断逻辑两端一致 |
| P1-8 | 机器名、配方提示、升级名的本地化在专用服务器上会加载客户端类 | 公共类引用了 `net.minecraft.client.resources.I18n` | 改用两端可用的 `StatCollector` |

另外记录：移植脚本 `world_api_fix.py` 曾把 `CraftTweakerMC.getBlockState(x)` 误改为 world 调用（已回退，脚本现跳过大写开头的接收者）；
编译错误输出过大导致 Gradle 客户端 OOM（守护进程 `-Xmx3g`、`JAVA_OPTS=-Xmx512m`、`-Xmaxerrs 5000`）。

### P1 遗留与限制（已在代码中标注）
- GeckoLib 控制器模型：1.7.10 没有 GeckoLib。`addControllerModelAnimationHandler` / `addControllerModelGetHandler` / `onControllerModelAnimation` / `onControllerModelGet` 上游本来就以 `@Optional.Method(geckolib3)` 声明，已移除；`setMachineGeoModel` 保留但只输出警告。
- 物品总线自动导入导出时跳过 ME 总线/样板供应器的判断随 AE2 集成在 P5 恢复。
- `modularmachinery:gas` 组件类型在启动时被移除（日志写“mekanism is not loaded”，实际是 1.7.10 的 modid 为 `Mekanism`）；气体整体在 P5 移植时一并修正。
- 升级总线：上游 `updateUpgrades` 会在同一 `MachineUpgrade` 实例上累加数量，堆叠升级多次刷新后可能偏大；P3 核实并修正（目前未在 `markDirty` 额外触发刷新，避免放大）。
- 结构旋转对未登记旋转规则的模组方块保持 meta 不变（见 `BlockStateRotation`）；原版常见朝向方块已登记并有单元测试。
- 1.7.10 的 FML 没有 `SidedThreadGroups`，MMCE 工作线程内 `getEffectiveSide()` 会返回 CLIENT；现有代码未在工作线程中使用该判断。

## P2 方块渲染、GUI、合成表（2026-10-19）

### 范围
- 贴图：上游 blocks/items/gui 贴图（不含 Modular Magic 与 ME 的贴图）。
- 渲染：ISBRH `MachineComponentRenderer` 替代 1.12.2 的双层方块模型（着色底层 + 不着色覆盖层），世界内两遍 `renderStandardBlock`，物品栏逐面绘制。
- GUI：控制器、工厂控制器、物品总线、流体仓、能量仓、并行控制器、智能接口、升级总线、分组输入配置；客户端 `GlStateManager` / `GuiCompat` 适配。
- 其他：建造选择工具的选区描边、F3 显示方块 meta、合成表改为代码注册（与上游 17 个 JSON 一致）。
- 开发期工具：服务器命令 `/mmce-test build|fill|status|break|repair <machine>`（仅开发环境注册）；客户端场景 `p2`；脚本 `scripts/client-autotest.sh <场景>`。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；25/25 通过；产出 `modularmachinery-2.3.2-mc1.7.10-p2.jar` |
| 专用服务器冒烟 | `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS（与 P1 相同的 6 台机器与配方数；没有 MMCE 客户端类在服务端加载） |
| 客户端自动场景 p2 | `scripts/client-autotest.sh p2` | PASS，全部步骤 OK |

p2 场景内容与实测结果（服务端状态行原文）：
1. 发放控制器、外壳、各仓物品，快捷栏与 NEI 中的 MMCE 物品均有贴图（`docs/screenshots/p2/p2-hotbar.png`）；控制器物品按机器颜色着色。
2. 自动搭建 `fuel_generator`（需要蓝图，测试命令把对应蓝图放入控制器）与 `mek_eio_assembler`，两者均形成；外壳按 JSON 中的机器颜色着色，覆盖层（通风口、火箱、总线、控制器正面）正确（`p2-fuel_generator-formed.png`、`p2-mek_eio_assembler-formed.png`）。
3. 以游戏内右键依次打开控制器、物品总线、流体仓、能量仓 GUI，全部打开并截图。
4. 投料运行约 300 tick 后：
   ```
   INFO status modularmachinery:mek_eio_assembler formed=true state=NO_RECIPE msg='craftcheck.failure.item.input' fluid=empty inItems=0 out=2xEnderIO:itemBasicCapacitor@0 energy[in]=2093152/2097152
   INFO status modularmachinery:fuel_generator formed=true state=CRAFTING msg='gui.controller.status.crafting' recipe=modularmachinery:fuel_generator_lava_sub_0 tick=76/200 inItems=1 fluid=800mB lava energy[out]=5520/2097152
   ```
   - 装配机：2 钢锭 + 富集合金 + 基础电路 → 2 个 EnderIO 基础电容，耗电正好 4000 RF（40 RF/t × 100 t）；输出总线 GUI 中可见（`p2-assembler-output.png`）。
   - 发电机：熔岩配方完成 1 次、第 2 次进行到 76/200，产电 5520 RF = (200 + 76) × 20 RF/t，熔岩 1000 → 800 mB。
5. 拆掉装配机一块外壳 → 客户端同步为未形成（`p2-assembler-broken.png`）；放回 → 重新形成。

### 发现并修复的问题（测试工具层面）
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P2-1 | 批量改写 GUI 后两个文件语法错误 | 改写规则把 `renderHoveredToolTip` 的重写方法当成调用删除 | 规则作废并从上游重新导入；`GuiContainerBase` 提供同名钩子（1.7.10 没有该方法） |
| P2-2 | 首次运行 `fuel_generator` 不形成 | 机器设定 `requires-blueprint: true`，控制器里没有蓝图（符合设计） | 测试命令为需要蓝图的机器放入蓝图 |
| P2-3 | 发电机能量仓 GUI 打不开 | 距玩家 6 格，超出 Forge 创造模式右键距离（服务端拒绝） | 结构改在玩家前方 3 格搭建 |
| P2-4 | 装配机只投进 1 种材料、不开工 | JSON 中总线写成通配，测试命令放了第一档（TINY，1 格） | 通配的仓/总线取容量最大的一档 |

### P2 遗留与限制
- 蓝图右键预览界面（`GuiScreenBlueprint`）与世界投影依赖结构预览渲染，移到 `src/deferred`，P4 与 NEI 结构预览一起做。
- 建造选择工具的选区描边、F3 方块 meta、流体仓 GUI 中“手持桶点击储罐”的交互已移植但本轮未自动验证。
- 物品/流体/能量与相邻管道、导管、能量线缆的自动进出属于 P5 兼容矩阵（7.4 节），本轮通过测试命令直接写入仓内验证配方运行。
- 覆盖层渲染依赖第二遍 `renderStandardBlock`；若其他渲染器强制 `renderAllFaces`，无覆盖层的面画全透明贴图，不会把底层再画一遍白色。

## P4 NEI 集成（2026-10-19）

### 范围
- `MachineRecipeHandler`：每台机器一个配方页，版面算法照搬上游 JEI 分类（输入组件 → 进度箭头 → 输出组件，下方是需求提示与配方提示）；
  物品与流体都是 NEI 栏位（流体用 GTNH NEI 的流体显示物品，可对流体按 R/U）；能量为能量条，悬停显示 RF/t 与总量；箭头悬停显示耗时。
  控制器与工厂控制器注册为催化剂。
- `StructurePreviewHandler`：所有机器共用的结构预览页——3D 渲染（假世界 + RenderBlocks，两遍渲染半透明方块，裁剪到预览区）、
  左键拖动旋转 / 滚轮缩放 / 右键复位、按层查看、替选方块随时间轮换、方块清单（数量、可选项轮换）、升级方块（修改器）清单与效果说明、
  需要蓝图的提示。对控制器 / 绑定机器的蓝图按 R 打开结构；对方块按 U 列出用到它的结构；蓝图是该页的催化剂。
- `NEIModularMachineryConfig`：NEI 自动发现的插件入口，注册处理器、催化剂和页签信息（图标、高度）。未安装 NEI 时不会加载。
- 语言文件：新增 NEI 相关条目（中英）；能量仓提示中的 FE 改为 RF（1.7.10 没有 FE）。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；25/25 通过；产出 `modularmachinery-2.3.2-mc1.7.10-p4.jar` |
| 专用服务器冒烟 | `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS |
| 客户端自动场景 p4 | `scripts/client-autotest.sh p4` | PASS，全部 8 项查询命中 |

p4 场景逐项结果（报告原文，对应计划 7.3 节）：
```
INFO nei structure-fuel_generator handler=modularmachinery.structure recipes=1          N1 对控制器按 R -> 结构预览
INFO nei structure-mek_eio_assembler handler=modularmachinery.structure recipes=1       N1
INFO nei usage-steel-casing-structure handler=modularmachinery.structure recipes=1      N3 对 Mekanism 钢制机壳按 U -> 用到它的结构
INFO nei recipe-basic-capacitor handler=modularmachinery.recipe.mek_eio_assembler recipes=1   N2 对 EIO 基础电容按 R -> 装配机配方
INFO nei usage-steel-ingot handler=modularmachinery.recipe.mek_eio_assembler recipes=2        N3 对钢锭按 U（A1 用钢锭，A2 用 ore:ingotSteel）
INFO nei usage-lava-bucket handler=modularmachinery.recipe.fuel_generator recipes=2           N4 熔岩桶 -> 发电机（B2 用熔岩；B1 的 any:fuel 也接受熔岩桶）
INFO nei usage-coal-fuel handler=modularmachinery.recipe.fuel_generator recipes=1             N4 煤 -> any:fuel 配方
INFO nei usage-controller-catalyst handler=modularmachinery.recipe.mek_eio_assembler recipes=2 N5 控制器作为催化剂 -> 全部配方
```
截图见 `docs/screenshots/p4/`：结构预览（默认视角、旋转后、只看最底层）、装配机结构（含升级方块清单）、装配机配方页、发电机配方页、催化剂查询。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P4-1 | 结构页“需要蓝图”与“全部层”文字重叠 | 两段文字放在同一行 | “需要蓝图”移到方块清单标题行右侧 |
| P4-2 | 自动场景截到的是“有序合成”页而不是机器页（查询数据本身正确） | 直接改 `recipetype` 字段不会切换页签 | 测试改为与点击页签相同的 `GuiRecipe#setRecipePage` |
| P4-3 | 能量仓提示显示 FE | 上游语言文件 | 改为 RF |

### P4 遗留与限制
- 计划 N1 中的“投影按钮”（把预览投影到世界辅助搭建）与蓝图右键预览界面尚未完成，依赖 `BlockArrayPreviewRenderHelper` 的 1.7.10 渲染移植，留到后续阶段。
- 鼠标拖动旋转、滚轮缩放、点击切层的代码路径已实现；自动场景通过 `setView` 验证了旋转/缩放/分层的渲染结果，真实鼠标拖动未做自动化（不注入系统输入）。
- 带 TESR 的方块（箱子等）在结构预览里只按普通方块渲染；预览中的光照恒为最亮。
- 计划 N6（移除 NEI 后不崩溃）：NEI 相关代码只在 `client/nei` 包内，且只被 NEI 自己发现加载；尚未在不含 NEI 的独立实例中实测（P7 用重混淆 jar 实测）。

## P3 运行逻辑完整性（2026-10-19）

### 范围
- 开发期服务端自测 `/mmce-test selftest persist-a|persist-b [exit]`（`DevSelfTest`，可在专用服务器控制台执行）：两阶段验证存档与重载；
  冒烟脚本新增 `SMOKE_SELFTEST=<阶段>`。
- 测试命令新增 `redstone`（拉杆强充能控制器）、`controller`（只放控制器）、`give`（给整套结构方块）；`build`/`status` 支持控制台调用。
- Waila 显示（替代 1.12.2 的 TheOneProbe `MMInfoProvider`）：控制器形成状态、运行状态、配方进度与并行数、工厂线程数；能量仓存量；流体仓内容；并行控制器并行数。
- 移植自动组装（ink.ikx）：右键控制器——手持蓝图则放入蓝图槽，手持组装物品（默认木棍）则开始组装；创造模式瞬间完成，生存模式按 tick 逐块放置并消耗背包。
  1.7.10 中改为服务端直接处理右键事件，不再需要 1.12.2 的 PktAutoAssemblyRequest；缺材料清单仍由 PktAssemblyReport（ID 3）发回客户端。
- 控制器物品的“所有者”提示（取自上游 ClientHandler 的 1.7.10 相关部分）。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；25/25；产出 `modularmachinery-2.3.2-mc1.7.10-p3.jar` |
| 专用服务器冒烟 | `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS；专用服务器上 Waila 提供者正常注册 |
| 存档重载 S5（专用服务器，两次启动） | `SMOKE_SELFTEST=persist-a ...` 然后 `SMOKE_SELFTEST=persist-b ...` | 两阶段均 PASS |
| 客户端自动场景 p3 | `scripts/client-autotest.sh p3` | PASS |

S5 实测（专用服务器，无客户端）：
- 阶段 A：发电机（熔岩配方 57/200 t、1140 RF）与装配机（56/100 t）运行中保存并关服。
- 阶段 B（重启后）：发电机仍形成（控制器中的蓝图保留），进度延续到 103/200 t、能量 2060 RF（= 103 × 20，没有归零）、熔岩 900 mB；
  装配机已完成并输出 2 个基础电容，能量正好少 4000 RF；再运行 200 tick 后两台机器继续正常工作。

p3 场景实测：
- 红石（S2 的一部分）：拉杆强充能（power=15）期间配方停在第 70 tick 不动，拆掉拉杆后完成并产出 2 个电容。
- 区块卸载 S6：在出生区块外 1000 格处搭建发电机（36/200 t），离开约 400 tick 再返回：重新形成并继续，返回后 163/200 t、能量 3260 RF（= 163 × 20），
  说明离开期间机器停止、重载后从保存的进度继续。
- Waila：准星对准运行中的控制器显示“结构已形成：Mek-EIO 装配机 / Processing... / 进度 53%（53 / 100 t）”（`docs/screenshots/p3/p3-waila-controller.png`）。
- 自动组装：创造模式右键木棍瞬间组装并形成；生存模式先右键放入蓝图（背包中蓝图减少），再右键木棍逐块组装，背包 28 件 → 1 件（只剩木棍），
  需要蓝图的燃料发电机形成（`p3-assembly-survival.png`）。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P3-1 | 一次 p3 运行中途所有命令无效 | 游戏窗口失去焦点，单人游戏打开暂停菜单并暂停集成服务器（日志“Saving and pausing game...”） | 自动化期间关闭“失去焦点时暂停”（只改内存设置）并自动关闭暂停菜单 |
| P3-2 | 自动组装套用结构中定义的方块 NBT 时，方块实体坐标会被改成 0,0,0 | `TileEntity#readFromNBT` 会读取 x/y/z（1.12.2 与 1.7.10 都是），而结构 JSON 中的 NBT 不含坐标；上游同样存在 | 套用前补上目标坐标 |
| P3-3 | 上游组装放置被取消时，即使没有消耗背包也会退还物品 | 上游缺少判断 | 只在实际消耗过时退还 |

### P3 遗留与限制
- 动态结构（dynamic pattern）组装时使用最小尺寸（1.12.2 取结构预览中选择的尺寸，预览投影尚未移植）。
- 组装消耗流体只支持 IFluidContainerItem（与上游一样不支持桶）。
- 升级总线的数量累加问题（P1 遗留）尚未处理：升级物品只能由 ZenScript 定义，随 P6 一起验证并修正。
- 工厂控制器、并行控制器、智能接口的运行逻辑已编译并随服务端加载，但测试机器未使用它们，尚未做专门的运行测试。

## P5 能源与物品兼容（第一部分，2026-10-19）

### 范围
- 服务端自测新增 `energy`（计划 7.2 节 E1–E6）与 `io`（物品总线与相邻容器）阶段；电缆 / 导管 / IC2 方块用假玩家或方块放置后实测。
- 开发运行环境加入 IC2 experimental（只用于测试 E5，发布版仍是软依赖）。

### 结果（专用服务器，`SMOKE_SELFTEST=energy` / `SMOKE_SELFTEST=io`）
| 编号 | 链路 | 结果 |
|---|---|---|
| E3 | 发电机 → Mekanism 通用电缆 ×2 → 装配机（装配机不预充能） | PASS：装配机产出 2 个基础电容，能量仓剩 8340 RF |
| E2 | 发电机 → EnderIO 能量导管 ×2 → 装配机 | PASS：同上 |
| E1 | 输出仓与单独的 MMCE 输入仓直接相邻 | 与上游一致：只有 RF 时不传输（上游输出仓跳过其他 MMCE 能量仓）；装了 IC2 时经 IC2 能量网传输。两种情况均实测 |
| E4 | 发电机 → Mekanism 能量立方 | PASS：立方 30850 J（= 12340 RF × 2.5） |
| E5a | IC2 火力发电机 → MMCE 能量输入仓 | PASS：输入仓 2048 RF（已满） |
| E5b | MMCE 能量输出仓 → IC2 BatBox | PASS：BatBox 3085 EU |
| E6 | 装配机无供能 | PASS：状态 `craftcheck.failure.energy.input`（能量不足），不产出 |
| 物品 | 输入总线从相邻箱子拉取 / 输出总线向相邻箱子推送 / 漏斗放入输入总线 / 漏斗从输出总线取出 | 4 项均 PASS（各 8/8） |

加入 IC2 后回归：`./gradlew build`（25/25）、mm-syntax 冒烟、persist-a/persist-b、io、客户端 p2 全部 PASS。

### 发现并更正
| # | 内容 | 处理 |
|---|---|---|
| P5-1 | 计划把 E1 的预期写成“直接相邻即可供电”，与上游设计不符 | 按上游行为更正计划 7.2 节 E1 与测试预期；实际连接用电缆 / 导管 |

### P5 尚未完成
- Mekanism 气体（气体仓、气体需求、B3 配方）、AE2 ME 总线与样板供应器、IC2 / TE / 匠魂等配方适配器、GT5 EU：开发环境里没有对应模组的可运行组合或尚未移植，均未实测，不能算作已支持。
- 流体与管道（Mekanism 机械管道、EnderIO 流体导管）的自动进出尚未实测。

## P6 ZenScript（MineTweaker3）（2026-10-19）

### 范围
- 测试脚本 `testdata/scripts/mmce_test.zs`（测试脚本自动复制到运行目录的 scripts/）：
  `RecipeBuilder` 为装配机新增“钢锭 + 2 红石 → EIO 充能合金”、为发电机新增“烈焰粉 → 60 RF/t”；`MMEvents.onStructureFormed` 在装配机形成时打印日志。
- 服务端自测 `zs`：配方注册、实际运行出产物、事件回调执行、`/minetweaker reload` 后配方不重复且 JSON 配方不丢失。
- 客户端 p4 新增：对 EIO 充能合金按 R，NEI 中出现脚本配方。

### 结果
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=zs` | PASS：两个脚本配方已注册；装配机按脚本配方产出 1 个充能合金；minetweaker.log 中出现 `MMCE_ZS_EVENT structure formed: modularmachinery:mek_eio_assembler`；reload 前后配方数 1/1、1/1、1/1 |
| `scripts/client-autotest.sh p4` | PASS：R 充能合金 → 装配机配方页 1 条；钢锭的用途从 2 条变为 3 条（含脚本配方） |
| 全部服务端自测回归（mm-syntax、persist-a/b、energy、io、zs）与 `./gradlew build` | 全部 PASS；产出 `modularmachinery-2.3.2-mc1.7.10-p6.jar` |

### 发现的问题
| # | 现象 | 处理 |
|---|---|---|
| P6-1 | 测试脚本中途的 import 导致整个脚本解析失败（`Invalid expression, last token: import`） | ZenScript 规则：import 必须在文件开头；已改正测试脚本，并在脚本注释中说明 |

已知噪声：minetweaker.log 首行 `WeightedItemStack is already defined in that package` 来自 GTNH CraftTweaker 自身，与本模组无关（本模组没有该类）。

### P6 限制
- MineTweaker3（1.7.10）在服务器启动时才加载脚本，晚于方块注册，因此**用脚本定义新机器（MachineBuilder 创建控制器方块）无法生效**；新机器请用 JSON 定义，脚本用于配方、事件、修改器。
- 已实测的脚本 API：RecipeBuilder（物品 / 能量输入输出）、MMEvents.onStructureFormed、reload。MachineModifier、RecipeModifierBuilder、IngredientArrayBuilder、升级（MachineUpgradeBuilder）等已注册到 MT3（共 66 个 ZenScript 类）但未逐一实测。

## P7 发布 jar 验证与交付（2026-10-19）

### 发布 jar 在重混淆环境中实测
`prepareObfModsFolder` 只放入发布 jar 与必需依赖（GTNHLib 0.11.54、GTNHExtLib 1.0.5、UniMixins 0.3.1、CraftTweaker 3.4.8），**没有** NEI、Waila、Mekanism、EnderIO、IC2。
RFG 的 `runObfServer` / `runObfClient` 使用 run/server、run/client 作为工作目录，测试时临时把这几个 jar 复制进对应的 mods 目录、服务端改用独立存档 `obf-world`，测试后删除并恢复。

| 测试 | 结果 |
|---|---|
| `runObfServer`（发布 jar + 必需依赖） | 启动完成 `Done (2.524s)`，正常关服，无崩溃报告；注册 66 个 ZenScript 类；变量 5、机器 5、JSON 配方 11 条成功 2 条失败、熔炉适配 22 条 |
| 缺失模组的处理（计划 N6，服务端） | 引用 Mekanism 方块的装配机给出 `Couldn't find block with registryName 'Mekanism:BasicBlock'` 并跳过；引用 Mek / EIO 物品的 2 条配方给出明确报错并跳过；其余机器正常 |
| `runObfClient` + 场景 `obf`（`-Dmmce.dev.autotest=obf`） | PASS：物品渲染、燃料发电机搭建并形成（含蓝图）、控制器与能量仓 GUI 打开、投料后运行（熔岩配方 144/200 t、产电 2880 RF）；截图见 `docs/screenshots/p7/` |

为此新增 `DevMode`：开发期测试工具默认只在开发环境启用，发布 jar 中需显式 `-Dmmce.dev.tools=true` 或 `-Dmmce.dev.autotest=<场景>` 才启用。
同时把配方 / 物品报错信息改为显示 JSON 原文（之前显示小写化后的名称）。

### 交付
- 最终版本号 `2.3.2-mc1.7.10`；`./gradlew build` 退出码 0，单元测试 25/25。
- 交付说明见 [DELIVERY.md](DELIVERY.md)（交付物、依赖、功能、兼容、使用、构建测试、修复问题汇总、限制、迁移提示）。

## B3 Mekanism 气体（P5 补充，2026-10-19）

### 范围（计划 7.2 节 B3、7.4 节）
- 与上游相同，**没有单独的气体仓方块**：装有 Mekanism 时，流体输入 / 输出仓的储罐为 `HybridGasTank`，同一时刻只装流体或气体之一；
  流体仓方块实体以 `@Optional.Interface` 软依赖实现 Mekanism 1.7.10 的 `IGasHandler`、`ITubeConnection`、`IGasTankInfoProvider`
  （1.7.10 的 Mekanism 直接检查方块实体是否实现这些接口，没有 Capability）。气体随储罐写入存档（`tank.gasTag`，Mekanism 的 `gasName` / `amount`）。
- 需求类型 `modularmachinery:gas`（`RequirementGas` / `RequirementTypeGas`，输入 / 输出、`chance`、修改器），只在装有 Mekanism 时注册；
  `ComponentGas` 的 modid 改为 `Mekanism`（此前写成小写 `mekanism`，启动时被移除）。JSON 写法与上游相同。
- 显示：流体仓 GUI（气体图标按装填比例绘制，悬停显示“[气体] 名称 数量 / 容量”）、Waila（“[气体] 名称: 数量 / 容量 mB”）、
  NEI 配方页（Mekanism 1.7.10 没有气体显示物品，气体格自绘图标与数量；在气体格上按 R / U 或左 / 右键点击，以 Mekanism 的 `"gas"` 约定查询；
  配方页也响应 `"gas"` 查询，并把气体对应的同名流体的 NEI 流体显示物品视为该气体）。
- 测试数据：`testdata/modularmachinery/recipes/fuel_generator_hydrogen.json`（B3：100 mB 氢气 → 30 RF/t × 100 t）；
  为实测气体**输出**方向新增测试机器 `gas_electrolyzer`（`machinery/gas_electrolyzer.json`，3×1×2：流体输入仓、能量输入仓、流体输出仓）
  与配方 `gas_electrolyzer_hydrogen.json`（100 mB 水 + 20 RF/t × 40 t → 100 mB 氢气）。
- 开发期工具：服务端自测 `gas`；`/mmce-test gas <机器> [气体] [数量]`（经 IGasHandler 向第一个流体输入仓注入气体）；
  状态行新增 `gas[in|out]=<数量>mB <气体>`；客户端场景 `b3`；p4 新增 3 项气体查询。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 服务端自测 gas | `SMOKE_SELFTEST=gas scripts/server-smoke-test.sh` | PASS（12 项，见下） |
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；25/25（合入 P8 后 28/28） |
| 服务端回归 | `SMOKE_COMMANDS='mm-syntax' ...`；`SMOKE_SELFTEST=persist-a / persist-b / energy / io / zs ...` | 全部 PASS；探针 `machines loaded 7`，`fuel_generator recipes=3/3`、`gas_electrolyzer recipes=1/1`；装有 Mekanism 时日志中不再出现 “Removing componentType modularmachinery:gas” |
| 客户端 p4 | `scripts/client-autotest.sh p4` | PASS：原有 9 项查询结果与 P6 相同，新增 3 项气体查询全部命中（见下） |
| 客户端 p2 | `scripts/client-autotest.sh p2` | PASS：发电机熔岩配方 76/200 t、产电 5520 RF（= 276 × 20）；装配机产出 2 个基础电容 |
| 客户端 b3 | `scripts/client-autotest.sh b3` | PASS（见下） |
| 发布 jar，未装 Mekanism | `runObfServer` / `runObfClient`（方法同 P7，mods 中只有发布 jar 与必需依赖） | PASS：服务端 `Done (0.824s)`、正常关服、无崩溃报告；日志 “Removing componentType modularmachinery:gas because Mekanism is not loaded!”，`fuel_generator_hydrogen.json` 与 `gas_electrolyzer_hydrogen.json` 报 “'modularmachinery:gas' is not a valid RequirementType!” 并跳过（连同引用 Mek / EIO 物品的 2 条，共 4 条失败、11 条成功；机器 6 台，装配机因缺少 Mekanism 方块跳过）；客户端场景 obf PASS，新增的打开流体仓 GUI 步骤正常（熔岩 900 mB 实时显示，`docs/screenshots/b3/obf-fuel_generator-fluidhatch.png`） |

提交前主会话在同一检出中提交了 P8（41dbe33、93e6523），因此上表全部项目又在“P8 + B3”的代码上完整重跑了一遍，全部通过、数值相同（单元测试随 P8 增至 28 个，28/28；无 Mekanism 的重混淆服务端 `Done (0.799s)`）。

服务端自测 gas 报告原文（专用服务器）：
```
SELFTEST OK   JSON recipe fuel_generator_hydrogen (B3, modularmachinery:gas input) registered
SELFTEST OK   JSON recipe gas_electrolyzer_hydrogen (modularmachinery:gas output) registered
INFO G1 IGasHandler.receiveGas(hydrogen, 1000) -> 1000; hatch 1000mB hydrogen
SELFTEST OK   fluid input hatch accepts hydrogen through IGasHandler
SELFTEST OK   hatch holding gas rejects fluid (fill=0, canFill=false)
SELFTEST OK   hatch holding fluid (lava 500mB) rejects gas (received=0, canReceive=false)
INFO G1 hatch nbt[gasName=hydrogen amount=1000] reloaded=1000mB hydrogen
SELFTEST OK   gas survives NBT write / read
INFO status modularmachinery:fuel_generator formed=true state=CRAFTING ... recipe=modularmachinery:fuel_generator_hydrogen_sub_0 tick=99/100 inItems=0 fluid=empty gas[in]=700mB hydrogen energy[out]=8970/2097152
INFO G1 hydrogen left=700mB, runs started=3, tick=99, energy=8970 RF, expected=8970 RF
SELFTEST OK   B3 generator runs fuel_generator_hydrogen
SELFTEST OK   B3 consumes hydrogen in 100 mB steps
SELFTEST OK   B3 produces 30 RF/t (energy = 30 x processed ticks, within 1 tick)
INFO status modularmachinery:gas_electrolyzer formed=true state=CRAFTING ... recipe=modularmachinery:gas_electrolyzer_hydrogen_sub_0 tick=19/40 fluid=empty energy[in]=2091172/2097152 fluid=200mB water
SELFTEST OK   electrolyzer consumed water (gas output recipe ran)
INFO status modularmachinery:fuel_generator formed=true state=CRAFTING ... recipe=modularmachinery:fuel_generator_hydrogen_sub_0 tick=54/100 inItems=0 fluid=empty gas[in]=400mB hydrogen energy[out]=7620/2097152
SELFTEST OK   electrolyzer -> output hatch -> Mekanism pressurized tubes (PULL) -> generator: B3 produced energy
SELFTEST result PASS
```
- **B3 实测产电**：G1 经流体仓的 `IGasHandler` 注入 1000 mB 氢气，300 tick 内开始了 3 次 B3（耗气 300 mB，每次 100 mB），
  第 3 次进行到 99/100 t，输出仓 8970 RF = 30 RF/t × (2 × 100 + 99) t。
- **气体输出 + Mekanism 加压管道**：电解槽开始了 8 次配方（耗水 800 mB，第 8 次进行到 19/40 t），已完成 7 次、向流体输出仓产出 700 mB 氢气；
  两段基础加压管道（靠输出仓一端设为 PULL）把氢气全部抽走（输出仓最后为空）送到 G2 的流体输入仓：G2 已开始 3 次 B3（耗 300 mB、剩 400 mB，合计 700 mB），
  第 3 次进行到 54/100 t，产电 7620 RF = 30 × (2 × 100 + 54)。
- 产电与进度的关系：MMCE 在工作线程中推进配方，状态行中的进度与能量可能相差 1 tick。本节 4 次运行中 3 次完全一致（99 t / 8970 RF 两次、98 t / 8940 RF），
  1 次为 98 t / 8970 RF（差 1 tick），因此断言允许 ±30 RF。

客户端 p4（NEI，报告原文中的新增项）：
```
INFO nei usage-gas-hydrogen handler=modularmachinery.recipe.fuel_generator recipes=1            "gas" 查询氢气的用途 -> 发电机 B3
INFO nei recipe-gas-hydrogen handler=modularmachinery.recipe.gas_electrolyzer recipes=1         "gas" 查询氢气的来源 -> 电解槽（气体输出）
INFO nei usage-hydrogen-fluid-display handler=modularmachinery.recipe.fuel_generator recipes=1  对 hydrogen 流体的 NEI 流体显示物品按 U -> B3
```
客户端 b3：`/mmce-test gas fuel_generator hydrogen 16000` 后右键打开流体仓 GUI，客户端储罐同步到 `15900mB hydrogen`（B3 已取走 100 mB），
GUI 中约半罐氢气；站到流体仓侧面看向它，Waila 显示 “[Gas] Hydrogen: 15800 / 32000 mB”；发电机状态 `recipe=...fuel_generator_hydrogen`。
截图：`docs/screenshots/b3/`（`p4-usage-gas-hydrogen.png` 发电机配方页的气体格、`p4-recipe-gas-hydrogen.png` 电解槽配方页、
`p4-usage-hydrogen-fluid-display.png`、`b3-fluidhatch-gas.png`、`b3-waila-gas.png`）。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| B3-1 | 装有 Mekanism 时 `modularmachinery:gas` 组件类型在启动时被移除 | `ComponentGas` 的 modid 沿用 1.12.2 的小写 `mekanism` | 改为 `Mekanism`；需求类型同样以 `Mekanism` 判断 |
| B3-2 | （上游缺陷）气体被实际抽走后储罐不触发内容变化回调，抽取不会标记保存 / 同步；反而模拟抽取时触发 | 上游 `HybridGasTank#drawGas` 中的条件写成 `!doTransfer` | 改为实际抽取时触发 |
| B3-3 | （与上游不同）储罐装着流体时 `canReceiveGas` 仍返回 true，Mekanism 管道网络会把它算作接收方但实际一点也送不进 | 上游只检查气体罐 | 装着流体时返回 false；流体一侧同理，装着气体时 `canFill` 返回 false |
| B3-4 | 流体仓 GUI 打开后不显示储罐内容（流体与气体都一样；能量仓 GUI 同理） | 上游 `EventHandler` 的“选择性更新”（右键、以及 GUI 打开期间向该玩家发送方块实体更新）此前未移植；这两类方块实体内容变化时只标记区块、不广播 | 新增 `SelectiveUpdateHandler`，按上游补上同步部分（上游在玩家离开 6 格时关闭 GUI 的逻辑未移植） |
| B3-5 | （测试工具）专用服务器上设置管道 PULL 时 `NoClassDefFoundError: EffectRenderer` | 反射 `getDeclaredMethod` 会解析 FMP 部件中仅客户端存在的参数类型 | 只写 `connectionTypes` 字段，不反射调用方法 |
| B3-6 | （测试工具）NEI 中氢气格显示为纯白 | 氢气贴图是半透明白色，绘制时未开 alpha 混合 | 绘制气体时开启混合，与 Mekanism 自己的 GUI 一致 |

### B3 限制
- 输出仓不会主动向外推送气体（与上游流体仓相同）；Mekanism 1.7.10 的管道只在 PULL 面主动抽取，需用配置器把靠输出仓的一面设为 PULL。
- ZenScript 的气体方法（`addGasInput` / `addGasOutput` / `addGasPerTick*`）与只能由脚本创建的 `gas_pertick` 需求未移植：上游以 Mekanism 的
  CraftTweaker 类型 `IGasStack` 为参数，1.7.10 的 Mekanism 没有 MineTweaker 集成。（已补上：改为“气体名 + 数量”，见下文「ZenScript 气体方法与 gas_pertick」节。）
- 气体需求的 `chance` 与修改器沿用上游代码，未单独实测；ME 气体总线（需要 AE2 + MekEng）不移植。
- 1.7.10 的 Mekanism 没有气体物品，NEI 物品列表里不能直接对“气体”按 R / U；可对该气体对应流体的 NEI 流体显示物品查询（已实测），
  或在 MMCE 配方页的气体格、Mekanism 机器 GUI 的气体槽上按 R / U——两者都发起同一个 `"gas"` 查询（查询本身已实测），
  但在气体格上的按键 / 点击未做自动化测试（自动化不注入系统键鼠）。

## P8 蓝图右键预览与世界投影（2026-10-19）

对应计划 7.3 节 N1 的“投影按钮”与 S3。开发与测试在独立工作树 `mmce-1.7.10-preview`（分支 `p8-blueprint-preview`）中进行，完成后合入 master。

### 范围
- 蓝图预览界面 `GuiScreenBlueprint`：从 `src/deferred` 接回。上游基于自研 Widget 框架（GuiScreenDynamic / PreviewPanels / WorldSceneRenderer，约 1 万行，未移植），1.7.10 改为普通 GuiScreen，沿用 `guiblueprint_new.png` 的布局与按钮贴图：3D 拖动旋转 / 滚轮缩放 / 右键复位、分层（俯视，逐层上下）、替选方块轮换开关、动态结构尺寸 + / −、投影到世界、所需方块清单（含数量、滚轮翻页），标题悬停显示机器信息与操作提示。
- 渲染辅助：`BlockArrayRenderHelper`（RenderBlocks + Tessellator，只读方块世界 `WorldBlockArrayRenderAccess` 取代 NEI 的 `StructurePreviewWorld`）、`DynamicMachineRenderContext`（含动态结构、控制器、升级方块替选）、`BlockArrayPreviewRenderHelper`（世界投影）。NEI 结构页改用同一套渲染，并新增“投影”按钮。
- 世界投影：跟随准星（射线 20 格）；准星对着控制器时按控制器朝向旋转并对齐；右键放置后只显示最低一层未搭好的方块（0.75 倍大小、常量 alpha 半透明、透过方块可见）；全部搭好、离开 32 格、断开连接 / 卸载世界、开始另一个投影、打开另一台机器的蓝图预览时清除（打开同一台机器的预览不清除）。
- 自动组装：新增客户端 → 服务端包 `PktAssemblyPatternSize`（ID 104），开始 / 清除投影时同步“机器 + 动态结构尺寸”；投影期间对同一台机器自动组装时使用该尺寸，否则仍用最小尺寸（与上游“投影期间优先使用投影的动态结构尺寸”一致）。
- 开发工具：`/mmce-test controller <机器> [north|east|south|west]`；`/mmce-test status` 增加控制器朝向、动态结构尺寸，未形成时给出第一个不匹配的位置与实际方块。
- 客户端场景 `p4b`：全部在游戏内驱动——右键调用 `Minecraft#func_147121_ag`（与真实鼠标右键相同：先触发 RIGHT_CLICK_BLOCK / RIGHT_CLICK_AIR 事件，再交互或使用物品），界面按钮调用 `GuiScreen#mouseClicked`（按钮命中判定 → actionPerformed），NEI 投影调用结构页的同一入口。

### 结果
| 测试 | 结果 |
|---|---|
| `scripts/client-autotest.sh p4b` | PASS（86 个步骤，报告 `run/client/mmce-autotest/p4b-report.txt`，截图见 `docs/screenshots/p8/`） |
| `./gradlew test` | 28/28（新增 `IBlockStateDescriptorTest` 3 项；把 P8-1 的修复临时回退后其中 2 项失败，确认测试有效） |
| 回归 `scripts/client-autotest.sh p2` / `p4` / `p3` | 全部 PASS（p3 含自动组装；p4 的 NEI 结构页改用新渲染后 9 项查询仍全部命中） |
| `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS |
| `./gradlew build` | 退出码 0，重新产出 `modularmachinery-2.3.2-mc1.7.10.jar` |
| 合入 master 后（含 B3 提交 d5a1a6f），在该代码上复跑 `./gradlew build`、`p4b`、`p4`、mm-syntax 冒烟 | 全部 PASS（单元测试 28/28；p4b 86 步，`dyn[line]=7`；p4 共 12 项查询，含 B3 新增的气体查询） |

p4b 场景内容与观测：
- A 蓝图预览：手持燃料发电机蓝图右键（看天空，走 RIGHT_CLICK_AIR → 使用物品）打开预览界面（`p4b-blueprint-preview-fuel_generator.png`）；点“分层”再点“上一层”→ 显示第 2 / 3 层俯视图（`…-layer2.png`）。
- B 动态结构与自动组装：流水线（动态结构最小 5）控制器朝南；预览中点两次 + → 尺寸 7（`p4b-blueprint-preview-assembly_line-size7.png`，3x3x9）；点“投影”→ 界面关闭、集成服务器上该玩家记录的投影尺寸 = 7；准星对着控制器时投影跟随并按朝南旋转，缺失 73 块（`p4b-projection-assembly_line-follow.png`）；手持木棍右键 → 放置投影（这次右键被取消，不触发组装），只显示最低层，缺失 27 块（`…-placed.png`）；再次右键 → 自动组装，`status` 为 `formed=true facing=south dyn[line]=7`，投影随即自动清除，服务端记录的尺寸归 0（`p4b-assembly_line-assembled-size7.png`）。
- C NEI 投影与旋转：控制器朝东的燃料发电机；NEI 结构页出现“投影”按钮（`p4b-structure-fuel_generator.png`），点后 NEI 关闭、投影开始；对准控制器放置，位置与“控制器 − 旋转后的偏移”一致（`p4b-projection-fuel_generator-east-follow.png` / `…-placed.png`）；木棍自动组装后投影自动清除——说明旋转后的投影与组装出的结构逐块一致。
- D 清除条件：投影放在地面上（缺失 9 块，`p4b-projection-fuel_generator-ground.png`）后传送 40 格 → 清除；再开始投影，打开同一台机器的蓝图预览 → 保留，打开另一台机器（流水线）的蓝图预览 → 清除。

### 发现并修复的问题
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| P8-1 | 控制器朝南的流水线自动组装后一直不形成；`status` 显示动态结构第一段不匹配的位置上实际方块与预期完全相同（`quartz_stairs@0`） | `IBlockStateDescriptor` 旋转 / 复制后的状态列表沿用了上游的 fastutil `ReferenceArrayList`（按引用比较）。1.12.2 的 IBlockState 是唯一实例，可以按引用比较；本移植的 IBlockState 每次读取世界都新建，于是**非朝北的结构中，旋转后 meta 会变的方块（楼梯、原木、熔炉、南瓜等）和复制出的多状态描述符永远匹配不上**——影响结构形成、自动组装与投影。P3 的自动组装只测了朝北，没有暴露 | 改为按 equals 比较的 `ObjectArrayList`；新增单元测试 |
| P8-2 | 英文提示中动态结构 + / − 的说明互相颠倒 | 上游 en_US 文本错误 | 改正 |
| P8-3（测试工具） | 自动化从方块正中心以正好 45° 看向地面后右键，没有放下投影，而是再次打开了蓝图界面 | 射线恰好穿过方块棱角时，1.7.10 原版射线检测（包括准星 `objectMouseOver`）会落空，物品照常被“使用”；与本功能无关 | 测试改为看向非对称位置，并在脚本中注明 |
| P8-4（测试工具） | 新单元测试报 `NoClassDefFoundError: fastutil` | fastutil 在游戏中由 GTNHLib 提供，单元测试运行时没有 | `testRuntimeOnly("it.unimi.dsi:fastutil:8.5.18")`（与编译期版本一致） |

### 说明与限制
- NEI 结构页现在与蓝图预览共用渲染：动态结构按最小尺寸显示，有升级方块的位置在原方块与升级方块之间轮换；NEI 页的投影使用最小动态尺寸（尺寸调整在蓝图预览界面）。
- 预览与投影都不渲染 TESR；投影光照恒为最亮；显卡不支持 OpenGL 1.4 时退回上游的 ONE_MINUS_DST_COLOR / DST_COLOR 混合（未在这种显卡上实测）。
- 机械投影仪物品（youyihj `MachineProjector` / `StructurePreviewHelper`）当时仍在 `src/deferred`，已在下文“机械投影仪物品”一节移植。
- 发布 jar 已重新构建，但本阶段没有在重混淆环境（P7 的 `obf` 场景）中复跑。

## 机械投影仪物品（2026-10-19）

上游 youyihj `MachineProjector` / `StructurePreviewHelper`（P8 时仍在 `src/deferred`）接回 `src/main`，世界投影复用 P8 的 `BlockArrayPreviewRenderHelper`。

### 范围
- 物品 `modularmachinery:machine_projector`（`MachineProjector.INSTANCE`），按上游在 `RegistryItems` 中用 `prepareRegisterWithCustomName` 注册；最大堆叠 1，在 MMCE 创造物品栏中。贴图 `textures/items/machine_projector.png` 与语言键（物品名、提示、投影消息）P2 时已随资源复制，本次接上（`setTextureName`）。
- 用法与上游相同：潜行右键控制器 → 聊天栏提示“正在投影…的结构”，在该控制器处投影其机器结构。`StructurePreviewHelper` 调用 `startPreview` 后立即 `placePreview`，此时准星正对被右键的控制器，投影按控制器朝向旋转并对齐；之后的逐层显示、清除条件、投影期间按投影尺寸自动组装都与蓝图投影相同。动态结构取最小尺寸（与上游相同，投影仪没有调尺寸的界面）。
- 不潜行时控制器先响应右键（打开控制器界面），物品不会被调用——与上游一致（提示文本也写明“潜行右键”）。只在客户端起作用；服务端 `onItemUse` 直接返回 false。
- 1.7.10 的 `BlockFactoryController` 继承 `BlockController`，上游分开的两个 `instanceof` 判断合为一个（工厂控制器未单独实测）。
- 合成表：上游没有（`assets/modularmachinery/recipes/` 下没有投影仪，代码中也没有注册），本移植同样不加；生存模式通过创造物品栏 / NEI / `/give` 获取。
- 客户端场景 `projector`：全部在游戏内驱动。右键调用 `Minecraft#func_147121_ag`（与 p4b 相同）；潜行用游戏内按键状态 `KeyBinding.setKeyBindState(潜行键, true)`（与真实按下潜行键改变的是同一状态，不注入系统键盘），等客户端与集成服务器上的玩家都进入潜行后再右键。

### 结果
| 测试 | 结果 |
|---|---|
| `scripts/client-autotest.sh projector` | PASS（39 步全部 OK，报告 `run/client/mmce-autotest/projector-report.txt`；截图 `docs/screenshots/p8/projector-*.png`）；修正 PR-3 后连续 3 次 PASS |
| 回归 `scripts/client-autotest.sh p4b` / `p2` | PASS（86 / 59 步全部 OK） |
| `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS（7 台机器、17 条配方全部加载；专用服务器上注册投影仪，引用仅客户端的 `StructurePreviewHelper` 不出错）。另一工作树的会话同时在跑 runServer 占用 25565，本次用脚本副本只把 `server-port` 改为 25575 运行，其余判定不变 |
| `./gradlew build` | 退出码 0，单元测试 28/28；发布 jar 含 `youyihj/mmce/common/item/MachineProjector.class`、`…/preview/StructurePreviewHelper.class` 与贴图 |

projector 场景内容与观测（报告原文摘录）：
```
INFO projector tooltip [Machine Projector, Sneak and right-click the controller to project the structure of the machine] icon=modularmachinery:machine_projector
OK   controller gui open                      A 不潜行右键：打开控制器界面
OK   no projection without sneaking             且没有投影
OK   sneaking (client and server)             B 潜行（客户端与服务端都已同步）
INFO projector projection at BlockPos{x=-936, y=4, z=2032} expected BlockPos{x=-936, y=4, z=2032} layer=0 missing=9
OK   projection placed on controller          投影位置 = 控制器 − 按朝东旋转后的偏移；聊天栏有“Projecting the structure of 燃料发电机”
OK   no controller gui while sneaking           潜行右键不打开界面
OK   fuel_generator formed                    C 放入蓝图后木棍自动组装，结构形成
OK   projection cleared after assembly          投影随即自动清除（投影与组装出的结构逐块一致）
OK   projection of complete machine cleared   D 对已完整的机器潜行右键：投影放下后因全部到位立即清除
OK   no projection on other blocks            E 潜行右键地面：不投影
```
- 截图：`projector-fuel_generator-east-projected.png`（控制器朝东，只显示最低一层缺少的 9 块，半透明 0.75 倍；左下聊天栏为投影消息，手持投影仪贴图）、`projector-fuel_generator-east-assembled.png`（组装完成后）。

### 发现并修复的问题（均为测试工具）
| # | 现象 | 原因 | 处理 |
|---|---|---|---|
| PR-1 | 第一次运行“fuel_generator formed”超时，但投影已自动清除 | 燃料发电机需要蓝图，场景没有放入蓝图；结构其实已按投影组装完成 | 组装前先手持蓝图右键控制器放入 |
| PR-2 | 对组装好的机器潜行右键没有开始投影 | 组装后控制器北侧多了一块通风口外壳，玩家在北侧时视线被挡，右键落在外壳上（投影仪对非控制器方块不起作用，符合预期） | 改为站在控制器正面（东侧）操作，截图从东北侧地面拍 |
| PR-3 | 未改代码复跑时，B 之后的右键全部落空，截图里视角也没对着机器 | 推测：游戏窗口在前台时，关闭控制器界面会重新捕获鼠标（`Minecraft#setIngameFocus`），真实鼠标的位移改变了视角；原写法“先对准、隔几 tick 再右键”会受影响（未直接证实；修正后连续 3 次 PASS，最后一次的报告中没有 `view drifted`） | 对准、刷新准星目标（`EntityRenderer#getMouseOver`）、核对目标方块、右键在同一 tick 内完成；截图的对准与截图请求放在同一步；与自动化上次设置的视角不一致时在报告中记 `view drifted` |

### 说明与限制
- 物品提示只验证了文本（`ItemStack#getTooltip`），没有截悬停效果（自动化不移动鼠标）。
- 工厂控制器上的投影、发布 jar 重混淆环境（P7 的 `obf` 场景）中的投影仪未实测；交付目录 deliverables 的 jar / zip 没有重新打包。
- 自动化在游戏窗口处于前台时仍可能受真实键鼠影响（例如键盘移动玩家）；本场景的右键已对此做了防护，其他场景（p4b 等）仍是“先对准、后右键”的写法。

## ZenScript 气体方法与 gas_pertick（B3 补充，2026-10-19）

开发与测试在独立工作树 `mmce-1.7.10-zsgas`（分支 `zs-gas`，基于 dce4fb2）中进行（机械投影仪会话同时在主检出中修改代码并运行 gradle），完成后变基到机械投影仪提交 98b317d 之上合入 master。

### 范围
- `RecipePrimer` 新增 4 个方法，参数为 Mekanism 气体注册名 + 数量（mB），全部 `@Optional.Method(modid = "Mekanism")`：
  `addGasInput` / `addGasOutput`（`RequirementGas`，配方开始时取走 / 结束时放入）、`addGasPerTickInput` / `addGasPerTickOutput`（`RequirementGasPerTick`，每 tick 取走 / 放入）。
  上游以 Mekanism 的 CraftTweaker 类型 `IGasStack`（`<gas:...>`）为参数，1.7.10 的 Mekanism 没有 MineTweaker 集成，因此改为字符串；气体名不存在时 `logError` 并忽略这一项（与上游字符串版本相同）。
- 移植上游 `RequirementGasPerTick` / `RequirementTypeGasPerTick` / `JEIComponentGasPerTick`，与 `modularmachinery:gas` 一起只在装有 Mekanism 时注册（`Mods.MEKANISM`）；
  与上游一样 JSON 不支持 `gas_pertick`；补上上游缺少的 `component.missing.modularmachinery.gas_pertick.*` 语言键。
- NEI 配方页：`MachineRecipeHandler` 的自绘气体格同时覆盖每 tick 气体（`JEIComponentGasPerTick`），格中数字为每 tick 的量，悬停提示为“[气体] 数量”加“每 Tick 消耗 / 产出”。
- 测试脚本 `testdata/scripts_mekanism/mmce_gas_test.zs`：未装 Mekanism 时这些方法不存在、整个文件编译失败，因此不放进 `testdata/scripts/mmce_test.zs`，单独存放；
  `server-smoke-test.sh` / `client-autotest.sh` 把它复制到运行目录的 scripts/（开发环境装有 Mekanism）。其中 4 条配方：
  - `zs_gas_oxygen_power`（燃料发电机）：`addGasInput("oxygen", 100)` → 25 RF/t × 50 t；
  - `zs_gas_oxygen_out`（气体电解槽）：100 mB 熔岩 + 10 RF/t × 20 t → `addGasOutput("oxygen", 100)`；
  - `zs_gas_pertick`（气体电解槽）：`addGasPerTickInput("chlorine", 4)` + 10 RF/t × 100 t → `addGasPerTickOutput("oxygen", 2)`；
  - `zs_gas_unknown`（燃料发电机）：`addGasInput("mmce_no_such_gas", 10)`，验证写错气体名时的处理（另需下界之星，不会运行）。
- 开发期工具：服务端自测 `zs-gas`；客户端 p4 新增 3 项气体查询与每 tick 气体格提示核对。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 服务端自测 zs-gas | `SMOKE_SELFTEST=zs-gas scripts/server-smoke-test.sh` | PASS（19 项，见下） |
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；28/28 |
| 服务端回归 | `SMOKE_SELFTEST=gas / persist-a / persist-b / energy / io / zs`；`SMOKE_COMMANDS='mm-syntax'` | 全部 PASS；探针 `machines loaded 7`、`fuel_generator recipes=3/3`、`gas_electrolyzer recipes=1/1`（探针在脚本加载前统计，只含 JSON 配方）；B3 产电 8940 RF = 30 × (2 × 100 + 98)；zs 的 reload 前后配方数 1/1、1/1、1/1 |
| 客户端 p4 | `scripts/client-autotest.sh p4` | PASS：原有 12 项查询结果不变，新增 3 项气体查询与每 tick 气体格提示全部符合（见下） |
| 发布 jar，未装 Mekanism | `runObfServer`（方法同 P7 / B3，mods 中只有发布 jar 与必需依赖；scripts/ 中有 mmce_test.zs 与 mmce_gas_test.zs） | PASS：两次运行（不带 / 带探针脚本）`Done (1.011s)` / `Done (0.895s)`，均正常关服、无崩溃报告；注册 66 个 ZenScript 类；minetweaker.log 中 `No such member in mods.modularmachinery.RecipePrimer: addGasInput`（及 addGasOutput、addGasPerTickInput），`Error executing mmce_gas_test.zs` 只影响该文件（见下） |

变基到机械投影仪提交 98b317d 之后，在合并后的代码上复跑上表全部项目（`./gradlew build` 28/28、gas / persist-a / persist-b / energy / io / zs / zs-gas / mm-syntax、客户端 p4、无 Mekanism 的 `runObfServer` `Done (0.647s)`），全部 PASS。zs-gas 这次在第 57 / 88 t 采样：氯气已消耗 232 / 352 mB、氧气 116 / 176 mB（第 57 t 的采样正是下文所说进度与储罐相差 1 tick 的情形，232 = 4 × 58），其余数值与下面的报告相同。

服务端自测 zs-gas 报告原文（专用服务器）：
```
SELFTEST OK   mmce_gas_test.zs compiled and ran (logs/minetweaker.log)
INFO script recipe zs_gas_oxygen_power: gas input oxygen x100, energy output
SELFTEST OK   script recipe zs_gas_oxygen_power registered for fuel_generator with gas input oxygen x100, energy output
INFO script recipe zs_gas_oxygen_out: fluid input, energy input, gas output oxygen x100
SELFTEST OK   script recipe zs_gas_oxygen_out registered for gas_electrolyzer with fluid input, energy input, gas output oxygen x100
INFO script recipe zs_gas_pertick: gas_pertick input chlorine x4, energy input, gas_pertick output oxygen x2
SELFTEST OK   script recipe zs_gas_pertick registered for gas_electrolyzer with gas_pertick input chlorine x4, energy input, gas_pertick output oxygen x2
INFO script recipe zs_gas_unknown: item input, energy output
SELFTEST OK   script recipe zs_gas_unknown registered for fuel_generator with item input, energy output
SELFTEST OK   unknown gas name is logged and ignored (GasStack not found/unknown gas: mmce_no_such_gas)
SELFTEST OK   generator fluid input hatch accepts 1000 mB oxygen
SELFTEST OK   electrolyzer input hatch accepts 1000 mB lava
SELFTEST OK   electrolyzer input hatch accepts 1000 mB chlorine
SELFTEST OK   per-tick recipe zs_gas_pertick is running
SELFTEST OK   per-tick recipe zs_gas_pertick is running
INFO per-tick sample1 tick=58 chlorine=768mB oxygen=116mB energy=2096572; sample2 tick=89 chlorine=644mB oxygen=178mB energy=2096262
INFO per-tick consumed chlorine 232 / 356 mB (4 x tick = 232 / 356), between samples 124 mB in 31 t; oxygen produced between samples 62 mB
SELFTEST OK   per-tick samples are inside the first run (0 < tick1 < tick2 < 100)
SELFTEST OK   addGasPerTickInput consumes 4 mB chlorine every tick (total and between samples, within 1 tick)
SELFTEST OK   addGasPerTickOutput puts 2 mB oxygen into the fluid output hatch every tick (within 1 tick)
INFO generator oxygen left=800mB, runs started=2, tick=40, energy=2250 RF, expected=2250 RF
SELFTEST OK   addGasInput recipe zs_gas_oxygen_power runs
SELFTEST OK   addGasInput consumes oxygen in 100 mB steps at recipe start
SELFTEST OK   addGasInput recipe produces 25 RF/t (within 1 tick)
INFO electrolyzer (addGasOutput) lava left=500mB, runs started=5, tick=10, output hatch 400mB oxygen, expected 400mB
SELFTEST OK   addGasOutput recipe zs_gas_oxygen_out runs
SELFTEST OK   addGasOutput puts 100 mB oxygen per finished run into the fluid output hatch
SELFTEST result PASS
```
（只列出 SELFTEST 与汇总 INFO 行，状态行从略；共 19 个 OK。）
- **每 tick 气体**：氯气从 1000 mB 起，第 58 t 时已消耗 232 mB（= 4 × 58），第 89 t 时 356 mB（= 4 × 89），两次采样之间 31 t 消耗 124 mB；
  输出仓中的氧气同时为 116 mB（= 2 × 58）与 178 mB（= 2 × 89）；能量 10 RF/t（2097152 − 2096572 = 580 = 10 × 58）。说明每 tick 需求逐 tick 取走 / 放入，而不是在配方开始时一次取走。
- **气体输入**：2 次配方各在开始时取走 100 mB 氧气（剩 800 mB），第 2 次进行到 40/50 t，产电 2250 RF = 25 × (50 + 40)。
- **气体输出**：电解槽开始了 5 次（耗熔岩 500 mB），第 5 次进行到 10/20 t，已完成的 4 次向流体输出仓放入 400 mB 氧气。
- 断言容差：MMCE 在工作线程中推进配方，同一状态行中的进度与储罐可能相差 1 tick。实测中出现过：某次采样 `tick=57` 时已消耗 232 mB（= 4 × 58），因此每 tick 断言允许 1 tick 的量，气体输出允许差 1 次配方。

客户端 p4（NEI，报告原文中的新增项）：
```
INFO nei usage-gas-oxygen handler=modularmachinery.recipe.fuel_generator recipes=1            氧气的用途 -> 发电机（addGasInput）
INFO nei recipe-gas-oxygen handler=modularmachinery.recipe.gas_electrolyzer recipes=2         氧气的来源 -> 电解槽 2 条（addGasOutput、addGasPerTickOutput）
INFO nei usage-gas-chlorine-pertick handler=modularmachinery.recipe.gas_electrolyzer recipes=1  氯气的用途 -> 电解槽（addGasPerTickInput）
INFO nei per-tick gas slot: in Chlorine | §7[Gas] 4 mB | Consumption per Tick: 4mB
INFO nei per-tick gas slot: out Oxygen | §7[Gas] 2 mB | Prooduction per Tick: 2mB
```
每 tick 气体格的提示由配方页的同一段代码生成（与鼠标悬停时相同），场景按当前语言的 `tooltip.fluid_pertick.in/out` 核对；“Prooduction” 是上游英文语言文件原有的拼写。
截图：`docs/screenshots/zs-gas/`（`p4-usage-gas-chlorine-pertick.png` 每 tick 配方：输入格氯气 4、输出格氧气 2；`p4-recipe-gas-oxygen.png`、`p4-usage-gas-oxygen.png`）。

发布 jar、未装 Mekanism 的重混淆服务端（带探针脚本那次的 minetweaker.log 摘录）：
```
ERROR: mmce_gas_test.zs:7 > No such member in mods.modularmachinery.RecipePrimer: addGasInput
ERROR: mmce_gas_test.zs:13 > No such member in mods.modularmachinery.RecipePrimer: addGasOutput
ERROR: mmce_gas_test.zs:20 > No such member in mods.modularmachinery.RecipePrimer: addGasPerTickInput
ERROR: Error executing mmce_gas_test.zs: null
INFO: MMCE_OBF_PROBE other script ran to the end
```
- 方法确实被剥离（`@Optional.Method`），调用它们的脚本文件编译失败，由 MineTweaker 记录错误，服务器照常启动与关服。
- 为确认其他脚本文件不受影响，第二次运行时临时加入一个不含任何 `<...>` 引用的探针脚本 `zz_obf_probe.zs`（用 `addFuelItemInput` 为发电机定义一条配方，测试后删除）：
  它在 mmce_gas_test.zs 之后加载，执行到末尾，脚本加载后的 Load-Phase 从 11 条变为 12 条配方。两次运行（不带 / 带探针）均正常关服、无崩溃报告。
- 另见（与本次改动无关）：该重混淆环境中连 `<minecraft:redstone>`、`<liquid:lava>` 这类原版引用也解析不到，因此 mmce_test.zs 在这里同样失败；
  此前 P7 / B3 的重混淆测试只检查了启动与关服，没有检查脚本结果。原因（CraftTweaker 3.4.8 未装 IC2 时跳过原版类注册表）见下文「重混淆环境中脚本解析不到原版引用」节。

### 说明与限制
- 写法与上游不同：只能写“气体注册名 + 数量”的字符串形式；上游的 `<gas:...>` 写法、`addInput` / `addOutput` 自动识别气体、复数形式 `addGasInputs` / `addGasOutputs` / `addGasPerTickInputs` / `addGasPerTickOutputs` 不可用（1.7.10 的 Mekanism 没有 IGasStack）。
- 未装 Mekanism 时调用气体方法的整个脚本文件编译失败，用到气体方法的配方应单独放在一个文件里（交付说明第 5.5 节）。
- 每 tick 气体的 `chance`（上游本来就没有）、修改器、并行，以及配方中途气体耗尽时的行为没有单独实测。
- 重混淆测试环境中脚本的物品 / 流体引用无法解析（上一条“另见”），会影响在该环境中对脚本配方的实测；与气体方法无关，未在本次处理（已在下一节查明并补测）。

## 重混淆环境中脚本解析不到原版引用（2026-10-19）

### 现象
按 P7 / B3 的方法（发布 jar + 必需依赖，`runObfServer`）启动时，`run/server/logs/minetweaker.log` 第一行是
`Classes for registry class minetweaker.mc1710.MineTweakerRegistry not found, skipping`，随后 `<minecraft:redstone>`、`<liquid:lava>`、`<minecraft:nether_star>`
等原版引用全部 `Could not resolve`，`testdata/scripts/mmce_test.zs` 在 `RecipePrimer.addItemInput`（上游代码在参数为 null 时，报错信息里调用了 `input.getClass()`）抛 NPE，整个文件中断。开发环境（`runServer`）中一切正常。

### 根因：CraftTweaker 3.4.8 未装 IC2 时跳过整张原版类注册表
- 结论：**不是 MMCE 发布 jar 的问题，也不只是测试环境的假象**——这是 CraftTweaker 3.4.8（GTNH 版，也是 GTNH Maven 上的最新版）本身的缺陷，**任何没装 IC2 的环境都会出现**，且影响所有脚本（不只是 MMCE 的）。GTNH 整合包自带 IC2，所以在那里不会出现。
- `prepareObfModsFolder` 放入的 `CraftTweaker-3.4.8.jar` 就是 GTNH Maven 上的发布 jar（SHA-1 `c119b595651196fb796c25652dc05eec63b618ec`，与 Gradle 缓存中的 `com.github.GTNewHorizons:CraftTweaker:3.4.8` 相同，不是 dev 变体），没有缺文件。
- `MineTweakerAPI.registerClassRegistry(MineTweakerRegistry)` 用反射调用 `MineTweakerRegistry.getClasses(List)`，该方法以类字面量依次加入 109 个类：原版的 `ItemBracketHandler` / `LiquidBracketHandler` / `OreBracketHandler`、`minetweaker.api.*`、`minetweaker.expand.*`，
  **以及** IC2 支持类 `minetweaker.mods.ic2.*`（其中 `minetweaker.mods.ic2.crops.SyntheticCrop extends ic2.api.crops.CropCard`）和 NEI 支持类 `minetweaker.mods.nei.NEI`。
  `MineTweakerMod` 里还留着按模组分开注册的 `minetweaker.mods.ic2.ClassRegistry` / `minetweaker.mods.nei.ClassRegistry` 等类名，但发布 jar 中没有这些类——GTNH 的构建把它们合并进了原版注册表。
- 未装 IC2 时，加载第 19 个类 `SyntheticCrop` 需要父类 `ic2.api.crops.CropCard`，抛 `NoClassDefFoundError`；`registerClassRegistry` 捕获后只记一行 “not found, skipping”，已收集的 18 个类也一起丢弃，**整张表都没有注册**，因此物品 / 流体 / 矿辞三种尖括号都不可用。
- 开发环境的 `runServer` 带有 IC2（`runtimeOnlyNonPublishable`，用于 EU 测试）与 NEI，所以正常；P7 / B3 的重混淆环境只有必需依赖，没有 IC2。
- MMCE 自己的 ZenScript 注册（`github.kasuminova.mmce.compat.crt`）与此无关：两种环境中都是 “Registered 66 ZenScript classes to MineTweaker3”，MMCE 的类单独注册，不经过 `MineTweakerRegistry`。
- 不启动游戏的独立验证：用只含给定 jar 的类加载器直接调用 `MineTweakerRegistry.getClasses`（临时工具，未放进仓库）：
  ```
  [CraftTweaker-3.4.8.jar]                        getClasses FAILED after 18 classes: java.lang.NoClassDefFoundError: ic2/api/crops/CropCard
  [CraftTweaker-3.4.8.jar + ic2-242638-2353971.jar] getClasses OK: 109 classes
  ```

### 修改
- **RecipePrimer 参数为 null 时明确报错**：`addInput` / `addOutput` / `addItemInput` / `addItemOutput`（含已弃用的矿辞 + 数量重载）/ `addCatalystInput` / `addFluid[PerTick]Input` / `addFluid[PerTick]Output` 收到 null 时，
  在 minetweaker.log 报 `[ModularMachinery] Recipe <配方名>: <方法>(null) - the argument could not be resolved ... This recipe will not be registered.`，
  `build()` 再报 `Recipe <配方名> was not registered: N null argument(s) in ...` 并**不注册这条配方**（与 JSON 配方引用未知物品时整条跳过一致，避免缺一项原料的配方被注册）；同一文件中的其他配方照常注册。
  收到 null 后紧跟的 `setChance` 等修饰方法不再作用到上一项；`setParallelizeUnaffected` 在没有上一项时不再 NPE。
- **测试流程**：新增 `scripts/obf-server-test.sh`，把 P7 / B3 中手工完成的步骤固化（`prepareObfModsFolder` → 临时复制进 `run/server/mods` → 存档 `obf-world` → `runObfServer` → 删除复制的 jar、恢复 `server.properties`，检查崩溃报告与日志）；
  `OBF_IC2=1` 同时放入 IC2 的发布 jar（Gradle 缓存中的 `curse.maven:ic2-242638:2353971`）；`OBF_SELFTEST=<阶段>` 以 `-Dmmce.dev.tools=true` 启动并执行自测。
  新增服务端自测阶段 `zs-obf`：检查原版类注册表已加载、原版物品 / 流体引用能解析、mmce_test.zs 没有异常、引用 Mekanism / EnderIO 物品的 `zs_energetic_alloy` 明确报错且未注册、`zs_blaze_power` 已注册并在燃料发电机中实际运行。

### 结果
| 测试 | 命令 | 结果 |
|---|---|---|
| 构建 + 单元测试 | `./gradlew build` | 退出码 0；28/28 |
| A：发布 jar + 必需依赖（无 IC2） | `OBF_COMMANDS='mm-syntax' scripts/obf-server-test.sh` | 启动 `Done (0.891s)`、正常关服、无崩溃报告；复现上游问题（见下）；脚本加载后 Load-Phase 仍为 11 条（脚本配方一条也没注册） |
| B：发布 jar + 必需依赖 + IC2 | `OBF_IC2=1 OBF_SELFTEST=zs-obf scripts/obf-server-test.sh` | PASS（9 项，见下）；`Done (0.887s)`、正常关服；脚本加载后 Load-Phase 从 11 条变为 12 条，`fuel_generator (Recipes): [3 loaded, 0 failed]` |
| 开发环境回归 | `SMOKE_SELFTEST=zs` / `SMOKE_SELFTEST=zs-gas scripts/server-smoke-test.sh` | 均 PASS（6 / 19 项），minetweaker.log 中没有新的报错（开发环境中引用都能解析） |

A（无 IC2）minetweaker.log 摘录：
```
INFO: Classes for registry class minetweaker.mc1710.MineTweakerRegistry not found, skipping
ERROR: mmce_test.zs:10: Could not resolve <Mekanism : Ingot : 4>
ERROR: mmce_test.zs:11: Could not resolve <minecraft : redstone>
ERROR: mmce_test.zs:12: Could not resolve <EnderIO : itemAlloy : 1>
ERROR: mmce_test.zs:17: Could not resolve <minecraft : blaze_powder>
ERROR: [ModularMachinery] Recipe modularmachinery:zs_energetic_alloy: addItemInput(null) - the argument could not be resolved (see "Could not resolve <...>" above: a mod that is not installed or a misspelled name). This recipe will not be registered.
ERROR: Error executing mmce_test.zs: null
java.lang.NullPointerException
	at Mmce_test.__script__(mmce_test.zs:8)
```
- MMCE 这一侧的 null 已明确报错；之后的 `<minecraft:redstone> * 2` 是对 null 做运算，NPE 发生在脚本自身（ZenScript 生成的代码，栈顶是 `Mmce_test.__script__`，不再是 `RecipePrimer`），MMCE 拦截不到，该文件后面的内容不再执行。没装 IC2 时这是 CraftTweaker 的问题，所有脚本都会受影响。

B（装 IC2）minetweaker.log 摘录（第一行是装有 IC2 时 CraftTweaker 原有的提示，开发环境的 minetweaker.log 中同样有这一行）：
```
ERROR: system: WeightedItemStack is already defined in that package
ERROR: mmce_test.zs:10: Could not resolve <Mekanism : Ingot : 4>
ERROR: mmce_test.zs:12: Could not resolve <EnderIO : itemAlloy : 1>
ERROR: [ModularMachinery] Recipe modularmachinery:zs_energetic_alloy: addItemInput(null) - the argument could not be resolved (see "Could not resolve <...>" above: a mod that is not installed or a misspelled name). This recipe will not be registered.
ERROR: [ModularMachinery] Recipe modularmachinery:zs_energetic_alloy: addItemOutput(null) - the argument could not be resolved (see "Could not resolve <...>" above: a mod that is not installed or a misspelled name). This recipe will not be registered.
ERROR: [ModularMachinery] Recipe modularmachinery:zs_energetic_alloy was not registered: 2 null argument(s) in addItemInput, addItemOutput.
ERROR: Could not find machine `mek_eio_assembler`!
```
（`<minecraft:redstone>`、`<minecraft:blaze_powder>`、mmce_gas_test.zs 中的 `<liquid:lava>` / `<minecraft:nether_star>` 都已解析；mmce_gas_test.zs 仍因未装 Mekanism 时气体方法不存在而整个文件失败，同 B3 补充一节；
最后一行来自 `MMEvents.onStructureFormed("mek_eio_assembler", ...)`，该机器因缺少 Mekanism 方块未加载。）

自测 zs-obf 报告原文（重混淆专用服务器）：
```
SELFTEST OK   MineTweaker vanilla class registry loaded (no "Classes for registry class minetweaker.mc1710.MineTweakerRegistry not found")
SELFTEST OK   vanilla item / liquid brackets resolve (no "Could not resolve <minecraft" / "<liquid")
SELFTEST OK   mmce_test.zs ran without an exception
SELFTEST OK   recipe with unresolved Mekanism / EnderIO items is reported (Recipe modularmachinery:zs_energetic_alloy was not registered)
SELFTEST OK   zs_energetic_alloy is not registered
SELFTEST OK   script recipe zs_blaze_power registered for fuel_generator
SELFTEST OK   blaze powder put into the generator's item input bus
INFO status modularmachinery:fuel_generator formed=true facing=north state=CRAFTING msg='gui.controller.status.crafting' recipe=modularmachinery:zs_blaze_power tick=40/100 inItems=0 fluid=empty energy[out]=2400/2097152
INFO zs_blaze_power tick=40 energy=2400 RF, expected 60 x tick = 2400 RF
SELFTEST OK   fuel_generator runs script recipe zs_blaze_power
SELFTEST OK   zs_blaze_power produces 60 RF/t (within 1 tick)
SELFTEST result PASS
```
第一次运行 B 时 “mmce_test.zs ran without an exception” 误判为 FAIL：检查条件要求 minetweaker.log 中有 “Loading mmce_test.zs”，而这一行只写在服务端日志里；改为只检查没有 “Error executing mmce_test.zs” 后复跑 PASS（上面是复跑的报告，第一次运行的其余 8 项同样 OK，第 39 t 产电 2340 RF）。

### 说明与限制
- 对发布环境的影响：使用 CraftTweaker 3.4.8 而没有安装 IC2 时，ZenScript 的原版物品 / 流体 / 矿辞引用全部失效（MMCE 的 JSON 机器与配方不受影响）。MMCE 不替 CraftTweaker 补注册它的类，交付说明把 IC2 列为“使用 ZenScript 时需要”（第 2 节、第 8 节）。该问题应向 GTNH CraftTweaker 报告（尚未报告）。
- `IngredientArrayPrimer.addIngredient(null)` 一直是静默忽略（不报错、不抛异常），未在本次修改。

## Angelica 兼容（2026-10-19）

### 范围
- 对象：Angelica 2.2.35（GTNH 的渲染替换模组：Celeritas 多线程区块构建、GL 3.3 core profile 下的固定管线与显示列表模拟、Iris 光影）。
- 覆盖 MMCE 的全部渲染路径：
  - 机器方块的 ISBRH（着色底层 + 覆盖层两遍）与物品栏图标；
  - 各 GUI；
  - NEI 配方页与结构预览（假世界 + RenderBlocks + 裁剪）；
  - 蓝图预览界面；
  - 世界投影（RenderWorldLastEvent、显示列表、glPushAttrib、半透明）；
  - 构造工具选区白框、F3 中的 meta 行、Waila。
- 环境：
  - 硬件与运行时：NVIDIA GeForce RTX 5090（驱动 617.42，OpenGL 4.6），Java 8u504（Temurin）。
  - 依赖：开发环境 GTNHLib 0.11.54、UniMixins 0.3.1，Angelica 用默认设置（OpenGL 渲染器）。
  - 光影包：Complementary Reimagined r5.9.3。来自 Modrinth，SHA-512 已与 Modrinth 公布值核对；只放在 `run/client/shaderpacks/`，不随源码与交付包提供。
  - 发布版组合：Angelica 2.2.35 发布版 jar，来自 GTNH Maven，SHA-1 已核对。

### 改动
| 文件 | 改动 |
|---|---|
| `MachineComponentRenderer` | 加 `@ThreadSafeISBRH(perThread = false)`。Angelica 只把声明线程安全的 ISBRH 放到区块构建线程上调用（`AngelicaBlockSafetyRegistry`），否则含有该方块的区块退回主线程构建。线程安全的依据：本类没有可变状态；覆盖层状态是线程局部变量；取色、取贴图只读方块、meta 与方块实体的字段；Tessellator 只在方法内取用。 |
| `dependencies.gradle` | `compileOnly` Angelica 2.2.35，只用到这个注解；运行时缺少注解类时 JVM 忽略注解，不构成硬依赖。加 `-PmmceAngelica=true` 时把 Angelica 放进 runClient。 |
| `scripts/client-autotest.sh` | 新增 `WITH_ANGELICA=1`；新增 `SHADERPACK=<包名>`，运行结束后恢复 `config/shaders.properties`。 |
| `DevClientAutomation`：报告与截图 | 截图名带 `-angelica` / `-angelica-shaders`；报告写入渲染器版本、光影是否生效（Iris 公开接口 `IrisApi`）、调用过机器 ISBRH 的线程。 |
| `DevClientAutomation`：p2 新增步骤 | 新增构造工具选区（潜行右键 5 个方块，客户端收到同步后截图，再清空）与 F3 meta 行。这两项此前在原版下也没有自动化覆盖。 |
| `DevClientAutomation`：鼠标与视角 | 自动化期间不让游戏窗口抓住鼠标，并固定视角，见 A-2。 |

### 结果
| 场景 | 原版 | Angelica | Angelica + 光影 |
|---|---|---|---|
| `p1`（19 步） | PASS | — | — |
| `p2`（76 步，含新增的构造工具选区与 F3） | PASS | PASS | PASS |
| `p3`（54 步） | PASS | PASS | PASS |
| `p4`（40 步） | PASS | PASS | PASS |
| `p4b`（86 步） | PASS | PASS | PASS |
| `projector`（39 步） | PASS | PASS | PASS |
| `b3`（17 步） | PASS | PASS | PASS |
| 发布 jar：`runObfClient` + `obf`（25 步；mods 中只有发布 jar、必需依赖与 Angelica 发布版，没有 NEI / Mekanism） | P7 已测 | PASS | PASS |

命令（光影列另加 `SHADERPACK=ComplementaryReimagined_r5.9.3.zip`）：

```bash
WITH_ANGELICA=1 scripts/client-autotest.sh p2
```

发布 jar 一行用的是工程外的辅助脚本 `_tools/obf-client-angelica.sh`。它先运行 `prepareObfModsFolder`，把 `run/obfuscated/mods` 中的 jar 与 Angelica 发布版临时复制进 `run/client/mods`，再运行 `runObfClient -Dmmce.dev.autotest=obf`，结束后删除复制的 jar。做法同 P7。

报告原文摘录：
```
INFO renderer angelica 2.2.35
INFO shader pack in use true
INFO machine ISBRH threads [Chunk Render Task Executor #0, Chunk Render Task Executor #1, ..., Chunk Render Task Executor #9]
result PASS
```

对照：临时去掉注解，在 Angelica 下跑 p2，报告为 `INFO machine ISBRH threads [Client thread]`，场景本身仍然 PASS。也就是说，不加注解只是把这些区块的构建压回主线程，画面没有区别。

截图对比：
- 方法：对同一场景的原版与 Angelica 截图，计算逐像素平均差（0–255）。
- GUI、NEI 配方页与结构预览、蓝图预览：差值 0.5–2.0（31 组）。
- 世界画面：差值 4.6–16.2（21 组）。逐张看过，差异来源都与 MMCE 无关：
  - 每次运行出生点随机，地形与云不同；
  - Angelica 的云、F3 界面内容与原版不同，F3 截图差值最大；
  - Angelica 自带的连接纹理改变了原版玻璃的画法。
- MMCE 方块的着色底层、覆盖层与半透明投影，在三种模式下一致。

日志：
- Angelica 各次运行的日志中没有 GL 错误。
- 自动退出停服时的 `Exception in thread "Server thread"` 在原版基线日志中同样存在。

截图（`docs/screenshots/angelica/`）：

| 内容 | 文件 |
|---|---|
| 燃料发电机，不开 / 开光影 | `p2-angelica-fuel_generator-formed.png`、`p2-angelica-shaders-fuel_generator-formed.jpg` |
| 构造工具选区，原版 / Angelica / 光影 | `p2-construct-selection.png`、`p2-angelica-construct-selection.png`、`p2-angelica-shaders-construct-selection.jpg` |
| Angelica 的 F3 界面中的 meta 行 | `p2-angelica-f3-meta.png` |
| NEI 结构预览 | `p4-angelica-structure-fuel_generator-rotated.png` |
| 光影下的世界投影 | `p4b-angelica-shaders-projection-*.jpg` |
| 发布 jar + Angelica + 光影 | `obf-angelica-shaders-fuel_generator-running.jpg` |

光影截图转成了 JPEG（质量 88），以控制文档体积。

### 发现并修复的问题
| 编号 | 问题 | 修复 |
|---|---|---|
| A-1 | 装有 Angelica 时，含 MMCE 机器方块的区块只能退回主线程构建：ISBRH 没有声明线程安全，见上面的对照。 | 标记 `@ThreadSafeISBRH(perThread = false)`。 |
| A-2（测试工具） | 游戏窗口在前台时会抓住鼠标，桌面上真实鼠标的移动会改变视角。首轮 Angelica p2 在“投料”之后，截图对着地面。 | 自动化期间释放鼠标、固定在最近一次设置的视角。没有用 `setIngameNotInFocus()`，因为它会清掉场景中设置的潜行键状态。 |

### 限制
- 只在上述一台机器上实测：Java 8、Angelica 默认的 OpenGL 渲染器、一个光影包。
- 未测：其他光影包、SDL GPU 渲染器（Vulkan / Direct3D 12，需要 lwjgl3ify）、Java 17+。

## 合并后回归（2026-10-19，master d4b0926）

各子任务（蓝图预览 P8、Mekanism 气体 B3、机械投影仪、ZenScript 气体方法、重混淆环境脚本问题、Angelica 兼容）都已合入 master。
p8-blueprint-preview 分支的 4 个提交在 master 上都有改写后的等价版本，其余分支都已完全合入，各工作树没有未提交的改动。

在合并后的代码上重跑：

| 测试 | 结果 |
|---|---|
| `./gradlew build` | 退出码 0，单元测试 28/28 |
| `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS |
| `SMOKE_SELFTEST=<阶段> scripts/server-smoke-test.sh` | persist-a 3、persist-b 8、energy 7、io 4、gas 11、zs 6、zs-gas 19 项，全部 PASS |
| `OBF_IC2=1 OBF_SELFTEST=zs-obf scripts/obf-server-test.sh` | PASS（9 项） |
| `OBF_COMMANDS='mm-syntax' scripts/obf-server-test.sh` | PASS（修复下面的问题后，紧接在 zs-obf 之后运行） |
| 客户端场景（原版） | p1 19、p2 76、p3 54、p4 40、p4b 86、projector 39、b3 17 步，全部 PASS |
| 客户端场景（Angelica / Angelica + 光影）、发布 jar + Angelica | 见上一节，全部 PASS |

### 发现并修复的问题（测试工具）
| 问题 | 修复 |
|---|---|
| `obf-server-test.sh` 每次都复用同一个测试存档 `obf-world`。先用 `OBF_IC2=1` 跑过一次后，存档的 ID 表里记下了 IC2 的方块；再不装 IC2 运行时，FML 停在 “Run the command /fml confirm or or /fml cancel to proceed” 等待控制台输入，直到超时。超时时服务端还没退出，复制进 `run/server/mods` 的 jar 删不掉（Device or resource busy）。 | 每次运行前删除并重建 `run/server/obf-world`（只供该脚本使用）。按 zs-obf（装 IC2）→ mm-syntax（不装）的顺序复跑，两项都 PASS，jar 已清理，`server.properties` 已恢复。 |

## 工厂、并行、智能接口、升级、机器修改器（2026-10-19）

### 范围
- 新增测试机器 `logic_test`（testdata，带工厂控制器）：结构中有物品输入 / 输出总线、并行控制器、升级总线、智能接口，顶上一格是金块修改器位置；(1, 0, 2) 允许外壳或第二个升级总线。
- 测试脚本 `testdata/scripts/mmce_logic_test.zs`：工厂 2 线程、智能接口类型 mode、只在 mode 为 5–10 时运行的泥土配方、钻石定义为可叠加的加速升级（时间 × 0.5^n）。
- 服务端自测 `logic`（`SMOKE_SELFTEST=logic scripts/server-smoke-test.sh`），自测框架新增“等到条件成立或超时”的步骤。
- 客户端场景 `projector` 新增 F：对工厂控制器使用机械投影仪；`/mmce-test controller <机器> <朝向> factory` 放置工厂控制器。

### 结果
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=logic` | PASS（16 项）：并行 1 → 40 t、并行 1；并行 4 → 一次配方产出 4 个；金块修改器 → 20 t；1 个钻石 → 20 t；2 + 1 个钻石重新统计 5 次后数量仍为 3 → 5 t；两个升级总线（2 与 1）多次结构检查后控制器合计 3、各总线保持 2 与 1 → 5 t；智能接口 mode 0 时泥土配方不运行，设为 7 后产出草方块；工厂控制器 2 个线程同时运行，一个配方时间产出 2 个 |
| 把 U-1、U-2、U-4 改回上游写法复跑 | FAIL（14 项）：重新统计后数量 14；两个总线时控制器 5、第一个总线 4；后续步骤连带失败——说明测试能发现这些缺陷 |
| `scripts/client-autotest.sh projector` | PASS：工厂控制器朝东，潜行右键后投影 logic_test 并与控制器对齐（`docs/screenshots/p8/projector-logic_test-factory-east-projected.png`） |
| `SMOKE_COMMANDS='mm-syntax'` | PASS：`logic_test parts=17 recipes=1` |

### 发现并修复的问题
见 DELIVERY 第 7.1 节 U-1 – U-4（均为上游已有的缺陷）。其中 U-4 是在自测中发现的：并行配方跑完后输出总线里一个产物也没有，逐格列出结构中的物品栏后发现产物全部进了旁边的升级总线。

### 说明
- 升级通过 `MachineUpgradeBuilder.addModifier` 添加的修改器是“半永久”修改器（配方结束时删除，下一 tick 按当前数量重新添加），因此改变升级数量后从下一次配方开始生效。
- 控制器合并多个总线时持有的升级副本不回写自定义数据（`customData`）到升级总线；只有一个总线装有该类升级时不受影响。

## 配方适配器：IC2、匠魂、热力膨胀（2026-10-19）

### 范围
- 按各模组 1.7.10 版本的配方接口重写上游适配器：
  - IC2 experimental：`ic2:te_macerator`、`ic2:te_compressor`，另加 `ic2:te_extractor`（1.7.10 接口相同）。
  - 匠魂（GTNH 1.14.119）：`tconstruct:smeltery_melting`（`Smeltery.getSmeltingList()` + 温度表）、`tconstruct:smeltery_alloy`（`Smeltery.getAlloyList()`）。
  - 热力膨胀 4.1.5：`thermalexpansion:insolator`（`InsolatorManager.getRecipeList()`；主输入 + 副输入 → 主产物 + 几率副产物）。
- 每个模组的注册入口放在单独的类里，只在对应模组已安装时调用。
- 开发环境新增匠魂 + Mantle、热力膨胀 + 热力基础 + CoFHCore（`runtimeOnlyNonPublishable`），以及编译期依赖。
- testdata 新增三台测试机 adapter_ic2 / adapter_tic / adapter_te 与 6 个 `.adapter.json`（配方时间 × 0.1）；服务端自测 `adapters`。

### 结果
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=adapters` | PASS（11 项）：打粉 73/73、压缩 48/48、提取 12/12、熔化 780/780、合金 11/11、嫁接 20/20；实际运行铁矿（配料组：铁矿 / 铁沙砾矿）→ 2 个粉碎铁矿、9 个小撮黑曜石粉 → 黑曜石粉、铁锭 → 144 mB 熔融铁（6 t）、48 mB 铜 + 16 mB 锡 → 64 mB 青铜、可可豆 + 富集肥料 → 9 个可可豆 |
| `./gradlew test` | 29/29（新增 ItemUtilsEmptySlotTest；把 R-2 的修正去掉后该测试报 NullPointerException） |
| `SMOKE_COMMANDS='mm-syntax'` | PASS：`adapter_ic2 recipes=133`、`adapter_tic recipes=791`、`adapter_te recipes=20` |

### 发现并修复的问题
| 问题 | 发现过程 | 修复 |
|---|---|---|
| R-1 适配器配方注册两遍 | 第一次跑 adapters，6 个适配器的转换数全部正好是来源数的 2 倍 | 重载后只调用 loadRecipeRegistry（见 DELIVERY 7.2） |
| R-2 配料组配方无法运行 | 矿辞打粉配方放入铁矿后控制器停在“空闲”，服务端日志有 `ItemUtils.findItemsIndexedInInventory` 的 NPE | 物品匹配跳过空槽；单元测试 |
| R-3 首次加载时热力膨胀配方为 0 | `adapter_te recipes=0`，热力膨胀已加载 | 补上 `after:` 依赖 |
| A-2 匠魂输出流体量用了输入方向的修改器 | 读上游代码 | 改用输出方向 |

## 气体遗留项：<gas:...>、几率与修改器、NEI 气体格、GUI 距离与性能报告（2026-10-19）

### 改动
- `<gas:名称>` 尖括号（`GasBracketHandler`，写法与 MT3 自带的 `<liquid:...>` 相同）与 ZenScript 类型 `mods.mekanism.gas.IGasStack`（`ZenGasStack`，`* 数量`、`.name`、`.amount`、`.displayName`；实现 IIngredient，因此能放进 `addInputs`）。
- RecipePrimer：`addGasInput / addGasOutput / addGasPerTickInput / addGasPerTickOutput(IGasStack)` 及复数形式；`addInput` / `addOutput` 识别气体。均只在装有 Mekanism 时存在。
- 补上上游 `onPlayerTick` 中漏移的两项：离开 6 格关闭 GUI（G-2）、打开控制器 GUI 期间每 15 tick 发送性能报告（G-1）。
- NEI 配方页气体格的“按 R / U、左 / 右键”抽成 `lookupGasAt`，按键、点击与自动化测试共用同一处理函数。
- 测试数据：气体修改器测试机 `gas_modifier_test`、`mmce_gas_bracket_test.zs`（含机器事件添加“气体输入 × 2”修改器、几率 0 的气体输入）、`mmce_gas_bracket_unknown.zs`（未注册气体名）。

### 结果
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=zs-gas-bracket` | PASS（12 项）：`<gas:oxygen>.name` = oxygen、`(<gas:oxygen> * 3).amount` = 3；`<gas:mmce_no_such_gas>` 报 “Could not resolve <gas : mmce_no_such_gas>”；`addGasInput(<gas:oxygen> * 100)`、`addInputs(物品, 流体, <gas:chlorine> * 50)` + `addOutput(<gas:oxygen> * 100)`、`addGasPerTickInputs` / `addGasOutputs` 生成的需求正确；气体修改器：100 mB 配方实际消耗 200 mB（1000 → 800）；几率 0：配方运行、氧气不消耗（仍 800，能量 400 RF） |
| `SMOKE_SELFTEST=zs-gas` | PASS（原有字符串写法不受影响） |
| `scripts/client-autotest.sh b3` | PASS：打开流体仓 GUI 后传送到 8 格外，GUI 关闭 |
| `scripts/client-autotest.sh p2` | PASS：打开控制器 GUI 后收到性能报告（14 μs/t、搜索 462 μs、ASYNC），GUI 显示 “Avg: 14μs/t (Search: 0.46ms)” |
| `scripts/client-autotest.sh p4` | PASS：氯气用途页上，在输入格（氯气）按 U → 氯气的用途页；在输出格（氧气）按 R → 氧气的来源页（电解槽 2 条） |

### 发现并修复的问题（含测试环境）
| 问题 | 修复 |
|---|---|
| G-1 控制器 GUI 性能数据恒为 0（性能报告包已注册但从未发送） | 补上发送 |
| CoFHCore（热力膨胀的前置）在开发环境中物品实体移动时崩溃：它的访问转换器用 SRG 名，由自己的核心模组在运行时应用，在 MCP 名的开发环境中不生效 | addon.gradle 从 CoFHCore 的 jar 中取出 `CoFH_at.cfg`，交给 RFG 在反混淆阶段应用到开发用 Minecraft（不进发布 jar）；CoFHCore / 热力基础 / 热力膨胀只在 `-PmmceCoFH=true`（`WITH_COFH=1`）时加入运行环境。核对过 MMCE 自身代码没有使用这些被放宽访问的字段 |
| RFG 的 MCP 重映射步骤按自身输入哈希缓存，加入 AT 后没有重建 | 删除 `build/rfg/mcp_patched_minecraft-sources.jar*` 后重建（写进 addon.gradle 注释） |
| 冒烟测试存档在模组组合变化后，FML 停在 “/fml confirm” 等待输入 | `server-smoke-test.sh` 加 `-Dfml.queryResult=confirm`（测试专用存档） |
| 匠魂在首次进入时给手册，占用快捷栏空位，p2 中 /give 的构造工具进了背包 | 测试中把工具换到快捷栏 |

## AE2：ME 总线、ME 样板供应器与样板镜像（2026-10-19）

### 范围
- 对象：AE2 GTNH 版 rv3-beta-1089（`Applied-Energistics-2-Unofficial`），AE2FC 1.5.115-gtnh（流体存储与流体滴，软依赖）。
- 移植的方块（只在装有 AE2 时注册，方块实体名 `modularmachinery:<类名小写>`）：
  - ME 物品输入总线：16 个设定格（物品 + 数量）+ 16 个库存格，按设定从 ME 网络补货，多余的退回网络；可用 AE2 存储卡复制 / 粘贴设定。
  - ME 物品输出总线：36 格，产物自动存入 ME 网络。
  - ME 流体输入 / 输出总线：9 个储罐，基础容量 8000 mB；5 个容量卡格，容量 = 2000 × 4^(卡数 + 1) mB。输入总线有 9 个流体设定格，可复制 / 粘贴设定。
  - ME 样板供应器：36 个样板格，把样板作为合成配方提供给 ME 网络，AE2 合成 CPU 推送的原料进入供应器的缓存，机器从缓存取料。
    - 物品与流体都可作原料：CPU 推送的 `IAEFluidStack` 直接装进流体缓存；AE2FC 的流体滴（ItemFluidDrop / ItemFluidPacket）换成流体。
    - 5 种工作模式：默认、阻挡、合成锁定、增强阻挡、隔离（每个样板格有自己的缓存，供应器向机器提供 36 个互相独立的组件）。
    - 独立存储（物品 2 格 + 流体 1 格，不受 ME 网络推送影响）；“退回物品”把缓存内容送回网络。
  - ME 样板镜像：用存储卡绑定一个样板供应器后，向所在机器提供该供应器的缓存。
  - 空手潜行右键可分组的输入部件（含 ME 输入部件）打开组 ID 配置界面（与上游相同）。
  - 设定格从 NEI 拖放（上游是 JEI 拖放）：物品拖到物品设定格，流体容器或 NEI 的流体显示物品拖到流体设定格（NEI 的 `StackInfo.getFluid` 解析流体）。`PktMEGuiAction` 带物品 / 流体 NBT 载荷，服务端只改设定，不产生物品。
- 1.7.10 的差别：
  - 原版 S2F 数据包中的物品数量只有 1 字节。ME 界面里大数量的格子（设定数量、缓存列表）由界面自己画，数据经方块实体的描述包同步：界面打开期间，选择性更新机制向该玩家发送。
  - 界面操作（设定数量、拿着容器设定流体、切换工作模式、退回物品、独立储罐装 / 倒流体）走自定义数据包 `PktMEGuiAction`。
  - 不移植 ME 气体输入 / 输出总线：1.7.10 没有 Mekanism Energistics（MekEng）。
- 测试：测试机 `ae2_test`（testdata，3 条配方：4 圆石 → 4 石头、1000 mB 水 → 1000 mB 熔岩、2 金锭 + 1000 mB 熔岩 → 钻石）；服务端自测 `ae2` / `ae2-gui`；客户端场景 `ae2`。

### 结果
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=ae2 scripts/server-smoke-test.sh` | PASS（40 项，含等待步骤）：ME 物品元件存 64 圆石、16 金锭；AE2FC 流体元件存 16000 mB 水；配方运行后 ME 中圆石 + 石头 = 64、石头按 4 的倍数增加；水 + 熔岩 = 16000、熔岩按 1000 的倍数增加（没有丢失或复制）；容量卡 0 → 2 → 0 张时储罐容量 8000 → 128000 → 8000，非容量卡物品放不进卡格；带流体原料的样板经 AE2 合成 CPU 下单，网络中少了 2 金锭与 1000 mB 熔岩，机器产出钻石后供应器缓存为空；阻挡、合成锁定、隔离模式的行为；流体滴推送为 1000 mB 熔岩而不是物品；未绑定的镜像不提供组件，绑定后提供供应器缓存，绑定写入 NBT 后保留；物品 / 流体输入总线设定的复制粘贴；拆下物品输入总线只掉落 1 个，设定保存在物品 NBT 中 |
| `scripts/client-autotest.sh ae2` | PASS（61 步）：服务端自测 ae2-gui 搭好状态后，截取机器外观与 5 个 ME 界面；经界面数据包实际操作：物品设定格数量改为 32、拿着水桶点击流体设定格设为水、样板供应器切到阻挡模式、空桶从独立储罐装出熔岩（2000 → 1000 mB）；空手潜行右键打开组 ID 配置界面；NEI 拖放（经 NEI 的 `GuiInfo.guiHandlers`，与 NEI 放下拖动物品时相同）：7 根羽毛拖到物品设定格 5、NEI 的氢气流体显示物品拖到流体设定格 2，拖到界面空白处不被接收 |

截图（`docs/screenshots/ae2/`）：机器外观 `ae2-machine.png`；物品输入总线 `ae2-iteminputbus.png`；组 ID 配置 `ae2-groupinputconfig.png`；流体输入总线 `ae2-fluidinputbus.png`；样板供应器 `ae2-patternprovider.png`、`ae2-patternprovider-blocking.png`；流体输出总线 `ae2-fluidoutputbus.png`；物品输出总线 `ae2-itemoutputbus.png`。

### 发现并修复的问题
| 问题 | 修复 |
|---|---|
| 客户端场景等待“客户端收到 ME 部件内容”超时：ME 部件是选择性更新的方块实体，只在玩家右键 / 打开界面时同步 | 场景先只等方块实体出现，内容在打开界面后再核对（测试工具） |
| ME 流体输出总线界面中玩家背包与背景错开一行 | 背包 Y 改为 112，背包标题改为 ySize − 104 |
| 缓存列表中大数量文字互相重叠 | 数量用半尺寸字体绘制 |
| 设定格不能从 NEI 拖入（上游支持 JEI 拖放；全量复核与上游界面时发现） | 新增 NEI 拖放 |
| （测试工具）拖放测试最初用金锭：总线按设定从网络取到金锭后，钻石配方消耗了样板供应器独立存储中的熔岩，后面核对供应器状态的步骤失败 | 改用测试机配方中没有的羽毛与氢气 |

## 外部模组实测：流体管道、热力膨胀、BuildCraft、Extra Utilities、Railcraft、GregTech 5（2026-10-19）

### 改动
- GregTech 5 EU 直连：能量输入 / 输出仓以 `@Optional.Interface` 实现 GT5 的 `IEnergyConnected`（只在装有 GT5 时生效），与 GT 导线、机器直接按“电压 × 电流”收发 EU（1 EU = 4 RF，电压与电流按能量仓等级的 GT 设定）。
  - 超压时与上游一样爆炸（配置 `enable-GT-Explodes`，默认开）。
  - 输出仓在每 tick 的 RF 推送之前先向 GT 导线输出。GT 导线的节点图由发出能量的一方生成：导线尚无节点图时，输出仓按 GT 机器的做法生成。
- 自测框架：新增 `pipes`、`te-rf`、`bc`、`exu`、`railcraft`、`gt` 阶段（`DevInteropTest`）。其他模组的类一律经反射或 GameRegistry 访问，未装这些模组时本类照常加载。
- `server-smoke-test.sh`：新增 `WITH_BC`、`WITH_EXU`、`WITH_RAILCRAFT`、`WITH_GT`（GT 使用单独的存档 `gt-world`，因为 EndlessIDs 会改写存档格式）；对应的 Gradle 属性见 `dependencies.gradle`。
- testdata：`pipe_test`（1000 水 → 1000 熔岩）、`energy_test`（耗电烧石头 / 玻璃、把泥土“烧”成 RF）、`steam_test`（烧煤产蒸汽）、`gt_test`（LV 能量仓）。

### 结果
| 阶段 | 对接方式 | 结果 |
|---|---|---|
| `pipes` | Mekanism 基础机械管道、EnderIO 流体导管：储罐 → 管道 → 流体输入仓；流体输出仓 → 管道 → 储罐 | PASS（6 项）：两种管道各送出 2000 mB 熔岩，水从源储罐流出，熔岩以 1000 mB 配方单位到达 |
| `te-rf`（`WITH_COFH=1`） | 热力膨胀岩浆动力机 → 能量输入仓；能量输出仓 → 热力膨胀能量元件 | PASS（3 项）：机器以 100 RF/t 烧出石头；元件收到 ≥ 2000 RF |
| `bc`（`WITH_BC=1`） | BuildCraft 7.1.64：创造引擎 → 木质 / 金质能量管道 → 能量输入仓；BC 储罐 ↔ 木质 / 金质流体管道 ↔ 流体仓 | PASS（3 项）：100 RF/t 烧出石头；2000 mB 熔岩经管道送达储罐 |
| `exu`（`WITH_EXU=1`） | Extra Utilities 1.2.12：8 倍岩浆发电机贴着能量输入仓；ExU 桶 ↔ 流体传输节点 + 传输管道 ↔ 流体仓 | PASS（3 项）：100 RF/t 烧出石头；2000 mB 熔岩送达桶 |
| `railcraft`（`WITH_RAILCRAFT=1`） | Railcraft 9.17.34：steam_test 产出的蒸汽（Railcraft 的 steam 流体）经 Mekanism 管道进入商用蒸汽引擎，引擎 RF 进入另一台机器的能量输入仓 | PASS（3 项）：蒸汽到达引擎；引擎 RF 驱动机器以 20 RF/t 烧出 2 个玻璃 |
| `gt`（`WITH_GT=1`） | GT5-Unofficial 5.09.54.238：gt_test 的能量输出仓以 32 V × 1 A 经两段锡导线送到另一台机器的能量输入仓；另对一个 LV 输入仓注入 128 V | PASS（3 项）：第二台机器以 64 RF/t 烧出石头；LV 仓接受 32 V，128 V 时爆炸 |

命令示例：

```bash
WITH_GT=1 SMOKE_SELFTEST=gt scripts/server-smoke-test.sh
```

### 发现并修复的问题
| 问题 | 修复 |
|---|---|
| GT 导线不传 EU：GT 导线的节点图由发出能量的一方生成，输出仓没有生成 | 导线尚无节点图时，输出仓按 GT 机器的做法生成（`GTEnergyHelper`，经反射调用 GT 的节点图生成类，结果缓存） |
| 输出仓先检查对方的 `inputEnergyFrom` 再注入：GT 导线对它返回 false（导线在 `injectEnergyUnits` 中自行把能量送进导线网络），所以从不注入 | 与 GT 的 `IEnergyConnected.Util.emitEnergyToNetwork` 一样直接注入，由接收方决定是否接受 |
| （测试工具）空存档 1200 tick 后控制器不再更新：1.7.10 的 `WorldServer` 在没有玩家、也没有强制加载区块时停止更新实体与方块实体 | 自测期间每 tick 重置该计数（`resetUpdateEntityTick`）；测试机放在出生点区块范围内 |
| （测试工具）EnderIO 导管：放在空气上不连接；默认抽取模式受红石控制；连接外部储罐时默认是抽取 | 导管下方垫石头；抽取改为不受红石控制；送入目标的一面设为输出（与玩家用扳手设置的效果相同） |
| （测试工具）热力膨胀动力机用 setBlock 放置时 `setFacing` 无效；能量元件的接收速率在物品放置时才设定 | 调用 `blockPlaced()` 转向；元件补上面的设置与接收速率 |

## Modular Magic 1.7.10 子集（2026-10-19）

### 范围
上游 Modular Magic 依赖的大多是 1.10+ 才有的模组。1.7.10 上移植其中有对应模组的三种：

| 上游 | 1.7.10 版本 | 方块 | 需求类型（JSON） | ZenScript |
|---|---|---|---|---|
| 源质（神秘时代 6） | 神秘时代 4.2.3.5 | 源质输入 / 输出仓 | `modularmachinery:aspect`（`aspect`、`amount`） | `addAspectInput(名称, 数量)` / `addAspectOutput` |
| 魔力（植物魔法 1.12） | 植物魔法 GTNH 1.13.39 | 魔力输入 / 输出仓 | `modularmachinery:mana`（`amount`、`perTick`） | `addManaInput(数量, 每tick)` / `addManaOutput` |
| 生命精华（血魔法 2） | 血魔法 1.9.14（GTNH，modid `AWWayofTime`） | 生命精华输入 / 输出仓（放一个血之宝珠） | `modularmachinery:lifeessence`（`amount`、`perTick`） | `addLifeEssenceInput(数量, 每tick)` / `addLifeEssenceOutput` |

- 每种方块、需求类型、NEI 显示与 ZenScript 方法只在装有对应模组时注册（三者互相独立）。
- 源质仓与源质罐一样只装一种源质，容量 250。输入仓以吸力 128 经源质管道吸入；输出仓吸力 0，由管道抽走。上游继承神秘时代 6 的源质罐，这里按神秘时代 4 的 `IAspectContainer` / `IEssentiaTransport` 自行实现。
- 魔力仓容量 100000，是植物魔法的魔力池（`IManaPool`）：输入仓接收魔力发射器的魔力脉冲，输出仓注册到魔力网络，旁边的发射器从中抽取。
- 生命精华仓放一个绑定了主人的血之宝珠。缓存上限为宝珠容量的 1/10；输入仓从主人的灵魂网络抽取，输出仓每 10 tick 把缓存存入灵魂网络。
- 不移植：Nature's Aura（Aura）、星辉魔法（Starlight / Constellation）、Extra Utilities 2（Grid / Rainbow）、神秘时代 6 附属（Impetus）、血魔法 2 的恶魔意志（Will）——1.7.10 没有这些模组。

### 结果
| 测试 | 结果 |
|---|---|
| `WITH_MAGIC=1 SMOKE_SELFTEST=magic scripts/server-smoke-test.sh` | PASS（8 项），见下 |

自测 magic 的布置：测试机 magic_test 两侧依次是源质 / 魔力 / 生命精华的输入仓与输出仓。
- 源质：装 64 火的源质罐 → 管道 → 输入仓；输出仓 → 管道 → 空源质罐。
- 魔力：创造魔力池旁的魔力发射器对准输入仓；输出仓旁的发射器射向另一个魔力池。
- 生命精华：两个仓各放一个绑定到不同主人的魔术师血之宝珠。输入侧的网络预置 50000 LP，输出侧从 0 开始。
- 另有 `testdata/scripts_magic/mmce_magic_test.zs` 中用三种 ZenScript 方法定义的配方。

报告原文：
```
SELFTEST OK   magic: essentia from the jar through the tube into the input hatch, 4 stone made (8 ignis each)
SELFTEST OK   magic: 4 glass made with mana from the spreader's bursts (1000 each)
SELFTEST OK   magic: 4 bricks made with LP from the soul network (500 each)
SELFTEST OK   magic: ZenScript recipes (addManaInput / addAspectInput / addLifeEssenceInput)
SELFTEST OK   magic: aqua from the output hatch reaches the empty jar through the tube (4 x 8)
SELFTEST OK   magic: spreader pulls mana from the mana output hatch and fills the pool
SELFTEST OK   magic: LP output hatch pushes 4 x 1000 LP into its soul network
INFO stone=4 glass=4 brick=4 wheat=2 arrow=2 bonemeal=2
INFO source jar ignis=0, aspect input hatch ignis x24, target jar aqua=32
INFO LP network in=32600 (input cache 15000), network out=4000 (output cache 0)
SELFTEST OK   magic: LP consumed from the input network = 4 x 500 + 2 x 200 (network + cache = 47600)
SELFTEST result PASS
```
源质：64 − 4 × 8 − 2 × 4 = 24，与输入仓剩余相符。生命精华：输入侧网络 + 缓存 = 50000 − 2400，输出侧网络收到 4000。

客户端场景 `WITH_MAGIC=1 scripts/client-autotest.sh magic`：PASS（37 步）。
- 集成服务器先跑上面的自测 magic（PASS），再截取机器南北两侧的外观（6 个仓的着色底层与覆盖层、源质罐与管道、魔力发射器与魔力池）。
- 右键源质 / 魔力输入仓，聊天栏中分别出现 “24 / 250” 与 “… / 100000”。
- 打开生命精华仓界面，客户端同步到的缓存为 15000 / 15000。
- NEI：源质输入（圆石 → 石头）、魔力输入（沙子 → 玻璃）、生命精华输入（黏土 → 砖）、源质输出（泥土 → 水）与 ZenScript 源质配方（羽毛 → 箭）各 1 条，均在 magic_test 配方页中显示。
- 在 Angelica + BSL 光影下复跑同一场景：PASS（37 步）。

截图（`docs/screenshots/magic/`）：`magic-machine.png`、`magic-devices.png`、`magic-hatch-messages.png`、`magic-lifeessence-gui.png`、`magic-recipe-*.png`、`magic-usage-*.png`；光影下的机器 `docs/screenshots/angelica/magic-angelica-shaders-bsl-machine.jpg`。

### 发现并修复的问题
| 编号 | 问题 | 修复 |
|---|---|---|
| U-5 | 上游魔力、源质、生命精华需求的并行份数计算返回值不统一：不足时返回份数，足量时返回需求总量；需求量被修改器降为 0 时返回 0 | 统一返回份数；需求量为 0 时不限制并行 |
| U-6 | 上游生命精华需求的 `finishCrafting` 判断的是 INPUT 而不是 OUTPUT：输出配方结束时不产出 LP，输入配方结束时反而把 LP 加回缓存 | 改为 OUTPUT（自测中输入侧网络 + 缓存恰好少 2400、输出侧收到 4000） |
| MG-1 | 生命精华仓界面中的缓存量（本移植新增的显示，上游界面只有宝珠格）在客户端恒为 0：缓存只在服务端，界面打开期间没有同步 | 生命精华仓按选择性更新方块实体处理（右键与界面打开期间向该玩家同步）；客户端场景核对为 15000 |
| （测试工具） | 植物魔法 `ITileBound#getBinding` 在 TileSpreader 中是仅客户端方法，专用服务器上调用抛 NoSuchMethodError | 只记录 `bindTo` 的结果 |
| （测试工具） | 神秘时代 4 的源质罐只在顶面与管道相连（`isConnectable` 只认 UP），管道放在罐侧面时源质不流动 | 管道从罐顶接到源质仓顶面 |
| （测试工具） | 神秘时代 4 的 `TileJarFillable#containerContains` 恒返回 0，按它判断目标罐始终为空 | 改读 `getAspects()` |

## ZenScript 建机（MachineBuilder，2026-10-19）

此前记为“不可用”：1.7.10 的 MineTweaker3 在服务器启动时才运行脚本，那时方块已经注册完，脚本创建的机器没有自己的控制器方块。

实测这类机器可以用通用控制器（`modularmachinery:blockcontroller`）加该机器的蓝图使用：
- 测试脚本 `testdata/scripts/mmce_machine_test.zs` 用 `MachineBuilder.registerMachine` / `getBuilder` / `getBlockArrayBuilder().addBlock(...)` 创建 zs_machine（物品输入总线、输出总线、外壳），再用 RecipeBuilder 加一条配方（铁矿 → 2 铁锭）。
- 自测 `zs-machine`：

| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=zs-machine scripts/server-smoke-test.sh` | PASS（4 项）：zs_machine 在机器注册表中；没有专用控制器方块；脚本配方已注册；通用控制器放入 zs_machine 的蓝图后结构形成，2 个铁矿产出 4 个铁锭 |

## Angelica 补充：Java 17 与第二个光影包（2026-10-19）

### 范围
- Java 17：用 gtnhconvention 自带的 `runClient17` 任务（Java 17.0.14 JetBrains、lwjgl3ify 3.0.33 / LWJGL 3.4.2、Hodgepodge），`scripts/client-autotest.sh` 新增 `CLIENT_JAVA=17|21|25`。
- 第二个光影包：BSL v10.1.8。来自 Modrinth，SHA-512 已与 Modrinth 公布值核对，只放在 `run/client/shaderpacks/`。
- 测试工具：自动化报告新增 Java / LWJGL / GL 版本行；截图名在 Java 9+ 下自动带 `-java<主版本>`，`SHOT_TAG=<标记>` 再加标记。

### 结果
| 组合 | p2（79 步） | p4b（86 步） |
|---|---|---|
| Java 17 + Angelica（不开光影） | PASS | PASS |
| Java 17 + Angelica + Complementary Reimagined r5.9.3 | PASS | — |
| Java 17 + Angelica + BSL v10.1.8 | — | PASS |
| Java 8 + Angelica + BSL v10.1.8 | PASS | PASS |

另外 magic 场景在 Java 8 + Angelica + BSL 下 PASS（见上一节）。

报告原文摘录（Java 17）：
```
INFO renderer angelica 2.2.35
INFO java 17.0.14 (JetBrains s.r.o.), lwjgl 3.4.2+13, GL 4.6.0 NVIDIA 617.42 / NVIDIA GeForce RTX 5090/PCIe/SSE2
INFO machine ISBRH threads [Chunk Render Task Executor #0, ..., Chunk Render Task Executor #9]
result PASS
```

- 各次运行的日志中没有 GL 错误。
- Java 17 的 F3 界面显示 “Angelica 2.2.35 [Celeritas Renderer] [OpenGL (LWJGL3)]”，MMCE 的 meta 行正常（`docs/screenshots/angelica/p2-angelica-java17-f3-meta.png`）。

截图（`docs/screenshots/angelica/`）：
- `p2-angelica-java17-fuel_generator-formed.png`、`p2-angelica-java17-f3-meta.png`、`p4b-angelica-java17-projection-assembly_line-placed.png`；
- BSL：`p2-angelica-shaders-bsl-fuel_generator-formed.jpg`、`p2-angelica-shaders-bsl-construct-selection.jpg`、`p4b-angelica-shaders-bsl-projection-assembly_line-placed.jpg`；
- Java 17 + 光影：`p2-angelica-shaders-java17-fuel_generator-formed.jpg`（Complementary）、`p4b-angelica-shaders-java17-bsl-projection-fuel_generator-east-placed.jpg`（BSL）。

### 发现的问题（不修改，记入限制）
`runClient17` 自带 Hodgepodge。它把服务端区块表换成只允许服务器线程读写的实现（`ServerThreadLongHashMap`），其他线程的读取改由区块表的快照提供，并对每个线程记录一次警告与调用栈：

```
[MMCE-TaskExecutor-4/WARN] [ServerThreadLongHashMap]: Off-thread read from MMCE-TaskExecutor-4 - serving from snapshot
	at ...ChunkProviderServer.provideChunk / World.getBlock
	at ...TileMachineController.checkRotation / TileMultiblockMachineController.doStructureCheck
```

MMCE 的控制器与上游一样在自己的工作线程中做结构检查，会读取区块。每次运行出现 7–8 条（每个工作线程一条），机器照常形成与运行，p2 / p4b 全部通过。这是上游的设计，本移植不改动，在 DELIVERY 第 8 节说明。
## 全量回归（2026-10-19，master 59fab33 起）

覆盖本轮全部改动（AE2、外部模组对接、GT5 EU、Modular Magic、ZenScript 建机、NEI 拖放、生命精华仓同步、客户端测试工具）。脚本 `_tools/full-regression.sh`（工程外）依次运行下列各项，输出与报告另存到 `build/regression/`。

| 测试 | 结果 |
|---|---|
| `./gradlew build` | 退出码 0，单元测试 29/29 |
| `SMOKE_COMMANDS='mm-syntax' scripts/server-smoke-test.sh` | PASS |
| `SMOKE_SELFTEST=<阶段> scripts/server-smoke-test.sh` | persist-a 3、persist-b 8、energy 7、io 4、gas 11、zs 6、zs-gas 19、zs-gas-bracket 12、logic 36、zs-machine 4、pipes 6 项，全部 PASS；ae2 首次 FAIL，修复后 PASS（见下） |
| 同上，加 `WITH_*` | adapters 16（`WITH_COFH=1`）、te-rf 3（`WITH_COFH=1`）、bc 3、exu 3、railcraft 3、gt 3、magic 8 项，全部 PASS |
| `OBF_IC2=1 OBF_SELFTEST=zs-obf scripts/obf-server-test.sh` | PASS |
| `OBF_COMMANDS='mm-syntax' scripts/obf-server-test.sh` | PASS。发布 jar 只配必需依赖：没有 NoClassDefFoundError / VerifyError（能量仓上 GT5 的 `@Optional.Interface` 被正确剥离）；用到 ME / 魔法方块的测试机报 “Couldn't find block with registryName …” 并跳过；`modularmachinery:aspect` / `mana` / `lifeessence` 需求报 “is not a valid RequirementType” 并跳过对应配方（与未装 Mekanism 时的气体需求相同） |
| 客户端场景（原版） | p1 19、p2 79、p3 54、p4 48、p4b 86、projector 48、b3 18、ae2 61、magic 37 步，全部 PASS |
| 发布 jar 客户端（`runObfClient` + `obf`，只有必需依赖） | PASS（25 步） |

各阶段的项数比之前的记录多，是因为自测框架现在把“等到条件成立”的步骤也记为一项（例如 logic 原来记 16 项，现在 36 项，内容相同）。

### 发现并修复的问题（测试工具）
| 问题 | 修复 |
|---|---|
| 自测 ae2 FAIL 23 项，第一项就是 “all 5 ME parts online: timed out”。服务端自测每次复用同一个存档，`groundAbove` 取该列最高的方块，新机器叠在上次留下的机器与 AE2 网络上；新旧网络相邻后连成一个，无控制器网络超过 8 个频道时全部离线。之前单独运行时只叠了一两层，所以没有暴露 | 搭建前清掉测试范围内地面以上的 MMCE / AE2 / AE2FC 方块（先移除方块实体，不掉落物品）。在同一存档上连续运行两次：第一次清掉旧的 26 个方块，第二次清掉 13 个，两次都 PASS（40 项，含等待步骤）。客户端场景 ae2 复跑 PASS（61 步） |

## 用户反馈修复：合金炉凭空产出、能量仓单位与 Shift、NEI 几率、EnderIO 物品导管（2026-10-20）

### 1. 合金炉（Alloy Smelter）不放原料也一直产出金锭，原料不被消耗
- 原因：熔炉配方适配器（与上游逻辑相同）在输入数量为 0 时只跳过输入需求、保留产出。1.7.10 中模组用没有物品形式的方块调用 `GameRegistry.addSmelting(Block, ...)` 时，`FurnaceRecipes#func_151393_a` 以 `Item.getItemFromBlock(block) = null` 登记，配方表里就有物品为 null 的输入，适配器据此生成一条没有任何输入的配方。配方搜索总是先选中它，于是机器凭空产出，放进去的原料也不再被消耗。
- 开发环境本身没有这样的条目（不装 / 装热力膨胀时熔炉配方表分别为 97 / 120 条，空输入 0 条），因此新增的自测 alloy 先用同一个调用（`func_151396_a(null, 金锭)`）注册一条，再像服务器启动时一样重建适配器配方。
- 修复：
  - 熔炉适配器：输入或产出没有物品的条目整条跳过，并在日志中列出（`Furnace adapter for modularmachinery:alloy_furnace: skipped 1 smelting entries ... [empty -> 1xminecraft.gold_ingot@0]`），方便在整合包里查是哪个模组登记的；数量字段为 0 的输入按 1 计（熔炉每次消耗 1 个）。
  - 同样的写法在 IC2 适配器（候选输入全部无效）与匠魂合金适配器（原料流体全部无效）中也会生成无输入配方，一并改为整条跳过。

| 测试 | 修复前（临时换回原适配器） | 修复后 |
|---|---|---|
| `SMOKE_SELFTEST=alloy scripts/server-smoke-test.sh` | FAIL 9 项：生成配方 `smelting_1_0xempty@0_1xminecraft.gold_ingot@0`；输入总线为空、供能 400 tick 后输出总线有 3 个金锭；放入 3 个铁矿后铁矿不被消耗、产出累计 30 个金锭；放 1 个金矿（配方要 3 个）也产出——与用户描述一致 | PASS（15 项）：空输入总线供能 400 tick 不产出；3 个铁矿 → 3 个铁锭、铁矿用完后再供能 400 tick 不再产出；1 个金矿 + 4 个泥土不产出；补到 3 个金矿 → 恰好 3 个金锭，泥土原样留下 |
| 同上，加 `WITH_COFH=1` | — | PASS |
| `SMOKE_SELFTEST=adapters WITH_COFH=1` | — | PASS（16 项），各适配器转换数与来源数相同（打粉 80/80、压缩 48/48、提取 12/12、熔化 780/780、合金 11/11、嫁接 20/20），新增的跳过条件没有误伤 |

### 2. 能量仓显示单位，按 Shift 显示完整数值
- 原因：中文语言文件的储能提示 `tooltip.energyhatch.charge=当前储能：%s / %s` 少了单位占位符（上游同样如此），中文下不显示单位；数值始终缩写（如 2.097M），没有查看完整数值的方式。
- 修复：`EnergyDisplayUtil` 新增统一的格式化：显示“当前 / 上限 单位”（单位随配置 `Display_Energy_Type`）；数值不小于 1000 时缩写为 K / M / G 并在下一行提示“按住 Shift 显示完整数值”；按住 Shift 时显示完整数值（千分位）。能量仓界面的储能条提示与 Waila 都使用它，覆盖全部能量输入 / 输出仓。
- 客户端场景 p2：投料运行后打开燃料发电机的能量输出仓，客户端同步到储能后取两种提示文字核对（自动化不注入真实按键，按 Shift 的效果通过同一个函数的参数验证），并把提示画到截图上。

### 3. NEI 配方页中副产物显示几率
- 上游（JEI）与此前的移植只在鼠标悬停时显示“有 x% 概率产出”。现在几率小于 100% 的格子（物品、流体、气体，产出或消耗）在左上角用黄色小字标注几率（右下角是数量），悬停提示照旧。
- `ComponentRequirement.ChancedRequirement` 增加 `getChance()`（物品 / 流体 / 气体 / 配料组需求实现），配方页据此取几率。
- 客户端场景 p4：对小麦种子按 R 打开离心机的草配方，核对标注为 70%、5%、10%、10%、40%（与 JSON 中的 0.7 / 0.05 / 0.1 / 0.1 / 0.4 一致），种子格的悬停提示含“有 70% 概率产出”。

### 4. EnderIO 物品导管能否自动输入 / 输出物品总线
- 新增自测 eio-items：合金炉两侧各放一个箱子，箱子（6 个铁矿）→ EnderIO 物品导管 → 物品输入总线；物品输出总线 → EnderIO 物品导管 → 箱子。导管靠箱子 / 输出总线的一端设为抽取、靠输入总线 / 目标箱子的一端设为送入，抽取不受红石控制（与玩家用扳手和导管界面设置的效果相同）。
- 结果：PASS——6 个铁矿全部经导管进入输入总线并被消耗，6 个铁锭全部经导管从输出总线送进箱子，箱子与两个总线最后都为空。可以自动化输入输出。

### 客户端实测
| 场景 | 结果 |
|---|---|
| `scripts/client-autotest.sh p2` | PASS（93 步）。能量输出仓：服务端 7020 RF、客户端 7000 RF（界面打开期间同步，差一个 tick 的产出）；提示 `7.24K / 2.097M RF` + “Hold Shift for exact values”，按 Shift 为 `7,240 / 2,097,152 RF`；Waila 显示 `9.14K / 2.097M RF` 与同一行 Shift 提示 |
| `scripts/client-autotest.sh p4` | PASS（51 步）。草配方（第 0 条）几率标注 70% / 5% / 10% / 10% / 40% / 30% / 30% / 1%，必定产出的泥土不标注；种子格悬停提示 “Production Chance: 70%” |
| `scripts/client-autotest.sh p3` | PASS（54 步） |

截图：`docs/screenshots/p2/p2-energy-tooltip.png`、`p2-energy-tooltip-shift.png`、`p2-waila-energy-hatch.png`；`docs/screenshots/p4/p4-recipe-centrifuge-chance.png`。储能条提示的两张截图由开发期工具在界面上画出同一段文字（自动化不移动真实鼠标、不按真实按键）。

### 回归
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=<阶段>` | pipes 6、zs 6、io 4、energy 7、logic 36、eio-items 3 项，全部 PASS |
| `./gradlew build` | 退出码 0，单元测试 29/29 |
| 发布 jar：`OBF_COMMANDS='mm-syntax' scripts/obf-server-test.sh`、`runObfClient` + `obf` | PASS / PASS（25 步）；发布 jar 中 `GuiScreen.isShiftKeyDown` 已重混淆为 `func_146272_n` |

### 发现并修复的问题（测试工具）
| 问题 | 修复 |
|---|---|
| alloy 的“空闲 400 tick”步骤按条件被调用的次数计时，而 `waitUntil` 每 6 tick 才检查一次，步骤总是超时 | 改按世界时间计时 |
| p2 打开发电机能量仓时玩家在东边 8 格的装配机旁，界面打开后立即因超过 6 格被关闭（G-2），客户端一直没有同步到储能 | 先回到发电机旁，结束后回到原位置与视角 |
| p4 的期望几率只写了草配方的前 5 个产出（实际 8 个，还有两种蘑菇 30% 与地狱疣 1%） | 按 JSON 补全 |

## gugu-utils 子集：环境传感器与范围建造选择工具（2026-10-21）

用户要求：把 [GuGu Utils](https://github.com/ParaParty/gugu-utils)（1.12.2 的 MMCE 附属模组，0.8.4，MIT）中的 `gugu-utils:environmenthatch` 与 `gugu-utils:constructionranged` 移植到本移植版，功能与原模组一致（参考 mcmod.cn 条目 406340 / 406342）；注意机器成型时的变色问题；处理“未安装植物魔法时无法使用该工具”。

### 范围
- 原模组源码（commit a0724e4，tag 0.8.4）逐个对照移植：方块与方块实体、组件类型、需求类型 `gugu-utils:environment` 与六种条件（天气、生物群系 / 生物群系类型、维度、月相、时间、海拔）、NEI 显示（原为 JEI）、ZenScript 方法（原为 CraftTweaker 的 RecipePrimer 扩展）、范围建造选择工具及其描边、语言文件、贴图（直接使用原模组的贴图）。
- 作为同一 jar 中的第二个模组容器 `gugu-utils`（依赖 `modularmachinery`）注册：1.7.10 的 FML 总以当前活动模组的 modid 作为注册名前缀，这样 ID 与原模组相同。
- 测试数据：`testdata/modularmachinery/machinery/env_test.json`（控制器两侧物品输入 / 输出总线，最外侧 x = ±2 各一个环境传感器，机器颜色 C83C3C）、`env_nosensor.json`（没有传感器）、`recipes/env_*.json`（11 条）、`scripts/mmce_env_test.zs`（4 条）。

### 原模组的两个问题（移植时处理）
| 问题 | 处理 |
|---|---|
| 成型时变色：原模组的方块实体继承自己的 `CommonMMTile`，靠 mixin 注入旧版 Modular Machinery 的 `tryColorize` 才在成型时变色；MMCE 已不走那段代码，所以原模组的仓在 MMCE 中成型后保持默认颜色。本移植版此前没有这个问题，是因为 MMCE 自己的组件都继承 `TileColorableMachineComponent` | 环境传感器的方块实体继承 `TileColorableMachineComponent`，由 MMCE 成型时统一上色（`distributeCasingColor`），颜色随方块实体存档与同步；方块用 MMCE 组件的渲染（着色底层 + 原模组覆盖层） |
| “未安装植物魔法时无法使用该工具”：查原模组源码，工具本身不依赖植物魔法（没有任何相关判断），真正的条件是创造模式 + 能使用指令（单人开启作弊 / OP），不满足时右键没有任何反应，看起来像“用不了” | 不依赖植物魔法（开发环境没有植物魔法，下面的客户端实测即在此环境中进行）；条件不满足时在聊天栏说明原因；物品提示写明条件与用法；另修正原模组起点在 y = 0 时被当作“未设定”的问题（原判断 `y > 0`） |

### 服务端自测 `SMOKE_SELFTEST=environment scripts/server-smoke-test.sh`
每一步只放一种原料，设置时间 / 天气 / 传感器所在列的生物群系后核对是否产出；不能运行时直接核对该配方自己的错误（`createContext` + `onCheck`，与控制器搜索配方相同）。

| 内容 | 结果 |
|---|---|
| 注册名 | `gugu-utils:environmenthatch`、`gugu-utils:constructionranged`（原模组 ID） |
| 成型变色 | 两个传感器在机器形成后均为 C83C3C |
| 配方加载 | 15 条带环境需求（11 JSON + 4 ZenScript），交界配方有 2 条环境需求 |
| 维度 `[0]` / `[-1]` | 主世界产出 / 不产出，错误 `craftcheck.failure.gugu-utils:environment.dimensions` |
| 天气 raining | 晴天不产出（`…weather`）；下雨后产出 |
| 时间 1000–2000 | 500 不产出（`…time`），1500 产出 |
| 时间 23000–1000（跨午夜） | 12000 不产出，23500 产出 |
| 月相 `[4]` | 满月之夜、新月当天白天均不产出（`…moonphase`），新月之夜产出 |
| 海拔 0–255 / 250–255 | 地面产出 / 不产出（`…altitude`） |
| 生物群系交界（两条需求：Desert、ice plains） | 一个传感器在沙漠、另一个在冰原时产出；两个都在沙漠时不产出（`…biomes`） |
| 生物群系类型 desert | 传感器在沙漠时产出 |
| 每 tick 检查（200 tick 的晴天配方） | 运行到第 26 tick 时下雨：300 tick 后仍无产物、进度停在 26、控制器显示天气错误；放晴后完成 |
| ZenScript | `setDimension([0])` 产出；`setWeather("thundering")` 晴天不产出、雷暴时产出；`setBiome(["Desert", "minecraft:ice_flats", "12"])` 传感器在沙漠时产出；`setTime(13000, 23000).setAltitude(1, 250).setMoonPhase([0..7])` 注册 |
| 生物群系名称 | `minecraft:ice_flats` → Ice Plains、`minecraft:beaches` → Beach、`minecraft:mutated_plains` → Sunflower Plains、`Ice Plains`、`minecraft:ice_plains`、`extreme_hills`、`12` 均正确；未知名称为 null |
| 没有传感器的机器 | 配方错误 `component.missing.gugu-utils:environment.input` |

最终结果：`SELFTEST result PASS`（59 项）。

### 自测发现并修复的问题
| 问题 | 修复 |
|---|---|
| GU-2：生物群系类型 `desert` 永远不满足。Forge 1.7.10 的 `BiomeManager` 中 DESERT 列表默认是空的（沙漠、热带草原、平原由世界生成 `GenLayerBiome` 自行加入）；1.12.2 的 `BiomeManager` 默认就含这三个 | 与 1.12.2 一致：DESERT 类型补上沙漠、热带草原、平原，再加其他模组登记的生物群系（WARM / COOL / ICY 两版默认列表相同） |
| GU-3：脚本 `setBiome(["Desert", "12"])` 报 “2 methods available but none matches the parameters (any[])”，该文件后面的内容不再执行：同时提供 `setBiome(IBiome[])` 与 `setBiome(string[])` 时 ZenScript 无法为数组字面量选择重载 | 只保留 `setBiome(string[])`（1.7.10 的 MineTweaker3 没有 `<biome:...>` 写法，脚本中本来就写不出 IBiome） |
| GU-4：原模组 JSON 中的生物群系写 1.12.2 注册名（如 `minecraft:ice_flats`），1.7.10 的生物群系没有注册名 | 增加 1.12.2 原版注册名 → ID 对照（原版生物群系 ID 两版相同），另可写 1.7.10 名称或数字 ID |
| 自测期望写错：不能运行时控制器显示的是“满足条件比例最高”的配方的第一个错误，比例相同时取先检查到的一条，不一定是被测配方（MMCE 的行为）；控制器连续搜索失败后最多隔 100 tick 才重新搜索，状态会滞后 | 改为直接核对被测配方自己的错误 |

### 客户端场景 `scripts/client-autotest.sh gugu`
集成服务器上先跑同一个自测（`/mmce-test selftest environment`，PASS），再在客户端核对：

| 内容 | 结果 |
|---|---|
| 环境 | 未安装植物魔法（`Botania loaded=false`） |
| 成型变色（客户端） | 两个传感器同步到 C83C3C，方块着色 `colorMultiplier` = c83c3c |
| 成型前后对比 | 拆一块外壳（解除成型）后把西侧传感器换成新放的：成型前为默认颜色 ffffff；补回外壳重新成型后变为 C83C3C（截图 before / after） |
| NEI 环境图标与提示 | 交界配方 2 个生物群系图标（Desert / Ice Plains）；脚本配方时间 + 海拔 + 月相 3 个图标（“Work from 19:00 to 5:00”、“Y >= 1 and Y <= 250”、8 个月相）；雷暴、下雨、维度（Overworld (0)）、生物群系类型（DESERT：Desert / Savanna / Plains）各 1 个图标；悬停提示画在截图上 |
| 范围建造选择工具 | 物品提示含使用条件与用法；创造模式右键第一个角：工具记下起点、聊天栏 “Start point: x, y, z”、起点彩色描边；右键第二个角：起点清除，选区同步为框内全部 6 个非空气方块（5 个机器方块 + 下方外壳），聊天栏 “Selected 6 blocks from (…) to (…)”，选区外框描边 |
| 导出 | 建造选择工具潜行右键控制器写出 `machine-Developer-<时间>.json`：严格解析通过，6 个部件，每个部件的 nbt 都能用机器 JSON 的解析器读回，含 `gugu-utils:environmenthatch`（测试结束删除该文件） |
| 生存模式 | 右键提示 “The Ranged Construction Selection Tool only works in creative mode with permission to use commands (cheats on / OP).”，不记录起点 |
| NEI 搜索 `@GuGu` | 列出 2 个物品 |

结果：PASS（86 步）。截图：`docs/screenshots/gugu/`。

### 客户端发现并修复的问题
| 问题 | 修复 |
|---|---|
| NBT-1（上游已有）：导出结构 JSON 不合法——NBT 转 JSON 不处理字节数组 / int 数组，写成 `"inSlots":,`；选区含控制器 / 总线时必然出现，范围建造选择工具框选整台机器正是这种情况 | 跳过数组（机器 JSON 的 NBT 写法表达不了数组，读回后也匹配不上），见 DELIVERY 7.1；单元测试 `arraysAreLeftOutSoExportedTileNbtIsValidJson` |
| 测试工具：站在离方块 6.5 格处右键，服务端不处理（1.7.10 只处理 6 格以内的方块右键），工具的所有步骤超时 | 先走到 3.5 格处 |

### 发布 jar
| 测试 | 结果 |
|---|---|
| `./gradlew build`（全量编译） | 退出码 0，单元测试 30/30；jar 中含 `com/warmthdawn/mod/gugu_utils/`（36 个类文件）、`assets/gugu-utils/`、`LICENSE-gugu-utils.txt`，`mcmod.info` 有 modularmachinery 与 gugu-utils 两个条目 |
| `OBF_IC2=1 OBF_SELFTEST=environment scripts/obf-server-test.sh`（只有必需依赖 + IC2 的重混淆专用服务器） | PASS（59 项，与开发环境相同） |
| `_tools/obf-client.sh`（obf 场景新增：发放两个 gugu-utils 物品并核对进入快捷栏） | PASS（28 步）；截图 `docs/screenshots/gugu/gugu-obf-hotbar.png` |

### 回归（`_tools/gugu-regression.sh`，结果在 build/regression-gugu/summary.txt）
| 测试 | 结果 |
|---|---|
| `SMOKE_SELFTEST=<阶段>` | logic 36、zs 6、io 4、energy 7、alloy 15、eio-items 3、environment 59 项，全部 PASS |
| `SMOKE_COMMANDS='mm-syntax'` | PASS |
| 客户端 p4 / p2 / p3 | PASS（51 / 93 / 54 步）——NEI 配方页（新增环境格的分支）、渲染与 GUI、运行逻辑无回归 |
| 发布 jar：`OBF_COMMANDS='mm-syntax' scripts/obf-server-test.sh`、obf 客户端 | PASS / PASS（28 步） |
