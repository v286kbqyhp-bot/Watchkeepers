# 铰链、锁扣与轻木纹审阅

2026-11-29，作者看过 Codex 与 Gemini 找到的细节参考后，明确本轮只给盒子增加铰链和锁，柜体稍加纹理。当前实机图为 `godot-full-1280.png`，局部放大为 `godot-box-detail.png`。作者随后评价「这个版本就不错了」，认可本版外观作为后续部件的基础。认可记录与对应原件、法线及预览校验值保存在 `approval.json`。

## 本轮原件

- `../display-box-v4/`：左右一对黄铜铰链，包含连接叶片与圆柱转轴；前沿中央新增带锁孔的黄铜锁板。五金各有独立底色与法线原层。盒身、盒盖、软包及支脚的十个完整部件与 v3 逐像素相同。
- `../counter-v7/`：在原部件底色中增加低反差、顺板材方向的木纹色簇。柜体轮廓、结构及几何法线沿用原件。
- 两者均通过原生 Pixelorama 1.2.4 的 `Project`、`PixelLayer`、`PixelCel`、`DrawingAlgos`、`OpenSave.save_pxo_file` 保存；可编辑作者脚本一起保留。未从概念图或实物照片裁切像素。

每套包含装配 `.pxo`、法线 `.pxo`、完整部件 `.pxo` 与完整部件法线 `.pxo`。底色和法线逐层导出到 `parts/`、`normals/`，未遮挡部件在 `complete-parts/`、`complete-normals/`。底色只记录材料颜色和纹理，光照、接触暗线及受光边仍由 Godot 实时计算。

五金细节参考已展示的 [JB593 橡木红绒盒](https://www.theoldjewelleryboxshop.co.uk/item/Beautifully-Refurbished-Oak-Antique-Jewellery-Box)，木纹组织参考 [Saint11 / Pedro Medeiros 的 Wood 图例](https://saint11.art/img/pixel-tutorials/Wood.gif)。实物照片仅作观察，复用许可未核实；Saint11 教程系列为 [CC BY 4.0](https://github.com/saint11/Saint11Tutorials)。本次原件为 AI 辅助的 Pixelorama 原生分层绘制。

## Godot 审阅

沿用前版八格摆放和四档照明。将新锁板与铰链归入五金材质，并适度提高五金的环境照明下限，保留正常尺寸下的锁孔可读性；五金的曲面明暗仍来自法线。木柜与绒面沿用前版程序材质。此目录是独立审稿入口，未正式替换 `game/shop` 中的柜台资源。

在仓库根目录运行：

```sh
godot --headless --path game --script ../docs/art/shop/counter-material-review-v3/verify_sources.gd
godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-material-review-v3/review_counter.gd
COUNTER_MATERIAL_LIVE=1 godot --path game --rendering-method gl_compatibility --script ../docs/art/shop/counter-material-review-v3/review_counter.gd
```

本机 `godot` 的可执行文件为 `/Users/a488/Desktop/Godot.app/Contents/MacOS/Godot`。最后一条保留窗口。`0` 恢复材质预览，`1` 查看纯底色，`2` 查看照明色阶，`3` 查看法线；左右方向键切换检查光向。

原件制作环境沿用 `/tmp/16days-counter-authoring-20261128/`，入口为 `author_display_box_v4.tscn` 与 `author_counter_v7.tscn`，使用完整原生 Pixelorama `Main.tscn`。可编辑 `.pxo` 产物已保存在仓库，日常查看无需该临时环境。

`native-validation.json` 回读原生 PXO、所有导出层、语义名称、透明边界与法线精度，并核对本轮修改范围；`validation.json` 核对八个实例的摆放、法线来光响应、四档照明、原始像素整数放大和无光照逐像素一致性。两项均为 `failures=[]`；技术报告中的待审字段保留核对当时的状态，随后取得的作者视觉认可单独记录在 `approval.json`。
