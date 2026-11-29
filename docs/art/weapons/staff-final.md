# 法杖用户调整版

当前目录：`D:/GameArtLibrary/16days/weapons/02-working/staff-final/`。

- `staff.glb`：9,901,232 字节，5 个网格、4 个材质、9 张内嵌贴图，无灯光、相机和动画；已重新导入 Blender 验证。
- `staff.blend`：可编辑源文件，紫色宝石含透射、自发光材质，保留轻量预览。
- `user-adjusted.blend`：从用户当前窗口保存的手动调整原件。
- `staff-detail.png`：当前渲染近景。
- `export_staff.py`、`export-validation.json`、`user-transforms.json`、`sources.json`：导出、验证、用户变换和来源记录。

验证所有网格世界变换与用户保存版本一致。GLB 含 KHR_materials_transmission，自发光不包含 Blender 后期光晕；目标引擎效果仍须配置与验收。

旧 v001～v004 删除请求被自动审批阻止，已改为移入 `D:/GameArtLibrary/16days/weapons/04-archive/obsolete-staff-drafts/`，工作区仅保留当前成品。原始素材保留。

建议采用像素序列帧与实时 2D 特效的混合方式：动作形变和固定方向烘焙，游戏负责位移、命中、轨迹和拖尾，宝石发光遮罩单独导出。Ink Studio 尚未接入运行时，先作为可选离线风格化工具。

## 本次公开仓库同步

仓库为 public。仅同步预览、来源、校验记录和导出脚本；含第三方原始网格/贴图的 GLB、Blend 与下载原件保留本地，未上传公开仓库。Fab Standard License 官方摘要允许私有仓库中的项目协作共享，不允许独立再分发素材：https://www.fab.com/eula 。

共享记录位于 `art-work/3d/weapons/root-crystal-staff/`；脚本需放在本地 `user-adjusted.blend` 同目录运行。预览见 [杖头效果](staff-detail.png)。
