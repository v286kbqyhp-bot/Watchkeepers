# 水晶采集器制作工程

当前工作状态为 `collector-working.blend`，含已打包的 1024×1024 底色图、分离的运动零件及 24 帧动画。Blender 5.3.0 制作，Godot 4.7.2 导入。

`collector-damaged.blend` 与 `collector-destroyed.blend` 是同一工作模型的派生状态。前者保留整体形状，新增管壁/玻璃裂纹和迟滞动画；后者把原管道、罐沿与盖板拆落成低矮残骸。原件与工作态工程不覆盖。

从仓库根目录执行（替换本机可执行文件路径）：

```powershell
blender --background --python art-work/3d/buildings/crystal-collector/build_working.py -- frames
blender --background --python art-work/3d/buildings/crystal-collector/build_states.py
godot --headless --path game --script ../art-work/3d/buildings/crystal-collector/pack_frames.gd
godot --headless --editor --path game --import --quit
godot --path game --script ../tests/battle/crystal_collector_test.gd
```

`-- preview` 替代 `-- frames` 导出高分辨率与原生尺寸静态审阅图。脚本读取原始 `source.glb`，每次从原件重建；不覆盖原件。`component-inventory.json` 记录按连接几何拆出的部件及移除液体标记，`manifest.json` 记录帧尺寸、帧率和脚底锚点。

`build_states.py` 加载当前工作态 `.blend`。受损导出 24 帧，摧毁导出单帧；各有配准的晶体遮罩。`states-manifest.json` 记录帧数、锚点和两处裂口的屏幕投影；运行气流按这些位置发射。派生模型和新增裂纹、泄气特效均获作者本会话授权。

`textures/collector_albedo.png` 是真实烘焙纹理；`frames/working-00.png` 至 `working-23.png` 是透明单帧，`crystal-mask-*.png` 是同镜头同帧渲染的晶体遮罩，含金属遮挡和玻璃透过率。运行只依赖 `game/battle/art/units/crystal_collector/` 的底色与遮罩图集，不依赖本目录。场内 `VISUAL_SCALE=0.68` 按作者要求进一步缩小，锚点保持格心。

上管直段在源 Z=2.40～3.08 区间缩短 0.65 模型单位；弯头整体下移，保持弧形，下部接口位置不变。原件 GLB 不覆盖。遮罩阶段使用临时黑白材质，仅导出遮罩，保存的 `.blend` 保持完整彩色材质。

`colorize.py`、`colored.glb` 和旧渲染脚本是先前配色检查，当前场景不引用。来源与改动见源目录 SOURCE_LICENSE.md 及 docs/art/library/records/crystal-collector.md。用户已授权本项贴图、晶体及工作动画制作；不构成其他素材原创制作授权。
