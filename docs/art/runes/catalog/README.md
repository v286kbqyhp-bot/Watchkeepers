# 五枚符文 Godot 审阅

### 五枚符文外观预览（2026-11-29）

按作者要求，根据当前符文表制作五枚外观并放入 Godot 查看。以下刻印和配色对应关系为本轮审阅方案，复用已初步认可的石形、透光材质与原作者图集。

| 符文 ID | 名称 | 宝石配色 | 原作者刻印 / 图集单元 | 与规则的关联 |
| --- | --- | --- | --- | --- |
| rune_sharp | 锋锐 | 冰蓝 | PHYSICAL / (4, 0) | 直接伤害增强 |
| rune_value | 价值 | 金黄 | BARTER UP / (3, 1) | 出售收益 |
| rune_tough | 逆转 | 紫晶 | REFLECT MAGIC / (6, 1) | 推动改为拉动的反向效果意象 |
| rune_flame | 烈焰 | 橙红 | FIRE / (0, 0) | 火焰免疫与燃烧效果 |
| rune_xi | 牵引 | 翠绿 | TELEKINESIS / (24, 1) | 牵引及史莱姆召唤意象 |

预览入口为 Godot 工程的 res://runes/catalog_preview.tscn。五个独立外观场景位于 res://runes/types/，ID 与本页物品表一致。此阶段已实现外观、发光和悬浮预览，战斗能力逻辑与武器挂点待后续接入。

## 实际检查

2026-11-29，在 macOS Godot 4.7.2 Compatibility 运行并捕获两个运动时点。五个 ID 唯一、刻印单元各异，中文名称均可见。检查晶体层次、字形、名称间距与转动后的图案贴附。Windows 和正式武器组合待验收。

源文件复用 rune_6，不改变形状。原作者 glyph-ideas.png 的 PHYSICAL、BARTER UP、REFLECT MAGIC、FIRE、TELEKINESIS 小图已逐像素比对无辉光图集，确认单元坐标。颜色由 Codex 按本轮授权选作审阅方案。图案是作者原图，未重画。

主渲染脚本为 game/runes/rune_visual.gd，五个场景各保存 ID、中文名称、配色、图集坐标。旧单枚预览同样调用这个脚本，保留原有参数入口。外层半透明、背面晶面与光晕沿用上一版。光晕在展示视口统一处理，后续武器场景需接入同类合成。

运行 game/runes/catalog_preview.tscn 可查看全套。测试入口为 godot --path game --script ../tests/capture_rune_catalog.gd，需要可见图形窗口。

素材来源与许可见 ../../library/records/rune-gem-study.md。
