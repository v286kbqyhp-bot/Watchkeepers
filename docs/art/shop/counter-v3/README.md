# 柜台加高与弱透视 · Godot 效果待复审

作者随后指出本版左右不对称，当前修正见 [counter-v4](../counter-v4/README.md)。本目录保留为上一版对照。

2026-11-28，作者查看 Godot 运行画面后，要求柜台再高一些、透视不要那么重。本版沿用已确认的正面角度、两排四格和配色，增加柜体高度并减弱柜格向后收拢的幅度，供实际窗口中复审。

- 原像素画布仍为 560 × 224，柜体可见高度从 136 增至 166 像素，约增加 22%；宽度保持。
- 中层抬高一半增量、上沿抬高全部增量，保留板材本身的厚度。未在 Godot 中直接拉伸旧图片。
- 绘制视点由前方 10 个相对单位后移到 24 个，柜格后沿宽度约为前沿的 94%，向后收缩变缓，仍保留内侧板和层板纵深。
- `HEIGHT_GAIN = 0.40` 是绘图相对高度增量，不代表米；`CAMERA` 只控制像素原件的形体投影，不是 Godot 中的场景相机。

`counter.pxo` 是当前视角的 12 层装配原件；`counter-complete-parts.pxo` 保留 13 个完整部件原件，默认仅显示台面。`parts/` 与 `complete-parts/` 分别保存对应的透明导出，`counter.png` 为透明合成图。

`author_counter.gd` 运行于 Pixelorama 1.2.4 原生环境，通过 Project、PixelLayer、PixelCel 与 OpenSave 保存分层文件；不是逐点鼠标手绘。少量实色区分各面，没有灯光、AO、投影或光照渐变，法线和其他商店部件仍按后续步骤推进。

当前 Godot 入口为 [counter_preview.tscn](../../../../game/shop/counter_preview.tscn)，使用原层逐字节复制的贴图与整数倍率显示。运行截图见 `godot-preview-1280.png`，技术核对见 `validation.json`、`godot-validation.json`；这些核对不代替作者的视觉确认。

上一版 [counter-v2](../counter-v2/README.md) 保留用于对照。结构参考继续沿用作者选择的 [Scott Landon Antiques 开放式木柜](https://www.scottlandonantiques.com/products/antique-french-shop-apothecary-oak-counter)，未复制照片像素。纹章、战场和其他原有内容未参与此次修改。
