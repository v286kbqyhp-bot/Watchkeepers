# 第四轮：精致奇幻角色、露头与独立部件

## 作者认可与原件检查更新

2026-11-29，作者明确反馈“这些都挺不错的我都挺喜欢的”。本页六项均更新为**外观认可候选**，以后沿用此方向，不重复询问是否喜欢；具体头身搭配、技术验收和正式接入尚未确认。此前动作库保持不变。下面原始检索阶段的“未下载”描述保留为历史，当前下载/检查状态以各素材记录和 `art-work/3d/characters/*/inspection.json` 为准。

已下载并以 Blender 5.3.0 后台导入检查：

- `scol3d-female-elf-head`：四个独立网格 Face、Hair、Eyes、EyeHair；没有骨骼、动作或表情 shape keys。原包有四张贴图，但 FBX 导入后的材质外部路径失效，其中 Eyes.png 与实际 Eyes.jpg 不一致。适配前需修复路径并检查眉睫透明和 UV，不能宣布视觉通过。
- `eirvanna`：一个网格 Mesh_0、一个材质、1,949,470 三角面，三个内嵌贴图（4K、2K、4K）。没有骨骼、动作、顶点组或 shape keys，头发/头/衣服不是独立对象。尚未分析网格内连通分量，不能推断一定可无损拆件；当前不是动画 ready。

**六项原始素材包现已全部下载、解压入库，逐包通过 ZIP CRC 与 SHA-256 核对。** 完整回执见 [六项下载校验记录](approved-six-download-receipt.json)，每项目录保留原包、解压文件、`PROVENANCE.json` 和 `ATTRIBUTION.md`。原包留 `art-library/sources/`，检查脚本和报告留 `art-work/`；下载完成不等于骨骼、材质、动作或视觉验收通过，不进入 `ready` 或 `game/`。本轮尚未提交推送，不能声称 Windows 已同步。

核对日期：2026-11-29。作者认为第三轮偏现代卡通，要求继续按 Fenwillow 的精致奇幻方向找，露出头脸，头和衣服可以分开选择。此前动作库保留。第三轮 Blender Studio 等人物不再作为当前风格推荐。

本轮实际查看作者作品集的清晰预览图，以及各素材页的免费下载入口、作者、面数和许可链接。模型详情页的 3D viewer 持续加载，因此没有完成旋转、背面、动画或原文件检查。以下不是已采用资产，未下载或接入。

## 完整外观候选

三个角色均来自 Fenwillow 同作者 **6 (@Atahan3D)**，页面明确 Generated with AI、免费下载与 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。允许按该许可商用及修改，需保留署名、来源、许可与修改说明。用户采用第三方 AI 素材不代表授权助手生成素材。

