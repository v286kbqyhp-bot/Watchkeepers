# 商店原货架与木纹适配工作 v3

以作者确认的截图为基础，保留原货架与立柱，调整摆放；前柜采用同源木纹和配色。见 [实机审阅](../../../../docs/art/shop/background-review-v3/README.md)。

- `sprites/`：原尺寸货架与既有杂货、原棚布及最底层天花板的未照明底色／配准法线。
- `counter/`：十四个柜体部件适配后的底色与法线、清单；原认可文件保留在 `docs/art/shop/counter-v7/`。
- `background-pigment.pxo` / `background-normal.pxo`：各 84 层。
- `counter-pigment.pxo` / `counter-normal.pxo`：各 14 层。
- `wood-source-patches.pxo`：2 层，取样位置见 `counter/manifest.json`；不横向拉伸木纹。
- `author_pixelorama.gd`：在 Pixelorama 1.2.4 源码工程中执行的原生原件适配、保存和逐层回读脚本；`pixelorama-validation.json` 为实际结果。
- `build_layout.py` / `support-validation.json`：只组织现有部件，检查层板支撑与立柱避让。
- `capture_review.gd` / `check_shadow_motion.gd` / `check_artifacts.py`：实际运行、动态投影与独立原件对照，Python 检查需要 Pillow。Godot 检查以 `game/` 为路径根，需真实图形渲染。
- `write_motion_pixelorama.gd`：仅将实机帧导出为审阅 GIF，输出不是游戏底色素材。
- `author-reference.png`：作者提供的组合截图，仅作结构与细节参考。

Quaternius 原始包和 CC0 许可位于 `art-library/sources/3d/environments/quaternius-fantasy-props-standard/`。当前为工作审阅，未提交／发布，最终外观待作者确认。
