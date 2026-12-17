# 一句提示词（直接复制给新会话）

> 工作区设为 `D:\GameDev\sow-melons-reap-beans-rebuild`。完整规格在同目录的 `SPEC.md`、`PRESENTATION.md`、`TEXTS.md`，验收在 `ACCEPTANCE.md`。这四个文件就是“压缩后的游戏设计”；不需要读取旧仓库 `D:\GameDev\sow-melons-reap-beans`。

```
在 D:\GameDev\sow-melons-reap-beans-rebuild 中，先读 AGENTS.md、SPEC.md、PRESENTATION.md、TEXTS.md 和 ACCEPTANCE.md，然后按规格从零实现《Sow Melons, Reap Beans!》：完整复刻 D-037 单关闭环（采蘑菇卖钱、买装备种地、打怪拿核心、解锁霸主种子、完成仪式、击败两阶段霸主、交付核心通关），并在其上实现三项新增需求——（1）存档系统：按 ESC 暂停菜单的“存档”可随时保存，最多 3 个手动槽 + 1 个自动槽，成功种植/套种/种下霸主种子以及霸主被实际召唤时自动覆盖自动槽，主菜单和死亡面板可读取已有存档，死亡后可选“重新开始”或“从存档开始”，战斗/作物/掉落/Boss 中状态都要能完整保存和恢复；（2）环境套件：用已复制到 Assets/Models/Environment/NatureKit/ 的 Kenney Nature Kit 替换 Level01 的白模/灰盒，保持原碰撞、坐标、平台高度、交互与 Boss 震地判定不变，Kit 装饰不加碰撞；（3）交互/战斗音效：按 SPEC §9 接入已登记的 Kenney 音效（脚步、种植、草叉攻击、浇水/施肥、阿豆对话、售货机、Boss 出现与四类招式），全部走 SFX 总线。保留已就位的 Assets、project.godot、tools 和 DevTools，实现其余全部 Scripts/、Scenes/、Tests/（包括已注册的 SaveManager autoload 和 6 个验收测试），通过 tools/dev.ps1 check 与 tools/test_all.ps1，并让 ACCEPTANCE.md 的必需项全部通过；所有规则、数值与文案严格按规格，制作名单展示全部 22 条署名，1280×720 和 1920×1080 下 UI 正常，日志无 Script/Parse/Project Error；不要读取旧仓库的 docs/、logs/、Tests/，不要在新工程生成 HANDOFF、DECISIONS、审计记录或日志入库。完成后只汇报完成内容、测试结果、仍存在的差异和需要用户决定的事项。
```

只需要这一条消息即可开始；上述规格文件会随工程一起提供，避免把几百 KB 的历史文档塞进提示词。
