# jiaxian

本 App 在当前仓库开发；先读根 AGENTS.md 与 app.manifest.json。
业务、品牌、路由、数据 schema 留在本 App；共享包只通过公开入口引用。
Dart 包 jiaxian，新增状态 namespace jiaxian.local.v1；native IDs 以 manifest 为准。
运行与构建显式选择本 App；地图能力必须显式 mode/region 并先同意供应商隐私信息。
测试在本 App cwd 运行；公共包修改需运行其全部消费者回归。不得提交 config/local、凭证或 build。

## 跨端同步开发规则（强制）
- **Web 与移动端默认同步修改**：稼先社区的 Web 端（`/Users/redschapira/JiaxianOp`）与 Flutter 移动端（`/Users/redschapira/GoogleDesign/AppPlatform/apps/jiaxian`）作为同一产品协同演进。除非用户明确指定“仅改单端”，否则任何涉及频道内容、账号与头像体系、直播/视频形态、小稼萌宠交互、外观设置位置或核心 UI 体验的改动，必须默认在 Web 端与 Flutter 移动端**同步落地**，并分别完成对应端测试验收（Web Chrome / Maven + `flutter analyze && flutter test`）。
- 若改动同步影响 5 年规划汇报材料（`/Users/redschapira/GoogleDesign/jiaxian-5yr-plan`）中的实拍截图，也需一并刷新。
