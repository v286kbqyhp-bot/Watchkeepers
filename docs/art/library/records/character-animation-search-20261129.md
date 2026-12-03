# 角色与骨骼动作第二轮检索

> 2026-11-29 最新决定：作者要求删除 KayKit Character Animations。原包与 inventory 已移出仓库，以下 KayKit 内容只保留历史记录，不继续推荐或用于适配。当前精灵的 Quaternius 动作保留。

后续审阅：作者要求动作库先保留（未逐项审阅动作），否定本轮人物外观，要求继续多找。下列人物仅保留历史记录，不作为已认可或优先推荐的角色。后续候选见 [第三轮记录](character-visual-search-20261129.md)。

核对日期：2026-11-29。按作者本轮语境将“国动画”理解为骨骼动画。目标仍是现成 3D 角色转 2D、露头，动作和人物可以分别取得；不自行决定最终角色组合。

本记录是网页筛选结果，骨骼、动作、材质等技术描述均来自作者页面，不是原包实测。所有候选均未适配、未正式采用；没有生成新素材，没有修改游戏资源。

## 动作库

2026-11-29 原包补充核对：KayKit Free 1.1 已完整下载、CRC 校验并入库，见 [本地核对记录](kaykit-character-animations-1.1.md)。下文网页下载超时是历史状态。后续 Quaternius 两套 Standard 原包也已完整下载并通过 CRC/SHA-256 核对，见 [原包核对](quaternius-animation-originals-20261129.md)。

### Quaternius Universal Animation Library Standard

