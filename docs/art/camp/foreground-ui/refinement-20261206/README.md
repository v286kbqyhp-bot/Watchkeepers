# 战备布局与共用浮框 · 2026-12-06

作者确认调整比例，并要求保留现有标题、数字、描述字号，把点纹金框替换为其他浮框的样式。现在装备与货币说明共用 `game/art/ui/tooltip_skin.gd`，取原货币说明的深绿实底和一像素灰绿边。纸页、装备插图、头像、角色图和纹章仍为已有资产。角色原图精度未改变。

## 实机画面

- [角色、经验和天空纹章](prep-character-experience.png)
- [长剑悬停与当前装备同时可见](prep-sword-hover.png)
- [800×600 长法杖说明](prep-staff-800x600.png)
- [精灵](prep-elf.png)、[德鲁伊与空槽](prep-druid.png)
- [武器更换确认](prep-confirm-weapon.png)

截图为本轮实际图形测试输出。25 经验和升级词条是测试样例，未赠送生产存档经验，也未改动升级规则。

## 验证

macOS / Godot 4.7.2 / Compatibility / `b5789d00` 基础上的未提交工作区。

```sh
CAMP_CAPTURE_DIR=/tmp/watchkeepers-prep-unified-r6 godot --max-fps 60 --path game --script ../tests/camp_foreground_ui_test.gd
CURRENCY_CAPTURE_DIR=/tmp/watchkeepers-prep-currency-check godot --max-fps 60 --path game --script ../tests/currency_display_test.gd
```

最终结果分别为 `Camp foreground UI failures=0`、`Currency display failures=0`。检查三名角色、经验与空槽、拖放匹配及取消/确认、武器跳转、实际攻击视频、800×600 悬停避让，以及共用浮框后的货币悬停与交易。`git diff --check` 通过。

早先加速 GUI 回归中出现窗口焦点、坐标状态与容器排版时机相关的输入失败。最终测试在点击前等待容器布局完成，必要时恢复测试窗口焦点，并以实时 60 帧上限运行。此目录只保留最终通过版本的画面。
