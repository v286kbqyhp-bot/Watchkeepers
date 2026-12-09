# Windows x64 修正版

文件：Watchkeepers-Windows-x64-35a2f54.zip
源码提交：35a2f549d5879c330b0f81017098e3da2534e516
大小：80936378 字节
SHA-256：B75B58F8C3E6036952F6C5C34266CEAA73CB1A1A59E82A232D1D9B1FF82B3353

修复发行版点击商店时直接读取未打包 PNG 原始字节导致背景加载失败与崩溃的问题，改用 `ResourceLoader` 加载导入资源；同时补齐结算界面、覆盖存档确认框及开场封面在发行模板下的 `layout_mode` 布局，并加固战斗结算异步等待后的生命周期检查。已使用 Windows Release 模板实机验证打开商店与完整五关端到端流程（0 失败）。

解压后运行 Watchkeepers.exe，EXE 与 PCK 保持同一目录，无需安装 Godot。旧 45fb711 包已由此修正版取代。
