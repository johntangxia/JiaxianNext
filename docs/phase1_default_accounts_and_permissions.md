# 稼先社区 Phase 1 默认账号、人员与 Agent 权限配置结果文档

> 自动导出自运行态策略引擎 `hub_policy.py`（权限版本 `v3`）。所有账号 ID、人员姓名、角色层级、默认能力与终端绑定与当前产品运行态 **100% 一致**。

## 1. 总体规模与默认终端绑定

| 角色层级 | 数量 | 命名规范 | 默认绑定 Agent 与形象策略 | 默认生效能力数 | 默认终端绑定 |
| :--- | :---: | :--- | :--- | :---: | :--- |
| **管理员 (`L0`)** | **1** | `acc_admin_01` | 总控小稼（8 款皮肤自选 + 小稼栖息地） | 11 项（权限管理限人类 `L4`） | Web 运营平台默认登录账号 |
| **频道负责人 (`L1`)** | **26** | `acc_lead_<channelId>` | 对应频道专属 4 姿势萌宠 + 双专属微缩栖息地 | 7 项（本频道读写 + 沙盘 + 演练席位 + 1+1） | Sky iPhone 默认 `acc_lead_semiconductor`；华为 Mate XT 默认 `acc_lead_compute` |
| **认证专家 (`L2+`)** | **130** | `acc_expert_<channelId>_01..05` | 个人分身（8 款皮肤自选 + 小稼栖息地） | 3 项（个人助手 + 受邀沙盘与研讨） | 随时可在 Web/App 切换体验 |
| **普通用户 (`L2`)** | **260** | `acc_member_<channelId>_01..10` | 个人分身（8 款皮肤自选 + 小稼栖息地） | 1 项（仅个人助手，零后台运营噪音） | 随时可在 Web/App 切换体验 |
| **总计** | **417** | 417 个唯一账号（零重名） | 一套架构 + 同壳异魂（`PermissionManifest` 驱动） | — | — |

## 2. 11 项能力矩阵与默认风险闸门（L1–L4）

| 能力位 ID | 说明 | 默认风险闸门 | 管理员 (`L0`) | 频道负责人 (`L1`) | 认证专家 (`L2+`) | 普通用户 (`L2`) |
| :--- | :--- | :---: | :---: | :---: | :---: | :---: |
| `analytics.global.read` | 查看全站运营分析看板、全站告警、部门渗透率与红黑榜 | `L1_AUTO` | ✅ | ❌ | ❌ | ❌ |
| `analytics.channel.read` | 查看归属频道指标、频道详情与本频道热帖 | `L1_AUTO` | ✅ | ✅ | ❌ | ❌ |
| `sandbox.view` | 访问练秋湖多智能体协同沙盘与查看受邀协同消息 | `L1_AUTO` | ✅ | ✅ | ✅ | ❌ |
| `sandbox.dispatch` | 发起跨频道/跨领域场景切换、派单、Mac 端控制动作、仲裁、拍板与重置 | `L3_CONFIRM` | ✅ | ❌ | ❌ | ❌ |
| `sandbox.demo_seat` | 允许真机在显式开启「演练席位跟随」时随 13 场景映射演示席位 | `L1_AUTO` | ✅ | ✅ | ❌ | ❌ |
| `pdca.global.manage` | 创建/派发/复盘/闭环全站 PDCA 及配置/触发定时巡检 | `L3_CONFIRM` | ✅ | ❌ | ❌ | ❌ |
| `pdca.channel.execute` | 响应本频道 PDCA/协同步骤、1+1 签收、设置搭档模式与发言 | `L2_DRAFT` | ✅ | ✅ | ❌ | ❌ |
| `seminar.invite_expert` | 1+1 邀请本领域专家进入跨领域课题研讨 | `L2_DRAFT` | ✅ | ✅ | ❌ | ❌ |
| `seminar.participate` | 受邀参与课题研讨并在研讨室中发言响应 | `L1_AUTO` | ✅ | ✅ | ✅ | ❌ |
| `personal.assistant` | 使用个人助手导读、笔记整理、对话与自选基础萌宠 | `L1_AUTO` | ✅ | ✅ | ✅ | ✅ |
| `admin.permissions.manage` | 仅限人类社区管理员配置账号与 Agent 权限（永不入 Agent 工具表） | `L4_FORBIDDEN` | ✅ | ❌ | ❌ | ❌ |

## 3. 管理员（`L0`，1 人）

| 账号 ID | 姓名 | 头衔 | 默认上下文 | 绑定 Agent | 默认权限 |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `acc_admin_01` | **林致远** | 社区总负责人 · 社区管理员 | `global:xiaojia` | 小稼 | 全部 11 项（`admin.permissions.manage` 仅限人类操作） |

