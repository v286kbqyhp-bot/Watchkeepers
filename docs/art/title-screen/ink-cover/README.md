# 《守望者们》三色剪影封面

2026-12-06，作者明确将旧横排菜单截图 `menu.png` 判为废稿并要求删除。该文件已移出仓库，本页仅保留历史制作记录；正式封面与参赛截图以[当前封面](../README.md)及正式入口实机为准。

精灵的披肩里有两人守着营火，白袍女的衣袍里有一条弯向城门的路，德鲁伊的发梢接入长着水晶的森林。火舌轻摆，晨光沿路向上，反光偶尔掠过晶面。系统开启减少动态时显示静态原画。[9 秒实机动效](menu-motion.mp4) · [1920 × 1080 独立海报](poster.png)

底部暗色留给标题和「新游戏」「继续」「选项」「退出」。宽屏左右分排，较高的窗口将标题放到按钮上方。独立试玩的存档和显示偏好保存在 `user://watchkeepers-ink-cover/`，下次打开这个封面可继续游戏。F5 正式入口使用营地版。[800 × 600 实机](menu-800.png) · [640 × 360 实机](menu-640.png)

## 制作来源

背景直接复制作者贴回的 1920 × 1080 PNG，与首版导出的 RGB 像素一致。独立海报在墨色底部加字。中英文标题从上一份项目海报提取并换为暖白和旧金色。四个入口沿用游戏的菜单和存读档逻辑。按钮调用系统宋体并以工程的方舟像素字体补字。[作者贴回的底图](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/first-print.png) · [字标出处](../../../../art-work/2d/ui/watchkeepers-title-silhouettes/story-poster.png) · [字体许可](../../../../game/camp/art/fonts/OFL.txt)

首版人物取自游戏已有的角色工程。白袍女 EIRVANNA 与德鲁伊 SYLVERAETH 的原作者是 6（@Atahan3D）。精灵的头部来自 Scol3D，银甲来自 Kaan Tezcan，红色短发来自 -DarkNik-。首版将三人的渲染稿套色并与项目已有的 AI 插画背景合成。模型、发型和早期插画各自保留来源记录。[白袍女](../../library/records/eirvanna.md) · [德鲁伊](../../../../art-library/sources/3d/characters/sylveraeth/ATTRIBUTION.md) · [精灵头部与银甲](../../../../art-work/3d/characters/elf-silver-armor/ATTRIBUTION.md) · [短发](../../../../art-library/sources/3d/hair/darknik-wavy-bob/ATTRIBUTION.md) · [王城参考与生成稿记录](../../comic/imperial-council-v2/README.md)

## 运行与验证

在仓库根目录打开独立试玩。命令末尾加 `-- --capture` 可用临时存档重新导出独立海报和三种尺寸的游戏截图。

```sh
godot --path game --script ../art-work/2d/ui/watchkeepers-title-silhouettes/ink_preview.gd
godot --path game --fixed-fps 60 --script ../tests/title_ink_cover_test.gd
```

在 macOS 的 Godot 4.7.2 Compatibility 检查三种窗口、完整画幅、标题和菜单位置、动态画面中人物五官的静止像素，以及三处局部动作。另以鼠标和键盘核对新开、续读、设置、覆盖确认与退出，在两个先后启动的游戏进程中验证了存档续读。
