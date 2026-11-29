# A 型翻盖陈列盒 · 红绒凸起软包样稿

2026-11-29，作者选择带盖陈列盒参考 A，并要求上盖也采用绒毛质感、软包凸起。本版保留浅木盒、盒壁和开盖结构，将参考中的玻璃盖改成红绒软包。当前只交一只空盒，像素造型、绒面和鼓起程度待作者视觉确认。

参考为 [London Fine 18.7200 开盖木盒](https://www.londonfine.co.uk/products/vintage-countertop-display-case-english-pine-shop-showcase-cabinet-late-20th)。照片仅供结构研究，未复制照片像素。其可支起摆放的结构用于盒身轻微倾摆；成品仍使用正面无左右偏转的视角。

| 文件 | 内容 |
| --- | --- |
| `display-box.pxo`、`display-box.png` | 10 个可见原层及透明底色合成图 |
| `display-box-normal.pxo`、`display_box_normal.png` | 对应法线原层及透明合成图 |
| `display-box-complete-parts.pxo` | 12 个完整部件，包括被盒身遮住的支脚 |
| `display-box-complete-normals.pxo` | 对应完整部件法线原件 |
| `parts/`、`normals/` | 可见部件逐层 PNG |
| `complete-parts/`、`complete-normals/` | 未遮挡裁切的完整部件 PNG |
| `layer-review.png` | 按 manifest 顺序逐行显示完整底色与法线 |

全部部件共用 128 × 80 画布和锚点。软包使用圆角矩形弧面，中央鼓起，边缘收拢，并带少量角部压褶。上盖和盒底软包分别保留独立原层；弧面使用平滑法线，绒毛方向使用很小的非周期扰动。底色仅有材质本色与少量纤维色差，没有光照渐变、AO、投影或高光。软包的明暗变化全部由 Godot 运行时计算。

`author_display_box.gd` 在 Pixelorama 1.2.4 原生环境中通过 Project、PixelLayer、PixelCel、OpenSave 制作并保存分层文件，为脚本辅助制作，不是逐点鼠标手绘。代码只复用已核对的像素投影、分层保存和法线输出流程；盒体和软包按本次已选参考与修改要求重新制作。

可调字段使用绘图相对单位，不代表米：`LID_PAD_RISE = 0.14` 为上盖软包中央相对边缘的凸起量，`FLOOR_PAD_RISE = 0.065` 为底垫鼓起量；`LID_OPEN_DEGREES = 110` 控制开盖角度；`POSE_DEGREES = 7` 控制盒身支起倾摆角度。调整后需要重新导出原层与法线，并重新核对运行画面。

`review_display_box.gd` 读取样稿 PNG，与已存在的柜台临时组合。未修改柜台资产或把盒子加入正式商店。灯光在原生像素分辨率的 SubViewport 内计算，再最近邻整数放大，保持光照的像素尺度。材质关闭镜面反射，检查光为白色移动光；它是结构与法线审阅，不是商店灯光定稿。

```sh
# 生成当前样稿的 Godot 近景、柜格试摆与左右光照截图。
godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/display-box-v2/review_display_box.gd

# 回读全部原件，核对底色／法线、软包弧面与实际运行画面。
godot --headless --path game --script ../docs/art/shop/display-box-v2/verify_artifacts.gd

# 保持近景窗口运行，观察软包随移动光变化。
DISPLAY_BOX_LIVE=1 DISPLAY_BOX_CLOSEUP=1 godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/display-box-v2/review_display_box.gd
```

`godot-box-padded-4x.png` 为实际运行光照近景，`godot-one-box-1280.png` 为柜格内单件试摆，`godot-box-unlit-4x.png` 为关闭灯光后的底色。`validation.json` 记录原件回读、轮廓、法线单位长度、凸起法线方向、无光照组合和左右移动光的检查结果；技术检查不代替作者视觉确认。