## 4. 全部 26 个频道负责人（`L1`，26 人）

| # | 频道 | 账号 ID | 负责人姓名 | 专属 Agent 萌宠 | 默认上下文 | 默认权限 |
| :---: | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | 半导体 (`semiconductor`) | `acc_lead_semiconductor` | **陈明轩** | 晶圆小白熊 | `channel:semiconductor` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 2 | 计算 (`compute`) | `acc_lead_compute` | **周毅** | 昇腾小机器人 | `channel:compute` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 3 | 2012 (`lab-2012`) | `acc_lead_lab-2012` | **韩明行** | 科学家小兔 | `channel:lab-2012` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 4 | 终端 (`terminal`) | `acc_lead_terminal` | **叶明瑶** | 三折叠小熊猫 | `channel:terminal` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 5 | 热点 (`trending`) | `acc_lead_trending` | **蔡明安** | 火焰小凤凰 | `channel:trending` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 6 | 视频 (`videos`) | `acc_lead_videos` | **崔明和** | 导演小羊驼 | `channel:videos` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 7 | 直播 (`live`) | `acc_lead_live` | **孟明航** | 主播小海豹 | `channel:live` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 8 | 华为云 (`cloud`) | `acc_lead_cloud` | **沈明白** | 宇航小考拉 | `channel:cloud` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 9 | AI研发 (`ai-rd`) | `acc_lead_ai-rd` | **陆知行** | 神经网络小狐狸 | `channel:ai-rd` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 10 | AI学习 (`ai-learning`) | `acc_lead_ai-learning` | **曾明瑶** | 学士小企鹅 | `channel:ai-learning` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 11 | 无线 (`wireless`) | `acc_lead_wireless` | **吕明晴** | 5G-A 小长颈鹿 | `channel:wireless` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 12 | 存储 (`storage`) | `acc_lead_storage` | **石明毅** | 硬盘小仓鼠 | `channel:storage` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 13 | 数通 (`datacom`) | `acc_lead_datacom` | **薛明远** | 光纤小章鱼 | `channel:datacom` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 14 | 光 (`optical`) | `acc_lead_optical` | **徐明辰** | 水晶小水母 | `channel:optical` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 15 | 云核 (`core-net`) | `acc_lead_core-net` | **潘明然** | 调度云朵精灵 | `channel:core-net` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 16 | ADN (`adn`) | `acc_lead_adn` | **傅明霖** | 雷达小猫头鹰 | `channel:adn` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 17 | 智能汽车 (`automotive`) | `acc_lead_automotive` | **顾承安** | 智驾 Q 版小车 | `channel:automotive` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 18 | 能源 (`energy`) | `acc_lead_energy` | **方明凡** | 光伏闪电小狮 | `channel:energy` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 19 | 制造 (`manufacturing`) | `acc_lead_manufacturing` | **陆明宁** | 机械臂小河狸 | `channel:manufacturing` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 20 | 供应链 (`supply-chain`) | `acc_lead_supply-chain` | **冯明川** | 物流小袋鼠 | `channel:supply-chain` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 21 | 质量 (`quality`) | `acc_lead_quality` | **杜明洋** | 侦探三花猫 | `channel:quality` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 22 | 服务软件 (`service-software`) | `acc_lead_service-software` | **廖明峰** | 极客小浣熊 | `channel:service-software` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 23 | 交付服务 (`delivery`) | `acc_lead_delivery` | **白明越** | 一线小象 | `channel:delivery` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 24 | 战略 (`strategy`) | `acc_lead_strategy` | **赵明鸣** | 船长小海豚 | `channel:strategy` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 25 | 知识产权 (`ip`) | `acc_lead_ip` | **田明帆** | 专利盾小龙 | `channel:ip` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |
| 26 | 海外研究所 (`overseas`) | `acc_lead_overseas` | **任明辉** | 环球小松鼠 | `channel:overseas` | 本频道指标 + 沙盘 + 演练席位 + 频道 PDCA + 邀专家 + 个人助手 |

## 5. 26 个领域认证专家（`L2+`，130 人）与普通用户（`L2`，260 人）完整名录

> 以下按 26 个领域频道分组列出每领域的 **5 位认证专家**（权限：`sandbox.view`, `seminar.participate`, `personal.assistant`）与 **10 位普通用户**（权限：`personal.assistant`）。

