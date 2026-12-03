# 营地前景像素审阅稿

- 素材 ID：camp-foreground-20261202。
- 来源：用户附件 EB284373-B5A0-4A49-9265-B23ECA259023.jpeg；用户确认该图为概念参考，后续更正炭黑袍、土坡花草、独立前景模糊与脚底站在坡顶。附件哈希及成品哈希见 ../../camp/foreground-ui/version.json。
- 制作：AI 辅助脚本在 Pixelorama 1.2.4 原生环境绘制，非逐点鼠标手绘，未使用图像生成模型。
- 用户本轮允许原创前景；非第三方免费素材下载，不将授权推广至其他资产。
- 复用：既有 battle dirt.png 及 flower-0-0.png，保留原许可义务；旧花图的逐项作者/授权证据待补齐。本轮未公开分发。
- 工程：art-work/2d/environments/camp-foreground/hillside.pxo（4层）、observer-breathing.pxo（3层/12帧/3fps），与同目录 author_foreground.gd。
- 导出：game/camp/art/foreground/。未转入 art-library/ready/，外观待确认。
- 技术：PXO逐层逐帧与合成PNG回读一致；GPU核对尺寸、动画、分层及脚底支撑。记录 docs/art/camp/foreground-ui/README.md。
- 下载状态：不适用；外观：待作者确认；技术：Mac专项通过；接入：营地审阅；提交/发布：未执行；Windows：未验收。


后续修订：作者否定侧视山包与全身构图，改为近景透视地表与半身，右下向上步行入场。新增 observer-walking.pxo（3层/12帧/6fps），呼吸/步行原件均160×400。旧稿在工程archive目录保留；最新来源/哈希/检查见 docs/art/camp/foreground-perspective/。


2026-12-02 作者纠正营地前景时间与离场（覆盖此前20秒停留及背影倒退）：`foreground_observer.gd` 缺席20秒、入场4秒、停留120秒、原地右转1.5秒、面朝右下6秒步行离场；`turn_texture` 与 `exit_walk_texture` 分别接新Pixelorama12帧图集，离场独立offset=(210,144)，不再倒放背影。保留半身、纯黑前景及原高斯模糊分层。实际GPU透视/时间测试、48帧接缝测试、UI回归均0失败，记录 `docs/art/camp/right-turn-exit/README.md`。审阅入口 `godot --path game --script ../tests/camp_foreground_perspective_test.gd -- --review --exit-review`，D重播离场/R重播入场，仅测试快捷键；新版已修改与测试，作者外观确认仍待完成，未提交发布。
