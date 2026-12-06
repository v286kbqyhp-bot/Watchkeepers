# 宝箱 3D 模型候选

2026-12-06 按《御前会议》地图宝箱的开合用途比较三款，作者选定第 ② 款 ARTEL_3D_STUDIO 金边宝箱。项目已有 KayKit `chest_gold` 和 Quaternius `Chest_Wood` 低模。[已有素材记录](camp-assets-20261130.md)

## Poly Haven Treasure Chest

Rico Cilliers 制作的写实旧木箱，带雕花铁箍、铆钉和侧提手。作者页标注 CC0 1.0，可免费使用、修改和再分发。来源页未标注 AI 生成。[模型页](https://polyhaven.com/a/treasure_chest) · [原作者预览](https://cdn.polyhaven.com/asset_img/primary/treasure_chest.png?height=760&quality=95&v=0a748403) · [授权说明](https://polyhaven.com/license)

按官方文件清单保存 2K FBX 原件、四张 PBR 贴图，并核对上游文件大小和校验值。官方提供 FBX、Blend、glTF、USD 及更高分辨率贴图。[本地 FBX](../../../../art-library/sources/3d/environments/polyhaven-treasure-chest/treasure_chest_2k.fbx) · [授权记录](../../../../art-library/sources/3d/environments/polyhaven-treasure-chest/LICENSE.txt) · [官方文件清单](https://api.polyhaven.com/files/treasure_chest)

Blender 5.3.0 实读箱身、箱盖、左右提手和锁共五个对象及 103,330 个三角面。五件均带 UV，箱盖轴点在后沿。原件为静态闭合姿势，可用独立箱盖制作开合。四张 2048×2048 贴图均解码成功，C4D 材质仍待实机核对。[Maxon 格式支持](https://www.maxon.net/en/cinema-4d/features/supported-file-formats)

| 原始文件 | SHA-256 |
| --- | --- |
| `treasure_chest_2k.fbx` | `8ec2c3f4c7739d4496a086d0a4101563fd05d0282e83137461acb87e30dded1b` |
| `textures/treasure_chest_diff_2k.jpg` | `d3e30f10911677b72e4aa1975cae984dee80bdad30c7b6fe29cb9c1f7e3be222` |
| `textures/treasure_chest_nor_gl_2k.exr` | `3e01fca60339f6fe04895e9dbe80de98d1165708c47145573c1710b3d6c24349` |
| `textures/treasure_chest_rough_2k.exr` | `e04ccc0fe5fdf81e80c6a3c92f76c4dfd33cd73d22426654e2e8898dcca0414c` |
| `textures/treasure_chest_metal_2k.exr` | `0df36469f80a85d67ac87736d6990c9efa0ad745e6010fdb52c19f74fca3fbe7` |

## ARTEL_3D_STUDIO Treasure Chest – Open Animation

宽金边、大锁扣和粗提手勾出箱体轮廓。已从 Sketchfab 的 Original format 档取得原始压缩包，解压保留作者上传的 GLB。下载页要求署名，许可为 CC BY 4.0，允许商用和修改，发布时需附许可并标明修改。来源页未标注 AI 生成。[模型与动画预览](https://sketchfab.com/3d-models/treasure-chest-open-animation-9f3a4e2db338426dafc1ee985cfc15dd) · [作者主页](https://sketchfab.com/artel_3D_studio) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

Blender 5.3.0 实读箱身 `Corps`、箱盖 `Couvercle` 和铰链 `Couvercle_Pivot`。两块网格共 13,497 三角面，GLB 内嵌底色、法线和合并的粗糙度／金属度三张 2048×2048 贴图。`Coffre_Ouverture` 在 24 fps 下逐帧读出 192 帧，第 70 帧开至 109°，末帧回到闭合。留存作者原始文件，C4D 材质和播放待实机核对。[本地 GLB](../../../../art-library/sources/3d/environments/artel3d-treasure-chest/coffre_tresor_anim.glb) · [原始 ZIP](../../../../art-library/sources/3d/environments/artel3d-treasure-chest/treasure-chest-open-animation.zip) · [署名与许可](../../../../art-library/sources/3d/environments/artel3d-treasure-chest/LICENSE.txt)

| 原始文件 | SHA-256 |
| --- | --- |
| `coffre_tresor_anim.glb` | `004ca2fab26425b80b035979b92b523d3f29c9ff1f266544ff2588aa4bb79f11` |
| `treasure-chest-open-animation.zip` | `ff1ef361556ee21388f56b71f5d2005288b97d835033ea7e0a7fa940bbb486c4` |

2026-12-06 已用于地图拾取与战后开箱。Godot 4.7.2 读取两块网格、三张原贴图和原铰链动画。地图按 48×36 格的投影渲染，48×48 图中的接地点为 (24, 30)。奖励界面取第 1 源帧作闭合姿势，再按 12 fps 取第 17 至 85 源帧的奇数帧，显示打开与回弹。箱身与箱盖的四套 UV 坐标各自逐字节相同，Godot 使用第一套 UV 显示三张贴图。原模型、动作和贴图均保留。导出脚本、程序与验证由 AI 辅助完成。[可重跑的导出工程](../../../../art-work/3d/environments/artel3d-treasure-chest/bake.gd) · [游戏图集](../../../../game/battle/art/treasure/) · [实机记录](../../../reviews/battle-chests/README.md)

地图和界面共用前上方主光、右侧补光及环境反射。原金属度贴图标出金边和锁扣，亮部取项目硬币的金色。开盖图集每帧 80×80，使用与战斗人物一致的两倍采样、硬像素边和 1/14 色阶。箱内遮罩随原模型的箱口、箱盖和前壁逐帧烘焙。游戏只在开盖后用 Shader 点亮当前可见的内壁与箱底。[开盖发光实机](../../../reviews/battle-chests/opening.png)

## The Pixel Lab Pirate Treasure Chest

Remco van der Meer 制作的写实海盗木箱，铁箍包覆拱盖，开盖图可见木板内壁。发布页提供原生 `.c4d` 和 `.obj`，订阅邮件后可获取。作者允许用于作品，并禁止转发或出售模型原件。来源页未标注 AI 生成。下载、材质要求和开合动作待核对。[模型页与使用条款](https://www.thepixellab.net/free-3d-model-pirates-treasure-chest) · [原作者预览](https://www.thepixellab.net/wp-content/uploads/2024/08/Free-3D-Model-Pirates-Treasure-Chest.jpg)
