# 前景人物动画横缝修复 · 2026-12-02

作者在实际营地播放中发现胸背部横向断裂。原因位于 Pixelorama 绘制脚本的动画变形：旧代码逐个源像素向上前推，将位移取整后，源相邻行可能落在目标相隔两行的位置，留出完整透明行。高斯模糊采样该行后，袍子内部出现约0.612的alpha，森林从衣料中透出。

复现：12帧呼吸中第3～9帧（0起算）共7帧存在内部透明横缝，对应原图y=139、179、195、200、195、180、140。初次诊断检查中部47列，每个坏帧检出47个透明像素。`before-validation.json`、`before.log`、`before-breathing-06.png` 留存原问题。

修复 `author_foreground.gd::sample_deformation`：改为逐目标像素反向求源坐标，以4次固定点迭代逆解同一位移曲线，最近邻取样。呼吸幅度、步行摆动/起伏、配色、构图与高斯Shader保持原设定。呼吸和步行共用该实现，避免未来另一路重现前推漏点。

在 Pixelorama 1.2.4 原生环境重新制作两套动画PXO/PNG并逐层逐帧回读，failures=[]。Pixelorama界面输出过延迟滚动控件生命周期提示；数据回读成功，与文件数据验证分开记录。

验证：

```sh
godot --path game --script ../tests/camp_foreground_seam_test.gd
godot --path game --script ../tests/camp_foreground_perspective_test.gd
```

Mac / Godot4.7.2 Compatibility / main 1c822b9f 未提交工作区。`Camp foreground seam failures=0`、`Camp foreground perspective failures=0`。扫描全部12呼吸+12步行帧，实体轮廓内缩4像素区域无透明漏点；真实GPU透明视口中，袍子中心区域每帧alpha=1。重新检查正常场景完整呼吸周期与连续入场采样；视觉截图位于 ../foreground-perspective/breathing-*.png。

此检查针对动画连续性，不能代替作者对透视、人物外观与氛围的确认。未提交发布，未Windows验收。
