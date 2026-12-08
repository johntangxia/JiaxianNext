/* =====================================================================
   JIAXIAN 5-YEAR PLAN · SINGLE-FOCUS KEYNOTE DEEP-DIVE PAGES (28 CARDS)
   Strict 1-card = 1-single-focus deep dive (64% Animated 3-Step Living-UI
   Stage + 36% Compact Scenario / Capability / Value Narrative).
   ZERO tabs, ZERO recycled stock art, ZERO blurry raw screenshots.
   ===================================================================== */
window.SINGLE_PAGES = {
  /* ===================================================================
     P03 · MUSE × WORKBUDDY × INDUSTRY GAP (3 CARDS · PURE BENCHMARK)
     =================================================================== */
  p03_muse: {
    bg: 'assets/bg/bg_03.webp?v=vivid2',
    kicker: 'P03 · 01 外部标杆深拆',
    title: 'Meta Muse Spark：个人创意伴随核心机制',
    layout: 'case_deep_dive',
    videoStory: {
      webSrc: 'assets/videos/demo_p03_muse.mp4?v=2',
      acts: [
        { time: 0, tag: '01', title: '一句话建空间', sub: '提出创作诉求即响应' },
        { time: 6.5, tag: '02', title: '自动生成空间', sub: '无代码定制专属企划台' },
        { time: 12.5, tag: '03', title: '伴随边栏联动', sub: '与右侧空间同屏协同' },
        { time: 19.5, tag: '04', title: '尖锐反向发问', sub: '拒绝附和戳穿盲区' },
        { time: 27.0, tag: '05', title: '持久个人记忆', sub: '长期记住审美偏好' }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '多模态灵感画布 · 从零散创意素材中提炼叙事主线',
        pill: 'Live Canvas',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '拖入多模态灵感', text: '街拍照片 + 手写随笔便签 + 播客语音片段同画布汇聚' },
          { tone: 'is-ok', label: 'AI 实时派生方向', text: '自动识别视觉情绪与叙事线索，生成 3 套差异化内容选题' }
        ]
      },
      {
        num: 'STEP 02',
        title: '建设性反向发问 · 打破内容创作者的表达惯性',
        pill: '拒绝盲目附和',
        pillTone: 'is-warn',
        focus: true,
        type: 'rows',
        rows: [
          { av: '⚡', bg: '#f59e0b', title: '受众共鸣追问：这个切入点对非专业听众是否过于抽象？', sub: '对照近期 2 档高完播率播客叙事节奏，建议先抛具象生活故事', badge: '受众盲区', badgeClass: 'is-med' },
          { av: '↺', bg: '#6366f1', title: '创意同质化提醒：视觉情绪与当下主流复古露营风高度趋同', sub: '给出反差色彩与叙事结构对照，帮助品牌主理人跳出模板', badge: '反向视角', badgeClass: 'is-high' }
        ]
      },
      {
        num: 'STEP 03',
        title: '持久个人记忆 × 跨周续接个人创作脉络',
        pill: '跨周零重置 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《新季播客与视觉脚本大纲（保留历次灵感演变）》',
        barSub: '记住创作者的表达语调与过往否决分支 · 换设备也能无缝续写',
        cta: '导出创作大纲 →'
      }
    ],
    scenario: {
      label: '外部真实场景',
      title: '传统问答 AI 只会顺从夸奖，帮不了创作者把模糊灵感推深',
      desc: '独立品牌主理人、播客作者或短视频创作者在做选题构思时，缺的不是查资料速度，而是一个敢于提出反面意见、且记住跨周灵感的个人伙伴。'
    },
    capability: {
      label: '标杆核心机制',
      title: '多模态灵感画布 → 建设性反向发问 → 持久个人记忆',
      desc: '通过打破“一问一答即遗忘”的对话盒模式，在 1v1 私域空间内陪伴创作者持续发散与收敛，把零散火花打磨成完整作品构思。'
    },
    value: {
      label: '对稼先的启示',
      metrics: [
        { val: '长记忆', lbl: '跨周延续专家课题' },
        { val: '敢反问', lbl: '打破单向顺从问答' }
      ],
      desc: '稼先的智能体不能只做被动检索框，更要记住专家长期课题脉络、敢于反向追问盲区，并把个人思辨延展到群体碰撞。'
    }
  },

  p03_workbuddy: {
    bg: 'assets/bg/bg_03.webp?v=vivid2',
    kicker: 'P03 · 02 外部标杆深拆',
    title: '腾讯 WorkBuddy：桌面职场 Action Intelligence 闭环',
    layout: 'case_deep_dive',
    videoStory: {
      webSrc: 'assets/videos/demo_p03_workbuddy.mp4',
      acts: [
        { time: 0, tag: '01', title: '一句话交办', sub: '多份报价单与纪要' },
        { time: 6.8, tag: '02', title: '自主读取执行', sub: '核对预算与交期红线' },
        { time: 13.8, tag: '03', title: '3 页汇报成品', sub: '主供推荐与节省测算' },
        { time: 21.3, tag: '04', title: '可编辑比价表', sub: '5 Sheet 溯源核对' }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '桌面边缘常驻 · 一句话接管跨文件办公杂活',
        pill: '零切换唤起',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '自然语言指令', text: '“把桌面 12 份供应商报价单和上周 3 场会议录音整理成比价表 + 周一汇报 PPT”' },
          { tone: 'is-ok', label: '自动串联交付', text: '读本地 PDF → 提取报价 → 生成 Excel 比价表 → 排版汇报 PPT 初稿' }
        ]
      },
      {
        num: 'STEP 02',
        title: '本地文件夹 × 在线文档联动溯源，关键数据一键核对',
        pill: 'Action Intelligence',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '📚 已自动解析 12 份报价单与 3 份在线会议纪要',
        leftSub: '每个价格条目与交付周期均标出原文件页码，点击即可跳回原件核验',
        lines: [
          { k: '多表字段自动抽取', v: '98.4%' },
          { k: '原件页码一键溯源', v: '可核对 ✓' }
        ],
        cta: '打开生成好的表格与 PPT ✓'
      },
      {
        num: 'STEP 03',
        title: '人机双写协同 · 从“聊天框回复”真正升级为“直接交作业”',
        pill: '耗时 2.4s ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《Q3 供应商比价.xlsx · 周一市场例会汇报.pptx 已就绪》',
        barSub: 'AI 写出初稿与图表、员工在文档内直接边改边调版式，无需反复复制粘贴',
        cta: '进入双写编辑 →'
      }
    ],
    scenario: {
      label: '外部真实场景',
      title: '职场办公高度碎片化，跨文件夹和文档搬运消耗大量时间',
      desc: '消费品市场、行政采购与项目运营团队每天面对数十份报价单、会议录音、表格和汇报 PPT，重复整理与排版占用了大量精力。'
    },
    capability: {
      label: '标杆核心机制',
      title: '桌面常驻唤起 → 本地文件与云文档联动 → 人机双写交付成品',
      desc: '将高频职场动作封装为开箱即用的工具链，让“桌面 AI 同事”直接读写表格、文档与演示稿，把一句话需求变成可直接提交的办公成品。'
    },
    value: {
      label: '对稼先的启示',
      metrics: [
        { val: '重交付', lbl: '从聊天走向出成品' },
        { val: '强编排', lbl: '高频动作封装复用' }
      ],
      desc: '稼先需吸收“行动闭环”思路，让社区讨论不止步于跟帖聊天，而是能顺手串联成对比表、专题稿与落地任务。'
    }
  },

  p03_jiaxian_moat: {
    bg: 'assets/bg/bg_03.webp?v=vivid2',
    kicker: 'P03 · 03 行业空白深拆',
    title: '行业共同空白：个人 Agent 与办公 Agent 之外的“第三象限”',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '全球 Agent 赛道扫描 · 两类标杆已占领个人与通用办公象限',
        pill: '三象限全景',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: '第一象限 · 个人伴随', val: 'Muse 类', delta: '解决“1 个人怎么想”' },
          { lbl: '第二象限 · 通用办公', val: 'WorkBuddy 类', delta: '解决“日常杂活怎么做”' },
          { lbl: '第三象限 · 专业群体', val: '行业空白', delta: '智能体原生技术论坛', hi: true }
        ]
      },
      {
        num: 'STEP 02',
        title: '全球技术社区（Stack Overflow / GitHub 讨论区等）面临演进断层',
        pill: '核心代差',
        pillTone: 'is-warn',
        focus: true,
        type: 'cards',
        cards: [
          { av: '私', bg: '#6366f1', title: '个人创意 Agent 的边界', sub: '局限于单人对话窗口，无法把成千上万不同专业背景的工程师撮合交锋', status: '缺群体网络' },
          { av: '办', bg: '#007aff', title: '通用办公 Agent 的边界', sub: '擅长报表、PPT 与邮件整理，面对复杂技术路线分歧缺乏公开争鸣与共识演化', status: '缺社区碰撞' }
        ]
      },
      {
        num: 'STEP 03',
        title: '下一代技术社区的行业破局命题 · 三大能力合流',
        pill: '时代窗口 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《深思辨记忆 × 行动交付闭环 × 多智能体群体论坛》',
        barSub: '谁能填补“大规模专业技术群体 × 智能体原生论坛”空白，谁就定义 3.0 时代',
        cta: '进入顶层架构解法 →'
      }
    ],
    scenario: {
      label: '行业洞察焦点',
      title: '传统技术论坛流量下滑，但现有 Agent 仍停留在个人与日常办公',
      desc: '问答类旧社区正被通用大模型替代，而真正有价值的开放式工程探讨与跨学科争鸣，仍缺少以智能体为核心引擎的新一代论坛形态。'
    },
    capability: {
      label: '第三象限关键要素',
      title: '多智能体语义撮合 × 公开观点交锋 × 讨论向行动转化',
      desc: '下一代专业技术论坛，需要把智能体深度嵌入“发帖、连接、辩论、沉淀、行动”全链路，让成千上万专业人士的群体智慧真正涌现。'
    },
    value: {
      label: '向方案阶段过渡',
      metrics: [
        { val: '2 大基因', lbl: '吸收思辨与交付' },
        { val: '第 3 象限', lbl: '定义智能体原生论坛' }
      ],
      desc: '至此完成外部行业与标杆洞察；下一页起正式展开面向这一行业空白的五年战略与系统架构方案。'
    }
  },

  /* ===================================================================
     P04 · AI DC FIVE LAYERS × 23 CHANNELS (6 CARDS)
     =================================================================== */
  p04_aidc_overview: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · AI DC 五层全景深拆',
    title: 'AI DC 五层协同：23 产业频道如何同屏破壁',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f07_web.mp4",
      "mobileSrc": "assets/videos/demo_f07_mobile.mp4",
      "liveUrl": "http://localhost:5179/warroom",
      "liveLabel": "亲自体验跨频道作战沙盘 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "单层优化触及天花板"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "聚焦 AI DC 沙盘",
          "sub": "标红 3 处跨层冲突"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "一键收敛冲突",
          "sub": "对齐光/热/良率边界"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "五层联合会签",
          "sub": "3 周压缩为 3 天立项"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '顶部牵引：L5 应用 × L4 模型提出极致算力与能效约束',
        pill: '需求反牵',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: 'L5 应用层爆发', text: 'AI Phone/PC、乾崑智驾与鸿蒙座舱倒逼毫秒级推理时延' },
          { tone: 'is-conflict', label: 'L4 模型层瓶颈', text: 'MoE 长思考峰值功耗抖动 3×，急需底层算力与供电协同' }
        ]
      },
      {
        num: 'STEP 02',
        title: '中枢贯通：L3 AI Factory × L2 昇腾超节点全栈 Co-Design',
        pill: '五层共振',
        pillTone: 'is-blue',
        focus: true,
        type: 'cards',
        cards: [
          { av: 'L3', bg: '#007aff', title: '数通 / 光 / 存储 / 华为云', sub: '星河 AI 网络 + DWDM 全光互联消除通信墙', status: '✓ P99 -31%' },
          { av: 'L2', bg: '#0ea5e9', title: '计算 / 半导体 / 2012', sub: '昇腾超节点 + 灵衢 2.0 统一高速总线', status: '✓ 吞吐 +45%' }
        ]
      },
      {
        num: 'STEP 03',
        title: '底座托底：L1 200kW 全液冷能源与制造供应链闭环交付',
        pill: '每瓦特算力最大化 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '94%',
        leftMeta: '跨 5 层 18 个频道联合攻关 · 已沉淀 7 份系统实测报告',
        rightMeta: '整机柜 PUE 1.06 · 能效 +28%'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: 'AI DC 是典型的跨五层超级工程，单层优化已触及物理天花板',
      desc: '只优化芯片算力会撞上供电与散热墙，只优化液冷不理解 MoE 负载特征又会造成过度冗余。'
    },
    capability: {
      label: '核心功能机制',
      title: '按大课题自动聚合 5 层频道，建立跨层因果参数台账',
      desc: '小稼将分散在 23 个频道的帖子按 L1–L5 自动关联，实时标出上下层参数冲突并撮合架构师协同求解。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: 'PUE 1.06', lbl: '五层协同能效' },
        { val: '+28%', lbl: '每瓦特算力提升' }
      ],
      desc: '用稼先社区把华为五大产业的垂直深厚积累，转化为全球领先的跨层系统级竞争力。'
    }
  },

  p04_l5: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · L5 应用层深拆',
    title: 'L5 应用层：终端 × 智能汽车 × 知识产权反向牵引全栈',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: 'AI 终端与智驾爆发 · 汇聚 5 大应用频道一线需求',
        pill: '终端/车BU/软件/IP/质量',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: 'HarmonyOS 5/6', val: '4,500万+', delta: 'AI Phone/PC', hi: true },
          { lbl: '车 BU 营收', val: '450 亿', delta: '乾崑 ADS +72%' },
          { lbl: '端侧首字时延', val: '180 ms', delta: '端云无感切换' }
        ]
      },
      {
        num: 'STEP 02',
        title: '应用侧真实痛点穿透 · 反向牵引 L4/L3/L2 联合优化',
        pill: '场景倒逼底座',
        pillTone: 'is-warn',
        focus: true,
        type: 'rows',
        rows: [
          { av: '车', bg: '#007aff', title: '乾崑智驾端到端世界模型 · 万卡仿真训练提速诉求', sub: '直接触发计算与存储频道联合优化训练数据吞吐', badge: '牵引 L2/L3', badgeClass: 'is-med' },
          { av: '知', bg: '#6366f1', title: '知识产权与质量频道同步介入 · 提前布局系统专利', sub: '在方案定型前完成高价值跨层专利挖掘与可靠性评审', badge: '护城河', badgeClass: 'is-high' }
        ]
      },
      {
        num: 'STEP 03',
        title: '沉淀应用牵引清单 · 一键直通底层预研团队',
        pill: '全栈闭环 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《AI Phone/PC 与智驾对底层 AI DC 时延/算力约束书》',
        barSub: '覆盖终端、智能汽车、服务软件、知识产权、质量 5 大频道',
        cta: '下发全栈对齐 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '终端与智驾一线体验指标，往往层层衰减后才传到底层研发',
      desc: 'AI Phone 4bit 端侧协同、鸿蒙座舱多模态交互与乾崑智驾世界模型，都对云端算力与网络提出严苛时延要求。'
    },
    capability: {
      label: '核心功能机制',
      title: '应用指标自动转译为底层约束，质量与专利前置护航',
      desc: '稼先让应用层专家直接把真实体验痛点挂载到跨层作战室，小稼自动匹配底层对应技术负责人。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '5 频道', lbl: '应用侧协同直连' },
        { val: '5×', lbl: '智驾长尾压缩' }
      ],
      desc: '确保底层算力与基础设施投入精准命中终端与智能汽车的最核心商业场景。'
    }
  },

  p04_l4: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · L4 模型层深拆',
    title: 'L4 模型层：MoE 长思考与算力/光网深度 Co-Design',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '捕捉大模型演进痛点 · 推理稀疏度与 KV-Cache 爆炸',
        pill: 'AI研发 / AI学习 / 战略',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-conflict', label: '长思考显存墙', text: '万字思维链导致 KV-Cache 占比超 65%，显存带宽成瓶颈' },
          { tone: 'is-blue', label: 'MoE 路由抖动', text: '专家激活不均引发跨节点通信突发与功耗尖峰' }
        ]
      },
      {
        num: 'STEP 02',
        title: '算法-硬件联合调优 · 稀疏度信号前馈反控底层',
        pill: 'Co-Design 突破',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '🧠 模型稀疏度实时预测 → 通知 L2 调度 & L1 液冷',
        leftSub: 'AI 研发与计算、能源专家在稼先共创动态前馈控制策略',
        lines: [
          { k: 'KV-Cache 分级卸载', v: '吞吐 +38%' },
          { k: '推理功耗波峰削平', v: '3× 改善 ✓' }
        ],
        cta: '同步至 L2/L1 沙盘 ✓'
      },
      {
        num: 'STEP 03',
        title: '形成软硬协同最佳实践 · 反哺全公司 AI 学习频道',
        pill: '已沉淀 14 篇实战 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《盘古 / MoE 大模型面向昇腾超节点 Co-Design 指南》',
        barSub: 'AI 研发、AI 学习、战略频道联合维护，实时同步最新实测基准',
        cta: '查看基准对比 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '模型算法团队若只看 Loss 曲线，极易写出“算力利用率低”的架构',
      desc: 'MoE 稀疏推理和长思考模型需要与芯片互联拓扑、存储分级和供电散热深度耦合，才能跑出最优性价比。'
    },
    capability: {
      label: '核心功能机制',
      title: '算法参数与硬件实测同屏对照，小稼自动推荐软硬协同案例',
      desc: '专家发帖讨论模型结构时，小稼自动关联昇腾算子优化、灵衢互联带宽与存储卸载实测数据。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '+38%', lbl: '长思考推理吞吐' },
        { val: '3×', lbl: '算力波峰削平' }
      ],
      desc: '打通“模型算法 → 硬件集群”的最后一公里，让每一卡昇腾算力发挥极限效率。'
    }
  },

  p04_l3: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · L3 基础设施层深拆',
    title: 'L3 基础设施：光 × 数通 × 无线 × ADN 联接全栈',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '7 大联接与云频道贯通 · 构筑 AI Factory 神经网络',
        pill: '7 频道全联接',
        pillTone: 'is-blue',
        type: 'cards',
        cards: [
          { av: '光', bg: '#007aff', title: '光(DWDM/FTTR) × 数通(星河AI)', sub: '800G 全光无损互联，消除大规模集群通信抖动', status: '✓ 功耗 -14%' },
          { av: '网', bg: '#0ea5e9', title: '无线 5G-A × 云核 × ADN L4', sub: 'AI 智能体网络端到端闭环自智运维', status: '✓ 自愈 99.9%' }
        ]
      },
      {
        num: 'STEP 02',
        title: '存算网协同破墙 · 数据存储与华为云联合压降 P99',
        pill: '无损传输',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '📡 AI 数据湖 + 高速 KV 缓存卸载至近算存储',
        leftSub: '数通、光、数据存储、华为云 4 频道专家联合攻克长尾拥塞',
        lines: [
          { k: '跨节点通信 P99 时延', v: '-31%' },
          { k: '万卡有效训练占比', v: '94.6% ✓' }
        ],
        cta: '导出联接拓扑 ✓'
      },
      {
        num: 'STEP 03',
        title: '沉淀智能体网络与 AI DC 联接样板 · 支撑全球商用',
        pill: '实战验证 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《AI 智能体网络（移动+固网）与 AI DC 联接白皮书》',
        barSub: '涵盖无线、数通、光、数据存储、华为云、云核、ADN 7 大频道实测',
        cta: '查看实测数据 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '万卡集群一旦出现微秒级网络抖动，整体算力利用率便断崖下滑',
      desc: '联接涉及数通、光、无线、核心网、存储、华为云与 ADN 7 个专业方向，传统靠邮件拉会排查耗时数周。'
    },
    capability: {
      label: '核心功能机制',
      title: '跨 7 频道故障与性能图谱实时联动，一键拉通端到端专家',
      desc: '小稼自动把光模块功耗、路由器拥塞队列、存储 IOPS 与 ADN 告警关联分析，精准定位全链路瓶颈。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '-31%', lbl: '集群 P99 时延' },
        { val: '7 频道', lbl: '联接底座贯通' }
      ],
      desc: '将华为全球领先的联接产业优势，无缝转化为 AI Factory 的核心吞吐壁垒。'
    }
  },

  p04_l2: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · L2 芯片与计算层深拆',
    title: 'L2 计算与芯片：昇腾超节点 × 灵衢 2.0 × 2012 前瞻突破',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '汇聚 4 大硬核底座频道 · 突破单卡算力物理边界',
        pill: '半导体/计算/2012/海研',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '鲲鹏 / 昇腾超节点', text: '以「灵衢 2.0」高速总线打破机柜边界，百卡如同一卡' },
          { tone: 'is-ok', label: '2012 & 海外研究所', text: '慕尼黑/苏黎世/巴黎所前沿架构论文实时同步国内工程团队' }
        ]
      },
      {
        num: 'STEP 02',
        title: '跨时区研产协同 · 芯片热流实测直连上层调度与底层液冷',
        pill: '超节点攻坚',
        pillTone: 'is-blue',
        focus: true,
        type: 'rows',
        rows: [
          { av: '算', bg: '#007aff', title: '计算频道：灵衢 2.0 互联内存池化实测报告', sub: '内存带宽利用率提升至 91%，消除跨节点通信拷贝开销', badge: '已验证', badgeClass: 'is-med' },
          { av: '研', bg: '#6366f1', title: '海外研究所：新型低功耗互连拓扑前沿论文拆解', sub: '小稼自动翻译并匹配国内半导体架构师发起跨时区评审', badge: '前沿直达', badgeClass: 'is-high' }
        ]
      },
      {
        num: 'STEP 03',
        title: '构筑自主可控算力底座 · 支撑全栈大模型训练与推理',
        pill: '核心突破 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '91%',
        leftMeta: '超节点高速互联带宽利用率 · 4 大频道联合攻关',
        rightMeta: '集群线性加速比 > 90% ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '后摩尔时代单芯片制程受限，必须靠超节点系统架构与前瞻研究破局',
      desc: '国内计算工程团队与 2012 实验室、海外研究所之间存在时差与术语壁垒，前沿论文往往滞后数月才落地工程。'
    },
    capability: {
      label: '核心功能机制',
      title: '夜间自动追踪海研成果 + 芯片实测参数跨层对齐',
      desc: '小稼把海外研究所论文、半导体热流实测与计算超节点设计自动串联，加速“研究 → 工程”转化。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '91%', lbl: '互联带宽利用率' },
        { val: '4×', lbl: '海研成果转化提速' }
      ],
      desc: '放大华为计算与半导体底座的系统级创新能力，筑牢自主算力基石。'
    }
  },

  p04_l1: {
    bg: 'assets/bg/bg_04.webp?v=vivid2',
    kicker: 'P10 · L1 能源与工程层深拆',
    title: 'L1 能源与工程：200kW 全液冷 × 制造供应链交付闭环',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '直面单柜功率飙升 · 能源 × 制造 × 供应链 × 交付同屏',
        pill: '4 大工程频道',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: '单机柜液冷功率', val: '200 kW', delta: '全液冷突破', hi: true },
          { lbl: '微米级焊接良率', val: '99.4%', delta: '制造部实测' },
          { lbl: '数据中心 PUE', val: '1.06', delta: '绿电+储能' }
        ]
      },
      {
        num: 'STEP 02',
        title: '可制造性与可交付性前置 · 避免“实验室神机、产线难做”',
        pill: '工程闭环',
        pillTone: 'is-warn',
        focus: true,
        type: 'cards',
        cards: [
          { av: '制', bg: '#f59e0b', title: '制造 × 供应链频道', sub: '冷板微流道气密良率与核心泵阀备货周期前置校验', status: '✓ 良率达标' },
          { av: '交', bg: '#10b981', title: '能源 × 交付服务频道', sub: '高密预制模块化电源与现场快速安装运维规范统一', status: '✓ 周期 -40%' }
        ]
      },
      {
        num: 'STEP 03',
        title: '沉淀绿电 AI DC 工程样板 · 实现规模化高质量交付',
        pill: '规模可复制 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《200kW 液冷 AI DC 电源/散热/制造/交付一体化规范》',
        barSub: '能源、制造、供应链、交付服务 4 频道专家联合签审通过',
        cta: '查看交付样板 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '单柜功耗从 20kW 飙升至 200kW，电源、液冷、制造良率与现场交付环环相扣',
      desc: '若设计阶段未纳入制造工艺和现场运维专家的反馈，量产和交付阶段将面临极高返工成本。'
    },
    capability: {
      label: '核心功能机制',
      title: '工程约束前置校验：方案草稿自动召唤制造与交付专家把关',
      desc: '小稼在能源方案评审阶段自动引入制造良率数据、供应链周期与交付现场案例，实现“设计即量产”。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '99.4%', lbl: '液冷量产良率' },
        { val: '-40%', lbl: '现场交付周期' }
      ],
      desc: '把华为能源电子与全球交付的硬实力，转化为 AI DC 规模商用的绝对护城河。'
    }
  },

  /* ===================================================================
     P05 · XIAOJIA APEX THOUGHT PARTNER (1 CARD)
     =================================================================== */
  p05_xiaojia_day: {
    bg: 'assets/bg/bg_05.webp?v=vivid2',
    kicker: 'P05 · 小稼核心能力深拆',
    title: '「小稼」思想助理：三端已跑通的 3 大核心交互闭环',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f01_web.mp4",
      "mobileSrc": "assets/videos/demo_f01_mobile.mp4",
      "liveUrl": "http://localhost:5179/community?openXiaojia=1",
      "liveLabel": "亲自体验小稼工作台 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "静默伴读不打扰"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "一键唤起小稼",
          "sub": "⌘J 秒开 4-Tab"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "切换核心技能",
          "sub": "5 大 Skills 开箱即用"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "透明大脑闭环",
          "sub": "人工审批全程留痕"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '侧边静默待命 · 点击漫游导读（双模式零遮挡可配）',
        pill: '已三端实机验收',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '跟随萌宠模式（默认）', text: '点击小稼漫游并弹出液态玻璃导读，0.0px² 严控零遮挡' },
          { tone: 'is-ok', label: '底部居中停靠模式', text: '支持一键切换底部居中固定条，点「下一条 →」秒扫重点' }
        ]
      },
      {
        num: 'STEP 02',
        title: '⌘J 秒开 4-Tab 智能工作台 · 5 大高频 Skills 开箱即用',
        pill: '动态 / 对话 / 技能 / 大脑',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '✨ 一键触发：多帖横向对比出评审表 / 长文 30 秒提炼',
        leftSub: '支持离线智能引擎兜底 + 4 大主流大模型直连，随时读取当前文章或看板数据',
        lines: [
          { k: '已覆盖核心场景', v: '28 频道全贯通' },
          { k: '多帖对比出表耗时', v: '< 15 秒 ✓' }
        ],
        cta: '一键插入评审表 ✓'
      },
      {
        num: 'STEP 03',
        title: '人工审批安全红线 · 所有写操作确认后执行且全程留痕',
        pill: '安全可信 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《待审批队列：公开发帖 / 专家邀约 / 运营任务下发》',
        barSub: '必须经专家本人点击确认才执行，每步检索与推理轨迹在大脑中可审计',
        cta: '人工确认批准 ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '专家需要的是“不打扰、呼之即来、敢托付”的专属思想同路人',
      desc: '弹窗广告式 AI 会打断深度阅读，而缺乏审批机制的 Agent 又让人不敢托付发帖、邀约与任务下发。'
    },
    capability: {
      label: '核心功能机制',
      title: '侧边静默伴读 → 4-Tab 技能工作台 → 人工审批红线',
      desc: '已在 Web（Vue 3）与 Flutter iOS/Android 同步跑通：平时安静停靠零打扰，需要时秒开工作台完成深度分析与起草。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '3 端', lbl: 'Web/iOS/Android 跑通' },
        { val: '0 遮挡', lbl: '液态玻璃寻空导读' }
      ],
      desc: '从概念规划变成可触摸的工程现实，成为未来五年演进至 L5 数字分身的最稳起点。'
    }
  },

  /* ===================================================================
     P07 · THREE ROLES: ON-DEMAND / COMPANION / BACKSTAGE (3 CARDS)
     =================================================================== */
  p07_ondemand: {
    bg: 'assets/bg/bg_07.webp?v=vivid2',
    kicker: 'P07 · 角色 01 深拆',
    title: '召唤形态：评审会前 10 分钟，一句指令拉齐跨层权衡表',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f02_web.mp4",
      "mobileSrc": "assets/videos/demo_f02_mobile.mp4",
      "liveUrl": "http://localhost:5179/community?openXiaojia=1&tab=skills",
      "liveLabel": "亲自体验多帖权衡矩阵 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "会前 10 分钟缺数据"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "勾选跨层实战帖",
          "sub": "跨 28 频道精准召回"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "生成五层权衡矩阵",
          "sub": "收益与约束同屏对齐"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "输出评审发言草稿",
          "sub": "带出处存入产物库"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '⌘J 一键召唤 · 跨 28 频道精准召回 5 篇硬核实战帖',
        pill: 'AI DC 评审备战',
        pillTone: 'is-blue',
        type: 'rows',
        rows: [
          { av: '光', bg: '#007aff', title: 'DWDM 800G 全光互联功耗与时延实测', sub: '光频道 · 引用 86 次 · 核心参数已结构化提取', badge: '已召回', badgeClass: 'is-med' },
          { av: '算', bg: '#10b981', title: '昇腾超节点 + 灵衢 2.0 万卡通信压测复盘', sub: '计算频道 · 与能源 200kW 液冷帖自动交叉对齐', badge: '已召回', badgeClass: 'is-med' }
        ]
      },
      {
        num: 'STEP 02',
        title: '多帖横向对比 Artifact · 自动生成五层参数权衡矩阵',
        pill: '结构化出表',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '📊 自动输出：光/数通/计算/能源 4 维权衡对比表',
        leftSub: '标红参数冲突点与物理约束边界，每个数据均附原帖出处链接',
        lines: [
          { k: '资料拉齐耗时', v: '2 天 → 3 分钟' },
          { k: '原帖溯源覆盖', v: '100% ✓' }
        ],
        cta: '导出评审发言稿 ✓'
      },
      {
        num: 'STEP 03',
        title: '一键转成评审发言草稿 · 会议现场从容有据',
        pill: '招之即来 · 来之能战 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《AI DC 跨层架构评审发言稿 + 争议预案（3 页）》',
        barSub: '已结合本人历史笔记风格润色，支持直接导出或分享评审组',
        cta: '开始评审演示 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '重大评审会前临时需要跨产业数据支撑，人工翻帖根本来不及',
      desc: '架构师常在会前 10–30 分钟才发现需要核对兄弟产业的最新实测数据，传统搜索找不全、看不完、理不顺。'
    },
    capability: {
      label: '核心功能机制',
      title: '4-Tab 工作台 × 多帖对比 Artifact × 笔记转草稿',
      desc: '已落地基础能力：一句话触发跨频道语义检索，自动抽取关键工程指标生成对比表与发言提纲。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '10 分钟', lbl: '会前极速备战' },
        { val: '5 频道', lbl: '一键横向拉齐' }
      ],
      desc: '让专家随时随地拥有“召之即来、来之能战”的随身工程参谋。'
    }
  },

  p07_companion: {
    bg: 'assets/bg/bg_07.webp?v=vivid2',
    kicker: 'P07 · 角色 02 深拆',
    title: '陪伴形态：64 专属微栖地零遮挡伴读 × 人机双写共创',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f03_web.mp4",
      "mobileSrc": "assets/videos/demo_f03_mobile.mp4",
      "liveUrl": "http://localhost:5179/community/publish",
      "liveLabel": "亲自体验人机双写编辑器 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "写复盘缺跨层佐证"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "载入一线实验日志",
          "sub": "200kW 液冷实测入稿"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "跨频道交叉校验",
          "sub": "自动识别良率风险"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "插入带出处引用卡",
          "sub": "一键落入正文溯源"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '静默栖息零打扰 · 仅在发现跨频道共振时轻呼吸提示',
        pill: '64 专属 3D 微栖地',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '阅读态 · 静默伴读', text: '小稼安静停靠侧边，不弹窗、不挡字；一点即展开液态玻璃导读' },
          { tone: 'is-ok', label: '共振条 · 破壁提醒', text: '“你正在看的液冷帖，与半导体频道昨日热流实测高度相关”' }
        ]
      },
      {
        num: 'STEP 02',
        title: '写作态 · 人机双写编辑器同屏补全跨频道实测论据',
        pill: '双入双出',
        pillTone: 'is-warn',
        focus: true,
        type: 'split_sim',
        leftTitle: '✍️ 专家写核心观点，小稼右侧实时递上他频道实测表',
        leftSub: '自动校验单位与物理边界，一键拖拽引用卡入正文并保留作者署名',
        lines: [
          { k: '自动补全跨层论据', v: '3 篇实测' },
          { k: '创作起草提速', v: '+80% ✓' }
        ],
        cta: '一键采纳并引用 ✓'
      },
      {
        num: 'STEP 03',
        title: '持续沉淀个人思考脉络 · 越伴读越懂你的研究方向',
        pill: '三端已验收 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '96%',
        leftMeta: 'Web / iOS / Android 液态玻璃导读零遮挡适配率',
        rightMeta: '重叠面积 0.0px² ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '刷社区信息过载、写长文缺跨领域佐证，需要润物细无声的同屏陪伴',
      desc: '专家每天只有碎片时间浏览社区，既怕被弹窗打断，又希望在读写瞬间自然获得跨频道灵感补位。'
    },
    capability: {
      label: '核心功能机制',
      title: '64 微栖地静默态 → 液态玻璃双模式导读 → 人机双写',
      desc: '8 形象 × 8 专属场景零复用，平时侧边待命，点击触发零遮挡导读，写作时自动变身同屏双写副驾。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '64 栖地', lbl: '专属视觉陪伴' },
        { val: '+80%', lbl: '技术长文创作提效' }
      ],
      desc: '实现“如影随形、双入双出”，让每一次阅读与写作都成为跨领域知识复利。'
    }
  },

  p07_backstage: {
    bg: 'assets/bg/bg_07.webp?v=vivid2',
    kicker: 'P07 · 角色 03 深拆',
    title: '幕后形态：夜间跨 28 频道异步守望 × 早 8:30 异构早报',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f04_web.mp4",
      "mobileSrc": "assets/videos/demo_f04_mobile.mp4",
      "liveUrl": "http://localhost:5179/community?openXiaojia=1&tab=feed",
      "liveLabel": "亲自体验 08:30 异构早报 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "无暇盯 28 频道异动"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "展开 08:30 早报",
          "sub": "过滤 1420 条噪声"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "审批跨时区撮合",
          "sub": "慕尼黑所论文联评"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "供应链风险闭环",
          "sub": "泵阀预警人工确认"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '夜间 02:15 异步巡检 · 自动追踪海外研究所与 28 频道异动',
        pill: '我休你不休',
        pillTone: 'is-blue',
        type: 'rows',
        rows: [
          { av: '欧', bg: '#007aff', title: '慕尼黑 / 苏黎世 / 巴黎研究所新论文与实测更新', sub: '自动提取核心结论、实验边界与对本课题的影响评估', badge: '跨时区捕获', badgeClass: 'is-med' },
          { av: '链', bg: '#f59e0b', title: '供应链与能源频道突发讨论：新型冷板泵阀交期波动', sub: '自动匹配正在攻关 AI DC 液冷方案的 12 位核心架构师', badge: '风险预警', badgeClass: 'is-high' }
        ]
      },
      {
        num: 'STEP 02',
        title: '早 08:30 精准送达 · 3 分钟跨产业异构晨间简报',
        pill: '事后来汇报',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '☀️ 今日 3 条必看跨层线索 + 2 项待审批撮合建议',
        leftSub: '过滤 95% 噪音，仅呈递与你当前课题直接相关的突破与风险',
        lines: [
          { k: '夜间扫描帖子/论文', v: '1,240 篇' },
          { k: '浓缩晨间阅读耗时', v: '3 分钟 ✓' }
        ],
        cta: '一键审批撮合建议 ✓'
      },
      {
        num: 'STEP 03',
        title: '人工确认后自动发函 · 把被动等消息变为持续复利',
        pill: '异步深研闭环 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《已批准：向光频道 & 制造部大咖发起跨层技术对齐》',
        barSub: '审批后自动生成议题背景卡并预约 15 分钟快闪圆桌',
        cta: '查看审批中心 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '专家白天忙于攻关交付，根本没时间盯 28 个频道和全球研究所动态',
      desc: '许多决定方案成败的跨部门线索与海外突破，往往在夜间或异地产生，等人工刷到时已错失最佳窗口。'
    },
    capability: {
      label: '核心功能机制',
      title: '定时巡检队列 → 异构早报浓缩 → 人工审批撮合中心',
      desc: '利用非工作时间在后台异步深研与跨频道比对，次日早 8:30 呈递高信噪比简报，经专家批准后执行撮合。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '3 分钟', lbl: '掌握全球跨层动态' },
        { val: '24/7', lbl: '全天候异步守望' }
      ],
      desc: '真正实现“我休你不休、事后来汇报”，让每位专家背后都有一支永不疲倦的助理团队。'
    }
  },

  /* ===================================================================
     P09 · AGILE OPS COCKPIT (3 CARDS: 01, 02 PILOT, 03)
     =================================================================== */

  p08_dikw: {
    bg: 'assets/bg/bg_08.webp?v=vivid2',
    kicker: 'P08 · DIKW 认知跃迁引擎深拆',
    title: 'DIKW 知识图谱演进：从 28 频道实测到组织级智慧立项',
    layout: 'case_deep_dive',
    videoStory: {
      webSrc: 'assets/videos/demo_f05_web.mp4',
      mobileSrc: 'assets/videos/demo_f05_mobile.mp4',
      liveUrl: 'http://localhost:5179/dikw',
      liveLabel: '亲自体验 DIKW 图谱 ↗',
      acts: [
        { time: 0,    tag: '01', title: '场景与痛点', sub: '碎片数据难变智慧' },
        { time: 4.5,  tag: '02', title: 'I 层专家画像', sub: '20 万实绩参数对齐' },
        { time: 9.5,  tag: '03', title: 'K 层冲突图谱', sub: '0.35mm 良率收敛' },
        { time: 14.5, tag: '04', title: 'W 层萃取立项', sub: '带出处打包智慧卡' }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: 'D → I · 28 频道实测语料自动提炼专家画像与参数台账',
        pill: '20 万+ 画像',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: 'D · 原始实测入湖', text: '200kW 液冷曲线、昇腾热流与 DWDM 眼图实时结构化' },
          { tone: 'is-ok', label: 'I · 专家实绩画像', text: '自动识别能源 × 制造 × 光 3 位高互补首席专家' }
        ]
      },
      {
        num: 'STEP 02',
        title: 'I → K · 跨产业观点冲突与物理权衡自动显性化',
        pill: '冲突显性化',
        pillTone: 'is-warn',
        focus: true,
        type: 'rows',
        rows: [
          { av: '冲', bg: '#f59e0b', title: '0.25mm 极细流道 vs 产线气密良率 78%', sub: '制造实测指出 0.35mm 阶梯流道良率可达 98.6%', badge: '冲突收敛', badgeClass: 'is-med' },
          { av: '共', bg: '#10b981', title: 'MoE 稀疏路由反控热流 + DWDM 800G 直连', sub: '5 大产业实测互证，系统级能效跃迁 +34%', badge: '共识锁定', badgeClass: 'is-high' }
        ]
      },
      {
        num: 'STEP 03',
        title: 'K → W · 一键萃取带全链路出处的联合预研立项智慧卡',
        pill: '组织智慧 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《AI DC 200kW × 昇腾超节点联合立项提案 #PR-2026-0842》',
        barSub: '完整保留 D→I→K→W 证据链与 3 项高价值系统专利线索',
        cta: '查看全链路溯源 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '社区沉淀了海量实战帖，但碎片化数据难以自动转化为组织级智慧',
      desc: '传统社区止步于帖子归档，无法将跨频道参数冲突自动提炼为可评审、可立项的系统级工程方案。'
    },
    capability: {
      label: '核心功能机制',
      title: '实测入湖 → 画像对齐 → 冲突图谱 → 智慧立项',
      desc: 'DIKW 认知引擎逐层萃取 28 频道高密度工程数据，让每一次跨界讨论都沉淀为公司级可复用智慧资产。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '128K+', lbl: '实测语料入湖' },
        { val: '142 份', lbl: '跨层联合提案' }
      ],
      desc: '实现从“内容社区”到“组织级 AI 创新智慧中枢”的代际跨越。'
    }
  },

  p09_ops_realtime: {
    bg: 'assets/bg/bg_09.webp?v=vivid2',
    kicker: 'P09 · 01 单点案例深拆',
    title: '实时经营看板 × 小稼直读异常归因闭环',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f06_web.mp4",
      "mobileSrc": "assets/videos/demo_f06_mobile.mp4",
      "liveUrl": "http://localhost:5179/ops-radar",
      "liveLabel": "亲自体验敏捷运营雷达 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "传统报表难定根因"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "小稼 3 秒归因",
          "sub": "锁定跨界波动频道"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "KOL 预警仿真",
          "sub": "量化 +33pp 留存提升"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "一键下发行动单",
          "sub": "从看数跃迁为开方"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '大盘核心指标秒级感知 · 自动捕捉频道波动与贡献拆解',
        pill: '实机已运行',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: '社区总浏览 PV', val: '486.2K', delta: '+12.8% ↑', hi: true },
          { lbl: '自主分发占比', val: '64.8%', delta: '+3.6pt ↑' },
          { lbl: '全站互动率', val: '18.4%', delta: '+4.9% ↑' }
        ]
      },
      {
        num: 'STEP 02',
        title: '小稼直读看板数据 · 3 秒完成根因频道定位与归因',
        pill: '自动诊断',
        pillTone: 'is-warn',
        focus: true,
        type: 'dual',
        boxes: [
          { tone: 'is-conflict', label: '异常根因定位', text: '无线频道自主分发 -4.8%，源于近 7 天深度实战帖供给减少 3 篇' },
          { tone: 'is-ok', label: '正向增长贡献', text: '能源 × 计算跨界讨论带动 AI DC 专题互动暴涨 +42%' }
        ]
      },
      {
        num: 'STEP 03',
        title: '一键生成运营行动单 · 从“看报表”跃迁为“自动开方”',
        pill: '诊断即行动 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《无线频道 5G-A 专题约稿与置顶提权行动单》',
        barSub: '已附带 5 位候选主讲专家名单与预期 PV 拉动测算',
        cta: '下发运营执行 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '传统运营看板只给冷冰冰的曲线，波动原因全靠人工逐频道排查',
      desc: '面对 28 个频道海量指标，运营团队每天花大量时间做“指标下钻、拉群问原因”，响应慢且难复用。'
    },
    capability: {
      label: '核心功能机制',
      title: '实时经营大盘 → 小稼直读归因 → 一键起草运营行动单',
      desc: '小稼直接接入运营分析后台数据接口，自动识别异动维度、定位根因频道并生成可审批的增长任务。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '3 秒', lbl: '异常根因定位' },
        { val: '+12.8%', lbl: '大盘活跃拉升' }
      ],
      desc: '把运营团队从繁琐的“表哥表姐”解放出来，聚焦高价值的社区生态与专家运营。'
    }
  },

  /* PILOT A · P09 Card 02 ONLY: KOL Warning & Strategy Simulation Deep Dive */
  p09_kol_pilot: {
    bg: 'assets/bg/bg_09.webp?v=vivid2',
    kicker: 'P09 · 02 单点案例深拆',
    title: 'KOL 流失预警 × 策略仿真闭环演练',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f06_web.mp4",
      "mobileSrc": "assets/videos/demo_f06_mobile.mp4",
      "liveUrl": "http://localhost:5179/ops-radar",
      "liveLabel": "亲自体验敏捷运营雷达 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "传统报表难定根因"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "小稼 3 秒归因",
          "sub": "锁定跨界波动频道"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "KOL 预警仿真",
          "sub": "量化 +33pp 留存提升"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "一键下发行动单",
          "sub": "从看数跃迁为开方"
        }
      ]
    },
    stage: 'pilot_kol_flow',
    scenario: {
      label: '真实业务场景',
      title: '核心架构师沉默难察觉，传统人工翻表滞后',
      desc: '133 名核心 KOL 平时忙于一线交付，若连续 30 天未发帖或互动骤降，极易永久沉寂，带动频道自主分发下滑。'
    },
    capability: {
      label: '核心功能机制',
      title: '预警识别 → 仿真推演 → 审批派单全闭环',
      desc: '系统自动监测活跃衰减曲线；小稼结合专家专长起草专题约稿或圆桌邀约，先在仿真沙箱验证 PV 拉动效果，再经运营审批一键派发。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '109.2%', lbl: '召回任务达成率' },
        { val: '+14.0%', lbl: '仿真验证 PV 提升' }
      ],
      desc: '把被动救火变为前置留存，运营响应提速 4 倍，牢牢稳住 23 个产业频道的原创干货供给。'
    }
  },

  p09_innovation_radar: {
    bg: 'assets/bg/bg_09.webp?v=vivid2',
    kicker: 'P09 · 03 演进蓝图深拆',
    title: '跨部门创新流动性雷达：度量真实破墙创新力',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f06_web.mp4",
      "mobileSrc": "assets/videos/demo_f06_mobile.mp4",
      "liveUrl": "http://localhost:5179/ops-radar",
      "liveLabel": "亲自体验敏捷运营雷达 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "传统报表难定根因"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "小稼 3 秒归因",
          "sub": "锁定跨界波动频道"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "KOL 预警仿真",
          "sub": "量化 +33pp 留存提升"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "一键下发行动单",
          "sub": "从看数跃迁为开方"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '23 产业跨界互访热力图 · 一眼看清谁在共振、哪里有墙',
        pill: '破墙度量',
        pillTone: 'is-blue',
        type: 'cards',
        cards: [
          { av: '🔥', bg: '#ef4444', title: '高热共振：能源 ↔ 计算 ↔ 光', sub: '近 30 天跨界互访 +168%，产出 4 份 AI DC 联合提案', status: '✓ 强共振' },
          { av: '❄️', bg: '#64748b', title: '盲区告警：AI 研发 ↔ 供应链/制造', sub: '跨界评论仅占 3.2%，存在“纸面架构难量产”隐患', status: '⚠ 需撮合' }
        ]
      },
      {
        num: 'STEP 02',
        title: '大课题火花热度追踪 × 复合型领军人才自动浮现',
        pill: '创新驾驶舱',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '🧭 自动识别：同时在 ≥3 产业获高赞引用的系统级专家',
        leftSub: '结合跨界答疑深度、提案贡献度与专利线索，生成客观复合人才雷达',
        lines: [
          { k: '识别跨层领军人才', v: '28 位高潜' },
          { k: '高价值预研火花', v: '19 项可立项 ✓' }
        ],
        cta: '推送管理层驾驶舱 ✓'
      },
      {
        num: 'STEP 03',
        title: '反哺公司战略资源配置 · 从流量运营升维为创新治理',
        pill: '战略级价值 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '88%',
        leftMeta: '跨产业协作密度季度目标达成进度（6 大战略课题）',
        rightMeta: '跨界碰撞频次 +64% ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '管理者关心“社区到底催生了多少跨部门真创新”，而非单纯 PV 流量',
      desc: '传统社区运营只看发帖数与点击量，无法量化 23 个产业之间到底破除了多少部门墙、涌现了哪些复合人才。'
    },
    capability: {
      label: '核心功能机制',
      title: '跨产业互访热力图 → 课题盲区雷达 → 复合人才画像',
      desc: '把社区从“流量经营看板”升级为“公司级跨部门创新流动性驾驶舱”，实时可视、可干预、可验收。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '+64%', lbl: '跨界碰撞频次' },
        { val: '28 位', lbl: '复合领军人才浮现' }
      ],
      desc: '让管理层第一次用实时数据看见“跨部门思想碰撞如何转化为公司级战略创新”。'
    }
  },

  /* ===================================================================
     P10 · 28-CHANNEL EVOLUTION (6 CARDS: 01..06, WITH 05 PILOT)
     =================================================================== */
  p10_channel_agent: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 01 单点功能深拆',
    title: '23 领域专属「频道代言 Agent」：向外放电的思想节点',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f08_web.mp4",
      "mobileSrc": "assets/videos/demo_f08_mobile.mp4",
      "liveUrl": "http://localhost:5179/warroom",
      "liveLabel": "亲自体验频道代言 Agent ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "只刷本频道错失共振"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "代言 Agent 亮灯",
          "sub": "顶栏感知热流共振"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "同屏对照实测",
          "sub": "PUE 1.07 × 98.6% 良率"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "同步作战沙盘",
          "sub": "一键打通部门墙"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '每个领域频道配备专属代言 Agent · 深度掌握本产业黑话与实测',
        pill: '23 产业全覆盖',
        pillTone: 'is-blue',
        type: 'cards',
        cards: [
          { av: '能', bg: '#10b981', title: '能源频道代言 Agent', sub: '实时索引 200kW 液冷、储能与 PUE 最新实战帖', status: '● 在线放电' },
          { av: '芯', bg: '#007aff', title: '半导体频道代言 Agent', sub: '实时索引芯片热流密度、封装与良率边界参数', status: '● 在线放电' }
        ]
      },
      {
        num: 'STEP 02',
        title: '频道顶栏实时亮出「跨频道共振条」· 自动嗅探兄弟产业线索',
        pill: '主动破壁',
        pillTone: 'is-warn',
        focus: true,
        type: 'split_sim',
        leftTitle: '⚡ 能源频道顶栏提示：半导体昨日发布 3D 封装热流新上限',
        leftSub: '点击即可同屏对比两频道实测曲线，无需专家手动跨区翻找',
        lines: [
          { k: '跨频道精准推送', v: '每日 12 条' },
          { k: '跨界点击转化率', v: '41.6% ✓' }
        ],
        cta: '展开跨层对照 ✓'
      },
      {
        num: 'STEP 03',
        title: '23 个孤立版块联成神经网络 · 知识主动流向最需要的专家',
        pill: '静水变活网 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《本周 23 频道跨界共振图谱 · 已触发 84 次跨部门互访》',
        barSub: '能源↔半导体、光↔计算、无线↔AI 研发成三大高频共振带',
        cta: '查看共振网络 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '23 个专业频道各自精彩，但专家平时只逛本部门频道，形成信息茧房',
      desc: '能源专家很少主动打开半导体频道，导致极具价值的跨层工程约束长期沉睡在隔壁版块。'
    },
    capability: {
      label: '核心功能机制',
      title: '频道代言 Agent 实时语义扫描 + 顶栏跨频道共振条',
      desc: '每个频道 Agent 既对外代表本领域输出核心实测，又主动监听其他 22 个频道，发现共振立刻点亮提示。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '23 个', lbl: '活体频道思想节点' },
        { val: '41.6%', lbl: '跨界线索点击率' }
      ],
      desc: '彻底打破“按部门划地盘”的静态分类页，让 23 个频道变成互相放电的活网络。'
    }
  },

  p10_warroom: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 02 单点功能深拆',
    title: '跨频道作战室：AI DC / 智能体网络多产业沙盘',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f07_web.mp4",
      "mobileSrc": "assets/videos/demo_f07_mobile.mp4",
      "liveUrl": "http://localhost:5179/warroom",
      "liveLabel": "亲自体验跨频道作战沙盘 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "单层优化触及天花板"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "聚焦 AI DC 沙盘",
          "sub": "标红 3 处跨层冲突"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "一键收敛冲突",
          "sub": "对齐光/热/良率边界"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "五层联合会签",
          "sub": "3 周压缩为 3 天立项"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '专家照常在本频道发帖 · 系统按大课题自动汇聚至作战沙盘',
        pill: '零额外负担',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '发帖习惯不变', text: '能源/光/计算/AI 研发专家仍在熟悉频道发帖讨论' },
          { tone: 'is-ok', label: '沙盘自动投影', text: '按 AI DC、智能体网络、AI Phone/PC、智驾自动建作战视图' }
        ]
      },
      {
        num: 'STEP 02',
        title: '五层参数冲突实时高亮 · 沙盘同屏推演全局最优解',
        pill: 'AI DC 作战沙盘',
        pillTone: 'is-blue',
        focus: true,
        type: 'rows',
        rows: [
          { av: '⚠', bg: '#f59e0b', title: '冲突检测：L4 峰值算力需求超出 L1 现有风冷机柜上限', sub: '沙盘自动拉齐 3 份液冷替代方案与成本/PUE 影响测算', badge: '待联合决策', badgeClass: 'is-med' },
          { av: '✓', bg: '#10b981', title: '方案收敛：采用 200kW 全液冷 + 稀疏度前馈联合调度', sub: '已获能源、计算、AI 研发 3 方首席架构师在线会签', badge: '已达成一致', badgeClass: 'is-med' }
        ]
      },
      {
        num: 'STEP 03',
        title: '沉淀战略课题全景资产 · 一键输出立项评审包',
        pill: '4 大战略沙盘 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《AI DC 跨层作战室 · 当前沉淀 38 篇实测 / 5 份联合提案》',
        barSub: '可一键复制沙盘模板至智能体网络、鸿蒙座舱与乾崑智驾课题',
        cta: '进入作战沙盘 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '公司级大课题横跨五六个产业，资料散落在不同频道和群里难以对齐',
      desc: '每次跨部门拉通都要重新建群、重拉 PPT、重问一遍最新进度，沟通损耗极大。'
    },
    capability: {
      label: '核心功能机制',
      title: '大课题自动聚合沙盘 → 跨层参数冲突预警 → 在线联合会签',
      desc: '不改变专家原有发帖习惯，由小稼在后台按战略课题编织跨层作战视图，实时暴露约束冲突并推动收敛。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '4 大', lbl: '战略课题作战沙盘' },
        { val: '-60%', lbl: '跨部门拉通耗时' }
      ],
      desc: '让社区从“按部门分栏”进化为“按公司级战略大课题联合作战”。'
    }
  },

  p10_collision_rank: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 03 单点功能深拆',
    title: '破茧推荐 × 跨界碰撞榜：以跨部门争鸣重定义热度',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f09_web.mp4",
      "mobileSrc": "assets/videos/demo_f09_mobile.mp4",
      "liveUrl": "http://localhost:5179/community/channels/trending",
      "liveLabel": "亲自体验跨界碰撞榜 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "纯兴趣推荐造信息茧房"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "切换跨界碰撞榜",
          "sub": "按争鸣烈度重排议题"
        },
        {
          "time": 10.0,
          "tag": "03",
          "title": "多产业烈度排行",
          "sub": "4 产业交锋烈度 98.4"
        },
        {
          "time": 15.0,
          "tag": "04",
          "title": "70/30 破茧常态",
          "sub": "持续注入异构灵感"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '推荐算法升级 · 刻意注入 30% 高相关跨部门异构启发',
        pill: '打破信息茧房',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '70% 深度专业深耕', text: '精准推送本领域前沿实测、复盘与核心大咖观点' },
          { tone: 'is-conflict', label: '30% 跨界破茧启发', text: '定向注入相邻技术栈的关键突破，激发“他山之石”灵感' }
        ]
      },
      {
        num: 'STEP 02',
        title: '热榜新增「跨界碰撞榜」· 按跨产业争鸣烈度排序',
        pill: '全新热度标尺',
        pillTone: 'is-warn',
        focus: true,
        type: 'rows',
        rows: [
          { av: '#1', bg: '#ef4444', title: '200kW 液冷 vs 浸没式：AI DC 下一代散热路线激辩', sub: '吸引能源、制造、半导体、计算、AI 研发 5 产业 142 位专家争鸣', badge: '跨界度 98', badgeClass: 'is-high' },
          { av: '#2', bg: '#f59e0b', title: '5G-A 智能体网络：空口时延与云核调度的边界重划', sub: '无线、云核、ADN、数通 4 产业同屏交锋，沉淀 2 项专利线索', badge: '跨界度 92', badgeClass: 'is-med' }
        ]
      },
      {
        num: 'STEP 03',
        title: '正向激励跨界发声 · 让高质量技术争鸣获得最高曝光',
        pill: '生态风向标 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '86%',
        leftMeta: '专家跨领域阅读深度与异构评论参与度季度跃升',
        rightMeta: '跨部门高价值评论 +74% ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '传统推荐越推越窄、热榜只看点赞数，难以激发跨部门思想火花',
      desc: '浅层标题党容易霸榜，真正涉及多产业深度碰撞的硬核讨论反而被埋没在垂直角落。'
    },
    capability: {
      label: '核心功能机制',
      title: '70/30 破茧推荐配比 + 跨产业参与度加权碰撞榜',
      desc: '把“吸引多少个不同产业的专家参与实质争鸣”设为热榜核心权重，并用 30% 推荐槽位主动破壁。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '30%', lbl: '可控破茧异构注入' },
        { val: '+74%', lbl: '跨部门深度评论' }
      ],
      desc: '重塑社区激励导向：谁能引发跨产业硬核共创，谁就是稼先社区的头号焦点。'
    }
  },

  p10_live_slice: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 04 单点功能深拆',
    title: '直播与视频进化：思想同传 × 帧级多模态论据切片',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f10_web.mp4",
      "mobileSrc": "assets/videos/demo_f10_mobile.mp4",
      "liveUrl": "http://localhost:5179/community/contents/346?entry=live",
      "liveLabel": "亲自体验思想同传切片 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "2 小时回放难找重点"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "秒跳 DWDM 眼图",
          "sub": "11:38 帧级论据卡"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "秒跳制造良率帧",
          "sub": "19:05 0.35mm 剖面"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "一键拖入提案",
          "sub": "视频帧沉淀为证据"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '23 产业硬核直播实时同传 · 90 分钟长分享 3 分钟出图谱',
        pill: '直播思想同传',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '实时提炼核心观点', text: '自动识别主讲人架构图、性能数据与问答金句，生成时间戳导航' },
          { tone: 'is-ok', label: '3 分钟结构化复盘', text: '直播刚结束即自动沉淀为带图谱的精华帖，彻底告别吃灰回放' }
        ]
      },
      {
        num: 'STEP 02',
        title: '帧级多模态切片 · 将 PPT 曲线与拆解画面变成可检索论据卡',
        pill: '帧级索引',
        pillTone: 'is-blue',
        focus: true,
        type: 'cards',
        cards: [
          { av: '帧', bg: '#007aff', title: '12:40 · 昇腾超节点架构图', sub: '已 OCR 提取拓扑参数，支持语义搜索直达该帧', status: '✓ 可拖入提案' },
          { av: '数', bg: '#10b981', title: '38:15 · DWDM 实测功耗曲线', sub: '自动识别横纵坐标数据，支持与文本帖子同屏对比', status: '✓ 已结构化' }
        ]
      },
      {
        num: 'STEP 03',
        title: '论据卡一键拖入文章或评审提案 · 让视频资产真正活起来',
        pill: '复用率 5× ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《已生成 14 张可引用帧级论据卡 · 自动绑定主讲人署名》',
        barSub: '后续专家检索相关问题时，小稼直接定位到具体视频秒级片段',
        cta: '一键引用论据卡 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '90 分钟高含金量技术直播和拆解视频，沉淀后几乎没人再从头拉进度条',
      desc: '最核心的架构图和实测曲线藏在视频画面里，传统文本搜索搜不到，导致宝贵经验大量沉睡。'
    },
    capability: {
      label: '核心功能机制',
      title: '多模态视觉解析 → 3 分钟观点图谱 → 可拖拽帧级论据卡',
      desc: '自动解析直播与视频中的 PPT、波形图与架构图，切分为秒级可检索、可直接拖入新方案的论据卡。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '3 分钟', lbl: '长直播自动成图谱' },
        { val: '5×', lbl: '视频知识复用率' }
      ],
      desc: '把沉睡的视频回放变成高密度、可检索、可引用的多模态工程知识库。'
    }
  },

  /* PILOT B · P11 Card 05 ONLY: AI Roundtable Debate Deep Dive (Dual-Platform Video Story + Live Portal) */
  p10_roundtable_pilot: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 05 单点功能深拆',
    title: '评论区重塑：AI 主持跨界圆桌辩论',
    layout: 'case_deep_dive',
    stage: 'pilot_roundtable_flow',
    videoStory: {
      webSrc: 'assets/videos/demo_f11_roundtable_web.mp4',
      mobileSrc: 'assets/videos/demo_f11_roundtable_mobile.mp4',
      liveUrl: 'http://localhost:5179/community/contents/346',
      liveLabel: '亲自体验真实功能 ↗',
      acts: [
        { time: 0,    tag: '01', title: '场景与痛点', sub: '82 楼盖楼难收敛' },
        { time: 6.5,  tag: '02', title: 'AI 聚类争鸣', sub: '1 秒厘清共识分歧' },
        { time: 14.5, tag: '03', title: '定向摇人补位', sub: '制造/专利大咖入场' },
        { time: 22.5, tag: '04', title: '萃取联合提案', sub: '人工确认提交立项' }
      ]
    },
    scenario: {
      label: '真实业务场景',
      title: '硬核技术帖百层盖楼难收敛，关键视角常缺位',
      desc: '例如 AI DC 液冷或 5G-A 讨论往往只在算法与算力间拉锯，缺少制造、供应链与专利专家介入，导致“纸面最优、落地受阻”。'
    },
    capability: {
      label: '核心功能机制',
      title: '自动聚类争鸣 → 摇人补位 → 一键萃取提案',
      desc: 'AI 主持人实时归纳正反主张与物理约束，识别盲区后定向邀约兄弟产业大咖入场，辩论结束 1 分钟自动产出带实测出处的联合提案。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '3周→3天', lbl: '跨界收敛周期' },
        { val: '5 产业', lbl: '同屏实测共振' }
      ],
      desc: '将零散评论转化为可立项的系统级预研提案，同步沉淀高价值专利线索与复合型人才画像。'
    }
  },

  p10_dualwrite: {
    bg: 'assets/bg/bg_10.webp?v=vivid2',
    kicker: 'P11 · 06 单点功能深拆',
    title: '创作编辑器进化：人机双写 · 跨层论据共创',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f03_web.mp4",
      "mobileSrc": "assets/videos/demo_f03_mobile.mp4",
      "liveUrl": "http://localhost:5179/community/publish",
      "liveLabel": "亲自体验人机双写编辑器 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "写复盘缺跨层佐证"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "载入一线实验日志",
          "sub": "200kW 液冷实测入稿"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "跨频道交叉校验",
          "sub": "自动识别良率风险"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "插入带出处引用卡",
          "sub": "一键落入正文溯源"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '丢入原始素材 · 实验日志、白板草图或零散笔记一键成纲',
        pill: '零冷启动',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '专家只需输入干货', text: '贴入 5 行压测数据 + 1 张白板架构草图 + 核心判断' },
          { tone: 'is-ok', label: '小稼瞬间起草骨架', text: '按华为技术复盘范式自动生成背景、方案、边界与结论结构' }
        ]
      },
      {
        num: 'STEP 02',
        title: '跨频道实测交叉校验 · 自动补全他产业论据与溯源引用',
        pill: '人机双写',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '🔗 自动匹配 3 篇兄弟频道实测数据完成交叉印证',
        leftSub: '发现一处功耗假设与能源实测偏差 8%，实时提示专家修正并附出处',
        lines: [
          { k: '单篇深度复盘耗时', v: '4 小时 → 45 分钟' },
          { k: '跨层引用准确率', v: '100% 可溯源 ✓' }
        ],
        cta: '一键润色并提交审批 ✓'
      },
      {
        num: 'STEP 03',
        title: '专家审核一键发布 · 高质量硬核干货供给成倍增长',
        pill: '创作提效 80% ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《5G-A × AI 云核协同低时延实战复盘（含 3 处跨层引用）》',
        barSub: '经作者本人确认后发布，同步通知被引用的 3 位跨频道专家互动',
        cta: '确认发布帖子 →'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '一线大咖肚子有货但没空写长文，优质实战复盘产出门槛高',
      desc: '整理图表、校对跨部门数据、润色排版往往耗时半天，导致大量宝贵一线攻关经验烂在个人电脑里。'
    },
    capability: {
      label: '核心功能机制',
      title: '零散素材成纲 → 跨层数据校验补位 → 人机双写确认发布',
      desc: '专家专注输出核心工程判断，小稼包揽结构化起草、跨频道数据校验、图表规范与溯源引用。'
    },
    value: {
      label: '量化业务价值',
      metrics: [
        { val: '80%', lbl: '深度创作提效' },
        { val: '3×', lbl: '专家原创供给增长' }
      ],
      desc: '大幅降低大咖分享门槛，源源不断为 23 个产业频道注入高含金量原创干货。'
    }
  },

  /* ===================================================================
     P13 · PROVEN 3-DEVICE FOUNDATION (3 CARDS: WEB / iOS / ANDROID)
     =================================================================== */
  p13_web_proven: {
    bg: 'assets/bg/bg_13.webp?v=vivid2',
    kicker: 'P14 · Web 端实机验收深拆',
    title: 'Web 社区（Vue 3）：28 频道 × 64 微栖地 × 双后端实机跑通',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f01_web.mp4",
      "mobileSrc": "assets/videos/demo_f01_mobile.mp4",
      "liveUrl": "http://localhost:5179/community?openXiaojia=1",
      "liveLabel": "亲自体验小稼工作台 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "静默伴读不打扰"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "一键唤起小稼",
          "sub": "⌘J 秒开 4-Tab"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "切换核心技能",
          "sub": "5 大 Skills 开箱即用"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "透明大脑闭环",
          "sub": "人工审批全程留痕"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '完整真实业务底座 · 28 频道 + 92 实名专家/官方号 + 双后端',
        pill: 'Vue 3 + OpenGauss',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: '贯通频道总数', val: '28 个', delta: '5 综合 + 23 领域', hi: true },
          { lbl: '实名专家/官号', val: '92 个', delta: '定制矢量头像' },
          { lbl: '实景图文/直播', val: '138+ 套', delta: '0 破图全校验' }
        ]
      },
      {
        num: 'STEP 02',
        title: '小稼 64 专属 3D 微栖地 + 双模式零遮挡液态玻璃导读',
        pill: '实机验收 0 报错',
        pillTone: 'is-blue',
        focus: true,
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '侧边静默 → 点击漫游', text: '默认停靠右侧零打扰；点击跳跃导读，支持跟随萌宠/底部停靠一键切' },
          { tone: 'is-ok', label: '个人中心外观定制', text: '液态玻璃通透度滑块收归「我的」页，主页顶栏极简纯净' }
        ]
      },
      {
        num: 'STEP 03',
        title: '打通社区与敏捷运营双后台 · 随时支撑管理层实机演示',
        pill: '已跑通 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '100%',
        leftMeta: 'Chrome 自动化验收：0 Console Error / 0 破图 / 0px² 遮挡',
        rightMeta: '双端体验 100% 对齐 ✓'
      }
    ],
    scenario: {
      label: '真实工程现状',
      title: '规划不是停留在 PPT 里的蓝图，Web 端核心底座已真实跑通可交互',
      desc: '已在本地 Docker + OpenGauss + Redis + Spring Boot 双后端与 Vue 3 前端完整落地，真数据实时驱动。'
    },
    capability: {
      label: '已落地核心能力',
      title: '28 频道信息架构 × 64 微栖地小稼 × 敏捷运营看板',
      desc: '支持 4-Tab 智能工作台、多模型直连与离线兜底、KOL 预警仿真以及双模式液态玻璃导读。'
    },
    value: {
      label: '工程基石价值',
      metrics: [
        { val: '0 报错', lbl: 'Chrome 实机验收' },
        { val: '64 栖地', lbl: '8 形象 × 8 专属场景' }
      ],
      desc: '以扎实可运行的工程底座，为 2026 首年试点开放提供“开箱即用”的第一跳板。'
    }
  },

  p13_ios_proven: {
    bg: 'assets/bg/bg_13.webp?v=vivid2',
    kicker: 'P14 · Flutter iOS 端实机深拆',
    title: 'Flutter iOS 端：120Hz 水滴导航 × 静默 3D 微栖地',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f01_web.mp4",
      "mobileSrc": "assets/videos/demo_f01_mobile.mp4",
      "liveUrl": "http://localhost:5179/community?openXiaojia=1",
      "liveLabel": "亲自体验小稼工作台 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "静默伴读不打扰"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "一键唤起小稼",
          "sub": "⌘J 秒开 4-Tab"
        },
        {
          "time": 9.5,
          "tag": "03",
          "title": "切换核心技能",
          "sub": "5 大 Skills 开箱即用"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "透明大脑闭环",
          "sub": "人工审批全程留痕"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '三端架构 1:1 同源对齐 · 28 频道与 92 实名体系完整同步',
        pill: 'Flutter 跨端同源',
        pillTone: 'is-blue',
        type: 'cards',
        cards: [
          { av: '💧', bg: '#007aff', title: '120Hz 临界阻尼水滴导航', sub: '单手丝滑切换 5 综合 + 23 硬核产业频道，触感媲美原生', status: '✓ 满帧流畅' },
          { av: '🎭', bg: '#6366f1', title: '矢量行业徽章 + 专家头像', sub: 'CustomPainter 零失真渲染，23 产业视觉标识与 Web 完全一致', status: '✓ 1:1 同步' }
        ]
      },
      {
        num: 'STEP 02',
        title: '小稼侧边静默待命 · 呼吸微标零打扰 + 双模式导读可配',
        pill: 'iOS 实机验证',
        pillTone: 'is-blue',
        focus: true,
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '静默微栖地', text: '小稼安静停靠屏幕右侧，轻点即刻漫游并弹出液态玻璃导读' },
          { tone: 'is-ok', label: '清晰度收归「我的」', text: '首页顶栏极简克制，玻璃通透度与导读位置统一在个人页调节' }
        ]
      },
      {
        num: 'STEP 03',
        title: '工程质量零警告通过 · 随时可打包分发一线专家试用',
        pill: '6/6 测试全过 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《flutter analyze: No issues found · flutter test: 6/6 PASS》',
        barSub: '完整覆盖信息流、热榜、23 产业直播卡与小稼大脑设置闭环',
        cta: '查看移动端验收 ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '专家通勤、出差与会议间隙是最高频的移动浏览窗口，交互必须极致顺手',
      desc: '传统企业 App 往往界面厚重、和 Web 割裂，导致专家离开工位就不再打开社区。'
    },
    capability: {
      label: '已落地核心能力',
      title: '120Hz 水滴频道切换 × 侧边静默小稼 × 直播专题实拍卡',
      desc: '用 Flutter 一套高质量代码实现 iOS 原生级液态玻璃动效，并与 Web 端内容、账号、小稼体验保持 100% 同步。'
    },
    value: {
      label: '工程基石价值',
      metrics: [
        { val: '120Hz', lbl: '临界阻尼丝滑交互' },
        { val: '100%', lbl: '与 Web 能力同步' }
      ],
      desc: '让 20 万专家在掌上随时随地完成跨产业伴读、早报速览与灵感记录。'
    }
  },

  p13_android_proven: {
    bg: 'assets/bg/bg_13.webp?v=vivid2',
    kicker: 'P14 · Flutter Android 端实机深拆',
    title: 'Flutter Android / 折叠屏：安全区液态玻璃导读 × 多端适配',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '全形态自适应布局 · 全面兼容直板机、双折与三折叠大屏',
        pill: '390dp → 960dp+',
        pillTone: 'is-blue',
        type: 'kpi_trio',
        tiles: [
          { lbl: '单屏直板适配', val: '390 dp', delta: '单手拇指区', hi: true },
          { lbl: '双屏展开视图', val: '双栏', delta: '左列表右详情' },
          { lbl: '三折叠大屏', val: '960 dp+', delta: '同屏工作台' }
        ]
      },
      {
        num: 'STEP 02',
        title: '底部安全区液态玻璃导读胶囊 · 零遮挡正文与系统手势条',
        pill: '方案 C 零遮挡',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '🫧 导读胶囊自动避让底部手势栏与小稼头像，点「下一条 →」秒扫重点',
        leftSub: '支持在大脑设置中自由切换「跟随萌宠」与「底部居中停靠」两种导读形态',
        lines: [
          { k: '正文遮挡率', v: '0%' },
          { k: '单条摘要速览', v: '30 秒看懂 ✓' }
        ],
        cta: '下一条跨界重点 →'
      },
      {
        num: 'STEP 03',
        title: '多模型自由切换 + 离线兜底 · 弱网出差场景依然稳健可用',
        pill: '全场景高可用 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《支持离线内置引擎兜底 + 4 大主流大模型无缝切换》',
        barSub: '高铁、航班或内网隔离环境下，小稼基础导读与笔记整理仍流畅运行',
        cta: '验收全部通过 ✓'
      }
    ],
    scenario: {
      label: '真实业务场景',
      title: '华为内部大量使用折叠屏与安卓旗舰，屏幕尺寸差异大、手势区易冲突',
      desc: '若悬浮导读条未做安全区避让和折叠态适配，在手机上极易挡住文章正文或误触返回手势。'
    },
    capability: {
      label: '已落地核心能力',
      title: '安全区零遮挡胶囊 × 折叠屏响应式分栏 × 弱网离线兜底',
      desc: '针对直板到三折叠全形态深度打磨布局，确保掌上大屏能像平板一样同屏运行小稼工作台。'
    },
    value: {
      label: '工程基石价值',
      metrics: [
        { val: '0 遮挡', lbl: '底部安全区精准避让' },
        { val: '全形态', lbl: '直板到三折叠适配' }
      ],
      desc: '充分释放华为折叠屏大屏生产力，把移动社区升级为随身跨界共创工作台。'
    }
  },

  /* ===================================================================
     P14 · CLOSING 3 ASKS (3 CARDS: 90D PILOT / SECURITY / COMPUTE)
     =================================================================== */
  p14_pilot_90d: {
    bg: 'assets/bg/bg_14.webp?v=vivid2',
    kicker: 'P15 · 01 落地支撑深拆',
    title: '90 天跨产业试点闭环：以 AI DC 为首例验证破壁范式',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: 'Day 1–30 · 组建 50–100 人跨五层种子专家团 & 语料入湖',
        pill: '第一阶段 · 筑基',
        pillTone: 'is-blue',
        type: 'cards',
        cards: [
          { av: '团', bg: '#007aff', title: '5 产业种子专家建组', sub: '能源、计算/半导体、光/数通、AI 研发、终端首席架构师领衔', status: '✓ 50–100 人' },
          { av: '湖', bg: '#10b981', title: 'AI DC 实测语料入湖', sub: '首批挂载 200+ 篇硬核实战帖与实测参数表', status: '✓ 权限白名单' }
        ]
      },
      {
        num: 'STEP 02',
        title: 'Day 31–60 · 跑通 4 场 AI 主持跨界圆桌 + 作战沙盘实战',
        pill: '第二阶段 · 碰撞',
        pillTone: 'is-warn',
        focus: true,
        type: 'split_sim',
        leftTitle: '🔥 聚焦「每瓦特算力效率」举办 4 场五层跨界圆桌辩论',
        leftSub: '实战验证 AI 主持人聚类共识、定向摇人补位与 1 分钟萃取提案',
        lines: [
          { k: '跨界辩论场次', v: '4 场硬核圆桌' },
          { k: '专家满意度目标', v: '> 85% ✓' }
        ],
        cta: '启动首场 AI DC 圆桌 ✓'
      },
      {
        num: 'STEP 03',
        title: 'Day 61–90 · 验收 3–5 份可立项联合提案 → 复制至智驾/网络',
        pill: '第三阶段 · 闭环推广 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '100%',
        leftMeta: '90 天可量化交付：3–5 份跨层联合提案 + 标准化复制模板',
        rightMeta: 'Q3 推广至智能体网络 & 智驾 ✓'
      }
    ],
    scenario: {
      label: '落地推进策略',
      title: '大规划必须小切口快跑验证，90 天拿出管理层看得见的硬核战果',
      desc: '不搞全面铺开的漫长建设，首期锁定公司最紧迫的 AI DC 五层协同课题，用真实提案结果说话。'
    },
    capability: {
      label: '试点闭环机制',
      title: '30 天建组入湖 → 60 天圆桌碰撞 → 90 天提案验收复制',
      desc: '每一阶段均有清晰里程碑和可量化验收标准，跑通样板后快速复制到智能体网络、AI Phone/PC 与智驾。'
    },
    value: {
      label: '试点预期价值',
      metrics: [
        { val: '90 天', lbl: '闭环验证周期' },
        { val: '3–5 份', lbl: '可立项联合提案' }
      ],
      desc: '以最小试错成本跑通“Agentic 思想平台”样板间，为五年规划赢得全面共识。'
    }
  },

  p14_security: {
    bg: 'assets/bg/bg_14.webp?v=vivid2',
    kicker: 'P15 · 02 安全治理深拆',
    title: '语料与画像合规治理：分级分类 × 权限白名单 × 人工审批',
    layout: 'case_deep_dive',
    videoStory: {
      "webSrc": "assets/videos/demo_f12_web.mp4",
      "mobileSrc": "assets/videos/demo_f12_mobile.mp4",
      "liveUrl": "http://localhost:5179/admin/security-center",
      "liveLabel": "亲自体验安全审批中心 ↗",
      "acts": [
        {
          "time": 0,
          "tag": "01",
          "title": "场景与痛点",
          "sub": "敏感研发语料严防越权"
        },
        {
          "time": 4.5,
          "tag": "02",
          "title": "密级隔离白名单",
          "sub": "L4 绝密严格禁止读取"
        },
        {
          "time": 9.0,
          "tag": "03",
          "title": "写操作人工审批",
          "sub": "二次确认才外发执行"
        },
        {
          "time": 14.5,
          "tag": "04",
          "title": "全链路审计留痕",
          "sub": "100% 可回溯可审计"
        }
      ]
    },
    steps: [
      {
        num: 'STEP 01',
        title: '数据分级分类管控 · 严格遵循最小权限与组织边界白名单',
        pill: '零越权检索',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-blue', label: '检索级权限隔离', text: '小稼严格继承当前专家的阅读权限，无权帖子绝不参与生成与引用' },
          { tone: 'is-ok', label: '脱敏与密级水印', text: '核心参数自动识别密级，跨部门引用严格遵循合规脱敏规则' }
        ]
      },
      {
        num: 'STEP 02',
        title: '高风险写操作强制进人工审批队列 · 拒绝 AI 擅自外发',
        pill: 'Human-in-the-Loop',
        pillTone: 'is-warn',
        focus: true,
        type: 'rows',
        rows: [
          { av: '🛡', bg: '#f59e0b', title: '公开发帖 / 跨部门专家邀约 / 运营任务下发', sub: '小稼仅起草预览，必须经本人二次点击确认才真正执行', badge: '强制审批', badgeClass: 'is-med' },
          { av: '📋', bg: '#007aff', title: '全链路检索与推理审计日志', sub: '每一次召回出处、模型推理路径与审批人完整留痕可查', badge: '100% 可审计', badgeClass: 'is-med' }
        ]
      },
      {
        num: 'STEP 03',
        title: '安全可信底座护航 · 让专家放心分享、让管理层安心推广',
        pill: '合规红线 100% 守牢 ✓',
        pillTone: 'is-good',
        type: 'action_bar',
        barTitle: '《稼先 Agentic 平台安全红线：权限不越界 · 写操作必审批》',
        barSub: '贯穿 L1 到 L5 数字分身全生命周期的不可逾越安全底座',
        cta: '审计合规通过 ✓'
      }
    ],
    scenario: {
      label: '核心治理痛点',
      title: '企业内部研发语料高度敏感，一旦越权泄露或 AI 乱发消息将直接叫停',
      desc: '跨产业知识打通必须建立在严密的分级分类与权限隔离之上，安全是智能化演进的绝对前提。'
    },
    capability: {
      label: '安全护栏机制',
      title: '检索零越权 → 写操作强审批 → 全链路可审计回溯',
      desc: '在底层架构中原生内置权限过滤器与人工审批队列，确保每一条跨部门知识流动都合规、可控、可溯源。'
    },
    value: {
      label: '治理保障价值',
      metrics: [
        { val: '0 越权', lbl: '严格继承权限边界' },
        { val: '100%', lbl: '写操作人工审批' }
      ],
      desc: '在“安全合规”与“跨界破壁”之间找到最优平衡点，护航平台长远稳健发展。'
    }
  },

  p14_compute: {
    bg: 'assets/bg/bg_14.webp?v=vivid2',
    kicker: 'P15 · 03 算力保障深拆',
    title: '昇腾分级算力与多模型护航：高性价比支撑 L2 → L5 演进',
    layout: 'case_deep_dive',
    steps: [
      {
        num: 'STEP 01',
        title: '场景分级路由 · 轻量高速模型扛高频，长思考推理攻硬核',
        pill: '分级算力策略',
        pillTone: 'is-blue',
        type: 'dual',
        boxes: [
          { tone: 'is-ok', label: '高频轻量层（< 1.2s）', text: '液态玻璃导读、30 秒摘要、帖子润色由轻量高速模型毫秒响应' },
          { tone: 'is-blue', label: '深度推理层（昇腾集群）', text: 'AI DC 五层对比、圆桌主持与 DIKW 图谱推理调用长思考大模型' }
        ]
      },
      {
        num: 'STEP 02',
        title: '弹性错峰调度 · 利用夜间闲时算力跑通异步巡检与图谱构建',
        pill: '算力降本增效',
        pillTone: 'is-blue',
        focus: true,
        type: 'split_sim',
        leftTitle: '🌙 夜间 00:00–06:00 闲时算力承接 28 频道全量图谱更新与早报生成',
        leftSub: '白天算力优先保障专家实时交互与多帖对比，实现峰谷互补',
        lines: [
          { k: '综合推理成本降幅', v: '-52%' },
          { k: '高峰交互 P95 时延', v: '< 1.2 秒 ✓' }
        ],
        cta: '查看分级配额方案 ✓'
      },
      {
        num: 'STEP 03',
        title: '依托昇腾自主算力底座 · 平滑支撑 20 万专家迈向 L5 分身',
        pill: '算力弹性可扩展 ✓',
        pillTone: 'is-good',
        type: 'progress',
        pct: '92%',
        leftMeta: '昇腾集群推理适配与多模型统一网关就绪度',
        rightMeta: '支持按年阶梯扩容至 L5 ✓'
      }
    ],
    scenario: {
      label: '工程资源诉求',
      title: '20 万专家全员配助理，若所有请求都跑超大模型，算力成本不可持续',
      desc: '必须通过“快慢双模型分级 + 夜间错峰异步调度”，在极致体验与可控算力投入间取得最优解。'
    },
    capability: {
      label: '算力架构机制',
      title: '多模型智能路由 → 夜间闲时异步算力 → 昇腾弹性扩容',
      desc: '日常导读用轻量高速模型做到秒开，重度跨层推理与图谱构建在昇腾集群上按需调度、错峰执行。'
    },
    value: {
      label: '资源保障价值',
      metrics: [
        { val: '< 1.2s', lbl: '高频导读响应时延' },
        { val: '-52%', lbl: '分级错峰成本优化' }
      ],
      desc: '以可控的算力投入，稳健托举稼先助理从 L2 自动化一路迈向 L5 数字分身。'
    }
  }
};
