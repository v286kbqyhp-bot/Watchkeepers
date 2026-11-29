# 人物浅水表现参考

Bruno Simon folio-2025，commit 70764a94756cc4de564e493c8ba46c4b5fe03ed1。
https://github.com/brunosimon/folio-2025/blob/70764a94756cc4de564e493c8ba46c4b5fe03ed1/sources/Game/Materials/MeshDefaultMaterial.js
https://github.com/brunosimon/folio-2025/blob/70764a94756cc4de564e493c8ba46c4b5fe03ed1/sources/Game/World/WaterSurface.js

源码核对：物体材质通过 abs(positionWorld.y - surfaceElevation) 与 surfaceThickness 比较，将交界窄带改为白色；WaterSurface 独立处理水纹与水面。未声称已在浏览器实操车辆。

适配：3D 世界高度改成脚底锚点的 2D 局部高度，小腿遮挡深度 5 世界像素，0.2 秒入/出水过渡；交界白带配合前侧断续椭圆水沫与淡涟漪。仅显示，不改变移动/伤害/潮湿规则。不复制车辆模型或网站素材。当前适配无既有材质的 Node2D 占位角色；正式角色的精灵材质需后续集成，不能直接覆盖已有专用材质。

MIT License

Copyright (c) 2025 Bruno Simon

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