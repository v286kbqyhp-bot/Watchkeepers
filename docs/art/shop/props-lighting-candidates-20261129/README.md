# 货架小物件与灯具候选

2026-11-29，按作者「再找点小物件丰富货架」「然后找点吊灯」的要求筛选。这里是现成原件的检查预览，不是新的商店概念图。尚未选择最终组合、修改已认可的柜台或接入游戏。

## 同系列货架小物件

![同系列小物件](shelf-props.png)

Quaternius Fantasy Props MegaKit Standard 的原模型：麻袋、皮包、小炼金锅、高脚杯、三头烛台、两根蜡烛、两种绳卷。包内 CC0 1.0 已核对；独立网格与原底色、法线、ORM 可读取。已从现有原包另提取至 [candidates-glTF](../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/candidates-glTF/)，共 11 个模型（本页 9 件小物与下方 2 件灯具）；未混入之前认可的 17 件选件清单。逐文件来源与校验值见 [候选原件清单](../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/candidate-inventory-20261129.json)。

可先比较麻袋、皮包、绳卷在货架中的用途，再选少量烛台与炼金锅；数量和摆放未定。来源：[作者发布页](https://opengameart.org/content/fantasy-props-megakit)。

## 同系列灯具

![灯具原件](quaternius-lights.png)

- 左：`Chandelier`，木质圆环与铁链的烛灯，原模型已含悬挂链条；与当前木柜台的方向较接近，建议作为优先候选。
- 右：`Lantern_Wall`，带墙托和挂链的金属吊笼灯。它是墙挂结构，不能说成独立顶挂吊灯；是否使用墙托由作者选择。

均来自同一 CC0 免费包。预览的明暗是 Godot 中性环境填充和一盏平行光实时计算，没有生成新的带光照底色；但源 BaseColor 仍带作者原有的手绘明暗强调，不能认定为严格无烘焙素材。火焰、发光和最终像素 Shader 均未添加。

## 另找的免费候选

| 来源、作者与许可 | 可取部分 | 主要差异与检查状态 |
| --- | --- | --- |
| [Medieval Café Asset Pack](https://synofplay.itch.io/medieval-caf-asset-pack-free)，Syntaxes of Play，CC0 1.0 | 晾晒草药束、小天平、装罐子的篮子、瓶子 | 已查看作者原件截图和文件列表。纹理比 Quaternius 写实；只选所需小物，不采用整套餐饮场景。作者标注提供 Blender、独立 FBX、normal/roughness，未下载原包核验 |
| [Wooden Lantern 01](https://polyhaven.com/a/wooden_lantern_01)，James Ray Cock / Poly Haven，CC0 1.0 | 木框玻璃烛灯，带提手 | 已目视预览；偏写实。原件为手提灯，预览没有顶挂链条，不能当作现成完整吊灯。官方文件表列出木／金属及玻璃的独立 Normal GL，模型未下载／导入 |

Medieval Café 原作者预览：

![草药、天平与瓶罐原件](https://img.itch.zone/aW1hZ2UvMzkyNDI0MS8yMzM5OTMyNy5qcGc=/original/C6cX6F.jpg)

木框烛灯原作者预览：

![木框烛灯](https://cdn.polyhaven.com/asset_img/primary/wooden_lantern_01.png?height=760&quality=95&v=ddb2c1b6)

另检查了 Poly Haven 的 `Lantern Chandelier 01`（Kirill Sannikov，CC0），但其维多利亚黄铜花饰和电灯泡与当前方向差异较大，未推荐直接采用。收费草药包、自动生成的替代造型未纳入本轮候选。

## 证据与状态

- [来源和核对状态](sources.json)、[原件渲染检查](gallery-check.json)。
- Godot 4.7.2 原模型实机渲染：11 件，`failures=0`，已目视查看两张联系表。原件和材质内容未修改；小物件显示尺度仅用于检查，不代表最终物理尺寸或布局。
- [渲染脚本](../../../../art-work/3d/environments/quaternius-fantasy-props-standard/candidate_gallery.gd) 可复现本地两张预览。
- 新候选的最终外观、组合数量、位置、严格无烘焙材质、2D 配准法线、Windows 效果均未验收。尚未生成 ready 资源、接入 `game/`、提交或发布。
