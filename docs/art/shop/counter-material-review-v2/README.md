# 柜台与翻盖软包盒：材质复审

2026-11-29，按作者要求只读 Antigravity 会话 `61acfd35-2a72-4fed-b5f2-02c94151c8e0` 的柜台修改建议。采用其中关于材质色阶、冷暖、接缝与像素边缘的意见。Gemini 提出的无盖单面托盘会改变作者已选结构；作者再次明确选择「保留翻盖软包盒，加宽并把盒盖放平一些」。本版保留翻盖和上下两块凸起绒垫。

本目录是待视觉审核的独立 Godot 审阅，不替换 `game/shop` 的既有正式资源。当前仍只展示柜台与八个空盒，不加入商品、文字、价签、锁或店主。整体效果尚未由作者确认。

## 原件与结构

- 柜台：`../counter-v6/`。沿用 v5 的几何、封闭背板、正面视角与左右对称关系；更新木材底色和顺纹色簇，删除旧版画在底色中的深色描边。14 个可见层，15 个完整部件。
- 陈列盒：`../display-box-v3/`。原件由 78 × 54 像素的旧轮廓改成约 100 × 40 像素的宽低轮廓，盒盖向后放低，保留木盒、合页与两块红绒软包。底色只含酒红色颜料及少量成簇纤维纹理。10 个可见层，12 个完整部件。
- 两套底色与法线均在原生 Pixelorama 1.2.4 环境创建，通过 `Project`、`PixelLayer`、`PixelCel`、`DrawingAlgos` 与 `OpenSave.save_pxo_file` 保存。作者脚本和完整原件一起交付。没有裁切概念图像素，也没有导入参考照片作为原件。
- 每套包含装配底色 `.pxo`、装配法线 `.pxo`、完整部件 `.pxo`、完整部件法线 `.pxo`；对应 PNG 在 `parts/`、`normals/`、`complete-parts/`、`complete-normals/`。完整部件文档默认只显示一个部件，以免完整背板遮住其他原件；可逐层开关查看。

Pixelorama 私有源环境为 `/tmp/16days-counter-authoring-20261128/`，上游源版本为 `f3cb9ab2065042ba6b31beee4204221ff9006d50`。运行对应的 `author_counter_v6.tscn` 或 `author_display_box_v3.tscn` 可重现本次作者脚本，不依赖 Python 绘图。正式 `.pxo` 与导出文件均已存入仓库目录，不依赖临时环境才能打开。

结构参考仍为作者已选的 [Scott Landon 木柜](https://www.scottlandonantiques.com/products/antique-french-shop-apothecary-oak-counter) 和 [London Fine A 型展示盒](https://www.londonfine.co.uk/products/vintage-countertop-display-case-english-pine-shop-showcase-cabinet-late-20th)。照片仅用于观察结构，未作为游戏贴图；照片许可未核实。

## 程序材质

`pixel_material.gdshader` 在原始 560 × 224 像素分辨率处理所有表面，然后最近邻放大，不混合连续光照渐变：

- 用每件原层对应的 OpenGL 法线和统一来光方向计算四档照明。
- 木材受光档偏暖，阴影档偏紫褐；背板与层板内侧通过运行时的语义分类降低受光。
- 绒面限制最亮档，只在少量卷边允许局部受光；不计算集中镜面反射。
- 从相邻部件及法线转折计算一像素接触暗线和断续受光边。它们可在运行时关闭，未画入底色。
- 运行时重新组合的法线与部件 ID 图仅记录方向和部件归属，不含光影颜色。这里的接缝暗线是风格化近似，不等于完整三维 AO 或物理投影。

参考原理来自 [Saint11：Basic Shading](https://saint11.art/pixel_art_articles/article4/)、[Basic Color Theory](https://saint11.art/pixel_art_articles/article6/)、[Cluster Sketching](https://saint11.art/pixel_art_articles/article2/) 和 [Godot CanvasItem Shader 文档](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html)。四档阈值与配色是本版待审参数，并非教程规定的数值，也不代表作者已经认可观感。

## 运行

在仓库根目录使用 Godot 4.7.2：

```sh
godot --headless --path game --script ../docs/art/shop/counter-material-review-v2/verify_sources.gd
godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-material-review-v2/review_counter.gd
COUNTER_MATERIAL_LIVE=1 godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-material-review-v2/review_counter.gd
```

本机可将 `godot` 换成 `/Users/a488/Desktop/Godot.app/Contents/MacOS/Godot`。最后一条保留实际窗口。审阅快捷键：`0` 恢复当前材质与灯光，`1` 显示原底色，`2` 检查四档照明，`3` 显示法线，左右方向键切换检查来光。画面中不增加调试 UI。

`godot-full-1280.png` 是实际运行画面，`godot-full-native.png` 是 1 倍原始渲染，`godot-box-detail.png` 是实机局部的最近邻放大。`godot-unlit-native.png` 用于核对关闭程序光照后是否与原件逐像素一致。

`native-validation.json` 记录原生 PXO 与所有导出层的语义、像素、尺寸、透明边界、对称和法线精度回读；`validation.json` 记录八格承托范围、整数像素放大、四档照明、法线左右来光响应与无光照一致性。两者只覆盖这些可核对项目，视觉确认仍待作者审阅。
