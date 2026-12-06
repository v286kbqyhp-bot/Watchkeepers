# 第三方美术署名清单

本表登记项目实际采用的第三方素材、来源与随包声明。

| 素材名称 | 作者 | 原始页面 | 许可证及链接 | 实际使用文件/部件 | 修改说明 | 需随包保留的声明/文件 |
| --- | --- | --- | --- | --- | --- | --- |
| Treasure Chest - Open Animation | ARTEL_3D_STUDIO | [原模型与动作](https://sketchfab.com/3d-models/treasure-chest-open-animation-9f3a4e2db338426dafc1ee985cfc15dd) | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) | 关卡编辑器、地图宝箱和战后开箱 | 原模型双灯补光，金边沿用本作硬币色阶，开盖动作逐帧导出像素图与箱内发光遮罩 | [原件许可与署名](../../../art-library/sources/3d/environments/artel3d-treasure-chest/LICENSE.txt)，游戏设置的制作者名单亦已收录 |
| Gold treasure icons 16x16 | Bonsaiheldin | [原作者页面](https://opengameart.org/content/gold-treasure-icons-16x16) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | 战斗结算「国王税收」金冠 | 原包 `9.png` 原样使用 | [包内声明](../../../art-library/sources/2d/ui/bonsaiheldin-gold-treasure/Credits.txt) |

正式采用时从 [候选清单](CANDIDATES.md) 和 `records/` 中填写，按素材而不是只按作者合并去重。发布时把相关条目及必要许可证文件带入发行包和致谢，不能只写姓名。

CC BY 项目保留作者、作品链接、许可链接、修改说明及原作者要求保留的声明；MIT 项目保留版权和完整许可文本；CC0 项目可自愿致谢，但来源仍留档。不得把所有第三方内容统一重标为游戏代码的许可证。

## 第一关林地、第二关河岸、第三关松林与第四关河谷

- Quaternius 的 Stylized Nature MegaKit，Standard 版。阔叶树、松树、草、蕨、矮石及碎石沿用已审阅模型和原材质，重新摆放并烘焙日照、树影与透明布景图。[原作者](https://quaternius.com/packs/stylizednaturemegakit.html) · [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) · [原包许可](../../../art-library/sources/3d/environments/quaternius-stylized-nature-standard/License_Standard.txt)
- Stylized Station 的 Ghibli/Anime Style Rocks Smart Material，原网格 Western Stylised Rock 来自 PixelGrapher。第一关林地的四块、第三关松林的六块和第四关河谷的九块苔岩复用本作关内模型、苔色与暖灰石色，调整大小、朝向并重新烘焙。两位作者同时列入游戏制作者名单。[Stylized Station](https://sketchfab.com/3d-models/ghiblianime-style-rocks-smart-material-7cd29c1e388f4f17b95465e00e89fa17) · [PixelGrapher](https://sketchfab.com/3d-models/western-stylised-rock-24c821bbe0a1469ba66b9d5894546d9a) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

## 首岛地震断层侧壁

16days Battlefield Art Pipeline，《8×8 沙盘岩层台基》，CC BY 4.0。截取并展平其中的玄武岩剖面，以战场光照表现完整地块在缺口内露出的两个侧面。[原件](../battle/board_cliff_base.pxo) · [处理与来源](../../../game/battle/art/terrain/chasm/ATTRIBUTION.md) · [许可](https://creativecommons.org/licenses/by/4.0/)

## 独立符石试样使用记录

- Paul Wortmann，Runes 3D，https://opengameart.org/content/runes-3d ，CC0 1.0。使用 rune_6，居中等比缩放、调整法线并替换材质。保留原包 credits.txt 及其 Rubberduck、Prime_8、AntumDeluge 来源说明。
- Emcee Flesher，Tiny Magic Glyphs，https://opengameart.org/content/tiny-magic-glyphs ，CC0 1.0。使用原无辉光图集，Shader 采样单元 (1, 0)。
- 许可链接 https://creativecommons.org/publicdomain/zero/1.0/ 。当前用途为独立预览。

全套预览另使用 Tiny Magic Glyphs 单元 (4, 0)、(3, 1)、(6, 1)、(0, 0)、(24, 1)，对应原作者 PHYSICAL、BARTER UP、REFLECT MAGIC、FIRE、TELEKINESIS。原图未修改，颜色与发光由 Shader 应用。

## 独立商店背景审阅使用记录

- **Fantasy Props MegaKit — Standard**，Quaternius，[作者发布页](https://opengameart.org/content/fantasy-props-megakit)，[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。当前 `game/shop/background_review/` 审阅场景使用货架、药瓶、罐子、卷轴、包袋、绳、烛台、Chandelier，以及 Stall_Empty 原棚布。修改：派生货架中段加宽、提取原棚布、转换为独立 2D 底色／法线、压缩原材质明暗范围；原始包和模型保留。原许可同时保存在源目录与场景目录 `License_Quaternius_CC0.txt`。铁砧和书未用于商店。
- **2D Fire**，Loop_Box，[原码页](https://godotshaders.com/shader/2d-fire-2/)，代码 CC0 1.0。`flame.gdshader` 适配其噪声滚动、正弦横摆和沿火苗高度衰减的 UV 算法，联动 Godot 内置 FastNoiseLite；未使用页面图片、视频或其 Base_Texture。原码、代码哈希、许可及修改说明见 `art-library/sources/shared/shaders/loop-box-2d-fire/`。
- 实时灯光、PCF13 投影、轮廓提取和 FastNoiseLite 通过 Godot 内置功能使用；未复制另一套第三方引擎源码。Godot 的 MIT 及内置第三方许可按引擎发行声明保留。

上述为实际独立审阅使用记录，不表示正式商店的视觉采用或发布已经获批。

商店 v3 按作者随后确认的截图恢复原 `Shelf_Arch` 与原 UV／比例，当前不引用 v2 的加宽衍生件。前柜十四部件改用该原尺寸货架的未照明竖板／横档纹理取样，保留原轮廓并加入同源法线细节；天花板取自同包原 `Stall_Empty` 棚布，原尺度取样后作为独立最底层背景。具体取样、像素原层与检查见 `docs/art/shop/background-review-v3/` 和 `art-work/2d/environments/shop-background-v3/`，仍属独立审阅。

## 法杖样稿使用记录（尚未接入游戏）

- Quixel Megascans：Aspen Branch（W037）、Tundra Dry Root（W083，两份）、Coast Rauk Scatter Root Dead M（W088）。来源与文件校验见 `art-work/3d/weapons/root-crystal-staff/sources.json`。许可：[Fab Standard License](https://www.fab.com/eula)，不改标为项目代码许可。
- 修改：木质素材缩放、旋转、组合；宝石由助手按作者授权通过 Blender Python 创建切面几何和材质，作者随后手动调整造型摆放。
- 仓库已按作者要求改为私有；当前原件、工程与 GLB 供同项目协作者同步使用，不作为公开独立素材分发。


## 战场地形试样使用记录

- Quixel Megascans — Rock (shopk)，[来源](https://www.fab.com/listings/2341912b-38c4-4d83-aa01-b36ae5f422bb)，[Fab Standard License](https://www.fab.com/eula)。原模型转为四方向 2D 渲染，当前场景使用第 4 视角，未改造型。详见 `game/battle/art/terrain/rocks/ATTRIBUTION.md`。
- binbun — [Parallax mapping](https://godotshaders.com/shader/parallax-mapping-2/)，[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。代码适配为像素等轴 2D 地洞，加入格子遮罩和地表取色；未复制页面媒体。详见 `game/battle/terrain/pit/ATTRIBUTION.md`。

- REKIEX — [Sandstorm / Fog Shader (Godot 4.X)](https://godotshaders.com/shader/sandstorm-fog-shader-godot-4-x/)，MIT。当前沙尘试样保留二次噪声扰动，适配为 2D 多层切片和格子遮罩；许可随 `game/battle/terrain/sand/SANDSTORM_LICENSE.md` 保留。

- Bruno Simon — folio-2025，MIT。参考物体材质中的水面高度白带算法，适配 2D 小腿遮挡与水沫。来源、版本与许可见 `game/battle/terrain/water/WADING_LICENSE.md`。


2026-11-29：战场试放 Ghibli/Anime Style Rocks Smart Material，Stylized Station / 原网格 PixelGrapher，CC BY 4.0；仅转四方向像素精灵，外观待验收。[来源、许可及修改记录](records/stylized-station-rock.md)。

上述苔藓岩石后续按作者要求增加地图配色 Shader（提亮石面、压低亮绿），原始素材未覆盖。

## 水晶采集器本地审阅

后续按作者要求缩短上管、缩小显示，并导出晶体遮罩用于青蓝呼吸发光 Shader。

Bernardo de Aquino (@Bernardo3D)，[Elixir Collector - Clash Royale](https://sketchfab.com/3d-models/elixir-collector-clash-royale-217ac6060d3f4df294905f695450b1ea)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。使用管道、罐壁、底座及泵体；修改材质、制作烘焙贴图、液体改晶体、增加工作动画及像素渲染。运行资源随附 SOURCE_LICENSE.md，详情见 [记录](records/crystal-collector.md)。粉丝原作设计权未转授，当前为作者选定的本地审阅素材，未列为可商用定稿。

水晶采集器后续派生：同模型补齐受损管壁/玻璃裂纹、局部泄气、迟滞动画及摧毁残骸，原始来源和许可不变。
## 精灵发型试装记录（未正式采用）

- Free Stylized Female Hairstyle，-DarkNik-，[原始素材页](https://www.cgtrader.com/free-3d-models/character/woman/game-hair-female-hairstyle-v1)，网页标注免费个人及商业使用、Royalty Free License (no AI)，不是 CC0。用于 `elf-wavy-bob-review.blend` 的两个动作场景。调整尺度、头部贴合与 Head 骨骼跟随，恢复贴图引用并调回红发方向；没有生成模型或贴图。
- 原件、文件校验、许可记录及来源追溯待核对项见 `art-library/sources/3d/hair/darknik-wavy-bob/ATTRIBUTION.md` 与 `PROVENANCE.json`；本条是本地试装署名，不表示正式采用、来源审核或公开再分发已获确认。

## 精灵射箭动作审阅稿（尚未接入游戏）

- **Human Archer Animations FREE — Kevin Iglesias**，[官方来源](https://keviniglesias.gumroad.com/l/human-archer-animations-free)，[作者商用许可](https://www.keviniglesias.com/#license)。使用女性 BowShot01 Load / Hold / Release、女性原模型对照及 Bow。修改：FBX 坐标与单位归一、骨骼重定向至现有精灵、Hold 重复与端点收势混合、包内弓跟随握持点。免费可商用、署名可选，原包不可作为独立素材库公开分发；不是 CC0。详见 [登记记录](records/kevin-human-archer-free.md)。

## 2026-11-30 精灵受击检查稿

Quaternius · [Universal Animation Library](https://quaternius.itch.io/universal-animation-library)，[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。复用原包 `Hit_Chest`、`Hit_Head`、`Idle_Loop` 并适配现有精灵骨架；新增待机衔接与恢复混合，未原创生成受击动作。工程 `art-work/3d/characters/elf-silver-armor/elf-hit-review.blend`，记录见同目录 `HIT_REVIEW.md`。当前仅审阅稿，未正式采用。

## 2026-12-01 战斗动作接入

2026-12-02 补充：EIRVANNA // The Ivory Frost Oracle（白袍女）— 6 (@Atahan3D)，[原始页面](https://sketchfab.com/3d-models/eirvanna-the-ivory-frost-oracle-8956fbef43bf4db9a9cae95987bab55b)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)，原来源AI标记保留。按作者要求接入已存在的白袍女工程与动作，沿用Quaternius CC0及既有悬浮武器/弓箭的各自许可；派生为2:1战场像素图集，移除人工描边，不改原模型和原始动画。逐动作来源、SHA与本轮技术状态见 `game/battle/art/units/combat/SOURCE_LICENSE.md`、`clips.json`、`docs/art/battle/eirvanna-integration/README.md`。

- GOBLIN — rafa durand (@rafadurand)，[来源](https://sketchfab.com/3d-models/goblin-0dba67db8d59445a99ec4891f179cdeb)，[CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。复用已确认绑定和剑击／受击／倒地，导出像素图集替换战场地精方块。
- SYLVERAETH // The Autumn Soulkeeper — 6 (@Atahan3D)，[来源](https://sketchfab.com/3d-models/sylveraeth-the-autumn-soulkeeper-a5c21d098a46468381c8218df3e18ca8)，CC BY 4.0，原来源 AI 标记保留。使用已确认悬浮攻击／受击／坠落工程，增加德鲁伊可放置角色。
- Quaternius UAL1 Standard，CC0，复用既有重定向动作；Kevin Iglesias Human Archer Animations FREE，作者商业项目许可，使用既有精灵射箭动作及弓箭，原包不得独立公开分发。既有精灵衣甲、发型、剑与悬浮武器许可不变。
- 逐动作工程哈希、源帧和随包来源声明：`game/battle/art/units/combat/clips.json`、`SOURCE_LICENSE.md`。本轮仅导出和播放适配，未新增原始美术；未提交推送或发布。

## 2026-12-01 横版 2D 像素营地审阅稿（待作者确认）

- **Free Pixel Art Forest** — edermunizz。营地沿用原分层森林背景，并从两张原光束的透明通道派生柔边遮罩用于昼夜日照。作者的免费商业游戏许可要求署名，禁止作为独立素材包再分发或用于 NFT 及加密项目。[原始页面](https://edermunizz.itch.io/free-pixel-art-forest) · [随包许可](../../../game/camp/art/forest_layers/LICENSE_edermunizz.txt)
- **Campfire pixel art animated** — ArlanTR，[原始页面](https://opengameart.org/content/campfire-pixel-art-animated)，[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/)。使用原四帧像素篝火表 `campfire_sheet.png`。
- **Ark Pixel Font（方舟像素字体 10px / 12px 比例简体中文）** — TakWolf 及贡献者，[原始仓库](https://github.com/TakWolf/ark-pixel-font)，[SIL Open Font License 1.1](https://openfontlicense.org/)（随附 `game/camp/art/fonts/OFL.txt`）。
- 完整校验与哈希记录见 [登记记录](records/camp-pixel2d-20261201.md) 及 `game/camp/art/SOURCE_LICENSE.md`。当前为营地审阅接入稿，未作发布定稿。

- **Grass assets by Dylearn**。营地与战场共享原草叶图集。营地选用两个原图区块，运行时调整大小、颜色和风动。云噪声资源沿用同一插件。草叶采用 CC BY 4.0，插件代码采用 MIT，保留包内完整声明。[原项目](https://github.com/mlaass/dynamic-2d-grass) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) · [随包许可](../../../game/addons/dynamic_2d_grass/LICENSE.txt)

## 2026-12-03 飞行近战敌人审阅稿

- **European Dragon — Regina Cachoa**。作者选定原龙模型。飞行、抬升咆哮和受击沿用原 Fly 骨架与动作，失去飞行后侧倒也使用原 Idle Sit。Codex 辅助适配动作、将审阅纹理缩至 1K，并为 Godot 导出双视角像素图集。2026-12-03 已选抬升咆哮，2026-12-04 已选后仰与倒地并接入。原始模型及归属保存在 `art-library/sources/3d/characters/regina-european-dragon/`。[Regina Cachoa 原始页面](https://sketchfab.com/3d-models/european-dragon-82f393a2e6c048ad80c171ce3b3a7b87) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

御前会议漫画审阅稿：Fusion Pixel Font — TakWolf（https://github.com/TakWolf/fusion-pixel-font），SIL OFL 1.1，未修改，仅为 Ark Pixel 12px 补字；原许可和依赖声明保留在 art-library/sources/2d/fonts/fusion-pixel-font-12px/extracted/。尚未接入正式游戏。

## 2026-12-03 武器锻造炉

- 装订手册的封皮、散纸、纸间页签、操作控件、武器插画、属性图标及初版货币图标为本项目在 Pixelorama 原生图层制作的专用美术。作者指定书本形式与营地配色，AI 辅助编写绘制和导出脚本。《夜勤人》用作明暗分区的画面参考。《小丑牌》用作物件交互的节奏参考。[Pixelorama 原稿及制作记录](../../../art-work/2d/forge/folio/README.md)

- 2026-12-04 货币更新。强化硬币采用 greatdocbrown 的 *Coins & Gems & Chests & More* 2.0（CC0 1.0），截取金币正面。水晶复用本作《御前会议》已选的 AI 水晶插图，裁边并缩小为 UI 图标。[金币原作者](https://greatdocbrown.itch.io/coins-gems-etc) · [CC0 许可](https://creativecommons.org/publicdomain/zero/1.0/) · [水晶原件与两项适配记录](../../../game/art/currency/SOURCE.md)

- Quaternius 的 Medieval Village MegaKit Standard 与 Fantasy Props MegaKit Standard 提供拱形炉膛、木墩铁砧、磨刀石和桶。复用仓库的离线像素图与法线，原件均为 CC0 1.0。[村庄包许可](../../../art-library/sources/3d/environments/quaternius-medieval-village-standard/License_Standard.txt) · [道具包许可](../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/License_Standard.txt)
- Bruno Simon 的 folio-2025 提供本页敲击的锤子与烧红剑坯，两件来自现有模型的像素图。早期审阅版另使用 Kay Lousberg 的 KayKit Medieval Hexagon Pack 1.0 炉房（CC0 1.0）。[Bruno Simon 完整 MIT 许可](../../../game/forge/art/LICENSE_bruno_anvil_MIT.md) · [KayKit CC0](../../../game/forge/art/LICENSE_kaykit_CC0.txt)
- 商店与锻造手册共用 Paul Wortmann 的 Runes 3D 石形（CC0）和 Emcee Flesher 的 Tiny Magic Glyphs 原刻印（CC0）。手册使用商店同款模型与材质的正交正面取帧。旧工坊的武器模型来自已登记的 Quixel Megascans 素材和根晶法杖工程，原件保留原许可。炉火与石圈沿用营地资源。[各项出处](../../../game/forge/art/SOURCE_LICENSE.md)
- 像素核查图中的战场石头由 Stylized Station 基于 PixelGrapher 原模型制作，CC BY 4.0。核查图使用本作实际 Godot 着色与相机。[来源与修改](records/stylized-station-rock.md)

2026-12-03 射箭地精接入：继续复用 rafa durand 的 GOBLIN（CC BY 4.0），Kevin Iglesias Human Archer Animations FREE 的既有男性 Load/Hold/Release、弓和箭及原已授权弓弦。使用仓库肩部修正版动作，导出战场像素图集；原地精行走／受击／倒地动作保持，持弓适配仅使原弓与弓弦跟随左手，隐藏原剑。未新增原创模型、动作或独立分发原包；来源及逐项哈希见 `docs/art/battle/goblin-archer-20261203/README.md`。

## 2026-12-05 标题封面配乐

"Stories of Long Ago" by Eric Matyas (www.soundimage.org)，CC BY 3.0 Unported。标题封面播放 62 秒的 Ogg 原件整段循环。[原始发布页](https://opengameart.org/content/stories-of-long-ago-looping) · [许可与署名](../../../game/art/audio/title/SOURCE_LICENSE.md) · [接入与实测记录](records/eric-matyas-stories-of-long-ago.md)

## 2026-12-05 战斗与胜负配乐

- **Tiny Swords Duel** by Alexandr Zhelanov，CC BY 4.0 International。整段战斗循环。[原始发布页](https://opengameart.org/content/tiny-swords-duel) · [作者指定主页](https://www.youtube.com/c/AlexandrZhelanovsMusic) · [许可](https://creativecommons.org/licenses/by/4.0/)
- **Won! (Orchestral winning jingle)** by spuispuin，CC BY 4.0 International。胜利落框时播放一次。[原始发布页](https://opengameart.org/content/won-orchestral-winning-jingle) · [许可](https://creativecommons.org/licenses/by/4.0/)
- **Music Box Game Over I** by Kim Lightyear (KLY)，CC BY 3.0 Unported。失败落框时播放一次。[原始发布页](https://opengameart.org/content/music-box-game-over-i) · [许可](https://creativecommons.org/licenses/by/3.0/)

[运行资源的署名与许可](../../../game/art/audio/battle/SOURCE_LICENSE.md)
