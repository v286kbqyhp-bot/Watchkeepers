# 战斗操作图标

[Pixelorama 原稿](battle-action-icons.pxo) 是一张 336 × 48 像素的横排图集。每格 48 × 48，依次为长剑、长弓、法杖、战锤、牵引、取消和治疗。七个图层分别保存圆盘底色、边缘明暗、取消按钮的黑圈白底、四枚原武器签、牵引符文、取消的黑叉和治疗的绿十字。武器图案和圆底可分别编辑。

四枚武器来自锻造手册实际使用的 16 × 16 页签，原色、朝向与外轮廓一起按最近邻放大两倍。取图与 `ForgeBookSkin.glyph()` 使用相同的切片。牵引取自锻造炉已使用的绿色符石。取消沿用同一圆周轮廓，白色盘面与黑色外圈位于一层，中央两条黑色对角线单独绘制。AI 辅助编写 Pixelorama 合成与导出脚本并绘制像素叉，2026-12-04。[圆盘模板](../../../../docs/art/crests/source/template_disc_color.pxo) · [锻造原稿](../../forge/folio/forge-illustrations.pxo) · [武器图标来源](../../../../game/forge/art/SOURCE_LICENSE.md) · [牵引符石](../../../../game/forge/art/runes/rune_xi.png)

在 Pixelorama 1.2.4 中可以直接打开 PXO 调整各层。[生成脚本](author_actions.gd) 与[场景入口](author_actions.tscn) 放进 Pixelorama 1.2.4 源码工作副本根目录后，可设置环境变量 `WATCHKEEPERS_ROOT` 为本仓库绝对路径，使用 Godot 运行 `res://author_actions.tscn` 重建图集。重建会写入 PXO，手改稿请先另存。脚本回读原稿的图层名称、逐层像素和合成像素，再从回读结果裁出七张游戏用 PNG 并逐张验证。[游戏用图标](../../../../game/battle/art/ui/actions) · [试玩记录](../../../../docs/art/battle/inline-playtest/README.md)

治疗十字由作者指定，两条等宽的 8 × 24 像素笔画居中交叉，单独保存在 Pixelorama 图层。它沿用棋盘移动提示的绿色 `#38EB70`。

三人正式配色为精灵朱红、白袍女银灰、德鲁伊暖黄。导出时将圆底模板下缘的两段暗色并入角色盘面色，沿用上缘高光。武器、治疗、技能与取消保留原像素，禁用状态只灰掉图案。运行 `python3 art-work/2d/ui/battle-actions/export_party_actions.py`（需要 Pillow）从此 PXO 的四个前景图层、既有圆底模板和锻造手册的九宫格导出两张运行图集。角色配色集中在 [command_colors.json](../../../../game/battle/presentation/command_colors.json)。[第二关实机对照](../../../../docs/reviews/battle-command-colors/README.md) · [早期分层试色稿](battle-disc-color-study.pxo)
