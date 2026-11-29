# 战斗目录

| 目录／入口 | 职责 |
| --- | --- |
| `terrain_scene.tscn` | 当前综合地形展示入口，F6 运行 |
| `terrain/base` | 连续地表、外围花与边界光幕 |
| `terrain/water` | 水面字段、动画与岸线渲染 |
| `terrain/sand` | 沙纹覆盖及水沙衔接 |
| `terrain/grass` | 接入原版 Dynamic 2D Grass |
| `terrain/burning` | 草叶燃烧变体与独立火光叠层 |
| `presentation` | 像素视口、整数缩放与输入转交 |
| `art/terrain` | 地纹、沙贴图、草图集、花、水域遮罩及授权 |
| `tests/battle/`（仓库根） | 专项预览与历史试验，实际位置是 `tests/battle/` |

运行依赖方向：场景入口 → 显示容器 → 地形世界 → 战斗美术资源 / 原版 addon。游戏目录不引用 tests 或 docs。

当前世界仍以 base → water → sand → grass → burning 逐层扩展复用，保留已审阅画面。固定演示布局、角色移动和点火时间用于视觉验证，尚不是由战斗盘面状态驱动的通用玩法接口。接入玩法时由战斗状态传入格子与状态，不在 Shader 或地形脚本计算战斗结算。

`game/art/` 是跨系统视觉资源及纯展示组件，例如纹章；`game/battle/art/` 是战斗专用资源。`docs/art/` 存可编辑原件与审阅资料。工作区名字 `16days-art-review` 不代表资源类别。

旧森林样片 `battle_preview.tscn` / `forest_battle_world.tscn` 已按作者要求删除，不再提供运行入口。`tests/battle/archive/` 保留历史试验源码；其中依赖旧森林样片的试验不再可运行。正式护采玩法在其他工作分支，本轮展示尚未集成回合战斗。

综合入口操作：方向键移动占位角色；空格暂停状态推进；R 重播点火，0 恢复正常草，1 持续燃烧；W/S/G 分别切换水/沙/草显示。原插件风动画使用 TIME，空格不暂停原版风。

草交互预览沿用 Windows 样片已使用的占位小人贴图，单独保存在 `art/terrain/grass/preview_warden.png`；未恢复旧森林运行场景，也不代表角色美术定稿。像素显示容器同时保留 Mac 的边缘测量、整数缩放及居中裁切修复。
