# 商店背景：已选原始素材

2026-11-29，按作者选择下载 Quaternius 的 Fantasy Props MegaKit Standard 免费档，并提取本轮需要的 17 个模型。作者认可货架、图纸与罐子方向；先入库，尚未组合成背景墙或接入正式游戏。

## 文件入口

- [selected-glTF/](selected-glTF/)：15 个商店部件和 2 个暂存的铁匠铺部件，保留原始 glTF、BIN 与纹理内容。将所需 PNG 放在 glTF 同目录，补齐原文件使用的相对图片路径，没有修改模型、材质参数或贴图像素。
- [原始下载包](fantasy_props_megakitstandard.zip)：73,727,082 字节，作者在 OpenGameArt 上传的 Standard 包，含 94 个模型各自的 FBX、OBJ、glTF 版本。原包完整留档，未将其余模型作为商店选件。
- [原许可证](License_Standard.txt)：包内 CC0 1.0，原样保存。
- [inventory.json](inventory.json)：选件、原包成员路径、逐文件 SHA-256、贴图尺寸及技术状态。
- [godot-import-check.json](godot-import-check.json)：Godot 4.7.2 独立导入检查，17 个模型可生成场景、底色和法线贴图引用可读取；不代表 2D 效果验收。
- [来源登记](../../../../../docs/art/library/records/quaternius-fantasy-props-standard.md)。

## 选件

| 用途 | 原文件名 | 状态 |
| --- | --- | --- |
| 商店货架 | `Shelf_Simple`、`Shelf_Arch`、`Shelf_Small_Bottles` | 3 件；作者允许使用这些货架，后续连续摆成整面背景墙 |
| 药水与瓶子 | `Bottle_1`、`SmallBottle`、`SmallBottles_1`、`Potion_1`、`Potion_2`、`Potion_4` | 6 件；部分颜色使用模型顶点色，适配时需保留并核对 |
| 罐子 | `Pot_1`、`Pot_1_Lid`、`Vase_2`、`Vase_4` | 4 件；锅盖是独立模型 |
| 卷轴／图纸底件 | `Scroll_1`、`Scroll_2` | 2 件；原纸面为空白，不含武器图纸图案 |
| 后续铁匠铺 | `Anvil`、`Anvil_Log` | 2 件；只暂存，不摆进本轮商店 |

书模型未提取进选件。共享 Props 纹理图集本身含其他模型的 UV 区域，不能因为其中含书本纹样就删掉整张依赖图集。

## 贴图与后续适配

2026-11-29 后续查找：从原包另外提取的 9 件小物和 2 件灯具放在 [candidates-glTF/](candidates-glTF/)，状态为待选候选。逐文件校验见 [candidate-inventory-20261129.json](candidate-inventory-20261129.json)，图片与差异见 [候选预览](../../../../../docs/art/shop/props-lighting-candidates-20261129/README.md)。它们不属于上面已经选定用途的 17 件清单，尚未摆入商店。

选件目录含 Furniture、Metal、Props 三套 2048×2048 的 BaseColor、Normal、ORM，另有 4096×4096 的纸张噪声图。这里保留 glTF 所引用的原法线，未用 `Normals-UnrealEngine/` 的另一套变体替代。

原始 BaseColor 中可见手绘亮边与暗部强调；目前**没有认定为作者要求的纯底色**。独立法线属于 3D 模型的切线空间细节，不是已经配准好的 2D 场景法线。转为 2D 时仍须处理原材质固定明暗、保留可编辑独立部件，并输出与底色同角度、同尺寸、同轮廓的法线，再交给 Godot 实时打光。

`MI_Page_Empty` 纸面材质原本没有法线贴图；模型网格有表面法线，但其 2D 纸面法线尚未导出。整墙组合、药水瓶／武器图纸的 2D 补画和实际像素效果均未制作。

来源：[作者 OpenGameArt 发布页](https://opengameart.org/content/fantasy-props-megakit)、[作者官网](https://quaternius.com/packs/fantasypropsmegakit.html)。原包 SHA-256：`0bc1e5843c9f245c44bda82f97f738b09f88fe51bb34d2a69a7847a969f868e3`。

## 同日后续组合

以上为入库时的分阶段状态。作者后续允许小物、Chandelier 进入商店组合，并要求连续横架和棚顶；已在工作目录派生 Shelf_Arch 和 Stall_Empty 棚布，其余选件按原几何转换。最新可编辑 Pixelorama 原件与 Godot 实时预览见 [背景 v2](../../../../../docs/art/shop/background-review-v2/README.md)。本目录原始文件继续保留不变，整体视觉待作者审阅。
