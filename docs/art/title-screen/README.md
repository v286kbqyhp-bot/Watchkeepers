# WATCHKEEPERS · 守望者

![1280 × 720 游戏实机封面](paper-menu/in-game.png)

F5 打开作者选定的三人像素海报。人物沿用 320 × 180、24 色的画稿，片名、字距和四组菜单字形来自同一份 Pixelorama 工程。鼠标悬停和键盘选择共用酒红色字与两侧竖线。有存档时「继续」获得初始焦点。[Pixelorama 源文件](../../../art-work/2d/ui/watchkeepers-title-silhouettes/守望者-双竖线菜单.pxo) · [确认稿](paper-menu/watchkeepers-centered-pixel-focus.png) · [4∶3 窗口](paper-menu/in-game-800x600.png)

选「新游戏」，菜单上移、片名下移，两侧人物向右离场。白袍女的轮廓淡去，镜头跟住王都主塔的圆顶。金色城墙沿同一条轨迹放大，画幅逐渐收拢到漫画第一格。天空和城墙恢复原色，镜头停稳后，格框与对白出现。整段约 1.6 秒。[实机录像](paper-menu/royal-opening.mp4)

点击画面、按 Enter、空格或右方向键逐格阅读。第三格沿用作者画的国王半身像，握笔的手伸出画框。第四格的会议室先出现，男爵从格底向上浮入，停稳后说出「遵命，陛下」。再点击进入营地。Esc 可跳过序章。系统启用减少动态效果时直接显示停稳的画面。[国王半身实机近景](paper-menu/king-bust-in-game.png) · [漫画原稿及素材来源](../comic/imperial-council-v2/README.md) · [运行用分层导出脚本](../../../art-work/2d/ui/watchkeepers-title-silhouettes/export_title.py)

「继续」直接恢复最近的营地整备，包括交易、武器和符文、队员及回营结算。战斗途中退出后可以从营地重新出征。已有存档时，新开先询问是否清除之前的存档并开启新游戏：左「确认」、右「取消」、右上「×」，默认聚焦取消。营地主界面按 Esc 打开设置；在设置中选择「返回主菜单」并确认后保存营地、回到封面。

启动直接进入标题菜单。封面与游戏内使用独立设置窗口，均采用锻造手册的纹理和控件，保留屏幕大小和音乐音量，重启后恢复保存值。封面设置另有「制作者名单」，列出 ZIDYI、配乐与素材署名，开发协助并列 OpenAI Codex 与 Google Antigravity。游戏内不显示制作者名单，改为「返回营地」「返回主菜单」「退出游戏」，均有二次确认；未进入战役的漫画、已在营地本层时禁用返回营地。设置显示在漫画、战斗及其他弹窗之上。

## 海报版封面候选

旧的三人套色剪影横排菜单已于 2026-12-06 被作者明确判为废稿，对应 `ink-cover/menu.png` 已删除，不用于正式封面或参赛材料。[历史制作记录](ink-cover/README.md)

作者提供三幅剪影海报作为新参考后，三人版分别表现精灵截击、白袍女首次出征和德鲁伊穿越断层。[三人版原画与实机](three-watchkeepers/README.md)

![海报版的实机主菜单](poster-study/watchkeepers-menu.png)

早期水晶方案在左侧保留游戏中英文名，右侧以青蓝水晶为窗，让王城的塔尖映在晶面里。横版海报单独移除了按钮，标题按纯海报的构图重新定位。[1920 × 1080 海报原图](poster-study/watchkeepers-poster.png) · [1280 × 720 菜单实拍](poster-study/watchkeepers-menu.png)

王城取自《御前会议》已获准复用的背景稿。水晶取自作者选定的概念图左侧视图，沿用漫画原工程的裁切和取色。两份插画均为项目已有的 AI 生成稿，本次用 Godot 合成、排字。方舟像素字体采用 SIL OFL 1.1。[王城原图](../../../art-work/2d/comics/imperial-council-v2/assets/castle-background.png) · [漫画素材使用记录](../comic/imperial-council-v2/README.md) · [水晶原图](../comic/crystal-review-20261203/crystal-concept-v1.png) · [项目水晶来源](../../../game/art/currency/SOURCE.md) · [字体许可](../../../game/camp/art/fonts/OFL.txt)

以下命令从仓库根目录启动可操作的海报预览。四个入口使用正式游戏的按钮与处理逻辑。预览进度与显示设置写入本次运行的临时目录，关闭窗口后清理。命令末尾加上 `-- --capture` 可重新导出两张 PNG。

