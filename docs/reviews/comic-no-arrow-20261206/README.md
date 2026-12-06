# 漫画取消右下箭头

2026-12-06，按作者要求移除 `comic_sequence.gd` 创建的黄色前进标记，没有新增提示或替代按钮。沿用整页点击：播放对白时补全本格，随后点击进入下一格，最后「出发」格自动进入第一关。左上返回与右上齿轮保留。

macOS / Godot 4.7.2 Compatibility 实机运行 `tests/comic_sequence_test.gd`，259 项检查、0 失败。使用临时营地存档，完整走过两页九格、点击补全、自动进入第一关、回营及重播。截图使用当前无箭头版本。

```sh
COMIC_CAPTURE_DIR="$PWD/docs/reviews/comic-no-arrow-20261206" godot --path game --script ../tests/comic_sequence_test.gd
```

该检查包含以真实时间计量的拟声音节间隔，使用正常帧时运行；不要加 `--fixed-fps` 改变模拟时间与实际时间的对应关系。

- [第一页第二格](02-panel.png)
- [第一页四格](04-panel.png)
- [第二页出发格](09-departure.png)
- [检查结果](results.json)

这里只调整箭头显示；漫画分格、插画、对白、字体和声音资源沿用现有实现。本轮图形验收未覆盖 Windows。
