# MC百科投稿填写内容

投稿地址：https://www.mcmod.cn/class/add/

按下面各项顺序照抄即可。每节标题对应表单上的字段名。

---

## 1. 基本信息

| 字段 | 填写内容 |
|---|---|
| **中文名称** | 模块化机械：社区版（1.7.10 移植） |
| **英文名称** | Modular Machinery: Community Edition (1.7.10 Port) |
| **缩写名称** | MMCE-1710 |
| **别名** | MMCE 1.7.10；模块化机械 1.7.10；Modular Machinery 1.7.10 移植版；MMCE 非官方移植 |
| **MODID** | `modularmachinery` |

> 若表单的「缩写」只接受字母，填 `MMCE1710`。
> 若审核建议不要与主条目重名，可把中文名改为「模块化机械：社区版 1.7.10」。

---

## 2. 模组元素（分类）

按优先级勾选：

1. **魔改**（主分类）
2. 能源
3. 存储
4. 指令
5. 国创

> 与主条目 MMCE 保持一致。若只能选一个，选 **魔改**。

---

## 3. 支持信息

| 字段 | 填写内容 |
|---|---|
| **支持平台** | JAVA版（JAVA Edition） |
| **运作方式 / API** | Forge |
| **支持的 MC 版本** | 1.7.10 |
| **运行环境** | 客户端需装，服务端需装 |
| **开源状态** | 开源 |
| **开源协议** | GPL-3.0 |

---

## 4. 模组关系

### 4.1 父 / 母模组

