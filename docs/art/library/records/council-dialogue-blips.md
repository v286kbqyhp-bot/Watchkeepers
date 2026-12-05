# 通用逐字对白音效

2026-12-05 作者确认保留三种对白音色，用于区分同一场对话里的说话人。三份单字 WAV 按试听顺序编号，可在不同角色和场景中复用。每显示一个字可触发一次对应音效，试听在标点处留停顿。

| 音色 | 听感 | 长度 | 文件与状态 |
| --- | --- | ---: | --- |
| 01 | 偏亮，短促 | 41 ms | [单字 WAV，已入库](../../../../art-library/ready/shared/audio/council-dialogue-blips/voice-01-blip.wav) |
| 02 | 偏低，圆润 | 53 ms | [单字 WAV，已入库](../../../../art-library/ready/shared/audio/council-dialogue-blips/voice-02-blip.wav) |
| 03 | 中音，带颗粒感 | 46 ms | [单字 WAV，已入库](../../../../art-library/ready/shared/audio/council-dialogue-blips/voice-03-blip.wav) |

波形由 Codex 协助编写的项目合成脚本计算，试听沿用作者的漫画台词。脚本使用 Python 3 标准库，导出 48 kHz、16 bit 单声道 PCM WAV。 [合成脚本](../../../../art-work/shared/audio/council-dialogue-blips/render_dialogue_blips.py) · [漫画台词](../../../../art-work/2d/comics/imperial-council-v2/dialogue.json)

《御前会议》试听的两条对白分轨可以逐采样相加还原原混音。三音色对照按 01、02、03 的顺序，用同一节奏播放「水晶？详细说说。」 [男爵试听分轨](../../../../art-work/shared/audio/council-dialogue-blips/baron-dialogue.wav) · [国王试听分轨](../../../../art-work/shared/audio/council-dialogue-blips/king-dialogue.wav) · [三音色对照](../../../../art-work/shared/audio/council-dialogue-blips/voice-comparison.wav)

入库的三份单字 WAV 与作者听过的版本逐字节一致。文件 SHA-256 如下。

| 文件 | SHA-256 |
| --- | --- |
| `voice-01-blip.wav` | `a8d8d7f1d8cc9bbfc3b611aa37fc415aaeb2d4241c1a24b21166fce9ff77fbcd` |
| `voice-02-blip.wav` | `a7e26136241c17c1d63d0199a5f9acfea5397f3cc98d46b056aab40844fb8620` |
| `voice-03-blip.wav` | `b14b038bd7d873950749738bf9ad8cbc1f96de7021f9bbbb2bfc4efa953f4fcf` |
