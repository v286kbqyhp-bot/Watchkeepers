# 商店货架小物件与灯具候选（2026-11-29）

本轮为查找与原件检查，所有新增候选尚未获作者选定，均未正式采用。图、来源、视觉差异和建议见 [候选预览](../../shop/props-lighting-candidates-20261129/README.md)，机器可读证据见其中 `sources.json`。

| ID | 原作者／来源 | 许可、商用与分发 | 下载／原件位置与可取部分 |
| --- | --- | --- | --- |
| `quaternius-fantasy-props-standard` 扩展选件 | Quaternius，[发布页](https://opengameart.org/content/fantasy-props-megakit) | 包内 CC0 1.0 已核对，允许商用、修改、再分发，无强制署名；保留原许可。原包无 generative AI 的作者声明沿用主记录 | 从已经下载的原包另外提取 9 件小物、圆环烛灯与墙挂吊笼灯；原字节未改。[原件索引及 SHA-256](../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/candidate-inventory-20261129.json)，完整许可和原包记录见 [主登记](quaternius-fantasy-props-standard.md) |
| `synofplay-medieval-cafe` | Syntaxes of Play，[作者页](https://synofplay.itch.io/medieval-caf-asset-pack-free) | 页面标注免费 CC0 1.0，允许商用、修改、再分发，无强制署名；作者标注未使用 generative AI。包内许可待下载核对 | 未下载，无文件或 SHA-256；草药束、天平、篮装罐子为外观候选。作者页展示源 Blender 与独立 FBX，声称有 normal/roughness，原文件、拆件及固定明暗未核验 |
| `polyhaven-wooden-lantern-01` | James Ray Cock / Poly Haven，[作者页](https://polyhaven.com/a/wooden_lantern_01) | [官方许可](https://polyhaven.com/license)为 CC0 1.0，允许商用、修改、再分发，无强制署名；本页未单独标注 AI 状态，记为未核对 | 模型未下载，无模型 SHA-256；木框玻璃烛灯／提灯，原件预览无顶挂链。官方文件表列出独立 Normal GL；文件内容和最终 2D 效果未核验 |

仅复制了原包中选件及其依赖，用 Godot `4.7.2.stable.official.ed1daf0bf` 渲染检查。中间检查脚本位于 `art-work/3d/environments/quaternius-fantasy-props-standard/candidate_gallery.gd`；未进行造型、颜色、贴图或动画制作，没有新建美术替代物。原始烛灯与小物的 BaseColor 手绘亮边问题仍需后续适配，原法线是 3D 切线空间贴图，2D 同视角法线尚未导出。

第三方依赖：Quaternius 扩展件只使用包内 BIN 与 Cloth／Furniture／Metal／Props 图集；其他新候选待下载核对。来源页面许可与素材许可分别记录，不将网站品牌或页面截图当作正式游戏美术。

适用用途：目前只作小物、吊灯与挂灯的外观选件检查。ready、正式 `game/` 引用、提交号、Windows 拉取验证、归档位置均无。未采用，不写入正式 CREDITS；若选用，继续保存作者、名称、原始来源、CC0 链接与实际适配说明。

## 同日后续选择与实际适配

作者随后要求把这些小物与吊灯摆进现有背景；吊灯以 2D 贴图使用，上方添加实时烛火效果。当前采用 Quaternius 同包小物与 Chandelier，其他来源未接入。随后按作者对 v1 的反馈，连续加宽货架、移除中间立柱、核对陈列物支撑、复用原棚布，并切换为 Godot 原生 PCF13 软阴影与公开 CC0 火苗代码。当前文件和检查见 [背景 v2](../../shop/background-review-v2/README.md)。

本记录开头的「候选、尚未适配」为初次查找时状态；实际最新状态以上述审阅记录为准。底色、配准法线与 Pixelorama 168 个原层已保存并回读，`game/shop/background_review/` 仅为独立审阅引用；尚未完成作者对本版的视觉确认、正式采用、提交或 Windows 验证。

## 后续 v3 状态

作者随后否定 v2 的去柱加宽与纹理，确认以原组合截图保留原货架、比例和立柱。当前 v3 恢复原尺寸部件，中层避让木柱，使用同源配色／木纹适配前柜，独立最底层天花板、吊灯、火苗和实时投影；后景下移消缝。最新工作源为 `art-work/2d/environments/shop-background-v3/`，实际引用仍为 `game/shop/background_review.tscn`。见 [v3 实机与回读](../../shop/background-review-v3/README.md)。旧认可源文件未覆盖，v2 作为已否定的历史审阅保留；v3 视觉待确认，未提交或发布。
