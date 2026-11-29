# 分层地面机制样片

独立试验，基于 3182424，未接入正式战场。Codex 编写原创 shader，与《沉星之序》资源研究对照，不含原作贴图或二进制。人物复用本项目现有授权素材。

运行 `godot --path game res://../tests/battle/archive/ground_study/ground_study.tscn`，数字 1–5 切换土地、草土混合、石板、格界、苔藓层。当前固定 640×360 画布，未做任意窗口适配。截图生成：`godot --path game --script ../tests/capture_ground_study.gd`，需真实图形渲染。

五张 layer-N.png 为实际 Godot 渲染截图，640×360 最近邻放大至 1280×720。已完成导入及五层截图检查，正式战斗未修改。美术尚未通过作者审核：地表色块与格界可读性需要继续调整。这里演示分层控制，不代表已复刻原作全部 shader 行为。
