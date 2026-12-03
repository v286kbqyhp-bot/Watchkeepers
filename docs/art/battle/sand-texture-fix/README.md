# 沙地纹理修复

日期：2026-11-30。Mac Apple M5 / Godot 4.7.2 ed1daf0bf / Compatibility，基于 main 551e813 的未提交工作区。AI 辅助代码修复；复用作者选定的 Fab Rippled Sand，无新增、重绘或替换美术。

## 证据与根因

关卡拆分前后的 ground_sand.gdshader 与沙地素材未变化，默认关卡仍有相同 7 个沙格。3 张原贴图均为 1024×1024、10 级 mip，正确加载不代表 GPU 取样正确。之前已有 Mac 沙纹不符 Windows 的待核查记录，此前工作没有修掉这一问题。

before.png 实际显示为近乎纯色。单独关闭 mipmap 只恢复底色颗粒；normal-filter_linear.png 仍是完全平的默认法线，height-filter_linear.png 是白色，证明不是只有 mip 过滤。临时减少 sampler 后（eight-samplers-diagnostic.png）沙纹立即出现，该诊断画面临时关闭石地／草底洞，不能作为正式结果。

原 Shader 共 11 个自定义 sampler；在本机 16 槽 Compatibility 路径，按序分配的沙地高度／法线落在引擎保留槽。Godot 官方源码可交叉核对：[材质自定义槽从 1 起绑定](https://github.com/godotengine/godot/blob/master/drivers/gles3/storage/material_storage.cpp)、[Canvas 默认法线／高光和其他保留槽](https://github.com/godotengine/godot/blob/master/drivers/gles3/rasterizer_canvas_gles3.cpp)。master 用于解释机制，不冒充本机二进制的逐行同版本证明；根因另有本机 GPU 减 sampler 对照支持。

## 修复

- 12×12 逻辑区域图合并到 RGB：R 沙地，G 石地覆盖率，B 草底洞，通过一个 terrain_regions sampler 读取，nearest / repeat disabled。原 blend_breakup 使用 Polygon2D.texture 基础槽，nearest / repeat enabled；TEXTURE 仅在 fragment 直接读取，兼容 headless 的 Shader 编译器。
- 两张原法线／高度贴图放进 Texture2DArray 的 0、1 层；只进行相同 RGB8 格式转换，保留尺寸和全部 mip。数组首次使用时创建并缓存；不是新生成的美术。
- 地面仅使用 7 个自定义 sampler，加 Canvas 基础槽；保留原沙纹光照、3.5 格周期、沙岸过渡、色调和所有素材。
- after.png 为正式入口最新画面，沙纹、石地、水边、草底洞均保留；已目视核对。

## 验证

`tests/battle/sand_texture_test.gd` 真实 GPU：原素材像素与完整 mip 数据逐层比较、custom sampler <=7、默认关卡沙地的真实法线与平面法线负对照、三通道地形修改／清除。468 个沙地内部采样点的平均亮度响应约 0.02563，旧平面法线不会通过 >0.015 的阈值。测试不是仅检查贴图对象存在。

同时回归 terrain_structure_test（headless）与 level_pipeline_test（GPU），包含地形刷新、恢复、加载／重载、独立试玩与文件隔离。各项结果见同目录日志；Windows 未复验。正式画面以 after.png 为准，其余 PNG 为明确标记的定位实验。