| 候选 | 目视外观与可取部分 | 技术状态 |
| --- | --- | --- |
| [EIRVANNA — The Ivory Frost Oracle](https://sketchfab.com/3d-models/eirvanna-the-ivory-frost-oracle-8956fbef43bf4db9a9cae95987bab55b) | 金色长发、露头脸，象牙白长袍、毛边披肩、金饰及腰带；较适合看脸、头发和法师/祭司服装 | 页面 1.9M tris，974.3K 顶点；未证实骨骼、独立衣物或头部可拆 |
| [AELTHORYS — The Ivory Dawnwarden](https://sketchfab.com/3d-models/aelthorys-the-ivory-dawnwarden-13e92a3b1c324ee58066441b2c69372c) | 白色长发、露头脸，白金盔甲、雕刻肩甲和长衣摆；可看头发、护甲与长袍 | 页面 1.4M tris，722.4K 顶点；未证实骨骼及拆件，肩甲较夸张 |
| [SYLVERAETH — The Autumn Soulkeeper](https://sketchfab.com/3d-models/sylveraeth-the-autumn-soulkeeper-a5c21d098a46468381c8218df3e18ca8) | 铜金头发与秋叶、裸露头脸、白色披挂和枝叶纹；森林气质更接近精灵参考，但肤质像树皮而非普通人类 | 页面 2M tris，1M 顶点；大量枝叶、动态适配待检查，未证实绑定 |

原作者作品集：[6 的模型列表](https://sketchfab.com/Atahan3D/models)。预览是来源站渲染，不代表导入本机后效果，也不能由面数推断绑定可用。

## 独立头部和衣甲

| 候选 / 作者 | 外观与用途 | 许可与待查 |
| --- | --- | --- |
| [Female Elf Head](https://sketchfab.com/3d-models/female-elf-head-ff52160ba5184ea5968715c01c64d0f8) / Scol3D (@seancollett88) | 尖耳、淡肤、紫红向后梳发，独立头颈；24.4K tris，可单独选头 | 免费 CC BY 4.0；作者称仍在制作中的头部。表情、头发背面、颈部匹配未查；未核实 AI 来源状态 |
| [Free Female Fantasy Armor - 2](https://sketchfab.com/3d-models/free-female-fantasy-armor-2-50e283ff07e54b78b2274f43602ba1f4) / Kaan Tezcan | 银色胸甲、白色袖子与衣摆、棕皮腰带手套，作者预览为无头衣物；111.5K tris | 免费 CC BY 4.0；正文另称商用无需署名，仍按页面 CC BY 保留署名最明确。标题 female、正文 male 不一致，体型以原件为准；绑定未查 |
| [Free - Full Body Male Armor](https://sketchfab.com/3d-models/free-full-body-male-armor-7c73bd8c84b6458e831ddad4df775a04) / Kaan Tezcan | 金色肩甲与领口、红色长袍式衣甲，预览无头；66.5K tris，适合单独选衣服 | 免费 CC BY 4.0，正文也明确商业使用。继续署名；骨骼、网格分离与头身配合未查 |

上述两套衣物的“无头预览”不等于全部衣物网格已经拆开，也不代表可以直接互换头部。

## 原站预览图片

- EIRVANNA：https://media.sketchfab.com/models/8956fbef43bf4db9a9cae95987bab55b/thumbnails/38fc46bda9fc4b6fa921cd864260e5e2/e1faa00f4aeb4a6482c2c53e9f17ee01.jpeg
- AELTHORYS：https://media.sketchfab.com/models/13e92a3b1c324ee58066441b2c69372c/thumbnails/4c45ac6efa904b928b84b3a1b6c5ff2c/1dafaaf872164cdd9123bbd3ece0b5c9.jpeg
- SYLVERAETH：https://media.sketchfab.com/models/a5c21d098a46468381c8218df3e18ca8/thumbnails/01e0103ffa8746d5ab2e8dfe84eaecbe/fbea6d7ca4984ebab0c883e8fc47654f.jpeg
- 精灵头部：https://media.sketchfab.com/models/ff52160ba5184ea5968715c01c64d0f8/thumbnails/c2d32bcb1d6e42eeb1c234c6ad520129/8e9c5153f9114b7688868da284712d99.jpeg
- 银甲白衣：https://media.sketchfab.com/models/50e283ff07e54b78b2274f43602ba1f4/thumbnails/6267177468cc4ffc92cdf457e7a21f0c/82e3c83526f543b0ae22601cf0b8c634.jpeg
- 红金衣甲：https://media.sketchfab.com/models/7c73bd8c84b6458e831ddad4df775a04/thumbnails/540373664fbd42609badc155e742a00a/dffe98b8608a43babcfaa5b06898c9a2.jpeg

## 后续检查

外观候选供作者选择；不自动搭配成新造型。下载后再查原包许可证、贴图、拓扑、独立部件、绑定、变形和披风头发；保留原件到 `art-library/sources/3d/characters/`，适配工程到 `art-work/3d/characters/`。本轮只有记录，未生成、未下载模型、未修改动作库、未提交其他会话内容。