### 5.1 半导体领域（`semiconductor` · 负责人：陈明轩 (`acc_lead_semiconductor`)）
- **认证专家（5 人 · `L2+`）**：沈清和 (`acc_expert_semiconductor_01`)、韦明欣 (`acc_expert_semiconductor_02`)、段明妍 (`acc_expert_semiconductor_03`)、宋明洁 (`acc_expert_semiconductor_04`)、蒋明琪 (`acc_expert_semiconductor_05`)
- **普通用户（10 人 · `L2`）**：赵远航 (`acc_member_semiconductor_01`)、熊清博 (`acc_member_semiconductor_02`)、顾清谦 (`acc_member_semiconductor_03`)、彭清衡 (`acc_member_semiconductor_04`)、魏清睿 (`acc_member_semiconductor_05`)、汪清城 (`acc_member_semiconductor_06`)、阎清瑞 (`acc_member_semiconductor_07`)、何清恒 (`acc_member_semiconductor_08`)、袁清松 (`acc_member_semiconductor_09`)、卢清涛 (`acc_member_semiconductor_10`)

### 5.2 计算领域（`compute` · 负责人：周毅 (`acc_lead_compute`)）
- **认证专家（5 人 · `L2+`）**：姜明悦 (`acc_expert_compute_01`)、熊明琳 (`acc_expert_compute_02`)、顾明薇 (`acc_expert_compute_03`)、彭明语 (`acc_expert_compute_04`)、魏明博 (`acc_expert_compute_05`)
- **普通用户（10 人 · `L2`）**：夏清骏 (`acc_member_compute_01`)、杜远轩 (`acc_member_compute_02`)、廖远行 (`acc_member_compute_03`)、白远安 (`acc_member_compute_04`)、赵远和 (`acc_member_compute_05`)、田远航 (`acc_member_compute_06`)、任远白 (`acc_member_compute_07`)、韦远瑶 (`acc_member_compute_08`)、段远晴 (`acc_member_compute_09`)、宋远毅 (`acc_member_compute_10`)

### 5.3 2012领域（`lab-2012` · 负责人：韩明行 (`acc_lead_lab-2012`)）
- **认证专家（5 人 · `L2+`）**：汪明谦 (`acc_expert_lab-2012_01`)、阎明衡 (`acc_expert_lab-2012_02`)、何明睿 (`acc_expert_lab-2012_03`)、袁明城 (`acc_expert_lab-2012_04`)、卢明瑞 (`acc_expert_lab-2012_05`)
- **普通用户（10 人 · `L2`）**：姜远辰 (`acc_member_lab-2012_01`)、熊远然 (`acc_member_lab-2012_02`)、顾远霖 (`acc_member_lab-2012_03`)、彭远凡 (`acc_member_lab-2012_04`)、魏远宁 (`acc_member_lab-2012_05`)、汪远川 (`acc_member_lab-2012_06`)、阎远洋 (`acc_member_lab-2012_07`)、何远峰 (`acc_member_lab-2012_08`)、袁远越 (`acc_member_lab-2012_09`)、卢远鸣 (`acc_member_lab-2012_10`)

### 5.4 终端领域（`terminal` · 负责人：叶明瑶 (`acc_lead_terminal`)）
- **认证专家（5 人 · `L2+`）**：夏明恒 (`acc_expert_terminal_01`)、周明松 (`acc_expert_terminal_02`)、唐明涛 (`acc_expert_terminal_03`)、余明骏 (`acc_expert_terminal_04`)、赵知轩 (`acc_expert_terminal_05`)
- **普通用户（10 人 · `L2`）**：夏远帆 (`acc_member_terminal_01`)、周远辉 (`acc_member_terminal_02`)、唐远欣 (`acc_member_terminal_03`)、余远妍 (`acc_member_terminal_04`)、谭远洁 (`acc_member_terminal_05`)、秦远琪 (`acc_member_terminal_06`)、苏远悦 (`acc_member_terminal_07`)、肖远琳 (`acc_member_terminal_08`)、丁远薇 (`acc_member_terminal_09`)、金远语 (`acc_member_terminal_10`)

### 5.5 热点领域（`trending` · 负责人：蔡明安 (`acc_lead_trending`)）
- **认证专家（5 人 · `L2+`）**：田知行 (`acc_expert_trending_01`)、任知安 (`acc_expert_trending_02`)、韦知和 (`acc_expert_trending_03`)、段知航 (`acc_expert_trending_04`)、宋知白 (`acc_expert_trending_05`)
- **普通用户（10 人 · `L2`）**：尹远博 (`acc_member_trending_01`)、许远谦 (`acc_member_trending_02`)、于远衡 (`acc_member_trending_03`)、钟远睿 (`acc_member_trending_04`)、邹远城 (`acc_member_trending_05`)、叶远瑞 (`acc_member_trending_06`)、曹远恒 (`acc_member_trending_07`)、程远松 (`acc_member_trending_08`)、范远涛 (`acc_member_trending_09`)、江远骏 (`acc_member_trending_10`)

