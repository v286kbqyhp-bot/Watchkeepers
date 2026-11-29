# 封闭背板与柜台法线 · 待作者复审

2026-11-28，作者要求先暂停盒子，给柜台封上后背板并交付法线。本版基于已确认对称修正的 counter-v4，只增加一块独立背板；原有不透明柜体像素不变。保留正面水平角度、加高后的 166 像素柜体、弱透视与两排四格。

| 文件 | 内容 |
| --- | --- |
| `counter.pxo`、`counter.png` | 14 层可见柜体底色及透明合成图 |
| `counter-normal.pxo`、`counter_normal.png` | 对应 14 层法线及透明合成图 |
| `counter-complete-parts.pxo` | 15 个未遮挡裁切的完整部件原件 |
| `counter-complete-normals.pxo` | 对应完整部件法线原件 |
| `parts/`、`normals/` | 可见部件逐层底色与法线 PNG |
| `complete-parts/`、`complete-normals/` | 完整部件逐层底色与法线 PNG |

全部画布为 560 × 224，共用锚点，底色与法线透明边界逐像素相同。法线直接来自柜体几何面的朝向，转换到 OpenGL +X/+Y/+Z 坐标，没有把底色明暗当作高度生成凹凸，也没有往底色写入灯光、AO 或投影。当前法线描述板材几何面，不包含木纹的细微凹凸。

`author_counter.gd` 在 Pixelorama 1.2.4 原生 Project、PixelLayer、PixelCel 和 OpenSave 中保存原件，为脚本辅助制作；不是逐点鼠标手绘。`pixelorama-source-editor.png` 是保存后重新打开底色原件的画面，`layer-review.png` 按清单顺序逐行显示完整部件底色与法线。

Godot 使用每部件独立的 CanvasTexture 绑定底色与法线，默认 [counter_preview.tscn](../../../../game/shop/counter_preview.tscn) 显示无光照底色。[counter_normal_preview.tscn](../../../../game/shop/counter_normal_preview.tscn) 使用运行时白色移动光检查法线，没有额外 HUD；这是材质检查场景，不代表商店灯光方案已经定稿。

法线贴图导入已关闭透明边缘 RGB 扩散，保留原始像素；不翻转绿通道，不生成 mipmap。检查场景已核对 14 张导入法线与源 PNG 逐字节一致。

验证记录为 `validation.json` 与 `godot-validation.json`。源文件回读与真实图形验证入口：

```sh
godot --headless --path game --script ../docs/art/shop/counter-v5/verify_sources.gd
godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-v5/verify_godot.gd
```

检查范围包括原生全部底色和法线层与 PNG 一致、透明轮廓、法线长度与左右方向、底色对称、运行时导入一致，以及灯光从左右／上方移动后的实际表面响应。未将阴影投射或用户视觉接受纳入技术检查的通过结论。

法线坐标与 CanvasTexture 接法依据 [Godot CanvasTexture 文档](https://docs.godotengine.org/en/stable/classes/class_canvastexture.html)，移动灯检查依据 [Godot 2D 灯光文档](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)。柜体结构继续沿用已选参考；本次增加背板依照作者的新要求。