```sh
godot --path game --script ../art-work/2d/ui/watchkeepers-title-poster/preview.gd
```

已在 macOS 的 Godot 4.7.2 Compatibility 实测 1280 × 720、800 × 600 和 640 × 360。小窗口的选项面板完整显示，键盘可横向跳过禁用的「继续」。实测包括进入营地、回标题、续读本次预览存档、保留存档及退出。

## UI 插件候选

以下是 2026-12-05 核对的免费商用候选。当前封面使用工程现有控件。插件的版本范围来自作者说明。

| Theme Assist 的四种主题 | Maaack 的 Lore 主菜单 | Settings Menu Lite 的显示页 |
| --- | --- | --- |
| ![Theme Assist 官方主题预览](https://asset-store-prod.fra1.digitaloceanspaces.com/assets/2794/gallery_07_styles.png) | ![Maaack Lore 主菜单预览](https://raw.githubusercontent.com/Maaack/Godot-Menus-Template/main/media/screenshot-6-main-menu-2.png) | ![Settings Menu Lite 的显示设置预览](https://raw.githubusercontent.com/eXiForever/godot-settings-menu-lite/a5482ef5755a2ef4ae14580a46c8eb39bba3f9d9/screenshots/graphics.png) |

| 插件 | 适用部分与主要差异 | 许可与预览 |
| --- | --- | --- |
| Theme Assist，Undiscovered Entertainment | Framed 有黄铜像素边框和奶油色面板，Pixel 是厚面按钮。适合先比较按钮外观。作者注明在 Godot 4.7.2 开发和测试，商店披露代码使用 AI 辅助。 | 代码 MIT。Flat、Modern 的 Barlow 字体使用 SIL OFL。随包保留对应许可与署名。[官方预览](https://store.godotengine.org/asset/undiscovered-entertainment/theme-assist/) |
| Maaack’s Menus Template Addon，Marek Belski 等 | 提供主菜单、显示与音频设置、改键和场景加载。Lore 示例能预览完整游戏菜单的层级。作者标注支持 4.7，并兼容 4.4 以上版本。 | 插件 MIT。示例所用 Godot 和 Git 标识另按 CC BY 署名。[分主题截图](https://github.com/Maaack/Godot-Menus-Template/blob/main/docs/Screenshots.md) · [官方插件](https://store.godotengine.org/asset/maaack/maaacks-menus-template-addon/) · [逐项署名](https://github.com/Maaack/Godot-Menus-Template/blob/main/addons/maaacks_menus_template/ATTRIBUTION.md) |
| Settings Menu Lite，eXiForever | 专做设置。提供音频总线滑杆、窗口模式、分辨率、垂直同步和偏好保存。作者标注支持 4.2 以上版本，内建英语和法语，中文标签需适配。 | MIT，分发时保留版权与许可文本。作者标注代码和文字使用 AI 辅助。[显示设置原图](https://raw.githubusercontent.com/eXiForever/godot-settings-menu-lite/a5482ef5755a2ef4ae14580a46c8eb39bba3f9d9/screenshots/graphics.png) · [源码与音频页](https://github.com/eXiForever/godot-settings-menu-lite) · [作者发布页](https://exiforever.itch.io/settings-menu-lite) |

## 运行记录

实拍使用 macOS、Godot 4.7.2 Standard 和 Compatibility 渲染器，工作区基于 `1b861de4`。封面与设置截图来自正式入口、本轮代码和初始营地。图形测试使用临时目录中的独立存档。运行时可通过 `TITLE_CAPTURE_DIR` 指定截图目录。

```sh
godot --path game --fixed-fps 60 --script ../tests/title_screen_test.gd
```

测试在 960 × 540 对确认稿逐像素比对，并检查 1280 × 720、800 × 600、640 × 360 的居中布局。真实输入覆盖王都转场、连续选键、逐格阅读、首战回营后的续读、覆盖确认和损坏存档。转场核对同一塔顶的运动轨迹以及镜头落定前后的建筑像素。第三、四格分别检查国王的手、袖口、笔尖和半身像下方的背景。男爵入场时核对移动中的脸、静止背景和画框下沿，最后一格与 Pixelorama 稿对色。显示设置、全屏往返和退出也走正式控件。`TITLE_CAPTURE_FRAMES=1` 在截图目录保存两段动作的连续帧。本轮代码和测试使用 AI 辅助，实测平台为 macOS。