### 5.6 视频领域（`videos` · 负责人：崔明和 (`acc_lead_videos`)）
- **认证专家（5 人 · `L2+`）**：蒋知瑶 (`acc_expert_videos_01`)、姜知晴 (`acc_expert_videos_02`)、熊知毅 (`acc_expert_videos_03`)、顾知远 (`acc_expert_videos_04`)、彭知辰 (`acc_expert_videos_05`)
- **普通用户（10 人 · `L2`）**：卢叙轩 (`acc_member_videos_01`)、夏叙行 (`acc_member_videos_02`)、周叙安 (`acc_member_videos_03`)、唐叙和 (`acc_member_videos_04`)、余叙航 (`acc_member_videos_05`)、谭叙白 (`acc_member_videos_06`)、秦叙瑶 (`acc_member_videos_07`)、苏叙晴 (`acc_member_videos_08`)、肖叙毅 (`acc_member_videos_09`)、丁叙远 (`acc_member_videos_10`)

### 5.7 直播领域（`live` · 负责人：孟明航 (`acc_lead_live`)）
- **认证专家（5 人 · `L2+`）**：魏知然 (`acc_expert_live_01`)、汪知霖 (`acc_expert_live_02`)、阎知凡 (`acc_expert_live_03`)、何知宁 (`acc_expert_live_04`)、袁知川 (`acc_expert_live_05`)
- **普通用户（10 人 · `L2`）**：金叙辰 (`acc_member_live_01`)、尹叙然 (`acc_member_live_02`)、许叙霖 (`acc_member_live_03`)、于叙凡 (`acc_member_live_04`)、钟叙宁 (`acc_member_live_05`)、邹叙川 (`acc_member_live_06`)、叶叙洋 (`acc_member_live_07`)、曹叙峰 (`acc_member_live_08`)、程叙越 (`acc_member_live_09`)、范叙鸣 (`acc_member_live_10`)

### 5.8 华为云领域（`cloud` · 负责人：沈明白 (`acc_lead_cloud`)）
- **认证专家（5 人 · `L2+`）**：卢知洋 (`acc_expert_cloud_01`)、夏知峰 (`acc_expert_cloud_02`)、周知越 (`acc_expert_cloud_03`)、唐知鸣 (`acc_expert_cloud_04`)、余知帆 (`acc_expert_cloud_05`)
- **普通用户（10 人 · `L2`）**：江叙帆 (`acc_member_cloud_01`)、林叙辉 (`acc_member_cloud_02`)、董叙欣 (`acc_member_cloud_03`)、姚叙妍 (`acc_member_cloud_04`)、贾叙洁 (`acc_member_cloud_05`)、陈叙琪 (`acc_member_cloud_06`)、韩叙悦 (`acc_member_cloud_07`)、蔡叙琳 (`acc_member_cloud_08`)、崔叙薇 (`acc_member_cloud_09`)、孟叙语 (`acc_member_cloud_10`)

### 5.9 AI研发领域（`ai-rd` · 负责人：陆知行 (`acc_lead_ai-rd`)）
- **认证专家（5 人 · `L2+`）**：何叙白 (`acc_expert_ai-rd_01`)、谭知辉 (`acc_expert_ai-rd_02`)、秦知欣 (`acc_expert_ai-rd_03`)、苏知妍 (`acc_expert_ai-rd_04`)、肖知洁 (`acc_expert_ai-rd_05`)
- **普通用户（10 人 · `L2`）**：苏晴 (`acc_member_ai-rd_01`)、沈叙博 (`acc_member_ai-rd_02`)、曾叙谦 (`acc_member_ai-rd_03`)、吕叙衡 (`acc_member_ai-rd_04`)、石叙睿 (`acc_member_ai-rd_05`)、薛叙城 (`acc_member_ai-rd_06`)、徐叙瑞 (`acc_member_ai-rd_07`)、潘叙恒 (`acc_member_ai-rd_08`)、傅叙松 (`acc_member_ai-rd_09`)、方叙涛 (`acc_member_ai-rd_10`)

### 5.10 AI学习领域（`ai-learning` · 负责人：曾明瑶 (`acc_lead_ai-learning`)）
- **认证专家（5 人 · `L2+`）**：丁知琪 (`acc_expert_ai-learning_01`)、金知悦 (`acc_expert_ai-learning_02`)、尹知琳 (`acc_expert_ai-learning_03`)、许知薇 (`acc_expert_ai-learning_04`)、于知语 (`acc_expert_ai-learning_05`)
- **普通用户（10 人 · `L2`）**：陆叙骏 (`acc_member_ai-learning_01`)、范嘉轩 (`acc_member_ai-learning_02`)、江嘉行 (`acc_member_ai-learning_03`)、林嘉安 (`acc_member_ai-learning_04`)、董嘉和 (`acc_member_ai-learning_05`)、姚嘉航 (`acc_member_ai-learning_06`)、贾嘉白 (`acc_member_ai-learning_07`)、陈嘉瑶 (`acc_member_ai-learning_08`)、韩嘉晴 (`acc_member_ai-learning_09`)、蔡嘉毅 (`acc_member_ai-learning_10`)

