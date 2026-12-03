# 武器锻造界面与全链路逻辑审阅记录（2026-12-03）

## 依据与范围

- 参考飞书《UI布局》文档中的锻造交互流与布局分区，并按作者反馈全面重做视觉风格、动态表现、原模型像素化渲染与营地—战斗全链路逻辑，对齐 [游戏设计文档](../../design/游戏设计文档.md)、[武器设计文档](../../design/武器设计文档.md) 与 [经济配表](../../../game/economy/prototype.tres)。
- **正式场景与代码**：
  - `game/forge/forge_catalog.gd`：长剑、长弓、法杖、战锤四把武器与五枚晶石符文的试算属性、强化项与词条定义（槽位数读取配表，战锤为 1 槽，其余 2 槽）。
  - `game/forge/forge_state.gd`：升级、购币、图纸制作、符文镶嵌、付费拆卸退币、免费永久清除、`EconomyConfig.needs_warning` 低储备提醒，以及 `compute_weapon_combat_profile(weapon_id)` 与 `weapon_resale_value_g(weapon_id)` 战斗与出售汇总。
  - `game/forge/forge_workshop_stage.gd`：左侧实时最近邻像素 3D 铁匠炉（KayKit CC0）＋铁砧／锻锤／烧红剑坯／旋转砂轮（Bruno Simon MIT），支持 `play_forge_strike()` 三锤敲击赤刃与像素火星飞溅动画。
  - `game/forge/forge_weapon_pedestal.gd`：四把既有 3D 武器的实时像素化悬浮旋转展台（未打造武器切换青蓝图纸预览着色，锻造完成触发弹性缩放）。
  - `game/forge/forge_scene.tscn` / `game/forge/forge_scene.gd`：方舟像素 12px 暗胡桃木＋锻铁黄铜＋天鹅绒 UI，含 3 个主视图＋右侧固定符文详情栏＋3 类确认浮层，`ShopJuiceButton` 弹性抬升、`WaveFloatEffect` 波浪字、粉尘／硬币滚动计数器、浮动收益提示与 `Esc` 逐层返回。
  - `game/camp/camp_scene.gd` ＋ `game/battle/`（`pixel_world_view.gd`、`battle_unit_roster.gd`、`battle_combat.gd`、`push_prediction.gd`、`attack_interaction.gd`）：营地底栏「锻造炉」与装备栏、商店赎回／购入符文双向同步；出征进入战斗时自动将锻造后的武器属性、符文词条与天空纹章注入战场实例。
- **美术边界与许可追溯**：仅使用仓库既有合规 3D 模型与晶石符文场景（`art-work/3d/forge/prepare_forge_models.py` 导出运行时副本至 `game/forge/art/models/`，保留完整原几何与 UV，贴图按 512px 轻量化），随包许可详见 [SOURCE_LICENSE.md](../../../game/forge/art/SOURCE_LICENSE.md)；**未自行建模、绘制或 AI 生成任何新美术资产**。

## 实机渲染截图（Mac / Godot 4.7.2 Compatibility）

1. `01-upgrade-view.png`：武器锻造 · 升级界面（左侧像素 3D 锻炉与铁砧工坊、斜立像素 3D 长剑、晶石符文槽、强化能力卡片与底栏武器切换）
2. `02-craft-view.png`：武器锻造 · 制作界面（战锤青蓝全息图纸预览、粉尘消耗 `24 g / 6 g`、已持有武器不可重制页签）
3. `03-rune-remove-detail.png`：符文镶嵌 · 已强化晶石详情（完整拆卸 `1 g`、全额退还强化硬币 `1 枚`、免费永久清除入口）
4. `04-rune-install-detail.png`：符文镶嵌 · 空槽＋符文匣晶石双选定位（镶嵌到槽位 2 · `1 g`）
5. `05-buy-coin-modal.png`：购买强化硬币确认浮层（`24 g → 14 g`，购入硬币不自动消耗于当前能力）
6. `06-low-reserve-modal.png`：军需官 · 税收储备提醒浮层（成交后低于下次税额 80% 时打断提醒，单次回营最多提醒一次）
7. `07-anvil-strike-sparks.png`：强化确认瞬间 · 3D 铁锤敲击赤红剑坯与像素火星飞溅实拍

## 验证命令

```sh
godot --headless --editor --path game --import --quit
godot --path game --script ../tests/forge_scene_test.gd
godot --headless --path game --script ../tests/forge_scene_test.gd
```

实时交互审阅可运行：

```sh
godot --path game --script ../tests/forge_scene_test.gd -- --review
```

本轮在 Mac / Godot 4.7.2.stable (`1c822b9f` 未提交工作区) 实测：`forge_scene_test.gd`（GPU 与 headless，含营地联动及战斗实机词条结算）、`expedition_test.gd`、`economy_test.gd`、`shop_scene_test.gd`、`camp_scene_test.gd`、`camp_foreground_ui_test.gd`、`combat_resolution_test.gd`、`push_preview_test.gd`、`staff_push_regression_test.gd` 全部 `failures = 0`。Windows 尚未复验，界面外观待作者实机审阅。

## 已知边界与可调细项

- 当前武器与符文强化默认每项消耗 `1 枚` 硬币、限强化一次（`forge_catalog.gd` 的 `coin_cost` 可调，保留试算标注）；《武器设计文档》符文表中“投入 2 枚硬币”的进阶梯度待后续统一口径后可直接调整配表。
- 免费清除永久销毁符文且不返还硬币（确认浮层已完整标明后果；付费拆卸全额退还该符文已投入硬币并收回符文匣）。
