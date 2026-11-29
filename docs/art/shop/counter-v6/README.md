# 柜台材质原件 v6

保留 v5 已选柜体几何、封闭背板、正面角度与左右对称。更新木材颜料色和顺纹纹理，删除画在底色中的旧描边；AO、受光边和照明都交给 Godot 程序。

打开 `counter.pxo` 编辑装配层，`counter-normal.pxo` 编辑对应法线。完整未遮挡部件与法线分别在 `counter-complete-parts.pxo`、`counter-complete-normals.pxo`。PNG 与法线按相同尺寸、透明轮廓和锚点逐件导出。`layer-review.png` 并列展示每个完整部件与其法线。

本版底色外观待作者视觉确认，尚未替换 `game/shop` 资源。原生作者脚本为 `author_counter.gd`；运行及回读说明见 [组合审阅](../counter-material-review-v2/README.md)。