### 5.11 无线领域（`wireless` · 负责人：吕明晴 (`acc_lead_wireless`)）
- **认证专家（5 人 · `L2+`）**：钟知博 (`acc_expert_wireless_01`)、邹知谦 (`acc_expert_wireless_02`)、叶知衡 (`acc_expert_wireless_03`)、曹知睿 (`acc_expert_wireless_04`)、程知城 (`acc_expert_wireless_05`)
- **普通用户（10 人 · `L2`）**：崔嘉远 (`acc_member_wireless_01`)、孟嘉辰 (`acc_member_wireless_02`)、沈嘉然 (`acc_member_wireless_03`)、曾嘉霖 (`acc_member_wireless_04`)、吕嘉凡 (`acc_member_wireless_05`)、石嘉宁 (`acc_member_wireless_06`)、薛嘉川 (`acc_member_wireless_07`)、徐嘉洋 (`acc_member_wireless_08`)、潘嘉峰 (`acc_member_wireless_09`)、傅嘉越 (`acc_member_wireless_10`)

### 5.12 存储领域（`storage` · 负责人：石明毅 (`acc_lead_storage`)）
- **认证专家（5 人 · `L2+`）**：范知瑞 (`acc_expert_storage_01`)、江知恒 (`acc_expert_storage_02`)、林知松 (`acc_expert_storage_03`)、董知涛 (`acc_expert_storage_04`)、姚知骏 (`acc_expert_storage_05`)
- **普通用户（10 人 · `L2`）**：方嘉鸣 (`acc_member_storage_01`)、陆嘉帆 (`acc_member_storage_02`)、冯嘉辉 (`acc_member_storage_03`)、杜嘉欣 (`acc_member_storage_04`)、廖嘉妍 (`acc_member_storage_05`)、白嘉洁 (`acc_member_storage_06`)、赵嘉琪 (`acc_member_storage_07`)、田嘉悦 (`acc_member_storage_08`)、任嘉琳 (`acc_member_storage_09`)、韦嘉薇 (`acc_member_storage_10`)

### 5.13 数通领域（`datacom` · 负责人：薛明远 (`acc_lead_datacom`)）
- **认证专家（5 人 · `L2+`）**：唐承轩 (`acc_expert_datacom_01`)、余承行 (`acc_expert_datacom_02`)、谭承安 (`acc_expert_datacom_03`)、秦承和 (`acc_expert_datacom_04`)、苏承航 (`acc_expert_datacom_05`)
- **普通用户（10 人 · `L2`）**：段嘉语 (`acc_member_datacom_01`)、宋嘉博 (`acc_member_datacom_02`)、蒋嘉谦 (`acc_member_datacom_03`)、姜嘉衡 (`acc_member_datacom_04`)、熊嘉睿 (`acc_member_datacom_05`)、顾嘉城 (`acc_member_datacom_06`)、彭嘉瑞 (`acc_member_datacom_07`)、魏嘉恒 (`acc_member_datacom_08`)、汪嘉松 (`acc_member_datacom_09`)、阎嘉涛 (`acc_member_datacom_10`)

### 5.14 光领域（`optical` · 负责人：徐明辰 (`acc_lead_optical`)）
- **认证专家（5 人 · `L2+`）**：肖承白 (`acc_expert_optical_01`)、丁承瑶 (`acc_expert_optical_02`)、金承晴 (`acc_expert_optical_03`)、尹承毅 (`acc_expert_optical_04`)、许承远 (`acc_expert_optical_05`)
- **普通用户（10 人 · `L2`）**：何嘉骏 (`acc_member_optical_01`)、方思轩 (`acc_member_optical_02`)、陆思行 (`acc_member_optical_03`)、冯思安 (`acc_member_optical_04`)、杜思和 (`acc_member_optical_05`)、廖思航 (`acc_member_optical_06`)、白思白 (`acc_member_optical_07`)、赵思瑶 (`acc_member_optical_08`)、田思晴 (`acc_member_optical_09`)、任思毅 (`acc_member_optical_10`)

