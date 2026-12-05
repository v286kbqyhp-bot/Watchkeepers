# 货币与说明标题

![营地实机悬停，暖金圆币和青蓝水晶固定，金额浮动，「强化硬币」逐字上跳](currency-hover.gif)

上图来自 1280 × 720 营地窗口，截取悬停区域后按最近邻放大两倍。一个循环约 1.85 秒。金币正面来自 greatdocbrown 的 CC0 素材，水晶来自本作《御前会议》的独立透明层。[两枚图标的来源与修改](../../../game/art/currency/SOURCE.md) · [水晶用途说明实机截图](crystal-hover.png)

金额沿用营地、商店按钮的连续浮动。说明标题采用《小丑牌》文字的逐字弹跳节奏。在本作里，相邻字起跳相差 0.14 秒，每字起落 0.30 秒，整行落稳后停 1.12 秒再重播。正文和分类标签保持静止。说明可在图标或数字上触发，弹窗在当前窗口内避开货币本身。[参考示例 Joker](https://docs.smods.dev/Guides/Text-Styling/#text-motion-modifier-e)

## 实机核对

在 Mac、Godot 4.7.2 Compatibility、基于 `1b861de4` 的工作区，用 1280 × 720 和 800 × 600 窗口，从营地进入商店与锻造炉。验证余额只显示数字、货币图标在浮动期间的逐帧像素相同、说明从左到右逐字起落且正文像素稳定。通过鼠标按下和松开购买商品及强化硬币，核对扣费、返回营地后的余额和落锤时图标的位置。

```sh
godot --path game --script ../tests/currency_display_test.gd
```

该项实测 `Currency display failures=0`。设置 `CURRENCY_CAPTURE_DIR` 可导出本次运行的连续帧。营地、商店、锻造炉、经济、锻造像素对照，以及战斗单位悬停、状态与地形说明、行动反馈和说明面板边界回归也已通过。
