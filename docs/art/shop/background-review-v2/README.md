# 连续货架与实时烛光审阅 v2

作者后续已否定本版的去柱加宽、露底与纹理效果；本页保留为历史审阅。当前按作者重新确认的原货架结构制作 [v3](../background-review-v3/README.md)。

2026-11-29，按作者对 v1 的反馈调整。此版为独立 Godot 审阅场景，尚待作者视觉确认，未接入营地、未提交或发布。

![Godot 实际组合](shop-1280.png)

[实时烛火与光影录像](real-time-lighting.gif) · [吊灯近景动画](candle-closeup.gif) · [Pixelorama 原件打开记录](pixelorama-editor.png)

## 本次变化

- 将 Quaternius `Shelf_Arch` 的原始中段横向加宽，仅保留原有两端立柱。横架连续，未增加替代几何体；原包、原模型与原贴图保留。
- 修正转换器把全不透明物体误放进透明渲染队列的问题。原先后板会盖住部分前层板，造成部分道具悬空的观感。现在按正常深度遮挡输出部件。
- 54 件陈列物的最低不透明脚点逐件落在可见的层板顶面。顶面依据实际网格几何面输出，不以贴图纹理或平滑法线猜测。
- 顶部沿用同包 `Stall_Empty` 原有棚布三角面，作为独立棚顶底色与法线。灯附近更亮、两端更暗由实时光源计算。
- 柜台、八只空盒和背景改用同一 CanvasItem 法线照明。取消旧柜台 Shader 额外的程序接缝暗线、边缘提亮；降低法线强度，保留原有造型、底色和法线源文件。
- 右侧保留 92 原生像素（2×显示时 184 像素）作为按钮区；设置、粉尘、买卖和刷新各留命名区域。当前没有按钮图案、文字、商品或店主。

## 打开

在 Godot 4.7.2 中打开 `game/shop/background_review.tscn`，按 F6。默认窗口 1280×720，内部 640×360，最近邻整数倍率显示。

- 空格：同时暂停／继续火苗与照明。
- S：比较开启／关闭实时投影。
- 1：查看未照明底色；N：查看法线；0：恢复实时效果。

场景仅依赖 `game/shop/background_review/` 内的资源，不改变正式主场景。

## 实时算法与许可

- 软阴影采用 [Godot 原生 PointLight2D / LightOccluder2D / PCF13](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)。遮挡轮廓通过 Godot `BitMap.opaque_to_polygons` 从独立物件透明轮廓取得。背景墙接收杂货投影，柜体接收盒子投影；分开接收／遮挡掩码，避免 2D 物件自身被整片压黑。
- 法线通过 [CanvasTexture 与 NORMAL_MAP](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/canvas_item_shader.html) 接入。玻璃、木头和绒面本轮共用克制的漫反射，不添加塑料高光。
- 火苗使用 Loop_Box 的 [2D Fire](https://godotshaders.com/shader/2d-fire-2/)（CC0 1.0）中噪声滚动、正弦横摆及沿高度衰减的代码思路；缩小为八处烛芯上的像素火苗。只复用代码，没有使用该页面的图片或视频素材。[原码、许可和来源记录](../../../../art-library/sources/shared/shaders/loop-box-2d-fire/)。
- Godot 内置 [FastNoiseLite](https://github.com/Auburn/FastNoiseLite) 提供连续噪声，联动灯强与灯位。一个吊灯合并为一处主光源，按五种接收掩码分组；不是五盏额外可见灯。

灯光、软阴影、火苗和亮度变化均在运行时计算，没有保存进底色或法线。来源 BaseColor 的手绘明暗范围已压缩为少量材质变化，但无法从原图严格区分每一笔是颜料还是原作者的明暗强调；不将其宣称为测量取得的纯反照率。此版主要供作者核对整体风格、摆放和动态照明。

## 可编辑文件与复现

- [工作目录](../../../../art-work/2d/environments/shop-background-v2/)：背景底色与法线各 57 个原层；部件库底色与法线各 27 个原层。四份 `.pxo` 已用 Pixelorama 1.2.4 原生保存、重新打开，按图层名核对像素与合成 PNG。
- 柜台与盒子继续使用 `counter-v7`、`display-box-v4` 的已确认 Pixelorama 原件。认可记录中的原件与法线 SHA-256 全部保持不变。
- [转换脚本](../../../../art-work/3d/environments/quaternius-fantasy-props-standard/export_structure_v2.gd)：沿选定原模型派生、输出未照明底色、配准相机空间 OpenGL 法线、几何深度与层板支撑掩码。
- `build_layout.py` 仅组合既有部件和检查落点，需 Pillow；没有绘制替代美术。
- `import_pixelorama.gd` 需 Pixelorama 1.2.4 源码工程运行；`capture_review.gd` 和 `check_shadow_motion.gd` 用正式 `game/` 为路径根执行，需真实图形渲染。

## 已检查与待确认

[Godot 检查](validation.json)：底色组合像素差异 0、整数放大差异 0、运行时 3D 网格 0、暂停前后像素差异 0。开关实时投影及移动光源会实际改变场景。

[动态投影复查](shadow-motion-validation.json)：暖机后的首帧与主截图一致；背景及前景的投影都会随烛光变化；相同时间重复渲染差异 0。

[层板支撑](../../../../art-work/2d/environments/shop-background-v2/support-validation.json)：54 件道具最低脚点均有层板承托，未检出悬空脚点；右侧按钮区没有道具或柜台占用。

[Pixelorama 回读](../../../../art-work/2d/environments/shop-background-v2/pixelorama-validation.json)：四份原件共 168 个图层按名读回，像素及合成均相符。工具运行时出现过滚动容器 UI 提示及退出时的 GL 资源清理警告；与文件回读结果分开记录。Godot 商店审阅运行日志没有对应错误。

本机 Mac 图形路径已检查；Windows 未验证。柜体与后景的最终风格、亮度和烛火幅度仍由作者审阅，不把技术检查通过当作视觉认可。