### 5.15 云核领域（`core-net` · 负责人：潘明然 (`acc_lead_core-net`)）
- **认证专家（5 人 · `L2+`）**：于承辰 (`acc_expert_core-net_01`)、钟承然 (`acc_expert_core-net_02`)、邹承霖 (`acc_expert_core-net_03`)、叶承凡 (`acc_expert_core-net_04`)、曹承宁 (`acc_expert_core-net_05`)
- **普通用户（10 人 · `L2`）**：韦思远 (`acc_member_core-net_01`)、段思辰 (`acc_member_core-net_02`)、宋思然 (`acc_member_core-net_03`)、蒋思霖 (`acc_member_core-net_04`)、姜思凡 (`acc_member_core-net_05`)、熊思宁 (`acc_member_core-net_06`)、顾思川 (`acc_member_core-net_07`)、彭思洋 (`acc_member_core-net_08`)、魏思峰 (`acc_member_core-net_09`)、汪思越 (`acc_member_core-net_10`)

### 5.16 ADN领域（`adn` · 负责人：傅明霖 (`acc_lead_adn`)）
- **认证专家（5 人 · `L2+`）**：程承川 (`acc_expert_adn_01`)、范承洋 (`acc_expert_adn_02`)、江承峰 (`acc_expert_adn_03`)、林承越 (`acc_expert_adn_04`)、董承鸣 (`acc_expert_adn_05`)
- **普通用户（10 人 · `L2`）**：阎思鸣 (`acc_member_adn_01`)、何思帆 (`acc_member_adn_02`)、袁思辉 (`acc_member_adn_03`)、卢思欣 (`acc_member_adn_04`)、夏思妍 (`acc_member_adn_05`)、周思洁 (`acc_member_adn_06`)、唐思琪 (`acc_member_adn_07`)、余思悦 (`acc_member_adn_08`)、谭思琳 (`acc_member_adn_09`)、秦思薇 (`acc_member_adn_10`)

### 5.17 智能汽车领域（`automotive` · 负责人：顾承安 (`acc_lead_automotive`)）
- **认证专家（5 人 · `L2+`）**：姚承帆 (`acc_expert_automotive_01`)、贾承辉 (`acc_expert_automotive_02`)、陈承欣 (`acc_expert_automotive_03`)、韩承妍 (`acc_expert_automotive_04`)、蔡承洁 (`acc_expert_automotive_05`)
- **普通用户（10 人 · `L2`）**：苏思语 (`acc_member_automotive_01`)、肖思博 (`acc_member_automotive_02`)、丁思谦 (`acc_member_automotive_03`)、金思衡 (`acc_member_automotive_04`)、尹思睿 (`acc_member_automotive_05`)、许思城 (`acc_member_automotive_06`)、于思瑞 (`acc_member_automotive_07`)、钟思恒 (`acc_member_automotive_08`)、邹思松 (`acc_member_automotive_09`)、叶思涛 (`acc_member_automotive_10`)

### 5.18 能源领域（`energy` · 负责人：方明凡 (`acc_lead_energy`)）
- **认证专家（5 人 · `L2+`）**：崔承琪 (`acc_expert_energy_01`)、孟承悦 (`acc_expert_energy_02`)、沈承琳 (`acc_expert_energy_03`)、曾承薇 (`acc_expert_energy_04`)、吕承语 (`acc_expert_energy_05`)
- **普通用户（10 人 · `L2`）**：曹思骏 (`acc_member_energy_01`)、阎景轩 (`acc_member_energy_02`)、何景行 (`acc_member_energy_03`)、袁景安 (`acc_member_energy_04`)、卢景和 (`acc_member_energy_05`)、夏景航 (`acc_member_energy_06`)、周景白 (`acc_member_energy_07`)、唐景瑶 (`acc_member_energy_08`)、余景晴 (`acc_member_energy_09`)、谭景毅 (`acc_member_energy_10`)

### 5.19 制造领域（`manufacturing` · 负责人：陆明宁 (`acc_lead_manufacturing`)）
- **认证专家（5 人 · `L2+`）**：石承博 (`acc_expert_manufacturing_01`)、薛承谦 (`acc_expert_manufacturing_02`)、徐承衡 (`acc_expert_manufacturing_03`)、潘承睿 (`acc_expert_manufacturing_04`)、傅承城 (`acc_expert_manufacturing_05`)
- **普通用户（10 人 · `L2`）**：秦景远 (`acc_member_manufacturing_01`)、苏景辰 (`acc_member_manufacturing_02`)、肖景然 (`acc_member_manufacturing_03`)、丁景霖 (`acc_member_manufacturing_04`)、金景凡 (`acc_member_manufacturing_05`)、尹景宁 (`acc_member_manufacturing_06`)、许景川 (`acc_member_manufacturing_07`)、于景洋 (`acc_member_manufacturing_08`)、钟景峰 (`acc_member_manufacturing_09`)、邹景越 (`acc_member_manufacturing_10`)

