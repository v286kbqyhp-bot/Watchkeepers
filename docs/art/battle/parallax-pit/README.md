# Parallax pit / 地洞视觉试样

来源：binbun, Parallax mapping, https://godotshaders.com/shader/parallax-mapping-2/
页面代码许可：CC0 https://creativecommons.org/publicdomain/zero/1.0/ ，2026-11-29核对。许可针对代码，不包含页面预览媒体。

本轮由 Codex 按作者指定源码适配：spatial 改为 canvas_item，固定等轴观察方向、格子遮罩、世界像素对齐、土色阶、流动速度降低。保留原版极坐标噪声、overlay阈值、多层max与深度衰减计算。噪声复用工程 blend_breakup.png，不复制网站预览素材。

12层；深度0.65；衰减1.8；流速0.035。可调 uniform 在 parallax_pit.gdshader。画面深度是视觉模拟，没有切开真实地面网格。当前固定相机，不宣称支持动态3D视角。

唯一入口 terrain_scene.tscn，默认沙地左侧(2,6)。已验证地图状态驱动显示及恢复普通地面，外观待作者审核。未提交推送。


2026-11-29 洞口衔接修正：移除统一棕色洞壁。PitLayer 在地面后、洞层前使用一次 BackBufferCopy，Shader 读取当前地面实际颜色与纹理；最外沿保持原色，向内压暗并保留视差层。固定屏幕采样不包含后绘制的单位及提示。地图切回普通地面的测试再次通过。


草底地洞试样：`pit_ground = "grass"` 保留洞格的草地底纹，在地面 Shader 中绘制，再由洞层读取并向内压暗；未设置时沿用原普通地面。默认(2,6)开启草底，邻格(1,6)放原版长草作为衔接参考。该字段仅对 surface=pit 生效，不在洞内生成草叶。


洞口黑晕修正：删除径向 smoothstep 压暗带，改为明确的像素洞口裁切；洞口以外透明、直接显示原地面，暗部仅在洞口内部按视差层生成。洞口半径由0.94收至0.78，保留周围草面。实渲染与地形恢复测试通过，最新图 grass-sharp-rim.gif。
