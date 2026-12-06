# JiaxianNext · 稼先社区未来五年规划 & Flutter 移动端

本仓库整合了 **稼先社区 2026–2030 战略规划交互式 Keynote 汇报** 与 **稼先社区 Flutter 移动端应用（仅保留 `jiaxian` App 及核心基础包）**。

## 目录结构

- `jiaxian-5yr-plan/`：15 页 Apple Keynote 风格 HTML 汇报 PPT、28 个单点深度展开页与 Web/移动端双版场景演示视频。
- `mobile/`：纯净 Flutter 移动端工作区：
  - `apps/jiaxian/`：稼先社区 Flutter 应用（28 频道、92 实名专家/官号、小稼 64 专属微栖地、AI 跨界圆桌辩论等）
  - `packages/app_foundation/`、`packages/app_ui/`：`jiaxian` 必需共享基础包

## 快速运行

### 1. 预览 5 年规划 HTML PPT
```bash
cd jiaxian-5yr-plan
python3 -m http.server 5188
# 浏览器打开 http://localhost:5188/index.html
```

### 2. 运行与验证 Flutter 移动端
```bash
cd mobile/apps/jiaxian
flutter pub get
flutter analyze
flutter test
```
