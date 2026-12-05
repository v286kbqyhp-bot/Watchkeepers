# 第二篇漫画：照片滤镜初稿

2026-12-05 样稿，待作者视觉确认。未接入正式游戏。

## 交付

- `第二篇漫画-照片滤镜初稿.png`：1366×1024 全页预览。
- `第二篇漫画-照片滤镜初稿.pxo`：Pixelorama 原生工程，37 层。
- `独立分格/01` 至 `05`：五个独立分格，各有 `.pxo`、合成 PNG、独立组件 PNG。
- `独立分格/漫画分格.tscn`：五个独立 Node2D（NO01–NO05），每个节点保留底框、背景、人物底色、原稿线条、对白框与像素文字的独立子层。分格②的向上伸出的对白属于它自己的节点。
- `确认台词.json`：本轮已确认的全套台词。

从原 PSD 等比缩小至一半排版，保留原分格位置、人物表情、姿态和原稿线条；未重新生成角色。原始 2732×2048 的 14 层导入工程保留在相邻 `erin-house-dialogue-20261205/source-import.pxo`。原 PSD 未覆盖，前后 SHA256 相同，见 `原稿核对.json`。

## 本轮修正

依作者反馈，撤掉大军出征方案，末格改用此前的第二张“小队沿道路出发”参考。站立格重选照片的地面区域，让脚下露出木地板；左下重选同一房间的低处裁切，保留裙摆下的地面，并加入独立接触阴影。右上近景收掉人物下方露底缝；头发位于脸和手后方，左侧及手指之间露出的发区统一着浅金色。

照片做轻微柔化、饱和度降至 53%、对比降至 83%，再叠 12%–16% 的纸色。滤镜不作用于人物线稿与文字。方框在底，照片居上，人物随后，对话与文字在最上层。没有加入牢栏；左下和右上使用同一张住宅室内照片。

## 素材来源

- 男爵府：Daderot，Haddon Hall Parlour or Dining Room，DSC02612，CC0 1.0。[来源页](https://commons.wikimedia.org/wiki/File:Parlour_or_Dining_Room,_Haddon_Hall_-_Bakewell,_Derbyshire,_England_-_DSC02612.jpg)。原图和许可页面保存在 `art-library/sources/2d/comics/erin-house-backgrounds/`。
- 洛萨特宅邸：Daderot，Haddon Hall Great Chamber，DSC02665，CC0 1.0。[来源页](https://commons.wikimedia.org/wiki/File:Great_Chamber,_Haddon_Hall_-_Bakewell,_Derbyshire,_England_-_DSC02665.jpg)。用同一照片的不同裁切，局部现代开关由照片自身邻近墙面覆盖。
- 出发：作者指定此前候选②，Ted Nasmith，*The Fellowship Leaving Rivendell*。[作者来源页](https://www.tednasmith.com/tolkien/the-fellowship-leaving-rivendell/)。原图与权利记录保存在 `references/`；原作者保留版权，没有验证游戏发行许可。本次只作作者指定的排版样稿，未接入游戏。
- 像素字体：项目已有 Ark Pixel 12px 与 Fusion Pixel 12px 中文回退。

## 核对

Pixelorama 原生保存后重新打开，整页逐层像素与合成一致，五个独立分格的合成也分别回读一致；文字没有越出指定对白区域，未缺字。结果见 `分层与检查.json`。已检查整页实际预览；仍由作者判断画面气质、透视与上色是否符合原意。

Pixelorama 批量打开多个文档时会产生编辑器滚动容器日志，退出时也有资源回收日志；未影响原生文件的保存和像素回读。不要把这些软件检查当作作者视觉确认。