- 作者：Quaternius；页面感谢参与动画制作的 Gonzalo Furnier。
- [官方页面](https://quaternius.itch.io/universal-animation-library)，[在线动作查看器](https://quaternius.com/animviewer.html)。
- [免费档预览](https://img.itch.zone/aW1hZ2UvMzQwODAzNC8yMDM0MDY5OC5wbmc=/original/YVGiJr.png) 明确写 45 个免费动作。全套宣传的 120+ 不等于免费数量。
- 免费下载条目 `Universal Animation Library[Standard].zip`，页面大小 15 MB；Pro 与包含原始 .blend 的 Source 付费。
- 页面声明 CC0、允许商用；提供适配 Godot/Unity/Unreal 的版本及 Root Motion 开/关版本，兼容常见人形 rig 的说法须实测。
- 状态：未下载。逐项动作名称、格式、版本、许可文件和骨骼映射待原包核对。

### Quaternius Universal Animation Library 2 Standard

- 作者同上。[官方页面](https://quaternius.itch.io/universal-animation-library-2)。
- [免费档列表](https://img.itch.zone/aW1hZ2UvNDIyMTc3Ni8yNTE1Njc4MS5wbmc=/original/j3lbzL.png) 明确写 42 动作。
- 本次已目视核对列表，包括 `Sword_Regular_A/B/C`、`Sword_Regular_Combo`、`Sword_Block`、`Sword_Dash`、`Knockback`、`Overhand_Throw` 等；并非宣传的全部 130+。
- 免费条目 `Universal Animation Library 2[Standard].zip`，17 MB；Source 50 MB 付费。页面声明 CC0、商用可用。
- 状态：未下载。人物持剑动作不能直接当作本作悬浮武器动画；披风和头发也不因套用人体动作就自动摆动。

### KayKit Character Animations Free 1.1

- 作者：Kay Lousberg。[官方页面](https://kaylousberg.itch.io/kaykit-character-animations)，[动作分类预览](https://img.itch.zone/aW1hZ2UvMzg4NzIzNy8yMzY5ODcwMS5wbmc=/original/ZSGdHj.png)。
- 页面 Features 列 161 动作，Free 栏写 150+，均为网页标注，尚未逐条数文件；包含一般动作、移动、近战、远程/施法、表情、工具动作。
- 作者明确所有动作免费，CC0、允许商用、无需署名；格式 FBX / glTF。Rig_Medium 与 Rig_Large 的数量不同，不能宣称每一种骨架都有完整 161 个。
- 可重定向到其他人形，但作者提醒不同身体比例可能影响效果；原版 .blend Source 付费，不在免费获取范围。
- 下载记录：已进入官方免费 `Free 1.1`（14 MB）下载页并点击 Download；页面显示感谢下载，但工具等待下载事件 20 秒超时，未返回本地文件路径，未取得可校验原包。不能以网页感谢提示认定下载成功。

三套动作的来源 AI 状态均未单独确认。CC0 原文：[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。取得原包后仍须保存包内许可证与依赖声明。

## Sketchfab 人物

以下四项均在实际页面核对了免费 Download 按钮及链接至 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) 的许可。支持商用、修改和再分发，需作者/来源、许可链接、修改说明及原有必要声明；原包依赖仍待检查。AI 来源标记未知，不能据未见标记断言非 AI。

| ID / 作品与作者 | 页面数据和外观核对 | 可取部分 / 限制 |
| --- | --- | --- |
| `demon-witch-sponetarba` · [Demon Witch](https://sketchfab.com/3d-models/demon-witch-stylized-game-ready-character-035acf9e15544c969094eec6dbf2f66b) · ZeRealSpone (@SponeTarba) | 63.1K tris；作者称原创建模、Rigify 绑定、PBR；已看见红黑衣、紫皮肤、黑角和露出的脸 | 候选身体/衣服/绑定；不是森林精灵风格；是否含 .blend 控制 rig 与动作待下载检查 |
| `adventurer-madtroll` · [low poly adventurer](https://sketchfab.com/3d-models/low-poly-adventurer-4374b3f0aff5479fa94cbefb547a8ab0) · MadTrollStudio | 22.3K tris；作者称 character + rig；已看见蓝衣棕裤、胡须、背包和持剑造型 | 人体、衣服、背包与装备候选；比 Fenwillow 更块面化。作者链接了[设计参考](https://sketchfab.com/3d-models/low-poly-adventurer-d2d09d9187ef47f0b63fb1d73178d5c2)，采用前追溯来源声明，不据单一页面宣称完整权利链已清理 |
| `aliza-fantasy-hunter` · [Aliza](https://sketchfab.com/3d-models/aliza-fantasy-hunter-character-ee207d88e9214808b15948eba01f9cab) · shejashrestha | 283.6K tris；作者称绑定、贴图、动画齐全；已看见浅发、绿上衣、深裤、长靴 | 可研究人体与动作；衣着偏战术风，缺目标斗篷；动作种类和面数构成待检查 |
| `emma-sunny` · [Emma](https://sketchfab.com/3d-models/emma-stylized-adventure-character-790391aec68649dab097e5b83d0351a4) · Sunny (@sanaullahrais) | 15.5K tris；作者明确未绑定；本次 3D 预览持续加载，未完成目视检查 | 外观/部件备选，不归入已绑定角色；不能依据作者的“容易绑定”承诺工期 |

以上人物原包均未下载，文件名、SHA-256、包内 LICENSE、拆件、权重、动作与目标像素尺寸均待核对。

## 本轮排除或待澄清项

- [The Company Characters Asset Pack](https://styloo.itch.io/company)：搜索缓存及旧 Sketchfab 描述称免费，实际 itch 下载现为付费；按作者免费限定排除。当前网页 CC0 不能等同于当前免费获取。
- [Witch Adventurer](https://sketchfab.com/3d-models/anime-style-3d-model-witch-adventurer-ed950e2189894d1d99a67b98c7cad374)：搜索描述有身体/头发绑定与披风开关，但未核实免费商用许可，不列可用候选。
- 已有商业游戏/动漫人物的提取或同人模型，即使上传者勾选 CC BY，也不以此认定原角色权利可商用。

## 后续文件与验收

下载后原包分别放 `art-library/sources/3d/animations/<asset-id>/` 或 `art-library/sources/3d/characters/<asset-id>/`；保留 LICENSE 并新增 SHA-256 登记。独立适配工程放 `art-work/3d/` 同 ID 路径，均参与 Git 同步。

动作重定向需先验证基础姿势、骨骼映射、比例、脚步滑动及穿插；披风需独立检查其绑定/模拟，不能承诺通用人体动作自动驱动衣摆。再按作者选定角色检查待机、走路、受击和动作输出的连续画面。尚无 ready 成品、正式接入或 Windows 实测。
