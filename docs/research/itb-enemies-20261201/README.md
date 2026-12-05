# 基础敌人 REA 核查记录

2026-12-01。设计结论见 [基础敌人机制拆解](../../design/陷阵之志-基础敌人机制拆解.md)，重写结果见 [地精设计文档](../../design/地精设计文档.md)。作者后续确认三种基础机制为首批制作方向，并要求扩充评分细则与备选库；已补原版/AE普通攻击型和七种灵虫，其他候选不代表全部制作。本轮没有修改运行代码或美术。

| 文件 | 内容 |
| --- | --- |
| rea-artifact.json | REA 6.4.0 inspect-artifact 完整返回；应用包清单、哈希、限制和证据编号 |
| rea-macho.json | REA inspect-macho 完整返回；实际可执行文件身份与架构 |
| rea-readiness.json | doctor 完整返回；本轮没有可用的深层 native 分析引擎，不是包检查失败 |
| source-manifest.json | Skill／CLI／Node 路径、版本、18 个选中文件的 SHA-256 与 inventory 匹配结果 |
| document-sync.json | 仓库与 Obsidian 两份文档的写后回读哈希；同步后生成 |

复核使用现有缓存中的 CLI，没有重新安装或修改全局 MCP 配置。Skill 位于 `/tmp/16days-rea-review/.agents/skills/reverse-engineer-anything/SKILL.md`；此前仅检查 PATH 和当前技能目录会漏掉它。

本轮实际运行的检查形式如下，JSON 输出保存在本目录：

```sh
/Applications/ChatGPT.app/Contents/Resources/cua_node/bin/node \
  /Users/a488/.npm/_npx/af752b90495482d7/node_modules/rea-agents/scripts/rea.mjs \
  inspect-artifact '/Users/a488/Library/Application Support/Steam/steamapps/common/Into the Breach/Into the Breach.app' --format json
```

另使用同一 CLI 的 `inspect-macho` 与 `doctor --target` 检查 `Contents/MacOS/Into the Breach`。REA 输出认证包内文件身份；Lua 机制结论来自对相符文件的直接静态阅读，未把普通读取称作反编译。

未复制商业游戏脚本、图片、模型或包体。未启动游戏进行运行验收。束缚解除、推动后的原生意图更新、最终 AI 决胜和出怪受阻生命周期仍未核实；这些问题在设计稿明确保留，不能从脚本局部函数推导为已证明。

旧地精稿与 Obsidian 同名文件修改前完全一致，SHA-256 为 `1c53f2d67d5feb5403b6b8ac56621b4a3ca70f7f2af11903cb08c68145d39dda`，可从仓库提交 `31824242` 回查。AI 辅助分析和文档改写；未提交或发布。

2026-12-03 的后续核查沿相同版本的 arm64 原生调用追到了候选站位、火线判断、位置与攻击分的比较，以及真正出手时的队列重建，在 Godot 复现了弓手互相挡箭的两处漏判。随后按作者选定的原作 5／5 权重移植到三种基础敌人，并实测了同窗口试玩与玩家推动后的友伤。[地精友伤与原作选招复核](../itb-friendly-fire-20261203/README.md)
