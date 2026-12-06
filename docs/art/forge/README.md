# 营地锻造手册

作者在 2026-12-04 用手稿指定了左边散纸、右边单页带封皮的构图。正式营地底栏的「锻造炉」打开此界面。纸张、武器和控件在 Pixelorama 1.2.4 中制作，AI 辅助编写绘制脚本、界面和测试。[锻造炉全图](11-camp-entry.png) · [Pixelorama 原稿](../../../art-work/2d/forge/folio/README.md)

## 参考、配色与材质

- 《夜勤人》Vulcan’s Forge（Digital Sun）用于观察浅纸面与暗炉房的关系，页签位置与信息次序按作者手稿绘制。米纸、苔绿封皮与土金扣参考营地色板。炉房复制当前营地的昼夜镜头，手册上的墨色独立显示。[参考截图](https://interfaceingame.com/screenshots/moonlighter-forge/) · [营地色板](../../../game/camp/camp_palette.gd) · [夜晚实机](12-night-forge.png)
- 图标参考本作战场石头的大块明暗和连续像素。弓身、弓弦与锤柄使用棕色明暗，锤头的铁灰各级 RGB 相等。大小两套分别绘制。对照图里的石头使用 Godot 实际渲染的战场资源，原素材由 Stylized Station 基于 PixelGrapher 的模型制作，许可为 CC BY 4.0。[长弓与战锤实机裁切](19-wood-and-iron.png) · [原生像素对照](20-pixel-review.png) · [战场石头作者、原作和许可](../library/records/stylized-station-rock.md) · [像素轮廓参考](https://derekyu.com/makegames/pixelart.html)
- 五种符石直接取自商店货格。锻造镜头垂直对准模型带刻印的上表面，世界 +X 向右、+Z 向下。每张正交取帧为 48 × 48，中央 24 × 24 完整保留原刻印。槽位、强化行、详情、库存和手持图共用各自的正面图，以及商店的暖色与外发光材质。装备时的金光沿晶面淡出。[商店与手册实机对照](25-shop-stone-fronts.png) · [可重跑的取帧工程](../../../art-work/2d/forge/bake_rune_icons.gd) · [素材与许可](../../../game/forge/art/SOURCE_LICENSE.md)

## 书页与操作

- 左缘的「升级」「制作」与顶缘武器签都夹在两层散纸之间。升级页显示已持有的武器，制作页显示解锁的图纸。常态使用苔绿灰 `#9aab93`，选中为土金 `#bf9a5f`。悬停、按住和松手时标签位置固定，切换只换底色。斜剑的页签和攻击属性使用相同 UV。法杖小图标向右倾斜 45°，紫晶在右上，战斗圆钮里的同款图案也取自这枚页签。[法杖页签实机局部](27-staff-tab.png)
- 返回营地、返回升级、武器效果、钱包、报价及确认控件共用四像素切角。外框是一层像素，九切四边的固定宽度均为八像素。选中强化项时，四边为等宽苔色墨线，左右内容分别对齐属性与价格。武器效果和返回升级位于同一页角，方向箭头取自同一行原稿的镜像格。[改前与改后实机局部](22-controls.png) · [效果页](23-weapon-effects.png)
- 钱包与报价使用选定的青蓝晶体、暖金圆币。图标固定，数字逐位浮动。悬停可读货币用途，说明标题逐字上跳。原工坊图集内保留初版晶砂与方孔币。[现用图标与来源](../../../game/art/currency/SOURCE.md) · [实机动图](../currency-20261204/README.md)
- 点任一武器槽，符文背包从中页底部上滑。武器与槽位上移，槽位两侧留白，右页显示当前符文。背包至少显示两行方格，随宽度调整列数，更多实例可滚动查看。悬停或聚焦格子时，栏头显示对应符文名。[槽位引线修改前后](26-socket-lines.png) · [实机拖放动图](10-item-motion.gif) · [小窗口背包](09-inventory-800.png)
- 把符石拖到上方空槽，松手调用营地的装配交易。可装备的槽有四角标记，成功后目标符石轻弹，金光依照这枚晶石的透明轮廓在原位淡出。点选或键盘可以依次选空槽、背包符文、确认镶嵌。已装符文可直接查看效果、完整拆卸或确认永久清除。按钮和槽位沿用原有按压反馈。[落印瞬间](24-equipped-rune.png) · [物件交互参考](../crests/balatro-review-20261127/README.md)
- 生命强化只有一行，直接读取同一套战斗属性计算当前值与购买后的值。长弓显示「生命值 2 → 3」。点击行右侧的硬币后，属性显示「生命值 3」，同一个按钮显示「撤回」。撤回返还硬币，恢复原属性与报价。武器能力和已装配符文都可反复使用这两个操作。
- 营地与手册共享 ForgeState。确认强化、装配、拆卸和制作后回写营地。免费清除另有确认，低储备时提示下次税额。[状态模型](../../../game/forge/forge_state.gd) · [经济配表](../../../game/economy/prototype.tres)

| 实际操作 | 实机画面 |
| --- | --- |
| 选择武器 | [长剑](11-camp-entry.png) · [长弓](17-bow.png) · [战锤图纸](18-hammer.png) |
| 强化与制作 | [强化配方](01-upgrade-view.png) · [制作与费用](02-craft-view.png) · [首锤与收据](07-anvil-strike-sparks.png) |
| 符文、退款与清除 | [锋锐](03-rune-remove-detail.png) · [装配](04-rune-install-detail.png) · [永久清除确认](15-clear-rune.png) |
| 余额 | [购币](05-buy-coin-modal.png) · [低储备提醒](06-low-reserve-modal.png) |
| 小窗口 | [武器与配方](08-upgrade-800.png) · [滚动背包](09-inventory-800.png) |

## 复验

```sh
godot --headless --path game --script ../tests/forge_pixel_art_test.gd
godot --path game --script ../tests/forge_scene_test.gd
godot --headless --path game --script ../tests/forge_scene_test.gd
godot --path game --script ../tests/forge_scene_test.gd -- --drawer
godot --path game --script ../tests/forge_scene_test.gd -- --stones
godot --path game --script ../art-work/2d/forge/bake_rune_icons.gd -- --check
godot --path game --script ../tests/forge_scene_test.gd -- --review
```

像素测试读取正式 PNG 的 15 个独立区域，检查四邻外沿、内侧多余墨边、孤立点、半透明像素和图集格间溢出。武器专项覆盖斜剑的轮廓与颜色镜像、法杖页签的斜向轮廓与晶头位置、长剑和法杖大图的纵向对称，以及弓和战锤的材质色阶。Pixelorama 工程另经逐层回读。[像素报告](pixel-check.json) · [PXO 与 PNG 校验](../../../art-work/2d/forge/folio/workbook-readback.json)

背包专项从营地打开锻造炉，检查同名符文的 UID、占用槽拒收、松手落空、Esc 取消、余额不足、低储备取消与继续、装备后拆卸退款及清除确认。800×540、1150×647、1280×720、2718×1529 下，两行背包方格与上方的全部槽位可以同时操作。在一倍与两倍像素窗口分别读取手持符石上的 64 个刻印单元，核对拖出背包时的花纹与指针位置。[装配实机](10-item-motion.gif)

场景测试覆盖 800×540、800×600、1150×647、1280×720、1600×1000，使用按下、停留、松开和键盘事件检查标签、库存、付款、退款及营地到战斗的结算。GPU 检查还从实际帧缓冲对照斜剑、攻击力、锋锐刻印，以及钱包和价格栏的全部 1024 个货币采样。1024 个货币采样全部相符。上述五种窗口与 2560×1440 两倍像素窗口的生命值选框四边均为零个不符像素。54 个原稿控件状态的 RGBA 镜像和单像素外沿检查结果见像素报告。可用 `FORGE_CAPTURE_DIR` 指定截图目录。本轮记录来自 Mac Apple M5、Godot 4.7.2 Compatibility、基于 `1b861de4` 的工作区。两项锻造测试、实机动效回放、经济、商店和出征回归均为零失败。Windows 待实机验证。
