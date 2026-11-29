# 柜台左右对称修正 · Godot 效果待复审

作者看过本版后同意继续盒子。后续要求补封闭背板及柜台法线，当前版本见 [counter-v5](../counter-v5/README.md)。

2026-11-28，作者指出柜台左右不对称。检查发现上一版仅有右侧端框，且正负 X 内侧面的底色处理不同。本版补齐成对端框，统一内壁底色与木纹，再按部件语义配对，对齐原生图层的左右像素。

沿用上一版加高后的 166 像素柜体、正面角度、水平横档和弱透视，两排四格结构与配色方向保持。当前仍只审阅空柜本体。

- `counter.pxo`：13 层可见装配原件；`counter-complete-parts.pxo`：14 个完整部件原件。
- `parts/` 与 `complete-parts/`：分别对应可见图层和完整部件的透明 PNG。
- `author_counter.gd`：在 Pixelorama 1.2.4 原生环境中使用 Project、PixelLayer、PixelCel 与 OpenSave 制作和保存，不是逐点鼠标手绘。
- `pixelorama-source-editor.png`：保存后重新打开原件的编辑器画面；`layer-review.png`：全部完整部件联系表。
- `validation.json`：回读全部原生图层，与各部件 PNG 及合成 PNG 逐字节核对；通过语义名称配对核对左右镜像。
- `godot-validation.json`：真实图形渲染中检查 1280 × 720 与 960 × 540 两种窗口的整数缩放、分层组合及左右镜像。

Godot 入口为 [counter_preview.tscn](../../../../game/shop/counter_preview.tscn)。运行贴图直接复制本版原层，不在运行时用镜像 Shader 掩盖原件问题。`godot-preview-1280.png` 为实际渲染画面。源文件与技术检查不代替作者的视觉确认。

本版仍没有光照、AO、投影或渐变；法线、珠宝盒、商品、价签、锁和其他商店部件未进入本次修改。结构参考继续沿用作者选择的 [Scott Landon Antiques 开放式木柜](https://www.scottlandonantiques.com/products/antique-french-shop-apothecary-oak-counter)。上一版 [counter-v3](../counter-v3/README.md) 保留用于对照。
