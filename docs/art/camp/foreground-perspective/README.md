> 时间线更正与最新离场动作见 [右转离场记录](../right-turn-exit/README.md)：停留120秒，右转后向右下走，缺席20秒。下文旧20秒停留记录为此前误解，已被覆盖。

> 最新前景外观已按作者要求改为[纯黑剪影](../foreground-black/README.md)，本页保留透视与动画实现及此前颜色记录。

# 近景透视与右下入场修订 · 2026-12-02

作者否定上一版侧视山包和露全身的画法。本版保留炭黑袍、独立高斯模糊、营地后景镜头 Shader 与已整理的 UI，修改前景构图和入场。**当前仍为审阅稿，不能把测试通过当作氛围或透视已经得到作者认可。**

## 当前画面

- 人物恢复到近景尺度，脚和袍摆不显示；依据原图先按画面下边缘裁切半身，腰背以下延伸至镜头外。这个具体裁切解释仍待作者视觉确认。
- 位置 `(448,48)`，缩放1；原生160×400上半身稿。原来的0.65缩小全身版已归档。
- 土坡表现为从右下镜头前方延伸至左上远缘的地表。取消侧视横向土层条带；复用既有泥土/草地贴图，在 Pixelorama 中按纵深缩放取样；花草在地表内分布，远小近大。
- `CliffSprite` 在人物后方。人物由画面裁切，不用土坡遮掉身体。镜头调色仍z14；前景父z15；UI z30。

## 动画

默认等待60秒，花4秒从右下向上走入，停留20秒，再沿原路径用4秒离开。步行使用独立12帧/6fps图集，含肩背左右摆动和两次步态起伏；停留切换12帧/3fps呼吸。人物保持不透明，不再原地淡入。下半身不在镜头内，本版没有制作可见腿部行走。切入商店或战斗继续沿用暂停/返回续播。

可编辑原件：`art-work/2d/environments/camp-foreground/hillside.pxo`、`observer-breathing.pxo`、`observer-walking.pxo`。本次仍由同目录 `author_foreground.gd` 在 Pixelorama 1.2.4 原生环境绘制与保存，不是鼠标逐点手绘、未使用图像生成模型。三份原件保存后逐帧/逐层及合成回读，failures=[]。Pixelorama 界面曾输出一条 ensure_control_visible UI滚动提示，与数据回读分开记录。

旧侧视全身稿保存在 `art-work/2d/environments/camp-foreground/archive/side-hill-rejected-20261202/`，旧截图为本目录 `rejected-side-hill.png`。不再使用旧“露脚贴坡顶”测试作为本版验收标准。

## 验证

Mac / Godot 4.7.2 Compatibility / 基于 main 1c822b9f 的未提交工作区：

```sh
godot --path game --script ../tests/camp_foreground_perspective_test.gd
godot --path game --script ../tests/camp_foreground_ui_test.gd
```

两项分别输出 `Camp foreground perspective failures=0`、`Camp foreground UI failures=0`。前者覆盖连续入场方向、全程不透明、步行/呼吸切换、离场和四种窗口尺寸下的上半身裁切；后者回归底栏、装备、图鉴和商店赎回。人工检查了连续入场采样和最终四尺寸截图；未作Windows验收。

`rest.png` 为停留；`arrival-00.png`～`arrival-08.png` 为连续4秒入场；`slope-without-person.png` 检查地表；`breathing-00.png`～`breathing-11.png` 为呼吸周期。源码、原件和图集哈希见 version.json。

审阅运行：

```sh
godot --path game --script ../tests/camp_foreground_perspective_test.gd -- --review
```

打开即演示首次入场，R重播入场；正常入口的60秒等待与20秒停留不变。未提交/发布。

后续已修复呼吸变形导致的透明横缝，动画原件与本目录呼吸/入场截图已更新。原因、全24帧alpha检查与版本见 [横缝修复](../animation-seam/README.md)。

2026-12-02 亮度与停留调整：按作者要求，整个前景组的RGB亮度乘0.8（人物、土坡、花草一起压暗20%，alpha仍为1），不改变营地后景和UI。人物走到停留位置后停留20秒再离开；4秒入场/4秒离场与60秒缺席不变。已更新并运行透视/时间边界验证。
