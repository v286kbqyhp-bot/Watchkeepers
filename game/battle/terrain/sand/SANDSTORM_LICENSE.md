# 沙尘暴 Shader 来源与适配

REKIEX — Sandstorm / Fog Shader (Godot 4.X)
https://godotshaders.com/shader/sandstorm-fog-shader-godot-4-x/
页面代码 MIT；页面图片、视频不包含在代码许可内。2026-11-29 核对。

按作者本会话选择第一个参考并要求叠多层雾的指示适配。保留原版 detail_noise → noise 二次采样坐标扰动与沿高度改变密度的思路；fog/FogVolume 改为 canvas_item 的 6 层小雾片与高度错层、等轴投影和连续格子遮罩，采用 FastNoiseLite 无缝噪声、沙色插值及 1.6 秒淡入。没有复制网站图片或视频。不是原版 3D 体积渲染，不宣称视觉完全一致。

MIT License

Copyright (c) 2025 REKIEX

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

作者反馈后的适配修正：新增稳定随机小雾片分布，六层错速移动，总不透明度上限 66%，保留单位可见性。
