# 柜台底色与法线来源

2026-11-28，作者要求补上封闭背板并交付柜台法线。基于已确认的 counter-v4 增加独立背板；原有不透明柜体像素不变。两排四格、高度、弱透视和左右对称保持。

- 底色原件：`docs/art/shop/counter-v5/counter.pxo`。
- 法线原件：`docs/art/shop/counter-v5/counter-normal.pxo`。
- 完整部件与法线原件：`counter-complete-parts.pxo`、`counter-complete-normals.pxo`，位于同一来源目录。
- PNG 逐字节复制原层；每个 Sprite2D 使用对应 CanvasTexture 的 diffuse_texture 与 normal_texture。
- 画布 560 × 224，共用锚点，最近邻采样，OpenGL +X/+Y/+Z 法线；无纹理光照、AO 或投影。
- 默认柜台预览展示无光照底色；`counter_normal_preview.tscn` 单独检查运行时法线打光。

| 部件 | 底色 SHA-256 | 法线 SHA-256 |
| --- | --- | --- |
| 底座 · 整块承托与前沿 (`base`) | `f9c6b29db99a875ac16c2b4d1f81c7838c8291b2a856ec59bcf3e2b20cb63b25` | `8d305c0c8745b2257e992b346b0b2a671399e98affd3551def56aa4f50d9ab47` |
| 下层底板 · 有深度的水平板 (`lower_floor`) | `22fef7d24937319c524d3a55f6c8e42f625e8ad20727a398ff85d6ed0ff01472` | `c1fcfa5766bb7358bdd6c824da9c8874152a24c94cfc314c2f6818bae164659c` |
| 左侧板 · 完整厚板 (`left_side`) | `a569cd630a73ebdcf97631b1e0403bb813f08c4e08533a8c5f5cf077c6b641b0` | `56576dbe6e2a3ee92b88a1e9c1b17abd4022547bce1bfd485f4424253428a287` |
| 纵向隔板 · 1 (`divider_1`) | `ab82d13f3cb2985a49bb4ab7109582b3ed80586be1bb5fdb80e18d84bc9d1949` | `fbfb96cf965c00e0010b8e548bbd70fa18b9bc417e61f27f1c172b32589f88cc` |
| 纵向隔板 · 2 (`divider_2`) | `a6a89fb5391f20e5a9dd0f604c00a478c448e83febb9bb130d12159d2a939d03` | `c6ed43936ab3e3f7d35b5b7720716a0e50eccd6985da8e7374df5f8f4c146c28` |
| 纵向隔板 · 3 (`divider_3`) | `aafd4a9fa6d4317c7d8e68e71dec7a1275b4d1c3bc92c3aa67a92f72f34f6386` | `3971b658f2775c81501fd81496c9f47c2047df665755b91b83eca42d30337962` |
| 右侧板 · 有厚度的端板 (`right_side`) | `0a03100689c310d7bc99f5dced0dfcc0e29da47c98dae9f982ea9a41cdd17e4b` | `140ac6d83f9db445df2edc50f8706dc3d8a9001431b0878d5af4deac02203c72` |
| 中层板 · 前后贯通的板面 (`middle_shelf`) | `eafa6891f0ef51f91d7cfedfa1eb6ba1ce02f89f7a3234d37f075d07fff9f9b4` | `c5441320122d9439d3b991ae39830f620b454b49f9467dd29d2daae4b534e9fe` |
| 背板 · 整面封闭木板 (`back_panel`) | `f368ee748e87f387c17afc982abe1f01a3d9c7524bf9bccd878feff657e417de` | `6741333e25e2ad775cb1e1aae8a7047d3d82d800f8b546a23e59879c110e4a2f` |
| 台面下横梁 · 木材厚度 (`front_beam`) | `6140e2e455dbf7e6b216859a31a3e83bf83eb10d089ac450452536d081d08ba6` | `74511292120674c522c4bd8beb56a819eeb3facd709031b7107b423502350b3c` |
| 左侧框 · 榫接边框 (`left_end_frame`) | `23eccafa3db05f18d536f78b4b3869210d95ed79843dcd9a64d471ceed72b812` | `4a9684665dd36391036f9ddd39c4a23cfff469dcf309859a802c0f4eb0a2d7ab` |
| 右侧框 · 榫接边框 (`right_end_frame`) | `21253db81df55acaf377895cda0aca0fc9555726ebe022c4686f5c229433a616` | `fd92d52d9953cfe90628614d3f5ddeb297773a674791010c5b4e364d99b54bfa` |
| 台面 · 整块厚木板 (`tabletop`) | `1145a1f5a7c9f01fb864eb9ee8eb143b92a2abc37bc79ca3a0f88b7c651c1c7a` | `f8e33f79f05dc51538511513aa0794019a88416bf396726e7b97c04b3e831ea0` |
| 台面收边 · 下沿木线 (`top_rim`) | `62e5688113a0a64957dff44eb866fdfdfd960473ee9128d3fcf174d5fd2ee37c` | `cdb89c7c558b905a21237bcf7e4f63d09efa0d499f67ce35bbf114a0b58d7047` |
