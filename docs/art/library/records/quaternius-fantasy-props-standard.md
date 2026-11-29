# Fantasy Props MegaKit — Standard 免费档

- 素材 ID：`quaternius-fantasy-props-standard`
- 维度 / 类别：3D / environments；拟用于商店背景的 3D 转 2D 候选。
- 作者 / 作者主页：Quaternius / https://quaternius.com/
- 原始页面：https://quaternius.com/packs/fantasypropsmegakit.html 、https://quaternius.itch.io/fantasy-props-megakit 。实际下载来自作者本人发布的 https://opengameart.org/content/fantasy-props-megakit 。
- 免费档预览：https://img.itch.zone/aW1nLzIxNTAwODk1LnBuZw==/original/s9gINY.png
- 核对日期：2026-11-29。
- 许可名称、版本与原文链接：CC0 1.0 Universal，https://creativecommons.org/publicdomain/zero/1.0/
- 授权依据与本地证据文件：作者官网、Itch 与 OpenGameArt 均标注 CC0；已读回下载包中的 `License_Standard.txt`，确认为 CC0 1.0 Universal。原文本及来源页面证据保存在素材目录，摘要见 [证据](quaternius-fantasy-props-standard-evidence.json)。
- 免费获取 / 商用 / 修改 / 原包再分发权限：Standard 免费；页面 CC0 允许商用、修改和再分发。Pro、Source 是付费档，不在本候选范围。
- 署名、保留声明、相同方式共享等条件：CC0 不要求署名或相同方式共享；继续保存包内原许可和作者信息。原包许可未发现额外使用限制，Pro/Source 付费档不在本次范围。
- 第三方依赖及各自许可：本次提取的 glTF 全部引用包内网格 BIN 和共享贴图，没有提取字体、第三方脚本或额外模型依赖；均随本包 CC0 许可留档。
- 来源 AI 标记：原作者页面标注未使用 generative AI。
- 可取部件、视觉差异：已提取 3 种货架、6 件瓶子／药水、4 件罐子／锅盖、2 件卷轴，另暂存 2 件铁砧部件。实际名称见 [入库入口](../../../../art-library/sources/3d/environments/quaternius-fantasy-props-standard/README.md)。造型为简洁 low-poly；像素转换效果仍未验收，不代替既有柜台。
- 外观状态：2026-11-29 作者认可货架、图纸和罐子来源，明确货架可连续铺满整面背景墙；书不使用，铁砧留给后续铁匠铺。单件来源认可不代表整墙布局或材质完成。
- 下载状态、日期、实际文件路径和 SHA-256：2026-11-29 已下载作者 OpenGameArt 的 Standard 包，73,727,082 字节，ZIP CRC 全部通过。路径 `art-library/sources/3d/environments/quaternius-fantasy-props-standard/fantasy_props_megakitstandard.zip`；SHA-256 `0bc1e5843c9f245c44bda82f97f738b09f88fe51bb34d2a69a7847a969f868e3`。此前 Itch 下载超时未取得文件的状态已由本次实际入库替代。
- 原始文件及 LICENSE 位置：同素材目录的完整原包、`License_Standard.txt`、`selected-glTF/`、`inventory.json`、`license-evidence/`。原包实际包含 94 个模型，各有 FBX、OBJ、glTF 版本；不含 Blender Source。
- 中间工程位置 / 软件版本：尚未进行美术适配。`art-work/3d/environments/quaternius-fantasy-props-standard/` 只保留可复现的 Godot 导入检查脚本，Godot `4.7.2.stable.official.ed1daf0bf`。
- 使用部件与修改记录：选件共 17 个模型、44 个依赖文件；逐文件与原包内容 SHA-256 一致。仅将 PNG 依赖复制至 glTF 相邻位置，修复原始相对路径缺图，无模型、材质参数或像素修改；未接入 `game/`。书模型未提取。
- 技术检查：压缩包 CRC、选件逐文件校验、glTF BIN 与图片相对路径均通过。17 件模型有网格法线和 UV；原件不含切线属性，由导入器生成。家具、金属、道具共享图集含独立 Normal；部分模型依赖顶点色。家具及道具 BaseColor 有手绘亮边／暗部，未认定为严格无烘焙底色。卷轴纸面无武器绘图，也没有独立 Normal。实际 2D 配准法线、像素尺寸、视角和实时光照均未完成。
- 适用用途与验收证据：已完成源素材入库与 Godot 4.7.2 独立导入检查（17 件，`failures=0`）；底色和源法线引用可读取。原始贴图目视检查已记录到 `inventory.json`。未完成背景组合或最终视觉验收。
- ready 输出位置：无。
- Git 同步提交 / Windows 拉取验证：未提交、未验证。
- 收尾归档位置与最后共享提交：未归档。
- 正式采用状态与 `game/` 引用位置：未采用、无引用；当前认可的 `counter-v7` 与 `display-box-v4` 不变。
- 署名草稿：Fantasy Props MegaKit (Standard), Quaternius, https://quaternius.com/packs/fantasypropsmegakit.html, CC0 1.0 Universal。尚未实际采用，未加入正式 CREDITS。

## 同日后续实际使用状态

以上原件入库检查保留为初次阶段记录。作者后续授权整墙摆放小物和贴图吊灯，并给出 v2 修改要求。当前已在 [背景 v2](../../shop/background-review-v2/README.md) 中引用选定部件，工作源为 `art-work/2d/environments/shop-background-v2/`，独立 Godot 入口为 `game/shop/background_review.tscn`。

同包 Stall_Empty 原件另行提取，字节及来源成员路径见 `ceiling-source-20261129.json`；只派生原棚布三角面。Shelf_Arch 仅在工作派生件中延长中段，保留两端立柱。其余小物保持原几何。原包、原法线和原始模型不变，深度队列、相机法线与支撑检查均在转换工作中完成。固定手绘明暗的范围已收敛，实时照明与投影由 Godot 计算；不将原 BaseColor 宣称为严格测量反照率。

最新技术检查包括 27 件部件轮廓／法线配准、54 件陈列物支撑、Pixelorama 四份原件 168 层按名回读以及 Godot 实时投影和暂停检查，均未检出对应失败。已记入 CREDITS 的独立审阅使用记录；整体效果仍待作者视觉认可，没有正式发布、提交或 Windows 验证。

## 后续 v3 状态

作者随后否定 v2 的去柱加宽与纹理，确认以原组合截图保留原货架、比例和立柱。当前 v3 恢复原尺寸部件，中层避让木柱，使用同源配色／木纹适配前柜，独立最底层天花板、吊灯、火苗和实时投影；后景下移消缝。最新工作源为 `art-work/2d/environments/shop-background-v3/`，实际引用仍为 `game/shop/background_review.tscn`。见 [v3 实机与回读](../../shop/background-review-v3/README.md)。旧认可源文件未覆盖，v2 作为已否定的历史审阅保留；v3 视觉待确认，未提交或发布。
