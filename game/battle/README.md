# 战场模块

AI 开工先读 [项目结构](../../../项目结构.md)与根目录 AGENTS.md。

唯一入口：`res://battle/terrain_scene.tscn`。F5 和 F6 使用相同场景。

- `board/`：格子状态与默认地图；运行时通过 `set_cell` 更新。
- `battle_world.gd`：组合各显示组件，合并刷新，不计算战斗规则。
- `presentation/`：整数像素缩放、鼠标坐标转换、绿色部署覆盖。
- `terrain/base/`：底图、外围花、光幕。
- `terrain/water/`、`sand/`：地面材质、岸线数据和水沙效果。
- `terrain/grass/`、`burning/`：独立草叶组件与燃烧材质。
- `art/terrain/`：贴图、遮罩、授权。

不要新建各地形的 world.tscn 或 preview.tscn。新增效果在同一地图内改格子状态；测试也载入同一个场景。
部署状态显示绿框并隐藏光幕，战斗显示状态相反。当前只是视觉与数据接口，尚无角色落位、回合结算、光幕升起过渡；不把展示接口当成玩法完成。

默认地图仍沿用原视觉验证布局，不代表作者确认了关卡设计。旧演示角色、自动行走、自动点火不再藏在地形组件里。


路线 C 地裂试样：`game/battle/terrain/cracks/ground_crack_effect.gd` 是独立临时显示组件，含裂纹 Shader 和烟尘层。`BattleWorld.play_ground_crack(cell)` 触发；仅普通地面可试播，3.8 秒后消失，不修改 BoardState，不创建地精、不决定出怪规则。唯一战场入口里鼠标指向普通地面按 C 播放，再按 C 重播，无额外 world/preview。

直立岩石试放：`BoardState.cells` 新增 `obstacle`（空字符串 / rock），独立于 surface 地面。默认地图在 (2,0)、(6,0) 放岩石；`BattleWorld.WorldObjects` 开启 Y 排序，岩石节点位于脚底格心，精灵相对脚底偏移。人物后续也应接入这个排序父节点，目前未新增人物。`obstacles/rock_view.gd` 只做显示；耐久、碰撞及受损碎裂未实现。验证：`godot --path game --script ../tests/battle/rock_scene_test.gd`。

地洞视觉试样：`surface = "pit"`，默认(2,6)。`terrain/pit/pit_layer.gd` 用一张格子数据图和一个多边形绘制所有洞，位于地面之上、对象与提示之下；`parallax_pit.gdshader` 改编自 binbun 的 CC0 Parallax mapping，固定等轴视角替代3D观察向量，保留层叠、噪声及流动，适配像素与土色。未接坠落死亡/移动规则。验证命令：`godot --path game --script ../tests/battle/pit_scene_test.gd`。

2026-11-29 洞口衔接修正：移除统一棕色洞壁。PitLayer 在地面后、洞层前使用一次 BackBufferCopy，Shader 读取当前地面实际颜色与纹理；最外沿保持原色，向内压暗并保留视差层。固定屏幕采样不包含后绘制的单位及提示。地图切回普通地面的测试再次通过。

草底地洞试样：`pit_ground = "grass"` 保留洞格的草地底纹，在地面 Shader 中绘制，再由洞层读取并向内压暗；未设置时沿用原普通地面。默认(2,6)开启草底，邻格(1,6)放原版长草作为衔接参考。该字段仅对 surface=pit 生效，不在洞内生成草叶。
