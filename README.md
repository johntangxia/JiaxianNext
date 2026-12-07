# JiaxianNext · 稼先社区统一主仓（Single Source of Truth）

> [!CAUTION]
> **唯一工作目录与远端仓库声明（严格执行）**
> 本仓库 `/Users/redschapira/GoogleDesign/JiaxianNext`（远端：`johntangxia/JiaxianNext`）是稼先社区全栈项目的**唯一有效源码目录**。
> **严禁**再访问、读取、修改、启动服务或 Git 提交以下任何已冻结旧目录：
> - ❌ `/Users/redschapira/JiaxianOp`（已冻结归档，已迁入 `JiaxianNext/web/`）
> - ❌ `/Users/redschapira/GoogleDesign/jiaxian-5yr-plan`（已冻结归档，已迁入 `JiaxianNext/jiaxian-5yr-plan/`）
> - ❌ `/Users/redschapira/GoogleDesign/jiaxianAILearning`（已冻结归档，已合入 `JiaxianNext/web/frontend/`）
> - ❌ `/Users/redschapira/GoogleDesign/AppPlatform/apps/jiaxian`（移动端已独立迁入 `JiaxianNext/mobile/`）

---

## 目录结构

| 模块 | 唯一有效路径 | 说明 |
| :--- | :--- | :--- |
| **Web 社区 & 运营看板** | [`web/`](./web/) | Vue3 + Vite 前端（`web/frontend/`）、Java 社区与运营后端（`web/backend/`）、Docker 编排（`web/docker-compose.yml`）及设计文档（`web/docs/我的文档/`） |
| **Flutter 移动端** | [`mobile/apps/jiaxian/`](./mobile/apps/jiaxian/) | 独立纯净 Flutter 稼先社区 App（依赖同仓 `mobile/packages/`，已彻底剔除其他无关 App） |
| **HTML 5年规划主 PPT** | [`jiaxian-5yr-plan/`](./jiaxian-5yr-plan/) | 15 页全屏 HTML 汇报主 PPT（含海洋波浪 WebGL、24 支 Web/Mobile 实景演示视频与直达体验入口） |

---

## 一键启动命令（严格在 `JiaxianNext` 内执行）

### 1. 后台数据库与社区/运营后端（Docker）
```bash
cd /Users/redschapira/GoogleDesign/JiaxianNext/web
docker compose --profile app up -d
# 运营分析后端: http://localhost:8081
# 稼先社区后端: http://localhost:8082
```

### 2. Web 前端（社区 & 运营分析看板）
```bash
cd /Users/redschapira/GoogleDesign/JiaxianNext/web/frontend
npm install
VITE_API_TARGET=http://localhost:8081 VITE_COMMUNITY_API_TARGET=http://localhost:8082 npx vite --port 5179 --strictPort
# 社区入口: http://localhost:5179/community
# 运营看板: http://localhost:5179/
```

### 3. HTML 5年规划汇报主 PPT
```bash
cd /Users/redschapira/GoogleDesign/JiaxianNext/jiaxian-5yr-plan
python3 -m http.server 5188
# 汇报入口: http://localhost:5188/index.html
```

### 4. Flutter 移动端（模拟器 / 测试）
```bash
cd /Users/redschapira/GoogleDesign/JiaxianNext/mobile/apps/jiaxian
flutter pub get
flutter analyze && flutter test
flutter run -d <simulator-id>
```
