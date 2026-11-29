# 八格陈列盒与柔和光照审阅

2026-11-29，作者要求把陈列盒放满八个柜格，并指出原来打光生硬，要求学习像素材质的处理方法。本版只改变组合摆放与审阅灯光，复用 `counter-v5` 柜台和 `display-box-v2` 红绒软包盒，底色、原层、法线及部件比例均未修改。

上下各四只，每只保留 10 个可见 Sprite2D 部件和对应 CanvasTexture 法线。下排摆在层板可承托的表面范围内，上盖与中间横板之间有留白。没有加入商品、文字或操作控件。

## 研究与应用

- [Saint11：Basic Shading](https://saint11.art/pixel_art_articles/article4/) 讨论平面与曲面的区别、粗糙表面的高光、清晰光向及常见问题。本次据此让木板平面保持稳定的受光色块，用较弱的定向光保留软包弧面，关闭集中镜面反射。
- [Saint11：Basic Color Theory](https://saint11.art/pixel_art_articles/article6/) 讨论明暗中细微的冷暖关系。本次采用略暖的主光与轻微偏冷的环境底光，不改写原底色。
- [Saint11：Cluster Sketching and Painting](https://saint11.art/pixel_art_articles/article2/) 强调大色块与局部纹理的主次。此处用于判断整体画面，未把查阅教程等同于原件纹理已经重新设计或通过。
- [Godot：2D Lights and Shadows](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html) 提供 CanvasModulate、DirectionalLight2D、法线和像素光照分辨率说明。以下参数是将上述美术原则映射到本项目审阅场景的实现，不是教程规定的固定数值。

原来近距离、持续移动的白色点光只适合法线方向检查，不能直接充当整张商店的灯光方案。当前关闭该点光，改为固定主光与补光：

- 环境底光为 `Color(0.56, 0.57, 0.60)`。
- 主光用三个较弱的定向采样模拟较宽的来光方向，角度为 25°、45°、65°，每个能量 0.12、高度 0.75，颜色轻微偏暖。
- 反方向补光角度 225°、能量 0.04、高度 0.85，颜色轻微偏冷。
- 材质不使用集中镜面反射。光照在 560 × 224 SubViewport 中计算，再最近邻放大两倍，保留实际像素尺寸。

这是静态的材质与摆放审阅灯光，仍需作者视觉确认。没有把光照、AO 或投影画入贴图，也没有以模糊贴图代替柔和打光。

## 运行与验证

```sh
godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-arrangement-v1/review_full_counter.gd

DISPLAY_FULL_LIVE=1 godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-arrangement-v1/review_full_counter.gd
```

`godot-full-soft-light.png` 是当前实际运行截图；`godot-full-test-light.png` 保留同样八只盒子在旧检查灯下的对照。`godot-full-unlit.png` 为关闭灯光后的原层组合，`godot-soft-box-detail.png` 是实际光照中的柜格局部放大。

`validation.json` 记录八个实例、层数与法线绑定、柜框遮挡检查、无光照组合逐像素一致、整数像素光照，以及明暗分布。原检查灯与柔光的绒面亮度 P90−P10 为约 29 与 10.33；此数值仅证明反差收敛，不代替材质审美验收。