### 5.20 供应链领域（`supply-chain` · 负责人：冯明川 (`acc_lead_supply-chain`)）
- **认证专家（5 人 · `L2+`）**：方承瑞 (`acc_expert_supply-chain_01`)、陆承恒 (`acc_expert_supply-chain_02`)、冯承松 (`acc_expert_supply-chain_03`)、杜承涛 (`acc_expert_supply-chain_04`)、廖承骏 (`acc_expert_supply-chain_05`)
- **普通用户（10 人 · `L2`）**：叶景鸣 (`acc_member_supply-chain_01`)、曹景帆 (`acc_member_supply-chain_02`)、程景辉 (`acc_member_supply-chain_03`)、范景欣 (`acc_member_supply-chain_04`)、江景妍 (`acc_member_supply-chain_05`)、林景洁 (`acc_member_supply-chain_06`)、董景琪 (`acc_member_supply-chain_07`)、姚景悦 (`acc_member_supply-chain_08`)、贾景琳 (`acc_member_supply-chain_09`)、陈景薇 (`acc_member_supply-chain_10`)

### 5.21 质量领域（`quality` · 负责人：杜明洋 (`acc_lead_quality`)）
- **认证专家（5 人 · `L2+`）**：董清轩 (`acc_expert_quality_01`)、姚清行 (`acc_expert_quality_02`)、贾清安 (`acc_expert_quality_03`)、陈清和 (`acc_expert_quality_04`)、韩清航 (`acc_expert_quality_05`)
- **普通用户（10 人 · `L2`）**：韩景语 (`acc_member_quality_01`)、蔡景博 (`acc_member_quality_02`)、崔景谦 (`acc_member_quality_03`)、孟景衡 (`acc_member_quality_04`)、沈景睿 (`acc_member_quality_05`)、曾景城 (`acc_member_quality_06`)、吕景瑞 (`acc_member_quality_07`)、石景恒 (`acc_member_quality_08`)、薛景松 (`acc_member_quality_09`)、徐景涛 (`acc_member_quality_10`)

### 5.22 服务软件领域（`service-software` · 负责人：廖明峰 (`acc_lead_service-software`)）
- **认证专家（5 人 · `L2+`）**：蔡清白 (`acc_expert_service-software_01`)、崔清瑶 (`acc_expert_service-software_02`)、孟清晴 (`acc_expert_service-software_03`)、沈清毅 (`acc_expert_service-software_04`)、曾清远 (`acc_expert_service-software_05`)
- **普通用户（10 人 · `L2`）**：潘景骏 (`acc_member_service-software_01`)、叶文轩 (`acc_member_service-software_02`)、曹文行 (`acc_member_service-software_03`)、程文安 (`acc_member_service-software_04`)、范文和 (`acc_member_service-software_05`)、江文航 (`acc_member_service-software_06`)、林文白 (`acc_member_service-software_07`)、董文瑶 (`acc_member_service-software_08`)、姚文晴 (`acc_member_service-software_09`)、贾文毅 (`acc_member_service-software_10`)

### 5.23 交付服务领域（`delivery` · 负责人：白明越 (`acc_lead_delivery`)）
- **认证专家（5 人 · `L2+`）**：吕清辰 (`acc_expert_delivery_01`)、石清然 (`acc_expert_delivery_02`)、薛清霖 (`acc_expert_delivery_03`)、徐清凡 (`acc_expert_delivery_04`)、潘清宁 (`acc_expert_delivery_05`)
- **普通用户（10 人 · `L2`）**：陈文远 (`acc_member_delivery_01`)、韩文辰 (`acc_member_delivery_02`)、蔡文然 (`acc_member_delivery_03`)、崔文霖 (`acc_member_delivery_04`)、孟文凡 (`acc_member_delivery_05`)、沈文宁 (`acc_member_delivery_06`)、曾文川 (`acc_member_delivery_07`)、吕文洋 (`acc_member_delivery_08`)、石文峰 (`acc_member_delivery_09`)、薛文越 (`acc_member_delivery_10`)

### 5.24 战略领域（`strategy` · 负责人：赵明鸣 (`acc_lead_strategy`)）
- **认证专家（5 人 · `L2+`）**：傅清川 (`acc_expert_strategy_01`)、方清洋 (`acc_expert_strategy_02`)、陆清峰 (`acc_expert_strategy_03`)、冯清越 (`acc_expert_strategy_04`)、杜清鸣 (`acc_expert_strategy_05`)
- **普通用户（10 人 · `L2`）**：徐文鸣 (`acc_member_strategy_01`)、潘文帆 (`acc_member_strategy_02`)、傅文辉 (`acc_member_strategy_03`)、方文欣 (`acc_member_strategy_04`)、陆文妍 (`acc_member_strategy_05`)、冯文洁 (`acc_member_strategy_06`)、杜文琪 (`acc_member_strategy_07`)、廖文悦 (`acc_member_strategy_08`)、白文琳 (`acc_member_strategy_09`)、赵文薇 (`acc_member_strategy_10`)

