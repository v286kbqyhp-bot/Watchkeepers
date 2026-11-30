# 第三方美术署名清单

本表用于本次新素材库实际采用的资源及其最终分发声明。当前候选尚未正式采用，暂无新增采用条目；这不表示仓库其他既有素材均已审计或没有署名义务。

| 素材名称 | 作者 | 原始页面 | 许可证及链接 | 实际使用文件/部件 | 修改说明 | 需随包保留的声明/文件 |
| --- | --- | --- | --- | --- | --- | --- |

正式采用时从 [候选清单](CANDIDATES.md) 和 `records/` 中填写，按素材而不是只按作者合并去重。发布时把相关条目及必要许可证文件带入发行包和致谢，不能只写姓名。

CC BY 项目保留作者、作品链接、许可链接、修改说明及原作者要求保留的声明；MIT 项目保留版权和完整许可文本；CC0 项目可自愿致谢，但来源仍留档。不得把所有第三方内容统一重标为游戏代码的许可证。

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
