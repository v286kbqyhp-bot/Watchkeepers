# 像素遮罩水面 v2

2026-11-28。按用户提供的小红书作者「扇贝不好吃」的公开演示说明，采用像素遮罩、预计算连续水深场、浅滩透底的实现方向。本次由 AI 辅助编写 Godot 适配代码，没有获取或复制作者完整源码。

入口：game/battle/water_study/preview.tscn，F6 运行。W 对比原陆地，空格暂停水纹，1/2 切换连续池水与单格/L形/棋盘边缘布局。

## 实现

- 在既有 ContinuousGround 材质中绘制水，不新增水面网格，不采样屏幕、不创建额外水面 RenderTexture。预览器既有 SubViewport 仍保留。
- ground_water.gdshader 保持基础地面的计算，末尾调用 water_surface.gdshaderinc。原基础地景文件未改动。
- fields/mask-1.png 和 mask-2.png 是 384×192 原生画面像素的可编辑二值遮罩。当前轮廓由水格布局生成并进行小幅像素侵蚀，不声称是手绘岸线。
- tests/bake_water_fields.py 使用两遍八邻域距离变换（直向权重 1、斜向 sqrt(2)，近似欧氏距离），输出水内与陆侧的距离。只在编辑或布局改变时预计算，不在每个片元循环查邻格。
- field 的 R=水域、G=水内距离/24、B=陆侧距离/8。RGBA8，无 mipmap，最近邻采样。每幅未压缩约 288 KiB。
- depth_pixels 默认 18 原生像素，模拟近岸到深水的过渡；并非物理水深。flow_speed 默认 0.3，控制轻微水纹和水底纹理扰动。
- 浅水显示沙泥底色和稀疏小石子，向内部转青绿。岸边使用湿岸暗线和断续反光。本轮固定为安静池水，无海浪、焦散或海河湖自动分类。

重新生成：python tests/bake_water_fields.py。手工编辑 mask 后运行 python tests/bake_water_fields.py --reuse-masks，保留遮罩原件重算距离；布局没有在正式游戏中动态接入。

## 验证

Godot 4.7.2 / NVIDIA OpenGL 实际渲染通过，无脚本或 Shader 错误。capture_water_study.gd 断言不存在额外 WaterSurface 节点，现有地面绑定新 Shader。截图检查了连续池水、单格、L形和棋盘边缘水域；内部无额外岸线，光幕仍可见。输出 water.png、land.png、joins.png、motion.png 和 24 帧动态预览 water-motion.gif。

当前水面整体视觉方向已获作者认可，尚未接入战斗规则。岸线整体仍受逻辑格轮廓限制；可在像素遮罩中继续精修。提交仅包含本版使用的资源，不包含旧 water.gdshader、综合地形样稿或沙地试样。场景底图沿用已有来源与本地研究用途说明。

## 作者反馈

2026-11-28，作者评价：整个效果不错，我们去做下一个地块。当前水面整体视觉方向获得认可。随后作者要求删除多余水面和沙地试样，并提交、推送保留版本。作者在本地执行清理命令后，已核对旧水面 Shader、综合地形样稿、沙地试样及对应脚本和日志均已删除；这些文件此前未纳入 Git，仓库仅保留本版水面。
