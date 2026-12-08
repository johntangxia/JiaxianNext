/* =====================================================================
   JIAXIAN 5-YEAR PLAN · ONE-LINK-ONE-PAGE KEYNOTE DETAIL STAGE
   Zero tabs, ultra-compact header (~76px), bright frosted Liquid Glass cards
   matching the main 14-slide PPT visual system.
   ===================================================================== */
(function () {
  const esc = (s) =>
    String(s ?? '')
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;');

  /* =====================================================================
     APPLE KEYNOTE REDRAWN LIVING-UI VIGNETTES (ZOOMED, RETINA-SHARP, ANIMATED)
     ===================================================================== */
  const VIGNETTES = {
    muse_canvas: () => `
      <div class="kv-canvas">
        <div class="kv-nodes-left">
          <div class="kv-mini-chip kv-pulse-1"><span>📐</span>架构草图</div>
          <div class="kv-mini-chip kv-pulse-2"><span>📈</span>能耗实测曲线</div>
          <div class="kv-mini-chip kv-pulse-3"><span>💻</span>调度代码切片</div>
        </div>
        <svg class="kv-wires" viewBox="0 0 120 130" fill="none">
          <path class="kv-wire" d="M0 24 C55 24, 55 65, 120 42" />
          <path class="kv-wire kv-wire-d2" d="M0 65 C55 65, 65 65, 120 42" />
          <path class="kv-wire kv-wire-d3" d="M0 106 C55 106, 55 65, 120 92" />
          <circle class="kv-spark-dot" r="4" cx="60" cy="65" />
        </svg>
        <div class="kv-nodes-right">
          <div class="kv-branch is-primary">
            <span class="kv-b-tag">AI 生成分支 A</span>
            <strong>液冷 + 稀疏调度</strong>
            <em>Tokens/W +28%</em>
          </div>
          <div class="kv-branch">
            <span class="kv-b-tag">AI 生成分支 B</span>
            <strong>光互连低时延拓扑</strong>
            <em>P99 尾延迟 -34%</em>
          </div>
        </div>
      </div>
    `,

    muse_debate: () => `
      <div class="kv-debate">
        <div class="kv-user-msg">
          <span class="kv-u-badge">我的提案</span>
          单机柜功率翻倍至 200kW，沿用现有风液混合散热架构
        </div>
        <div class="kv-ai-challenge">
          <div class="kv-ch-head">
            <span class="kv-ch-dot"></span>
            <strong>Muse 反方盲区挑战</strong>
            <span class="kv-ch-pill">3 处物理风险</span>
          </div>
          <div class="kv-ch-list">
            <div class="kv-ch-item kv-step-1"><span>⚡</span>200kW 风冷余热占比超标，PUE 将反弹至 1.32+</div>
            <div class="kv-ch-item kv-step-2"><span>🌡️</span>推理 3× 波峰时冷板微流道易出现局部热冲击</div>
            <div class="kv-ch-item kv-step-3"><span>🔁</span>建议对比：全液冷 + 模型波峰信号前馈反控</div>
          </div>
        </div>
      </div>
    `,

    muse_memory: () => `
      <div class="kv-memory">
        <div class="kv-mem-track">
          <div class="kv-mem-pill kv-m1"><i>上周</i>200kW 液冷红线</div>
          <div class="kv-mem-pill kv-m2"><i>偏好</i>先给实测对比表</div>
          <div class="kv-mem-pill kv-m3"><i>课题</i>AI DC 五层协同</div>
        </div>
        <div class="kv-mem-dock">
          <div class="kv-mem-status"><span class="kv-live-dot"></span>已自动挂载 3 条长期上下文 · 无需重复交代背景</div>
          <div class="kv-mem-input">
            <span class="kv-typing">继续上次的液冷方案，叠加「光」频道最新 DWDM 功耗数据…</span>
            <span class="kv-cursor"></span>
          </div>
        </div>
      </div>
    `,

    muse_handoff: () => `
      <div class="kv-handoff">
        <div class="kv-ho-bar">
          <span class="kv-ho-btn">✨ 一键转团队评审卡</span>
          <span class="kv-ho-arrow">→</span>
          <span class="kv-ho-done">已同步至 3 位架构师 ✓</span>
        </div>
        <div class="kv-ho-card">
          <div class="kv-ho-top">
            <strong>AI DC 五层能效联合评审稿 v2</strong>
            <span class="kv-ho-stat">共识 2 · 分歧 1</span>
          </div>
          <div class="kv-ho-rows">
            <span>✓ 已附 4 篇跨频道实测原帖出处</span>
            <span>● 已标注待拍板：冷板接口标准</span>
          </div>
          <div class="kv-ho-avatars">
            <i style="background:#007aff">算</i>
            <i style="background:#0f766e">能</i>
            <i style="background:#6d28d9">光</i>
            <em>已邀 3 产业专家在线评议</em>
          </div>
        </div>
      </div>
    `,

    xj_workbench: () => `
      <div class="kv-xj-wb">
        <div class="kv-wb-tabs">
          <span class="kv-wb-slider"></span>
          <span>动态</span>
          <span class="is-on">对话</span>
          <span>技能</span>
          <span>大脑</span>
          <kbd>⌘J</kbd>
        </div>
        <div class="kv-wb-stream">
          <div class="kv-wb-line kv-step-1"><i class="is-ok">✓</i>已直读 28 频道最新实测与运营大盘</div>
          <div class="kv-wb-line kv-step-2"><i class="is-ai">⚡</i>对齐「计算」昇腾超节点 ×「能源」200kW 液冷</div>
          <div class="kv-wb-line kv-step-3"><i class="is-go">→</i>结论：模型稀疏反控可令整厂 Tokens/W 提升 28%</div>
        </div>
      </div>
    `,

    xj_companion: () => `
      <div class="kv-xj-comp">
        <div class="kv-mini-post">
          <div class="kv-mp-title">AI DC 跨五层联合复盘：昇腾超节点实测</div>
          <div class="kv-mp-bars"><i></i><i style="width:74%"></i></div>
        </div>
        <div class="kv-pet-stage">
          <div class="kv-guide-pill">
            <span class="kv-gp-txt">🍎 30 秒提炼：整厂能效 +28%</span>
            <span class="kv-gp-next">下一条 →</span>
          </div>
          <img class="kv-pet-img" src="assets/xiaojia_corgi.png" alt="小稼萌宠" />
        </div>
      </div>
    `,

    xj_skills: () => `
      <div class="kv-xj-skills">
        <div class="kv-sk-pills">
          <span class="kv-sk-p">晨间早报</span>
          <span class="kv-sk-p is-active">⚡ 多帖对比出评审表</span>
          <span class="kv-sk-p">KOL 预警派单</span>
        </div>
        <div class="kv-sk-progress"><i></i></div>
        <div class="kv-sk-table">
          <div class="kv-sk-row is-head"><span>维度</span><span>方案 A（液冷）</span><span>方案 B（风冷）</span></div>
          <div class="kv-sk-row"><span>单柜密度</span><strong class="is-good">200 kW</strong><span>45 kW</span></div>
          <div class="kv-sk-row"><span>实测 PUE</span><strong class="is-good">1.06 ✓</strong><span>1.34</span></div>
        </div>
      </div>
    `,

    xj_approval: () => `
      <div class="kv-xj-appr">
        <div class="kv-ap-card">
          <div class="kv-ap-head">
            <span class="kv-ap-warn">⏳ 待专家确认执行</span>
            <span class="kv-ap-id">#AP-2026</span>
          </div>
          <div class="kv-ap-body">拟向「能源」「光」2 位专家发送跨界圆桌邀请，并附实测数据对比摘要</div>
          <div class="kv-ap-actions">
            <span class="kv-ap-btn is-primary">确认执行 ✓</span>
            <span class="kv-ap-btn">修改草稿</span>
            <span class="kv-ap-audit">🛡️ 已审计留痕</span>
          </div>
        </div>
      </div>
    `,

    /* ---- DEEP-DIVE SINGLE-FOCUS MULTI-STEP STAGES (64% HERO CANVAS) ---- */
    pilot_kol_flow: () => `
      <div class="dd-flow">
        <div class="dd-step">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 01</span>
            <strong>实时监测 133 名 KOL · 自动捕捉沉默衰减信号</strong>
            <span class="dd-pill is-warn">高优预警 · 3 人</span>
          </div>
          <div class="dd-kol-rows">
            <div class="dd-kol-row">
              <i class="dd-av" style="background:#007aff">赵</i>
              <div class="dd-kol-info"><strong>赵景行 · 无线 5G-A 射频</strong><span>连续 32 天未发帖 · 无线频道自主分发 -4.8%</span></div>
              <span class="dd-risk is-high">流失高危</span>
            </div>
            <div class="dd-kol-row">
              <i class="dd-av" style="background:#0f766e">江</i>
              <div class="dd-kol-info"><strong>江疏影 · 光网络 DWDM/OXC</strong><span>近 30 天互动下降 41% · 历史被引用 86 次</span></div>
              <span class="dd-risk is-med">需主动召回</span>
            </div>
          </div>
        </div>

        <div class="dd-connector"><i></i></div>

        <div class="dd-step is-focus">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 02</span>
            <strong>小稼自动起草约稿任务 + 仿真沙箱前置演练收益</strong>
            <span class="dd-pill is-blue">先仿真 · 后派单</span>
          </div>
          <div class="dd-sim-split">
            <div class="dd-draft-box">
              <div class="dd-draft-title">📝 自动起草：《5G-A 智能体网络》跨界圆桌约稿</div>
              <div class="dd-draft-sub">已结合赵景行过往 6 篇厘米波实测自动定制邀请函</div>
            </div>
            <div class="dd-sim-box">
              <div class="dd-sim-line"><span>仿真预测 PV</span><strong class="is-good">+14.0%</strong></div>
              <div class="dd-sim-line"><span>预计召回活跃</span><strong class="is-good">284 人 ✓</strong></div>
              <span class="kv-ap-btn is-primary" style="align-self:flex-start;margin-top:4px;">审批并派发任务 ✓</span>
            </div>
          </div>
        </div>

        <div class="dd-connector"><i></i></div>

        <div class="dd-step">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 03</span>
            <strong>任务执行闭环追踪 · 自动回流复盘验收</strong>
            <span class="dd-pill is-good">已达标 · 109.2% ✓</span>
          </div>
          <div class="dd-bar-wrap">
            <div class="dd-bar-track"><i class="dd-bar-fill"></i></div>
            <div class="dd-bar-meta"><span>目标活跃召回：260 人</span><strong>实际达成：284 人（+24 人超额完成）</strong></div>
          </div>
        </div>
      </div>
    `,

    pilot_roundtable_flow: () => `
      <div class="dd-flow">
        <div class="dd-step">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 01</span>
            <strong>百层盖楼实时聚类：自动提炼共识与核心分歧</strong>
            <span class="dd-pill is-blue">已解析 82 条评论</span>
          </div>
          <div class="dd-debate-cols">
            <div class="dd-deb-box is-ok">
              <span>✓ 已达成共识（2 条）</span>
              <strong>推理稀疏度前馈可削平 3× 波峰；KV-Cache 需分级卸载</strong>
            </div>
            <div class="dd-deb-box is-conflict">
              <span>⚡ 核心分歧（1 条）</span>
              <strong>200kW 冷板微流道在量产装配下的气密良率边界未定</strong>
            </div>
          </div>
        </div>

        <div class="dd-connector"><i></i></div>

        <div class="dd-step is-focus">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 02</span>
            <strong>AI 主持人识别视角盲区 · 定向摇人补位发声</strong>
            <span class="dd-pill is-warn">检测到 2 个缺位产业</span>
          </div>
          <div class="dd-invite-row">
            <div class="dd-inv-card kv-pulse-1">
              <i class="dd-av" style="background:#b45309">段</i>
              <div><strong>段明哲 · 制造部</strong><span>已入场补位：微米级焊接良率 99.4%</span></div>
              <em>✓ 已回应</em>
            </div>
            <div class="dd-inv-card kv-pulse-2">
              <i class="dd-av" style="background:#6d28d9">齐</i>
              <div><strong>齐衡远 · 知识产权部</strong><span>已入场标出：3 项系统级专利空白点</span></div>
              <em>✓ 已回应</em>
            </div>
          </div>
        </div>

        <div class="dd-connector"><i></i></div>

        <div class="dd-step">
          <div class="dd-step-head">
            <span class="dd-step-num">STEP 03</span>
            <strong>辩论结束 1 分钟 · 一键萃取可立项联合预研提案</strong>
            <span class="dd-pill is-good">提案已生成 ✓</span>
          </div>
          <div class="dd-prop-bar">
            <div>
              <strong>《AI DC 五层能效与液冷良率联合预研提案 v1》</strong>
              <span>自动挂载 5 产业 7 篇实测原帖出处 · 保留全部 6 位贡献专家署名</span>
            </div>
            <span class="kv-ap-btn is-primary">提交预研评审 →</span>
          </div>
        </div>
      </div>
    `,

    /* ---- WorkBuddy (4) ---- */
    wb_dock: () => `
      <div class="kv-wb-dock">
        <div class="kv-wb-desktop">
          <div class="kv-mp-bars"><i></i><i style="width:68%"></i><i style="width:82%"></i></div>
          <div class="kv-wb-edge-pill"><span class="kv-live-dot"></span>WorkBuddy 侧边待命 · 点击轻唤</div>
        </div>
      </div>
    `,
    wb_tools: () => `
      <div class="kv-chain">
        <div class="kv-chain-node kv-pulse-1"><span>📄</span>查文档</div>
        <i class="kv-chain-arr">→</i>
        <div class="kv-chain-node is-hi kv-pulse-2"><span>📊</span>拉指标</div>
        <i class="kv-chain-arr">→</i>
        <div class="kv-chain-node kv-pulse-3"><span>✅</span>建任务</div>
        <i class="kv-chain-arr">→</i>
        <div class="kv-chain-node"><span>🔔</span>发通知</div>
      </div>
    `,
    wb_kb: () => `
      <div class="kv-xj-wb">
        <div class="kv-wb-stream">
          <div class="kv-wb-line kv-step-1"><i class="is-ok">📚</i>命中 3 份团队内部架构评审纪要</div>
          <div class="kv-wb-line kv-step-2"><i class="is-ai">🔗</i>引用出处：Wiki #408 · 2025 Q4 复盘</div>
          <div class="kv-wb-line kv-step-3"><i class="is-go">✓</i>权限校验通过 · 仅展示当前成员可见范围</div>
        </div>
      </div>
    `,
    wb_receipt: () => `
      <div class="kv-handoff">
        <div class="kv-ho-card">
          <div class="kv-ho-top"><strong>任务执行回执 · 已完成</strong><span class="kv-ho-stat">耗时 2.4s</span></div>
          <div class="kv-ho-rows"><span>✓ 日程与纪要已归档</span><span>★ 稼先超越：跨 23 产业专家碰撞</span></div>
        </div>
      </div>
    `,

    /* ---- Huawei Cross-Domain Real Cases (4) ---- */
    hw_aidc: () => `
      <div class="kv-stack5">
        <div class="kv-s5-row is-hi"><span>L4 AI研发</span><strong>推理稀疏度动态信号</strong><em>前馈反控</em></div>
        <div class="kv-s5-row"><span>L2 计算</span><strong>昇腾超节点 + 灵衢 2.0</strong><em>P99 -31%</em></div>
        <div class="kv-s5-row"><span>L1 能源</span><strong>200kW 全液冷电源</strong><em>PUE 1.06 · 能效 +28%</em></div>
      </div>
    `,
    hw_agentnet: () => `
      <div class="kv-chain">
        <div class="kv-chain-node is-hi kv-pulse-1"><span>📡</span>无线 5G-A</div>
        <i class="kv-chain-arr">↔</i>
        <div class="kv-chain-node kv-pulse-2"><span>⬡</span>AI 云核</div>
        <i class="kv-chain-arr">↔</i>
        <div class="kv-chain-node kv-pulse-3"><span>🔆</span>FTTR/DWDM</div>
        <i class="kv-chain-arr">↔</i>
        <div class="kv-chain-node is-hi"><span>🛣️</span>ADN L4</div>
      </div>
    `,
    hw_terminal: () => `
      <div class="kv-xj-skills">
        <div class="kv-sk-pills">
          <span class="kv-sk-p is-active">📱 AI Phone · Mate 80</span>
          <span class="kv-sk-p is-active">💻 AI PC · MateBook Fold</span>
          <span class="kv-sk-p">✨ 小艺端侧 4bit</span>
        </div>
        <div class="kv-sk-table">
          <div class="kv-sk-row is-head"><span>HarmonyOS 5/6 搭载终端</span><span>端侧首字时延</span><span>端云协同</span></div>
          <div class="kv-sk-row"><strong class="is-good">4,500 万+</strong><strong class="is-good">180 ms ✓</strong><span>无感切换</span></div>
        </div>
      </div>
    `,
    hw_car: () => `
      <div class="kv-stack5">
        <div class="kv-s5-row is-hi"><span>车BU · 乾崑智驾 ADS</span><strong>端到端世界模型仿真闭环</strong><em>长尾压缩 5×</em></div>
        <div class="kv-s5-row"><span>鸿蒙座舱 × 车载光</span><strong>AR-HUD 与多模态交互融合</strong><em>营收 450 亿</em></div>
        <div class="kv-s5-row"><span>跨产业底座</span><strong>昇腾万卡训练 + AI 数据湖</strong><em>同比 +72.1%</em></div>
      </div>
    `,

    /* ---- XiaoJia Roles (2) ---- */
    role_night: () => `
      <div class="kv-night">
        <div class="kv-night-head"><span class="kv-live-dot"></span>🌙 夜间跨时区异步守望中（02:15 UTC+8）</div>
        <div class="kv-night-cities">
          <span class="kv-city kv-pulse-1">🇩🇪 慕尼黑所 · 无线信道新论文</span>
          <span class="kv-city kv-pulse-2">🇨🇭 苏黎世所 · 热力学材料实测</span>
          <span class="kv-city kv-pulse-3">🇫🇷 巴黎算法所 · 稀疏推理突破</span>
        </div>
      </div>
    `,
    role_morning: () => `
      <div class="kv-xj-wb">
        <div class="kv-mem-dock">
          <div class="kv-mem-status"><span class="kv-live-dot"></span>☀️ 08:30 晨间跨产业异构简报 · 预计阅读 3 分钟</div>
          <div class="kv-wb-stream" style="margin-top:8px;">
            <div class="kv-wb-line kv-step-1"><i class="is-ai">1</i>「光」DWDM 800G 实测功耗再降 14%</div>
            <div class="kv-wb-line kv-step-2"><i class="is-go">2</i>「能源」200kW 液冷引发 4 产业 68 条热议</div>
          </div>
        </div>
      </div>
    `,

    /* ---- Operations Cockpit (4) ---- */
    ops_kpi: () => `
      <div class="kv-ops-kpi">
        <div class="kv-kpi-row">
          <div class="kv-kpi-box is-hi"><span>总浏览 PV</span><strong>486.2K</strong><em>+12.8%</em></div>
          <div class="kv-kpi-box"><span>自主分发</span><strong>64.8%</strong><em>+3.6pt</em></div>
          <div class="kv-kpi-box"><span>互动率</span><strong>18.4%</strong><em>+4.9%</em></div>
        </div>
        <svg class="kv-spark" viewBox="0 0 280 46" fill="none">
          <path class="kv-spark-line" d="M6 38 L48 34 L90 36 L132 26 L174 22 L216 14 L274 8" />
        </svg>
      </div>
    `,
    ops_kol: () => `
      <div class="kv-xj-appr">
        <div class="kv-ap-card">
          <div class="kv-ap-head">
            <span class="kv-ap-warn">⚠️ KOL 流失预警 · 133 名监控中</span>
            <span class="kv-ap-id">无线频道 -4.8%</span>
          </div>
          <div class="kv-ap-body">识别 3 名核心架构师近 30 天未发帖，已起草《5G-A 专题约稿与圆桌邀约》任务</div>
          <div class="kv-ap-actions">
            <span class="kv-ap-btn is-primary">一键派发召回 ✓</span>
            <span class="kv-ap-audit">上期达成 109.2%</span>
          </div>
        </div>
      </div>
    `,
    ops_flow: () => `
      <div class="kv-canvas">
        <div class="kv-nodes-left">
          <div class="kv-mini-chip">计算专家</div>
          <div class="kv-mini-chip">终端专家</div>
          <div class="kv-mini-chip">AI 研发</div>
        </div>
        <svg class="kv-wires" viewBox="0 0 120 130" fill="none">
          <path class="kv-wire" d="M0 24 C60 24, 60 106, 120 106" />
          <path class="kv-wire kv-wire-d2" d="M0 65 C60 65, 60 24, 120 24" />
          <path class="kv-wire kv-wire-d3" d="M0 106 C60 106, 60 65, 120 65" />
        </svg>
        <div class="kv-nodes-right">
          <div class="kv-branch"><strong>无线 5G-A</strong><em>互访 +42%</em></div>
          <div class="kv-branch is-primary"><strong>能源 · 液冷</strong><em>跨界最热 🔥</em></div>
        </div>
      </div>
    `,
    ops_sim: () => `
      <div class="kv-xj-skills">
        <div class="kv-sk-pills">
          <span class="kv-sk-p is-active">🧪 批次 #6 · 自主分发激励</span>
          <span class="kv-sk-p">🎬 批次 #5 · 视频化改造</span>
        </div>
        <div class="kv-sk-progress"><i></i></div>
        <div class="kv-sk-table">
          <div class="kv-sk-row is-head"><span>仿真指标</span><span>基线</span><span>策略推演结果</span></div>
          <div class="kv-sk-row"><span>大盘 PV</span><span>486K</span><strong class="is-good">554K (+14.0%)</strong></div>
          <div class="kv-sk-row"><span>自主分发</span><span>64.8%</span><strong class="is-good">71.0% (+6.2pt)</strong></div>
        </div>
      </div>
    `,

    /* ---- 28 Channels Intelligence (4) ---- */
    ch_agents: () => `
      <div class="kv-stack5">
        <div class="kv-s5-row is-hi"><span>⚡ 能源代言 Agent</span><strong>发现 200kW 液冷新拐点</strong><em>已推「计算」</em></div>
        <div class="kv-s5-row"><span>🔆 光网代言 Agent</span><strong>DWDM 800G 跨 DC 时延实测</strong><em>已推「数通」</em></div>
        <div class="kv-s5-row"><span>⚛️ 2012 代言 Agent</span><strong>新型微流道散热材料突破</strong><em>已推「半导体」</em></div>
      </div>
    `,
    ch_accounts: () => `
      <div class="kv-acc-grid">
        <div class="kv-acc-item"><i class="kv-acc-org" style="background:linear-gradient(135deg,#4338ca,#818cf8)">✦</i><div><strong>诺亚方舟·大模型前沿</strong><span>产业官方 Logo</span></div></div>
        <div class="kv-acc-item"><i class="kv-acc-org" style="background:linear-gradient(135deg,#0f766e,#2dd4bf)">☁</i><div><strong>华为云·CloudMatrix</strong><span>产业官方 Logo</span></div></div>
        <div class="kv-acc-item"><i class="kv-acc-per" style="background:#e0f2fe">👩‍💻</i><div><strong>林书瑶 · 端侧AI</strong><span>矢量专家人像</span></div></div>
        <div class="kv-acc-item"><i class="kv-acc-per" style="background:#dcfce7">👨‍🔬</i><div><strong>赵景行 · 5G-A射频</strong><span>矢量专家人像</span></div></div>
      </div>
    `,
    ch_live_vid: () => `
      <div class="kv-live-demo">
        <div class="kv-lv-thumb">
          <img src="assets/real/web_feed.webp" alt="" />
          <span class="kv-lv-pill">● 23 场真实主题封面 · 10 支 H.264 视频</span>
        </div>
        <div class="kv-lv-frames">
          <span>帧 02:14 · 架构图</span>
          <span class="is-hi">帧 06:42 · 功耗曲线 ✓</span>
          <span>帧 11:05 · 结论</span>
        </div>
      </div>
    `,
    ch_roundtable: () => `
      <div class="kv-handoff">
        <div class="kv-ho-bar">
          <span class="kv-ho-btn">🎙️ AI 圆桌主持人</span>
          <span class="kv-ho-done">已自动邀约「制造」「专利」补位 ✓</span>
        </div>
        <div class="kv-ho-card">
          <div class="kv-ho-top"><strong>《以存代算破显存墙》跨界辩论</strong><span class="kv-ho-stat">4 产业 82 评</span></div>
          <div class="kv-ho-rows"><span>✓ 共识：KV-Cache 分层卸载</span><span>● 待决：接口时延阈值</span></div>
        </div>
      </div>
    `,

    /* ---- Foundation & Mobile (9) ---- */
    fd_dualdb: () => `
      <div class="kv-stack5">
        <div class="kv-s5-row is-hi"><span>社区演练库 (:8082)</span><strong>jiaxian_community_demo</strong><em>92 账号 · 460 帖</em></div>
        <div class="kv-s5-row"><span>运营分析库 (:8081)</span><strong>jiaxian_ops + OpenGauss</strong><em>18 个月全量</em></div>
        <div class="kv-s5-row"><span>实时事件总线</span><strong>Redis + Kafka 异步流</strong><em>零耦合隔离 ✓</em></div>
      </div>
    `,
    fd_media: () => `
      <div class="kv-ops-kpi">
        <div class="kv-kpi-row">
          <div class="kv-kpi-box is-hi"><span>频道实拍</span><strong>115 张</strong><em>0 撞图</em></div>
          <div class="kv-kpi-box"><span>直播封面</span><strong>23 张</strong><em>100% 独立</em></div>
          <div class="kv-kpi-box"><span>可播视频</span><strong>10 支</strong><em>720p H.264</em></div>
        </div>
        <div class="kv-mem-status" style="justify-content:center;margin-top:6px;"><span class="kv-live-dot"></span>Chrome 全量实机验收：0 破图 · 0 4xx/5xx 报错</div>
      </div>
    `,
    fd_sync: () => `
      <div class="kv-chain">
        <div class="kv-chain-node is-hi kv-pulse-1"><span>🌐</span>Web Vue 3</div>
        <i class="kv-chain-arr">⇄</i>
        <div class="kv-chain-node is-hi kv-pulse-2"><span>📱</span>Flutter iOS</div>
        <i class="kv-chain-arr">⇄</i>
        <div class="kv-chain-node is-hi kv-pulse-3"><span>🤖</span>Android</div>
      </div>
    `,
    fd_tests: () => `
      <div class="kv-xj-wb">
        <div class="kv-wb-stream">
          <div class="kv-wb-line kv-step-1"><i class="is-ok">✓</i>Maven Java 17：CommunityDemoCorpusTest PASS</div>
          <div class="kv-wb-line kv-step-2"><i class="is-ok">✓</i>Flutter：analyze 0 issues · test 6/6 PASS</div>
          <div class="kv-wb-line kv-step-3"><i class="is-ok">✓</i>Chrome 实机：0 console error · 0 破图</div>
        </div>
      </div>
    `,
    web_cleanbar: () => `
      <div class="kv-xj-wb">
        <div class="kv-wb-tabs">
          <span>搜索 ⌘K</span>
          <span class="is-on">小稼</span>
          <span>+ 发布</span>
          <span>运营分析</span>
          <span>我的</span>
        </div>
        <div class="kv-mem-dock">
          <div class="kv-mem-status"><span class="kv-live-dot"></span>顶栏零冗余 · 液态玻璃通透度已收纳至「我的」</div>
          <div class="kv-sk-progress" style="margin-top:6px;"><i></i></div>
        </div>
      </div>
    `,
    mob_droplet: () => `
      <div class="kv-xj-wb">
        <div class="kv-wb-tabs">
          <span>关注</span>
          <span class="is-on">💧 推荐</span>
          <span>热榜</span>
          <span>无线</span>
          <span>计算</span>
          <span>光</span>
        </div>
        <div class="kv-mem-status" style="justify-content:center;"><span class="kv-live-dot"></span>120Hz 临界阻尼水滴导航 · 28 频道单手丝滑切换</div>
      </div>
    `,
    mob_live: () => `
      <div class="kv-live-demo">
        <div class="kv-lv-thumb">
          <img src="assets/photos/real_datacenter.webp" alt="" />
          <span class="kv-lv-pill">● LIVE · 昇腾超节点 + 灵衢 2.0 实战答疑</span>
        </div>
        <div class="kv-lv-frames">
          <span class="is-hi">🏢 昇腾超节点架构堂</span>
          <span>2,840 人在看</span>
          <span>预约提醒 ✓</span>
        </div>
      </div>
    `,
    and_fold: () => `
      <div class="kv-chain">
        <div class="kv-chain-node kv-pulse-1"><span>📱</span>单屏 390dp</div>
        <i class="kv-chain-arr">→</i>
        <div class="kv-chain-node kv-pulse-2"><span>📖</span>双屏展开</div>
        <i class="kv-chain-arr">→</i>
        <div class="kv-chain-node is-hi kv-pulse-3"><span>🖥️</span>三折叠 960dp+</div>
      </div>
    `,
    and_pill: () => `
      <div class="kv-xj-comp">
        <div class="kv-mini-post">
          <div class="kv-mp-title">5G-A 厘米波高密场景上行抖动排查复盘</div>
          <div class="kv-mp-bars"><i></i><i style="width:66%"></i></div>
        </div>
        <div class="kv-pet-stage" style="justify-content:center;">
          <div class="kv-guide-pill">
            <span class="kv-gp-txt">底部安全区零遮挡胶囊 · 30 秒看懂</span>
            <span class="kv-gp-next">下一条 →</span>
          </div>
        </div>
      </div>
    `,

    /* ---- P14 Pilot (2) ---- */
    p14_timeline: () => `
      <div class="kv-stack5">
        <div class="kv-s5-row is-hi"><span>Day 1–30</span><strong>50–100 人跨产业种子专家团建组</strong><em>语料入湖</em></div>
        <div class="kv-s5-row"><span>Day 31–60</span><strong>4 场 AI 主持 AI DC 跨界圆桌</strong><em>数据碰撞</em></div>
        <div class="kv-s5-row"><span>Day 61–90</span><strong>验收 3–5 份联合提案 → 复制新课题</strong><em>闭环推广</em></div>
      </div>
    `,
    p14_compute_tier: () => `
      <div class="kv-xj-skills">
        <div class="kv-sk-table">
          <div class="kv-sk-row is-head"><span>场景分级</span><span>模型策略</span><span>目标时延</span></div>
          <div class="kv-sk-row"><span>导读 / 摘要</span><span>轻量化高速模型</span><strong class="is-good">&lt; 1.2s</strong></div>
          <div class="kv-sk-row"><span>跨层对比 / 图谱</span><span>昇腾长思考推理</span><strong class="is-good">深度高精度 ✓</strong></div>
        </div>
      </div>
    `
  };

  class DetailStageController {
    constructor(presentation) {
      this.presentation = presentation;
      this.overlay = document.getElementById('detailStageOverlay');
      this.seaBg = document.getElementById('dsSeaBg');
      this.eyebrow = document.getElementById('dsEyebrow');
      this.title = document.getElementById('dsTitle');
      this.body = document.getElementById('dsBody');
      this.backBtn = document.getElementById('dsBackSlide');
      this.closeBtn = document.getElementById('dsCloseBtn');
      this.viewport = document.getElementById('deckViewport');
      this.headActions = this.backBtn?.parentElement || null;
      this.isOpen = false;
      this.theaterOpen = false;
      this.ensureHeaderExtras();
      this.bindEvents();
    }

    ensureHeaderExtras() {
      if (!this.headActions || this.videoBtn) return;
      this.videoBtn = document.createElement('button');
      this.videoBtn.type = 'button';
      this.videoBtn.className = 'ds-head-pill is-video';
      this.videoBtn.innerHTML = '▶ 实景演示视频';
      this.videoBtn.style.display = 'none';

      this.liveLink = document.createElement('a');
      this.liveLink.className = 'ds-head-pill is-live';
      this.liveLink.target = '_blank';
      this.liveLink.rel = 'noopener';
      this.liveLink.textContent = '🚀 亲自体验 ↗';
      this.liveLink.style.display = 'none';

      this.headActions.insertBefore(this.liveLink, this.backBtn);
      this.headActions.insertBefore(this.videoBtn, this.liveLink);
    }

    bindEvents() {
      this.closeBtn?.addEventListener('click', () => this.close());
      this.backBtn?.addEventListener('click', () => this.close());
      this.overlay?.addEventListener('click', (e) => {
        if (e.target === this.overlay) this.close();
      });

      document.addEventListener('keydown', (e) => {
        if (!this.isOpen) return;
        if (e.key === 'Escape') {
          e.preventDefault();
          e.stopImmediatePropagation();
          if (this.theaterOpen) this.closeTheater();
          else this.close();
        }
      }, true);

      // Delegated click handler for all [data-detail] buttons & cards across the 15 slides
      document.addEventListener('click', (e) => {
        if (document.body.classList.contains('editing-mode')) return;
        const target = e.target.closest('[data-detail]');
        if (!target) return;
        e.preventDefault();
        e.stopPropagation();
        const detailId = target.getAttribute('data-detail');
        const focusKey = target.getAttribute('data-focus') || '';
        this.open(detailId, focusKey);
      });
    }

    resolvePage(detailId, focusKey) {
      const db = window.SINGLE_PAGES || {};
      if (focusKey) {
        const focusedId = `${detailId}__${focusKey}`;
        if (db[focusedId]) return db[focusedId];
      }
      return db[detailId] || null;
    }

    open(detailId, focusKey = '') {
      const page = this.resolvePage(detailId, focusKey);
      if (!page || !this.overlay) return;

      this.closeTheater();
      this.isOpen = true;
      this.viewport?.classList.add('drawer-open');
      this.overlay.classList.add('open');
      this.overlay.setAttribute('aria-hidden', 'false');

      if (this.seaBg && page.bg) {
        this.seaBg.style.backgroundImage = `url('${page.bg}')`;
      }
      if (this.eyebrow) this.eyebrow.textContent = page.kicker || '';
      if (this.title) this.title.textContent = page.title || '';

      this.renderBody(page);
    }

    closeTheater() {
      const theater = this.overlay?.querySelector('.ds-theater');
      if (theater) {
        const vid = theater.querySelector('video');
        vid?.pause();
        theater.remove();
      }
      this.theaterOpen = false;
    }

    openTheater(vs, pageTitle) {
      if (!vs || !this.overlay) return;
      this.closeTheater();
      const shell = this.overlay.querySelector('.ds-shell') || this.overlay;
      const acts = vs.acts || [];
      const actsHtml = acts.map((a, idx) => `
        <button type="button" class="dd-vs-act ${idx === 0 ? 'is-active' : ''}" data-seek="${a.time}">
          <span class="dd-vs-act-tag">${esc(a.tag)}</span>
          <div>
            <strong>${esc(a.title)}</strong>
            <span>${esc(a.sub)}</span>
          </div>
        </button>
      `).join('');

      const theater = document.createElement('div');
      theater.className = 'ds-theater';
      theater.innerHTML = `
        <div class="ds-theater-bar">
          <button type="button" class="ds-theater-back" data-th-close>← 返回 Keynote 图解</button>
          <div class="dd-vs-seg" role="tablist" aria-label="演示端切换">
            <button type="button" class="dd-vs-tab is-active" data-vs-mode="web">🖥️ ${esc(vs.webLabel || (vs.mobileSrc ? 'Web 端实景' : '真实客户端录屏'))}</button>
            ${vs.mobileSrc ? '<button type="button" class="dd-vs-tab" data-vs-mode="mobile">📱 移动端实景</button>' : ''}
          </div>
          <div class="dd-vs-actions">
            <button type="button" class="dd-vs-ctrl" data-vs-replay>↺ 重播</button>
            ${vs.liveUrl ? `<a class="dd-vs-live" href="${esc(vs.liveUrl)}" target="_blank" rel="noopener">🚀 ${esc(vs.liveLabel || '亲自体验真实功能 ↗')}</a>` : ''}
          </div>
        </div>
        <div class="ds-theater-stage">
          <video id="ddStoryVideo" src="${esc(vs.webSrc)}" autoplay muted playsinline controls preload="auto"></video>
        </div>
        <div class="dd-vs-acts">${actsHtml}</div>
      `;
      shell.appendChild(theater);
      this.theaterOpen = true;

      const video = theater.querySelector('#ddStoryVideo');
      const actBtns = [...theater.querySelectorAll('.dd-vs-act')];
      const tabs = [...theater.querySelectorAll('.dd-vs-tab')];
      const syncActiveAct = () => {
        if (!video) return;
        const t = video.currentTime || 0;
        let activeIdx = 0;
        for (let i = 0; i < acts.length; i++) {
          if (t >= acts[i].time - 0.25) activeIdx = i;
        }
        actBtns.forEach((b, idx) => b.classList.toggle('is-active', idx === activeIdx));
      };

      theater.querySelector('[data-th-close]')?.addEventListener('click', () => this.closeTheater());
      video?.addEventListener('timeupdate', syncActiveAct);
      actBtns.forEach((btn) => {
        btn.addEventListener('click', () => {
          if (!video) return;
          video.currentTime = parseFloat(btn.getAttribute('data-seek') || '0');
          video.play().catch(() => {});
          syncActiveAct();
        });
      });
      tabs.forEach((tab) => {
        tab.addEventListener('click', () => {
          const mode = tab.getAttribute('data-vs-mode');
          tabs.forEach((t) => t.classList.toggle('is-active', t === tab));
          if (!video) return;
          const nextSrc = mode === 'mobile' ? vs.mobileSrc : vs.webSrc;
          if (video.getAttribute('src') !== nextSrc) {
            video.setAttribute('src', nextSrc);
            video.currentTime = 0;
            video.play().catch(() => {});
            syncActiveAct();
          }
        });
      });
      theater.querySelector('[data-vs-replay]')?.addEventListener('click', () => {
        if (!video) return;
        video.currentTime = 0;
        video.play().catch(() => {});
        syncActiveAct();
      });
    }

    close() {
      if (!this.isOpen || !this.overlay) return;
      this.closeTheater();
      this.isOpen = false;
      this.overlay.classList.remove('open');
      this.overlay.setAttribute('aria-hidden', 'true');
      this.viewport?.classList.remove('drawer-open');
    }

    renderMetrics(metrics) {
      if (!Array.isArray(metrics) || !metrics.length) return '';
      return `
        <div class="sp-metrics">
          ${metrics.map((m) => `
            <div class="sp-metric-pill">
              <strong class="sp-metric-val">${esc(m.value)}</strong>
              <span class="sp-metric-lbl">${esc(m.label)}</span>
            </div>
          `).join('')}
        </div>
      `;
    }

    renderStepsFlow(steps) {
      if (!Array.isArray(steps) || !steps.length) return '';
      const renderStepBody = (s) => {
        if (s.type === 'rows') {
          return `<div class="dd-kol-rows">${(s.rows || []).map((r) => `
            <div class="dd-kol-row">
              <i class="dd-av" style="background:${esc(r.bg || '#007aff')};">${esc(r.av || '✦')}</i>
              <div class="dd-kol-info">
                <strong>${esc(r.title)}</strong>
                <span>${esc(r.sub)}</span>
              </div>
              <span class="dd-risk ${esc(r.badgeClass || 'is-med')}">${esc(r.badge)}</span>
            </div>
          `).join('')}</div>`;
        }
        if (s.type === 'dual') {
          return `<div class="dd-debate-cols">${(s.boxes || []).map((b) => `
            <div class="dd-deb-box ${esc(b.tone || 'is-blue')}">
              <span>${esc(b.label)}</span>
              <strong>${esc(b.text)}</strong>
            </div>
          `).join('')}</div>`;
        }
        if (s.type === 'cards') {
          return `<div class="dd-invite-row">${(s.cards || []).map((c) => `
            <div class="dd-inv-card">
              <i class="dd-av" style="background:${esc(c.bg || '#007aff')};">${esc(c.av || '★')}</i>
              <div>
                <strong>${esc(c.title)}</strong>
                <span>${esc(c.sub)}</span>
              </div>
              <em>${esc(c.status || '✓ 已联动')}</em>
            </div>
          `).join('')}</div>`;
        }
        if (s.type === 'split_sim') {
          return `<div class="dd-sim-split">
            <div class="dd-draft-box">
              <div class="dd-draft-title">${esc(s.leftTitle)}</div>
              <div class="dd-draft-sub">${esc(s.leftSub)}</div>
            </div>
            <div class="dd-sim-box">
              ${(s.lines || []).map((ln) => `
                <div class="dd-sim-line"><span>${esc(ln.k)}</span><strong class="is-good">${esc(ln.v)}</strong></div>
              `).join('')}
              ${s.cta ? `<span class="kv-ap-btn is-primary" style="text-align:center;margin-top:4px;">${esc(s.cta)}</span>` : ''}
            </div>
          </div>`;
        }
        if (s.type === 'action_bar') {
          return `<div class="dd-prop-bar">
            <div>
              <strong>${esc(s.barTitle)}</strong>
              <span>${esc(s.barSub)}</span>
            </div>
            ${s.cta ? `<span class="kv-ho-btn">${esc(s.cta)}</span>` : ''}
          </div>`;
        }
        if (s.type === 'progress') {
          return `<div class="dd-bar-wrap">
            <div class="dd-bar-track"><i class="dd-bar-fill" style="width:${esc(s.pct || '92%')};"></i></div>
            <div class="dd-bar-meta"><span>${esc(s.leftMeta)}</span><strong>${esc(s.rightMeta)}</strong></div>
          </div>`;
        }
        if (s.type === 'kpi_trio') {
          return `<div class="dd-kpi-trio">${(s.tiles || []).map((t) => `
            <div class="dd-kpi-tile ${t.hi ? 'is-hi' : ''}">
              <span>${esc(t.lbl)}</span>
              <strong>${esc(t.val)}</strong>
              <em>${esc(t.delta)}</em>
            </div>
          `).join('')}</div>`;
        }
        return '';
      };

      return `<div class="dd-flow">${steps.map((s, idx) => `
        ${idx > 0 ? '<div class="dd-connector"><i></i></div>' : ''}
        <div class="dd-step ${s.focus ? 'is-focus' : ''} kv-step-${idx + 1}" ${s._stepHref ? `data-step-href="${esc(s._stepHref)}" style="cursor:pointer;" title="点击进入真实可操作网页（步骤 ${idx + 1}）"` : s._stepVideoIdx !== undefined ? `data-step-video="${s._stepVideoIdx}" style="cursor:pointer;" title="点击播放真实产品录屏演示视频"` : ''}>
          <div class="dd-step-head">
            <span class="dd-step-num">${esc(s.num || `STEP 0${idx + 1}`)}</span>
            <strong>${esc(s.title)}</strong>
            ${s.pill ? `<span class="dd-pill ${esc(s.pillTone || 'is-blue')}">${esc(s.pill)}</span>` : ''}
          </div>
          ${renderStepBody(s)}
        </div>
      `).join('')}</div>`;
    }

    renderBody(page) {
      if (!this.body) return;

      /* SINGLE-FOCUS DEEP-DIVE CASE (Default: Original Keynote 3-Step Stage; Optional Header Cinema Video + Live Portal) */
      if (page.layout === 'case_deep_dive') {
        const vs = page.videoStory || null;
        const directLiveUrl = page.liveUrl || (vs && vs.liveUrl) || '';
        const directLiveLabel = page.liveLabel || (vs && vs.liveLabel) || '亲自体验 ↗';
        if (this.videoBtn && this.liveLink) {
          if (vs) {
            this.videoBtn.style.display = 'inline-flex';
            this.videoBtn.onclick = () => this.openTheater(vs, page.title);
          } else {
            this.videoBtn.style.display = 'none';
          }
          if (directLiveUrl) {
            this.liveLink.style.display = 'inline-flex';
            this.liveLink.href = directLiveUrl;
            this.liveLink.target = directLiveUrl.startsWith('demos/') ? '_self' : '_blank';
            this.liveLink.textContent = `🚀 ${directLiveLabel}`;
          } else {
            this.liveLink.style.display = 'none';
          }
        }

        const stageFn = page.stage ? VIGNETTES[page.stage] : null;
        const interactiveSteps = (page.steps || []).map((s, idx) =>
          page.liveUrl
            ? { ...s, _stepHref: `${page.liveUrl}?step=${idx + 1}` }
            : vs
              ? { ...s, _stepVideoIdx: idx }
              : s
        );
        const stageHtml = stageFn ? stageFn() : this.renderStepsFlow(interactiveSteps);
        const sc = page.scenario || {};
        const cp = page.capability || {};
        const vl = page.value || {};
        const valMetrics = (vl.metrics || []).map((m) => `
          <div class="dd-v-metric">
            <strong>${esc(m.val)}</strong>
            <span>${esc(m.lbl)}</span>
          </div>
        `).join('');

        this.body.innerHTML = `
          <div class="dd-layout">
            <div class="dd-main-stage">${stageHtml}</div>
            <aside class="dd-narrative">
              <article class="dd-n-card">
                <span class="dd-n-tag is-sc">${esc(sc.label || '业务场景')}</span>
                <h4>${esc(sc.title)}</h4>
                <p>${esc(sc.desc)}</p>
              </article>
              <article class="dd-n-card">
                <span class="dd-n-tag is-cp">${esc(cp.label || '核心功能')}</span>
                <h4>${esc(cp.title)}</h4>
                <p>${esc(cp.desc)}</p>
              </article>
              <article class="dd-n-card is-value">
                <span class="dd-n-tag is-vl">${esc(vl.label || '量化价值')}</span>
                ${valMetrics ? `<div class="dd-v-metrics">${valMetrics}</div>` : ''}
                <p>${esc(vl.desc)}</p>
              </article>
            </aside>
          </div>
        `;
        this.body.querySelectorAll('[data-step-href]').forEach((el) => {
          el.addEventListener('click', () => {
            const href = el.getAttribute('data-step-href');
            if (href) window.location.href = href;
          });
        });
        if (vs) {
          this.body.querySelectorAll('[data-step-video]').forEach((el) => {
            el.addEventListener('click', () => this.openTheater(vs, page.title));
          });
        }
        return;
      }

      /* APPLE KEYNOTE BENTO: 2x2 Grid with Redrawn Animated Product UI Vignettes */
      if (page.layout === 'keynote_bento') {
        const tilesHtml = (page.tiles || []).map((t) => {
          const vFn = VIGNETTES[t.vignette];
          const vHtml = vFn ? vFn() : '';
          return `
            <article class="kb-tile">
              <div class="kb-stage">${vHtml}</div>
              <div class="kb-caption">
                <h4 class="kb-title">${esc(t.title)}</h4>
                <p class="kb-desc">${esc(t.desc)}</p>
              </div>
            </article>
          `;
        }).join('');

        this.body.innerHTML = `<div class="kb-grid">${tilesHtml}</div>`;
        return;
      }

      /* PILOT ARCHETYPE 1: Pure Structured Feature / Case Matrix (Large Font, Zero Recycled Art) */
      if (page.layout === 'feature_matrix') {
        const cardsHtml = (page.features || []).map((f) => `
          <article class="fm-card">
            <div class="fm-card-head">
              <span class="fm-num">${esc(f.num)}</span>
              <span class="fm-badge">${esc(f.badge)}</span>
            </div>
            <h4 class="fm-title">${esc(f.title)}</h4>
            <p class="fm-desc">${esc(f.desc)}</p>
            ${f.tag ? `<div class="fm-tag">${esc(f.tag)}</div>` : ''}
          </article>
        `).join('');

        const footerPts = (page.footerPoints || []).map((pt) => `<li>${esc(pt)}</li>`).join('');
        this.body.innerHTML = `
          <div class="fm-stage">
            ${page.subtitle ? `<p class="fm-subtitle">${esc(page.subtitle)}</p>` : ''}
            <div class="fm-grid">${cardsHtml}</div>
            ${footerPts ? `
              <div class="fm-footer">
                <span class="fm-footer-label">${esc(page.footerLabel || '核心结论')}</span>
                <ul class="fm-footer-list">${footerPts}</ul>
              </div>
            ` : ''}
          </div>
        `;
        return;
      }

      /* PILOT ARCHETYPE 2: Real Product UI Showcase (Uncropped Real Screenshot + Large-Font Functional List) */
      if (page.layout === 'product_showcase') {
        const itemsHtml = (page.features || []).map((f) => `
          <article class="ps-card">
            <div class="ps-card-row">
              <span class="ps-num">${esc(f.num)}</span>
              <div class="ps-card-text">
                <h4 class="ps-title">${esc(f.title)}</h4>
                <p class="ps-desc">${esc(f.desc)}</p>
              </div>
            </div>
          </article>
        `).join('');

        this.body.innerHTML = `
          <div class="ps-stage">
            <div class="ps-window">
              <div class="ps-window-bar">
                <span class="ps-dots"><i></i><i></i><i></i></span>
                <span class="ps-window-title">${esc(page.windowTitle || page.title)}</span>
              </div>
              <div class="ps-window-media">
                <img src="${esc(page.image)}" alt="${esc(page.title)}" />
              </div>
            </div>
            <div class="ps-list">
              ${itemsHtml}
            </div>
          </div>
        `;
        return;
      }

      if (page.layout === 'split') {
        const cardsHtml = (page.cards || []).map((c) => `
          <article class="sp-glass-card">
            <span class="sp-card-tag">${esc(c.tag)}</span>
            <h4 class="sp-card-title">${esc(c.title)}</h4>
            <p class="sp-card-desc">${esc(c.desc)}</p>
          </article>
        `).join('');

        this.body.innerHTML = `
          <div class="sp-split">
            <div class="sp-visual-col">
              <div class="sp-visual-frame">
                <img src="${esc(page.image)}" alt="${esc(page.title)}" />
                ${page.caption ? `<div class="sp-visual-caption">${esc(page.caption)}</div>` : ''}
              </div>
            </div>
            <div class="sp-info-col">
              ${this.renderMetrics(page.metrics)}
              <div class="sp-cards-stack">
                ${cardsHtml}
              </div>
            </div>
          </div>
        `;
        return;
      }

      // Default: 'grid' — 1-line crisp takeaway + compact metrics + 3-column frosted Liquid Glass cards
      const cardsHtml = (page.cards || []).map((c) => `
        <article class="sp-grid-card">
          ${c.img ? `<div class="sp-grid-media"><img src="${esc(c.img)}" alt="${esc(c.title)}" /></div>` : ''}
          <div class="sp-grid-body">
            <span class="sp-card-tag">${esc(c.tag)}</span>
            <h4 class="sp-card-title">${esc(c.title)}</h4>
            <p class="sp-card-desc">${esc(c.desc)}</p>
          </div>
        </article>
      `).join('');

      this.body.innerHTML = `
        <div class="sp-grid-stage">
          <div class="sp-grid-top">
            ${page.takeaway ? `<p class="sp-takeaway">${esc(page.takeaway)}</p>` : ''}
            ${this.renderMetrics(page.metrics)}
          </div>
          <div class="sp-grid-cards">
            ${cardsHtml}
          </div>
        </div>
      `;
    }
  }

  window.DetailStageController = DetailStageController;
})();
