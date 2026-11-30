# 水晶采集器：完好、受损与摧毁

作者已验收当前三态外观，并于 2026-11-29 授权提交、合入 main。下述状态切换与场景显示均已实机验证；正式生命和采集规则的范围见下文。

2026-11-29。作者认可圣水收集器的结构方向，并授权自行制作贴图、改成收集水晶；本轮按确认顺序先完成工作状态。最新结果在原战场 `game/battle/terrain_scene.tscn`，默认格 (5,6)，没有新建预览场景。作者两次要求缩小，场内显示现为初版的 68%（比上一版再小 15%）；上管直段另外缩短 0.65 模型单位，保持下部接口与弯头圆弧。

## 本轮结果

- 保留原模型的管道、容器、底座及泵体，制作并烘焙 1024×1024 木纹、黄铜、铁与石材贴图。
- 移除原液体填充块，换成七块独立晶体；罐壁半透明，可见内部晶簇。
- 侧轮旋转、泵体活塞上下往复、两块水晶交错落入容器。24 帧、12 fps、2 秒循环。
- 导出 80×96 像素单帧，合为 480×384 图集；脚底锚点 (39,73)，最近邻采样，场内缩放 0.68。
- 晶体有独立 `crystal_collector_glow.gdshader`：青蓝内发光、两秒柔和呼吸与局部柔光。`crystal-mask.png` 逐帧由实际几何渲染，保留金属遮挡和玻璃透明度；木头、金属不一起发亮。`glow_strength` 为亮度倍率，0 关闭、1 默认；`animation_time` 单位为秒，暂停工作也暂停呼吸。
- `units/crystal_collector.gd` 挂在原 `WorldObjects` 中，与人物和石头共享 Y 排序。它占据一格，移动绕开，长弓在该格停止。

作者随后要求补齐另外两态，并明确受损表现为“管子和玻璃裂开、往外冒气”。现在三态都接入同一台采集器：

| 状态 | 外观和动作 |
| --- | --- |
| 完好工作 | 完整管道与罐壁、侧轮与落晶循环、青蓝晶光 |
| 受损 | 管壁与玻璃沿表面的分叉裂纹、松动罐沿；轮转迟滞、落晶减少、晶光不稳定；两处裂口持续向外喷气并上飘散开 |
| 摧毁 | 原弯管、罐盖和箍件倒落，保留木底座、泵体残桩与散落暗晶；停止工作动画和发光，泄气在 0.4 秒内散尽 |

底部“采集器”下拉菜单或按 **5 / 6 / 7** 分别查看三态。运行接口为 `BoardState.set_cell(cell, {"collector_state": "working" / "damaged" / "destroyed"})`，只更新原节点，不改变位置与地面。界面切回完好是审阅操作，不代表正式玩法可修复摧毁的装置。采集收益、生命值扣减和正式回合触发仍由规则层后续接入；GDD 血量未改动。

## 查看与重建

- 实机场景：[全图](working/in-scene.png)、[循环近景](working/in-scene-loop.gif)。
- 工程：`art-work/3d/buildings/crystal-collector/collector-working.blend`、`collector-damaged.blend`、`collector-destroyed.blend`，沿用同一镜头、贴图与锚点。
- 原材质制作与工作态导出：`build_working.py`；另外两态：`build_states.py`；图集合成：`pack_frames.gd`。重建命令见该目录 README。
- 三态实机图：`states/in-scene-working.png`、`states/in-scene-damaged.png`、`states/in-scene-destroyed.png`；[受损冒气循环](states/damaged-loop.gif)。
- 验证：`godot --path game --script ../tests/battle/crystal_collector_test.gd`，检查循环、停播、场景增删、占格与弓遮挡；真实像素对比验证晶体发亮和呼吸、木材金属保持原色，并输出实机截图。
- 三态测试同时检查键盘和菜单切换、受损动画、实际泄气像素、摧毁停播与灭光、气流清理、恢复完好时不残留效果、状态校验与地面保持。追加 `-- --review` 直接留在原战场受损态供审阅。

`collector_steam.gd/.gdshader` 是单位内的独立气流层，两个发射点由同一 Blender 镜头投影（见 `states-manifest.json`）。六团小气流错开发出，向外后上飘，逐渐扩散变淡，原生像素采样；单次受损渐入 0.4 秒。不增加地形状态或全屏烟雾。

## 来源与修改

原模型为 Bernardo de Aquino (@Bernardo3D) 的 [Elixir Collector - Clash Royale](https://sketchfab.com/3d-models/elixir-collector-clash-royale-217ac6060d3f4df294905f695450b1ea)，页面许可 [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)。官方 GLB 无贴图、无动画。原件保存在 `art-library/sources/3d/buildings/crystal-collector/`，不覆盖。

当前是作者选定模型的本地改造审阅；模型作者声明其为 Clash Royale 粉丝还原，模型许可不代表原作设计权转授，尚未列为可商用定稿。改动包括拆分材质与运动部件、自制贴图、替换晶体、补充动画、像素渲染。未使用 AI 图片生成；纹理和晶体由 Blender 脚本制作。完整来源、哈希及状态见 `docs/art/library/records/crystal-collector.md`。
