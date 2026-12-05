# Skills Index

本仓库**不维护**可复用技能提示词层（2026-12-05 指令文本审计 + 盲法消融裁决：通用方法提示词在 18 次真实任务运行中 0 次被打开、无得分贡献，详见 `docs/analysis/2026-12-05-1300-instruction-ablation-results.md`）。

- plan 模板中的 `Skill: <name> | none` 字段一律填 `Skill: none`。
- 同一错误模式反复出现时**直接机械化拦截**（heuristic script / static check / CI guard，见 `docs/agents/docs-structure-and-maintenance.md` 经验沉淀阶梯），不新增 prose 技能。
