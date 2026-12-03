# 右转后向右下离场 · 2026-12-02

作者纠正：20秒指离开后的缺席时间，不是停留时间；离场必须先向右转，再慢慢朝右下走，禁止复用背影倒退。

现为：缺席20秒 → 4秒背影入场 → 停留120秒呼吸 → 原地右转1.5秒 → 向右下6秒离场。离场从静止起步，0.6秒后匀速，路径使用独立exit_offset=(210,144)原生像素；入场保留entry_offset=(146,320)。停留、转身、离场首帧位置连续，转身末帧与右向行走首帧使用同一侧向原稿。半身构图与纯黑前景保留；腿脚在镜头外，仅表现肩背步态，不声称新增全身走路动作。

新增Pixelorama原生可编辑 observer-turn-right.pxo（12帧/8fps）及 observer-walking-right.pxo（12帧/6fps），沿用原黑袍人物的三层结构。为作者明确授权的绘制与转向修订，AI辅助原生绘制脚本；没有引入外部人物素材。全部5份PXO逐层逐帧回读与导出PNG一致，failures=[]。Pixelorama仍有原生滚动控件警告及批处理退出资源清理日志，不把日志称为无错误；保存/回读结果另核验。

验证环境：Mac / Godot4.7.2 Compatibility / main基于1c822b9f的未提交工作区。

- camp_foreground_perspective_test.gd：0失败，包含原地右转、独立离场图集、向右下运动、120秒停留、20秒缺席边界；frame-000～095是本轮8秒连续GPU采样（12fps），departure-contact.png为其中6帧近景。
- camp_foreground_seam_test.gd：48帧0失败，覆盖呼吸/入场/右转/离场与高斯模糊后的实体alpha。内缩检查改为完整9×9邻域，避免旧五点检查把侧颈凹角误认作实体内部。
- camp_foreground_ui_test.gd：真实GPU运行0失败，含新阶段时间及子界面暂停/返回。

实际打开两份本轮PXO，停在右向行走并播放，见pixelorama-open.png。营地审阅运行：

```sh
godot --path game --script ../tests/camp_foreground_perspective_test.gd -- --review --exit-review
```

启动后1秒开始转身；D重播离场，R重播入场，仅测试入口快捷键。画面与步态仍待作者审阅，不据技术验证声称审美通过。未提交或发布。
