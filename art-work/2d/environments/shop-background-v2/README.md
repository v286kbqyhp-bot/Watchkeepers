# 商店背景 v2 工作源

当前审阅记录见 [背景 v2](../../../../docs/art/shop/background-review-v2/README.md)。

- `background-pigment.pxo` / `background-normal.pxo`：640×360，57 层，独立未照明部件及配准法线。
- `sprite-library-pigment.pxo` / `sprite-library-normal.pxo`：736×240，27 层，独立部件库，默认只显示加宽货架。
- `sprites/`：27 件由已选 Quaternius 原模型转换的底色、法线、几何深度、支撑数据。没有照明或投影贴图。
- `structure-manifest.json` / `export-manifest.json`：实际导出尺寸、源模型、配准检查。
- `layout.json` / `build_layout.py` / `support-validation.json`：组合、层板几何支撑点及逐件检查。
- `import_pixelorama.gd` / `pixelorama-validation.json`：Pixelorama 原生保存与按名回读。
- `capture_review.gd` / `check_shadow_motion.gd`：实际 Godot 画面与投影检查；以仓库 `game/` 为 `--path` 执行，不可加 `--headless`。

原始包：`art-library/sources/3d/environments/quaternius-fantasy-props-standard/`，Quaternius，CC0 1.0。

本目录为作者要求的可编辑审阅工作，不是正式采用或发布声明。v1 源文件与旧运行场景快照保留在相邻 `shop-background-v1/` 中。
