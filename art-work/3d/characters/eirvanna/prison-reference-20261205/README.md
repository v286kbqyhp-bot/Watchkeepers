# 白袍女 · 囚禁场景绘画参考

2026-12-05。作者要求用 Blender 摆白袍女在牢中坐着、衣衫褴褛的正面绘画参考；剧情为黑袍男来要求她去工地干活。

本目录为独立静态姿势审阅稿。原始角色和游戏动作文件没有覆盖。`white-robe-prison-reference.blend` 为可继续编辑的工程，`white-robe-front.png` 为正面参考，另有左右侧、背面及前后斜角核对图。当前拍摄主体为白袍女，牢房与黑袍男构图范围待作者回复。

角色：EIRVANNA // The Ivory Frost Oracle，作者 6 / Atahan3D，CC BY 4.0，来源 https://sketchfab.com/3d-models/eirvanna-the-ivory-frost-oracle-8956fbef43bf4db9a9cae95987bab55b 。原角色标注 AI 生成；本轮未用图像生成工具代替 Blender。许可 https://creativecommons.org/licenses/by/4.0/ ，原包与版权记录见 art-library/sources/3d/characters/eirvanna/。

复用已有 `../eirvanna-walk-body-trial.blend` 的模型、UV、材质和适配骨骼，先清除副本动作再摆低坐、前倾姿态；原脸和上半身轮廓保留。原模型没有独立可用的裙下腿脚，坐姿采用原衣袍网格重塑落地垂褶，不声称重建了完整人体。下摆几处缺口来自原网格删面，污旧以独立材质与顶点属性作用于下摆，脸部贴图保持原样。仅静态绘画参考，不适合作为已验收动画资产。

`build_reference.py` 建立坐姿，`finish_reference.py` 输出磨损审阅稿及六视角。使用 Blender 5.3.0，实际源哈希与渲染路径见 render-record.json。版本基于 main / 1b861de4 的现有工作区；未提交、推送或接入正式游戏。

六视角已逐张目视核对：面部、颈部与肩部保持原结构，披风连续；下摆撕口存在锯齿，属于本轮破损草稿，尚未获得作者外观认可。当前为静态低坐前倾参考，没有新增动画或独立腿脚。

Blender 实机交接：已独立打开 white-robe-prison-reference.blend，窗口标题与本轮文件一致；材质视图、正面相机、Scene「White robe - prison seated reference」、第 1 帧。静态参考无播放 Action，原游戏动作工程未修改。
