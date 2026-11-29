# 柜台正面结构稿 · Godot 效果待审阅

作者查看本版 Godot 画面后要求加高柜台、减弱透视，当前调整见 [counter-v3](../counter-v3/README.md)。本版保留作为调整前对照。

2026-11-28，按作者选定的第一张开放式木柜结构重做；作者中途要求角度摆正，当前版本采用正面视图、水平横档、上下两排四格。作者确认正面角度与柜体结构，授权放入 Godot 查看效果。当前仅接入独立柜台预览，运行画面的整体效果仍待作者审阅。

Godot 中打开 [counter_preview.tscn](../../../../game/shop/counter_preview.tscn) 按 F6。柜台由原件的 12 个可见图层分别作为 Sprite2D 组合，使用最近邻采样和整数倍率，默认窗口 1280 × 720。原层来源与文件校验记录位于 `game/shop/art/counter/SOURCE.md`。

- `counter.pxo`：Pixelorama 1.2.4 分层装配原件，560 × 224，当前视角可见的每块实体板分别保留图层。
- `counter-complete-parts.pxo`：完整部件原件，包含各块板被其他部件遮住之前的完整形状；默认仅显示台面，各层可单独显示和编辑。
- `parts/`：当前装配视角的各部件透明导出，画布与锚点一致。后横档被遮住，装配原件不放入空图层。
- `complete-parts/`：完整部件透明导出，对应完整部件原件。
- `counter.png`：透明合成图。
- `counter-review-2x.png`：最近邻 2 倍审阅图，灰色背景仅供看轮廓与开放柜格，不在柜台贴图中。
- `manifest.json`：按部件名称记录原件、导出和当前可见图层的对应关系。
- `author_counter.gd`：制作脚本，运行于 Pixelorama 原生环境。使用一致的三维形体投影确定板件轮廓与遮挡，再保存为原生 Project、PixelLayer、PixelCel；不是逐点鼠标手绘。

本稿通过台面厚度、横向层板、整块侧板与前后纵深表达结构。背部开放，沿用所选照片；少量实色色差区分各个面。没有灯光、投影、AO、光照渐变或发光，法线尚未制作。珠宝盒、商品、价签、锁与文字留待后续逐件确认。

参考为 Scott Landon Antiques 的 [1890 Mercantil General Store Counter](https://www.scottlandonantiques.com/products/antique-french-shop-apothecary-oak-counter)。只参考结构，未复制照片像素或贴图；镜头按作者最新要求摆正，未加入照片端板上的镜面装饰。Pixelorama 源码版本为 `f3cb9ab2065042ba6b31beee4204221ff9006d50`，在独立临时工程运行，未修改纹章、战场或正式游戏文件。