| 关系 | 目标条目 |
|---|---|
| 父模组（移植自） | [模块化机械：社区版 (Modular Machinery: Community Edition)](https://www.mcmod.cn/class/8902.html) |

### 4.2 前置模组（必需）

| 模组 | 说明 |
|---|---|
| [GTNHLib](https://www.mcmod.cn/class/9529.html) | ≥ 0.11.54，运行必需 |
| CraftTweaker / MineTweaker3（modid `MineTweaker3`） | ≥ 3.3.1，ZenScript 脚本必需 |

> 注：GTNHLib 的百科链接请用站内搜索确认条目号，我不确定 `9529` 是否正确。

### 4.3 联动模组（软依赖，未安装时功能自动关闭）

原版 / 官方：

| 模组 | 联动内容 |
|---|---|
| [NEI] 方块概念 / NotEnoughItems | 配方页、结构预览、R/U 查询、催化剂 |
| [Waila] | 控制器状态、能量仓、流体仓、并行控制器信息 |
| [IC2] 工业时代2 | 配方适配器（打粉机/压缩机/提取机）、EU 能量 |
| [Mekanism] 通用机械 | 气体需求、ZenScript 气体方法、流体仓气体功能 |
| [AE2] 应用能源2 | ME 物品/流体总线、样板供应器 |
| [GT5] 格雷科技5 | 能量仓直接收发 EU（含超压爆炸） |
| [TC4] 神秘时代4 | 源质输入/输出仓 |
| [Botania] 植物魔法 | 魔力输入/输出仓 |
| 血魔法（modid `AWWayofTime`） | 生命精华输入/输出仓 |
| 匠魂 TinkersConstruct | 配方适配器（冶炼炉熔化/合金） |
| 热力膨胀 Thermal Expansion | 配方适配器（灵魂嫁接器） |
| [EnderIO] | 能量导管互通 |
| Angelica | 渲染兼容（光影 / 线程化区块渲染） |

> 各模组的具体条目号请在站内搜索确认，我不逐个猜测编号。

---

## 5. 作者

| 角色 | 作者 |
|---|---|
| 原作者 | HellFirePvP |
| 原作者（美术） | wiiv |
| 社区版主要作者 | Hikari_Nova（KasumiNova） |
| 社区版贡献者 | youyihj、ikexing、sddsd2332 |
| **1.7.10 移植** | **yby02/2zd、kupa** |

---

## 6. 相关链接

| 类型 | 链接 |
|---|---|
| GitHub | https://github.com/yby02/mmce-1.7.10 |
| 下载（Releases） | https://github.com/yby02/mmce-1.7.10/releases |
| 最新版本直达 | https://github.com/yby02/mmce-1.7.10/releases/tag/v2.3.4-mc1.7.10 |
| 上游项目 | https://github.com/KasumiNova/ModularMachinery-Community-Edition |
| 原版（模块化机械） | https://www.mcmod.cn/class/1288.html |
| 父条目（MMCE） | https://www.mcmod.cn/class/8902.html |

---

## 7. 模组封面 / Logo

使用 jar 内自带的 `logo.png`（原始文件路径）：

```
src/main/resources/logo.png
```

如需要我导出成单独文件，说一声即可。

---

## 8. 模组简介（正文）

> 下面整段可直接粘进正文编辑器。已按百科习惯分段，不含二级标题以外的深层嵌套。

```text
本模组是把《模块化机械：社区版（Modular Machinery: Community Edition）》移植到 Minecraft 1.7.10 Forge 的非官方版本。

原作者为 HellFirePvP 与 wiiv，社区版由 Hikari_Nova 等人维护，本 1.7.10 移植由 yby02/2zd 与 kupa 完成，遵循与上游相同的 GPL-3.0 协议。

【这是什么】

模块化机械是一套面向整合包作者与魔改作者的「多方块机器搭建框架」。它本身几乎不提供成品机器，而是让你用 JSON 或 ZenScript 定义：

· 机器的多方块结构（哪些坐标放什么方块、允许哪些替代方块）；
· 机器的配方（物品、流体、气体、能量、每 tick 消耗、产出概率、催化剂）；
· 机器的行为（配方事件、结构事件、控制器界面自定义信息）。

因此它常被用作整合包的核心科技框架：你可以只用一个模组，做出整套风格统一、逻辑自洽的机器体系。

【相对 1.12.2 社区版的移植范围】

已移植并实测：

· JSON 定义的机器、配方、变量与配方适配器；
· 多方块结构检测、四向旋转、形成 / 拆解；
· NEI 配方页、结构预览页、R/U 查询、催化剂显示；
· 结构预览的动态尺寸调整、点击方块查看该坐标可用方块、升级方块效果说明；
· Waila 联动（控制器状态、能量仓、流体仓、并行控制器）；
· 配方适配器：熔炉、IC2 打粉机 / 压缩机 / 提取机、匠魂冶炼炉熔化 / 合金、热力膨胀灵魂嫁接器；
· 流体与气体需求（含每 tick 流体 / 气体）；
· RF 与 EU 能量体系（能量仓，1 EU = 4 RF），GT5 能量仓可直接收发 EU；
· AE2 的 ME 物品 / 流体输入输出总线、ME 样板供应器；
· 并行配方处理、工厂模式、机器升级系统、智能数据接口；
· ZenScript 事件系统：5 个机器事件、5 个配方事件、4 个工厂配方事件，共 14 个可订阅事件；
· 神秘时代 4 源质、植物魔法魔力、血魔法生命精华三种魔法能量需求（Modular Magic 子集）；
· Angelica 渲染兼容（机器方块渲染器声明为线程安全）。

未移植（1.7.10 缺少对应模组或版本）：

· 配方适配器：NuclearCraft Overhauled、神秘时代 6 注魔、热力膨胀树木模式；
· Modular Magic 的 Aura / Starlight / Grid / Rainbow / Impetus / Will 六种能量（仅移植了源质、魔力、生命精华）；
· ME 气体总线（需要 1.7.10 不存在的 Mekanism Energistics）；
· GeckoLib 控制器模型；
· JEI 改为 NEI，TheOneProbe 改为 Waila。

【依赖】

必需：

· GTNHLib 0.11.54 或更高；
· CraftTweaker（GTNH 版，modid 为 MineTweaker3）3.3.1 或更高——仅在使用 ZenScript 脚本时需要。

可选（软依赖，不装时相关功能自动关闭，不会崩溃）：

· NotEnoughItems（配方页与结构预览）；
· Waila（准星信息）；
· IC2（配方适配器与 EU 能量）；
· Mekanism（气体）；
· AE2（ME 总线）；
· GT5（EU 能量对接）；
· 神秘时代 4 / 植物魔法 / 血魔法（三种魔法能量）；
· 匠魂 / 热力膨胀（配方适配器）；
· Angelica（渲染兼容）。

【已知限制】

· 用 ZenScript 创建的机器没有专用控制器方块，需使用通用控制器配合该机器的蓝图；
· 结构旋转时，原版常见朝向方块会跟着转，其他模组的有朝向方块保持原 meta，必要时请逐个朝向验证；
· 带 TileEntity 特殊渲染（TESR）的方块在结构预览中按普通方块显示，光照恒为最亮；
· 自动组装的流体只从 IFluidContainerItem 容器中取，不支持桶（与上游一致）；
· Mekanism 气体输出仓不会主动推送，需用设为 PULL 的管道抽取；
· JSON 不支持每 tick 气体，只能由脚本创建（与上游一致）；
· 使用 ZenScript 时建议同时安装 IC2：CraftTweaker 3.4.8 把 IC2 支持类编进了原版类注册表，未装 IC2 时整张表加载失败，导致 <minecraft:...> 等尖括号解析不到（这是 CraftTweaker 的上游缺陷，不是本模组的问题）。

【协议】

GPL-3.0，与上游一致。随 jar 打包的 gugu-utils 子集（环境传感器、范围建造选择工具）来自 MIT 许可的 GuGu Utils，许可证全文随 jar 提供。
```

---

## 9. 提交前请自行确认这几点

1. **是否应该新建条目**：主条目 [MMCE](https://www.mcmod.cn/class/8902.html) 目前只标了 1.12.2、状态为「停更」。如果审核认为应当并入主条目而不是新建，可以把本页内容改成给主条目「新增 1.7.10 版本 + 补充作者」。两种做法都合理，取决于审核口径。
2. **条目号**：上文所有 `class/xxxx.html` 链接里，只有 `1288`（模块化机械）与 `8902`（MMCE）是我实际打开确认过的。GTNHLib、NEI、IC2 等编号请用站内搜索核对，不要照抄我留的占位。
3. **分类**：我按主条目选了「魔改 + 能源 + 存储 + 指令 + 国创」。若审核认为「国创」需要特定条件，可去掉。
4. **缩写**：`MMCE-1710` 是我拟的，站内如果已有同类命名习惯请按习惯改。
5. **版本号**：当前最新发布为 `2.3.4-mc1.7.10`，对应 Release 已上传 jar。
