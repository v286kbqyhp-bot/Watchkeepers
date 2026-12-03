# 御前会议漫画 v2 · 分层审阅稿

2026-12-03。依据作者的逐格制作、保留原表情动作、准确上色、分镜独立节点及最新遮挡要求制作。待作者视觉确认，未提交、发布或接入正式游戏。

## 交付

- `art-work/2d/comics/imperial-council-v2/御前会议-v2.pxo`：683×512，41 个可编辑像素图层。
- 同目录 `第1格.pxo`～`第4格.pxo`：各自保留所属画面、对白和越框部分。
- `godot-preview/panel_01.tscn`～`panel_04.tscn`：四个独立 Node2D；`page.tscn` 为组合审阅入口。调整每格父节点的 position/visible 即可整体移动/显隐，文字仍是独立子节点。
- `dialogue.json` 保存中文台词；`character-colors.json` 保存上色部位；`author_comic.gd` 是 Pixelorama 原生制作脚本，`export_nodes.py` 导出节点。

层序从底到顶：纸底 → 方正分格边框 → 背景 → 人物颜色与原稿线条 → 对话框 → 水晶插图及像素文字。分格边框置于背景和人物下面，背景向内缩进保留边框可见区域。所有分格的同类图层采用稳定顺序。各组件单独保存，未将最终整页作为生成图片。

四格对应原 PSD 的四个场景，原稿 1～7 是内容编号，不是七个分镜。第 4 项为水晶插图，第 5 项为功能说明。国王的手、气泡和男爵对白按原稿保留越框关系，因此分格文件范围可大于矩形边框。

## 来源与处理

原稿：`/Users/a488/Library/Mobile Documents/com~apple~CloudDocs/漫画/御前会议.psd`，2732×2048、16 层。SHA-256：`386a03054772b8f9509a31a43e201987f2b9e88d358d1fe08f789c11d6f99d37`。原件未覆盖，完整图层保存在 v1 的 `source-import.pxo` 和 `source-layers/`。

国王和男爵均复用作者透明线稿，仅等比缩小和整理像素边缘，未通过生成模型重画面部或手势。上色在原线稿下分部位处理：国王深灰衣服、深色头发与白衬衫参考 PSD 内隐藏人物参考；男爵按作者最新指定使用近黑袍与惨白冷肤色。国王衣服底色延伸至画面下沿，避免原半身线稿下缘呈悬空截断。上色轮廓仍属于待审阅制作稿。

城堡及会议远景复用作者明确表示可用的先前生成稿背景，保存为 `assets/castle-background.png`、`council-background.png`。它们不是本轮分别生成的背景；原生成稿 `exec-7b7ae3ba-bcdb-4d9c-b3b8-0cad4ddedb0e.png` 仅作为获准复用来源，不再使用其中生成的近景人物。国王及男爵石室背景分别由 imagegen 单独生成并保存为 `assets/king-room.png`、`baron-room.png`。水晶复用作者认可的 `docs/art/comic/crystal-review-20261203/crystal-concept-v1.png`。以上背景、水晶为 AI 生成资产；人物原线稿由作者提供，辅助上色、矩形框及文字排版由 Pixelorama/Godot 原生脚本完成，不声称手工鼠标绘制。

文字使用 Ark Pixel 12px；缺失的“陛”等字由同尺寸 Fusion Pixel 补字，关闭系统字体回退与抗锯齿。字体 OFL 1.1 声明随库保留，见字体来源记录。

## 验证与限制

Pixelorama 1.2.4 / Godot 4.7.2 / macOS Compatibility。`validation.json`：41 层及四份分格 PXO 保存重开后名称、像素、合成图一致，字形和文本边界检查失败数 0。`node-validation.json`：四格分别上移 48 像素、显隐隔离和层序检查失败数 0。GPU 以整数 2 倍窗口渲染后最近邻还原至 683×512，和 Pixelorama 原生合成 RGB 逐像素一致（最大差值 0）。GPU 实拍为 `godot-node-render.png`，原生合成为 `comic-native.png`，放大预览为 `御前会议-v2.png`。

验证命令（仓库根目录）：

```sh
godot --path art-work/2d/comics/imperial-council-v2/godot-preview --resolution 683x512 --script res://verify_nodes.gd
```

当前交付独立节点与分层文件，尚未编排逐格展示的时长、镜头上移动画或音频；这些不是本次节点隔离验证的通过项。未做 Windows 验证。编辑器切换项目时出现 ensure_control_visible 警告，文件回读及渲染验证正常。