### 5.25 知识产权领域（`ip` · 负责人：田明帆 (`acc_lead_ip`)）
- **认证专家（5 人 · `L2+`）**：廖清帆 (`acc_expert_ip_01`)、白清辉 (`acc_expert_ip_02`)、赵清欣 (`acc_expert_ip_03`)、田清妍 (`acc_expert_ip_04`)、任清洁 (`acc_expert_ip_05`)
- **普通用户（10 人 · `L2`）**：田文语 (`acc_member_ip_01`)、任文博 (`acc_member_ip_02`)、韦文谦 (`acc_member_ip_03`)、段文衡 (`acc_member_ip_04`)、宋文睿 (`acc_member_ip_05`)、蒋文城 (`acc_member_ip_06`)、姜文瑞 (`acc_member_ip_07`)、熊文恒 (`acc_member_ip_08`)、顾文松 (`acc_member_ip_09`)、彭文涛 (`acc_member_ip_10`)

### 5.26 海外研究所领域（`overseas` · 负责人：任明辉 (`acc_lead_overseas`)）
- **认证专家（5 人 · `L2+`）**：韦清琪 (`acc_expert_overseas_01`)、段清悦 (`acc_expert_overseas_02`)、宋清琳 (`acc_expert_overseas_03`)、蒋清薇 (`acc_expert_overseas_04`)、姜清语 (`acc_expert_overseas_05`)
- **普通用户（10 人 · `L2`）**：魏文骏 (`acc_member_overseas_01`)、徐致轩 (`acc_member_overseas_02`)、潘致行 (`acc_member_overseas_03`)、傅致安 (`acc_member_overseas_04`)、方致和 (`acc_member_overseas_05`)、陆致航 (`acc_member_overseas_06`)、冯致白 (`acc_member_overseas_07`)、杜致瑶 (`acc_member_overseas_08`)、廖致晴 (`acc_member_overseas_09`)、白致毅 (`acc_member_overseas_10`)

## 6. Phase 1 自测与既有功能零回归验证摘要

- **Hub 策略与安全单测**（`python3 -m unittest discover -s web/scripts/tests`）：**5 / 5 全部通过**（417 默认账号零重名、23 个 `/action` 及 `step` Mac/手机防提权拆分、4 类负向安全用例：裸 `X-Account-Id`/伪令牌 `401`、普通用户/跨频道 `403`、`/auth/agent-token` 降权后调 `L4_FORBIDDEN` `403`、`HUB_DEMO_MODE=0` 拦截、原子持久化恢复与 SSE `snapshot()` 零私有泄露）。
- **Vite 代理实时联调**：7 项实测全部通过（`/health` 确认 `accountCount: 417`、`/api/permissions/accounts` 返回 `{all: 417, admin: 1, lead: 26, expert: 130, member: 260}`、未认证 `401`、普通用户 `403`、Agent 令牌 L4 `403`）。
- **Web 前端单测与构建**：`npm run test` **55 / 55 测试文件、244 / 244 用例全部通过**；`npm run build`（`vue-tsc && vite build`）零错误通过。
- **Web 真浏览器 E2E 回归**（`http://localhost:5179`）：Scenario 1（`/agent-sandbox` 零报错）、Scenario 2（`/admin/agent-permissions` 417 人统计、检索、编辑保存与热推送）、Scenario 3（切普通用户 `苏晴` 自动跳 `/community` 且顶栏保留切换器不困死、隐藏 `运营看板 ↗`；切半导体负责人 `陈明轩` 显示 `运营看板 ↗` 并直达 `/agent-sandbox`；切回管理员 `林致远` 恢复全权）**全部通过，零 JS Console 报错**。（注：Mac 重启后 Docker Desktop 暂未启动，`:8081` 业务后端启动 Docker 后即自动在线。）
- **Flutter 移动端静态检查、单测与双真机打包**：`flutter analyze` **No issues found**；`flutter test` **17 / 17 用例全部通过**（覆盖既有 `app_smoke_test`、`xiaojia_assistant_test`、`xiaojia_ops_insights_test` 与新增 `agent_permissions_test`）；**Sky iPhone** 已编译安装完成（`67.2MB`），**华为 Mate XT** Release APK 已完成编译打包。
