# 原货架结构与同源木纹审阅 v3

2026-11-29，按作者提供的截图及随后确认的六项修改制作。v2 的加宽去柱方案已停止；本版供作者审阅，尚未正式采用、提交或发布。

![Godot 实机](shop-1280.png)

[烛火与投影实机录像](real-time-lighting.gif) · [吊灯近景](candle-closeup.gif) · [Pixelorama 原层打开记录](pixelorama-editor.png)

## 本次落实

1. **保留原货架。** 使用 Quaternius `Shelf_Arch` 的原几何、UV 和 160×206 原尺寸部件，重复摆放五组，保留全部立柱。没有引用 v2 的 `WideShelf` 加宽件。
2. **按层板摆货。** 顶层与下层陈列，中层所有物件完整边界避开立柱；共 77 件，最低不透明脚点逐件对照原网格顶面掩码。沿用既有物品与排列顺序，放不下的物件不挤到木桩上。
3. **最底层放顶部背景。** 从同包 Stall_Empty 原棚布按原几何／UV 尺度取得独立像素部件，取不透明区域，以原像素尺度铺为 640×200 的天花板背景。它在货架、杂货与灯具后面，覆盖上方全部空位。
4. **吊灯、火苗、照明分开。** 吊灯是一张独立贴图；八处火苗为独立效果层；实时法线照明与投影单独管理。货架层板下的投影有独立接收区域，随烛光变化，底色与法线不保存照明。
5. **前柜复用同源配色与木纹。** 在 Pixelorama 内从原尺寸货架提取竖向木板与横向板条纹理，以原像素尺度填入前柜十四个部件。各部件轮廓保持不变，法线保留原结构并加入少量同源木纹细节。盒子继续使用已确认的原件。
6. **下移背景消缝。** 背景货架相对 v1 下移 10 原生像素，下缘由前柜遮住；柜台接合行逐像素检查没有露底。右侧交易按钮区域继续保留，不制作按钮或文字。

## Godot 入口与独立节点

打开 `game/shop/background_review.tscn` 后按 F6。内部 640×360，以最近邻整数倍率显示，默认窗口 1280×720。空格同步暂停／继续烛火与光影；S 比较投影；1 查看底色，N 查看法线，0 恢复实时效果。

运行时 `content` 下有独立的 `CeilingBackground`、`Shelves`、`ShelfShadowEffects`、`Stock`、`ForegroundCounter`、`Chandelier`、`CandleFlameEffects`、`LightingAndShadows` 和 `UIReserved` 节点。它们由 `review.gd` 和 `layout.json` 生成。Shader 保存在独立 `.gdshader` 文件内，不画进 Pixelorama 色层。

软阴影沿用 [Godot PointLight2D / LightOccluder2D / PCF13](https://docs.godotengine.org/en/stable/tutorials/2d/2d_lights_and_shadows.html)。层板遮挡来源于原部件的几何顶面数据；杂货与盒子的遮挡使用原透明轮廓。火苗沿用 Loop_Box 的 [2D Fire](https://godotshaders.com/shader/2d-fire-2/) CC0 代码适配，噪声联动真实灯位和灯强；未使用该页面的图片。一个吊灯按六种接收掩码管理光照，不是新增六盏可见灯。

## 可编辑原件与检查

工作目录：[shop-background-v3](../../../../art-work/2d/environments/shop-background-v3/)。

| 原件 | 图层 |
| --- | --- |
| `background-pigment.pxo`、`background-normal.pxo` | 各 84 层，天花板、五组原货架、77 件物品和独立吊灯 |
| `counter-pigment.pxo`、`counter-normal.pxo` | 各 14 层，柜体部件原轮廓与新的同源木纹 |
| `wood-source-patches.pxo` | 2 层，原货架取样的竖板及横档；未缩放纹理 |

五份文件共 198 层已通过 Pixelorama 1.2.4 原生保存、重新打开、按名称逐层回读及合成检查。软件退出时仍记录了一项 20 KB 的 GL 资源清理警告；文件回读与 Godot 场景运行分别检查，不把退出警告当作文件损坏或忽略记录。

- [运行检查](validation.json)：底色画面与独立 Pixelorama 背景、柜体及已确认盒子原图比较，另检查实际节点数量、整数放大、实时投影和暂停。
- [资产与摆放检查](artwork-validation.json)：原尺寸货架未改变；前柜轮廓、逐像素木纹取样及法线有效；上方背景、柜台接合、木柱避让以及动态投影复查。
- [原件回读](../../../../art-work/2d/environments/shop-background-v3/pixelorama-validation.json)与[逐件支撑](../../../../art-work/2d/environments/shop-background-v3/support-validation.json)。

柜台与盒子的旧认可源文件没有覆盖。本版柜台配色／木纹变化保存在新工作目录。原素材 BaseColor 中的手绘明暗范围经过压缩，仍保留材质变化，不宣称取得严格测量反照率。程序照明和投影没有烘焙进底色。

本机 Mac / Godot 4.7.2 已运行；Windows 未验证。整体外观及动态幅度仍待作者确认。
