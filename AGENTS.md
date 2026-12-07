# AGENTS.md — JiaxianNext 硬性工作区规范

## 唯一真相源（Single Source of Truth）
所有针对「稼先社区 / 运营分析看板 / 稼先移动端 / 5年规划汇报 PPT」的读写、搜索、构建、测试、启动服务与 Git 操作，**必须且只能**在以下目录内执行：
- **唯一主仓根目录**：`/Users/redschapira/GoogleDesign/JiaxianNext`
- **唯一 Git 远端**：`https://github.com/johntangxia/JiaxianNext.git`（分支 `main`）
- **Web 前后端与 Docker**：`/Users/redschapira/GoogleDesign/JiaxianNext/web/`
- **Flutter 移动端**：`/Users/redschapira/GoogleDesign/JiaxianNext/mobile/apps/jiaxian/`
- **HTML 5年规划主 PPT**：`/Users/redschapira/GoogleDesign/JiaxianNext/jiaxian-5yr-plan/`

## 严格禁止访问的已废弃旧目录（黑名单）
任何 AI Agent 或自动化脚本**严禁读取、修改、grep、构建、启动服务或 Git 提交**以下历史目录：
1. `/Users/redschapira/JiaxianOp`
2. `/Users/redschapira/GoogleDesign/jiaxian-5yr-plan`
3. `/Users/redschapira/GoogleDesign/jiaxianAILearning`
4. `/Users/redschapira/GoogleDesign/AppPlatform/apps/jiaxian`

如用户在历史引用中无意提及旧路径，Agent 必须自动映射到 `/Users/redschapira/GoogleDesign/JiaxianNext/` 下的对应新路径执行。
