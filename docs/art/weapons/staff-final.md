# 法杖用户调整版

仓库已按作者要求设为私有，当前素材与工程用于同项目协作者的两台设备同步。

## 当前交付

- [法杖 GLB](../../../art-work/3d/weapons/root-crystal-staff/staff.glb)：约 9.9 MB，5 个网格、4 个材质、9 张内嵌贴图，无灯光、相机或动画；已重新导入 Blender 验证。
- [可编辑工程](../../../art-work/3d/weapons/root-crystal-staff/staff.blend)：紫色宝石含透射、自发光材质，保持轻量预览。
- [用户手动调整原件](../../../art-work/3d/weapons/root-crystal-staff/user-adjusted.blend)：改宝石材质前的当前窗口保存。
- [渲染近景](staff-detail.png)。
- [来源记录](../../../art-work/3d/weapons/root-crystal-staff/sources.json)、[导出验证](../../../art-work/3d/weapons/root-crystal-staff/export-validation.json)。

全部已下载武器原件位于 `art-library/sources/3d/weapons/`，路径与 SHA-256 见 [assets.json](assets.json)，相对路径均以仓库根为基准。工程贴图已打包，GLB 贴图内嵌，不依赖 Windows 盘符。

`export_staff.py` 可在源工程所在目录通过 Blender 后台运行；用户摆放变换保留。GLB 的透射和自发光不等同于后期光晕，尚未完成 Godot 导入或游戏性能验收。

旧 v001～v004 试作不参与本次同步。当前建议像素序列帧与实时 2D 特效混合：形变和固定视角烘焙，游戏负责轨迹、命中、拖尾和宝石发光遮罩。

## 授权

第三方模型与贴图保持 Fab Standard License，不改标为项目代码许可。私有仓库仅供同项目协作者使用；不得将这些原件/可提取模型单独公开再分发。官方说明：https://www.fab.com/eula 。宝石几何和材质由助手按作者授权制作，整体摆放经过作者手动调整。
