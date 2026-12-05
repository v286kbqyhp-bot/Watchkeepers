# 采集格矿晶素材

源图是《御前会议》的青蓝水晶透明层。取原图 `(604, 41)` 起的 `43×75` 像素区域，最近邻缩到 `18×24`。按列裁短底端，压暗与地面相接的两行，并沿用采集器原阴影色。成品为 `32×34` 透明 PNG，格心锚点为 `(16, 26)`。原插图源自作者选定的 AI 概念，战场裁切与导出由 AI 辅助实现。[原始透明层](../../comics/imperial-council-v2/godot-preview/components/layer-33.png) · [水晶概念记录](../../../../docs/art/comic/crystal-review-20261203/README.md)

```sh
godot --headless --path game --script ../art-work/2d/environments/crystal-deposit/bake_crystal_deposit.gd
```

- 源层 SHA-256 `9d3ed3b631b0c56380f4b37098cf9615e70fae15c84c32e7ac806a7b55323f80`
- 成品 SHA-256 `933eb67968d846d818ec74e414d99d0c22c24546faadd1394d676312893e7f19`。 [战场贴图](../../../../game/battle/art/terrain/crystal-deposit.png)
- 实机已核对部署、落位遮挡和撤离，造型可在当前试玩中审阅。 [实拍对照](../../../../docs/reviews/battle-transfer/README.md)
