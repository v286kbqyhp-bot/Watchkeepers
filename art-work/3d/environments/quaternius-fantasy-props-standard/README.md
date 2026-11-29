# 素材导入检查工程

这里只验证已选 Quaternius 原件能被 Godot 读取，不创建背景、美术或 UI。

`candidate_gallery.gd` 另外渲染原包的 9 件小物与 2 件灯具供选件，输出到 `docs/art/shop/props-lighting-candidates-20261129/`。渲染仅用于原件检查，不代表新候选已选定、已完成无烘焙材质适配或接入正式游戏。

从仓库根目录运行：

```sh
godot --headless --path art-work/3d/environments/quaternius-fantasy-props-standard --script check_import.gd
```

输出到同 ID 原素材目录的 `godot-import-check.json`。工程使用仓库相对路径，不依赖 Mac 绝对目录。已在 Godot 4.7.2 标准版检查 17 件，失败数为 0；Windows 未实测。原始切线空间法线可读取不等于 2D 配准法线或最终视觉已验收。
