/* =====================================================================
   CODE-RENDERED HIGH-FIDELITY FUTURE UI MOCKUPS (crisp Chinese, no AI text)
   Each mockup = macOS window / device frame + realistic product UI.
   ===================================================================== */
(function () {
  const win = (title, badge, body, extraStyle = '') => `
    <div class="mk-window" style="${extraStyle}">
      <div class="mk-bar">
        <span class="mk-dots"><i style="background:#ff5f57"></i><i style="background:#febc2e"></i><i style="background:#28c840"></i></span>
        <span class="mk-title">${title}</span>
        ${badge ? `<span class="mk-badge">${badge}</span>` : '<span></span>'}
      </div>
      <div class="mk-body">${body}</div>
    </div>`;

  const avatar = (src, name, role) => `
    <div class="mk-person"><img src="${src}" alt="${name}"/><div><b>${name}</b><span>${role}</span></div></div>`;

  const MOCKS = {
    /* ---------- P06 / P10 · AI 主持跨界圆桌辩论 ---------- */
    mock_roundtable(host) {
      host.innerHTML = `
        <div class="mk-split">
          ${win('稼先社区 · AI DC 跨界圆桌 #每瓦特 Token 翻倍', '概念界面 · 2028', `
            <div class="mk-rt-head">
              <div class="mk-rt-topic">议题：单柜 200kW 液冷 vs 单芯片 1.5kW 热流，Tokens/W 拐点在哪里？</div>
              <div class="mk-rt-meta"><span>🔥 跨 4 个 BG · 63 位专家参与</span><span>⏱ 第 3 轮</span><span class="mk-live">● 进行中</span></div>
            </div>
            <div class="mk-rt-grid">
              <div class="mk-rt-col pro">
                <div class="mk-rt-col-h">正方 · 提高单机柜算力与光互联</div>
                <div class="mk-claim"><img src="assets/img/p06_avatar2.webp"/><div><b>陈博 · 光（DWDM/FTTR）</b><p>DWDM 跨 DC 全光互联显著降低长距传输功耗，可把功耗预算让给昇腾算力。</p><span class="mk-cite">↗ 引用《DWDM 全光互联拆解》06:42 帧</span></div></div>
                <div class="mk-claim"><img src="assets/img/p06_avatar3.webp"/><div><b>周工 · 数据存储</b><p>以存代算把 KV-Cache 下沉，可降低 HBM 带宽墙压力。</p><span class="mk-cite">↗ 引用《万卡尾延迟复盘》</span></div></div>
              </div>
              <div class="mk-rt-col con">
                <div class="mk-rt-col-h">反方 · 守住电源液冷与交付约束</div>
                <div class="mk-claim"><img src="assets/img/p06_avatar1.webp"/><div><b>林工 · 能源（电源/储能/液冷）</b><p>单柜超 200kW 后电源与液冷成本陡增 40%，PUE 收益递减。</p><span class="mk-cite">↗ 引用《200kW 电源液冷 PUE 1.06 实测》</span></div></div>
                <div class="mk-claim"><div class="mk-av-ph">交</div><div><b>王工 · 交付服务</b><p>高密液冷接头在现网安装维护复杂度陡增，需前置可维护性设计。</p><span class="mk-cite">↗ 引用全球现网交付复盘</span></div></div>
              </div>
            </div>
            <div class="mk-ai-mod">
              <img src="assets/xiaojia/corgi.png"/>
              <div><b>小稼 · AI 主持人</b><p>双方共同前提：推理负载波谷仅 38%。<b>建议验证：</b>按负载稀疏度动态调度液冷与供电，能否同时满足两方约束？已邀请「AI研发」「供应链」专家补位。</p></div>
              <div class="mk-btns"><span class="mk-btn">生成冲突边界图</span><span class="mk-btn pri">萃取为提案草稿</span></div>
            </div>
          `)}
        </div>`;
    },

    /* ---------- P10 / P11 · 人机双写编辑器 ---------- */
    mock_dualwrite(host) {
      host.innerHTML = win('稼先社区 · 发布 · 人机双写编辑器', '概念界面 · 2027', `
        <div class="mk-dw">
          <div class="mk-dw-doc">
            <div class="mk-dw-h1">Model-to-Power Co-Design：AI DC 跨五层联合降耗提案</div>
            <div class="mk-dw-meta">作者：张工（计算） · 协作：小稼 · 自动保存于 18:04</div>
            <p><span class="mk-human">一、背景：推理集群按峰值 100% 静态配电，波谷时段功耗浪费显著。</span></p>
            <p><span class="mk-ai">据「AI研发」频道实测，MoE 推理负载波谷仅 38%<sup>[1]</sup>；「能源」频道 200kW 液冷机柜实测 PUE 1.06<sup>[2]</sup>。</span></p>
            <p><span class="mk-human">二、方案：由推理稀疏度实时反控芯片频压与液冷/供电调度。</span></p>
            <div class="mk-dw-table">
              <div><b>指标</b><b>静态配电</b><b>动态联动</b></div>
              <div><span>Tokens / W</span><span>1.00×</span><span class="up">1.28×</span></div>
              <div><span>液冷泵功耗</span><span>100%</span><span class="up">-22%</span></div>
              <div><span>峰值保障</span><span>✓</span><span>✓（预测提前 90s）</span></div>
            </div>
            <div class="mk-ghost">小稼正在补全「三、风险与验证计划」…▍</div>
          </div>
          <div class="mk-dw-side">
            <div class="mk-side-h">📎 溯源论据（4）</div>
            <div class="mk-src"><b>[1] AI研发</b><span>《MoE 稀疏推理能效曲线》· 520 条评论</span></div>
            <div class="mk-src"><b>[2] 能源</b><span>《200kW 电源与液冷 PUE 1.06 实测》</span></div>
            <div class="mk-src"><b>[3] 光</b><span>《DWDM 跨 DC 全光互联降耗拆解》06:42 帧</span></div>
            <div class="mk-src"><b>[4] 计算/半导体</b><span>《昇腾高密芯片热流密度瓶颈》</span></div>
            <div class="mk-side-h" style="margin-top:12px;">⚠ 交叉校验</div>
            <div class="mk-warn">「数据存储」频道有 1 条反例：512 卡以上尾延迟 +22%，建议补充说明。</div>
            <div class="mk-hitl">🛡 发布与 @邀请 需你确认 <span class="mk-btn pri">确认发布</span></div>
          </div>
        </div>`);
    },

    /* ---------- P10 · AI DC 五层动态沙盘 ---------- */
    mock_sandbox(host) {
      const layers = [
        ['L5 应用', '#007aff', 92, '终端（AI Phone/PC）· 智能汽车（智驾/座舱）· 服务软件 · 知识产权 · 质量', 'AI Phone/智驾端云时延讨论升温 +38%'],
        ['L4 模型', '#6366f1', 86, 'AI研发 · AI学习 · 战略', 'MoE 稀疏度 × 电源液冷联动 成为焦点'],
        ['L3 设施', '#0ea5e9', 78, '数通 · 光（FTTR/DWDM）· 存储 · 华为云 · 云核 · ADN · 无线（4G/5G）', 'DWDM 全光互联与智能体网络热议'],
        ['L2 计算', '#0284c7', 64, '半导体 · 计算（鲲鹏/昇腾）· 2012实验室 · 海外研究所', '昇腾超节点热流 新增 3 篇实测'],
        ['L1 能源', '#10b981', 31, '能源（电源/储能/逆变器）· 制造 · 供应链 · 交付服务', '⚠ 与 L4 讨论断层，建议撮合'],
      ];
      host.innerHTML = win('跨频道大课题作战室 · AI DC 五层动态思想沙盘', '概念界面 · 2028', `
        <div class="mk-sb">
          <div class="mk-sb-stack">
            ${layers.map(([n, c, v, ch, note]) => `
              <div class="mk-sb-row">
                <div class="mk-sb-tag" style="background:${c}">${n}</div>
                <div class="mk-sb-bar"><div style="width:${v}%; background:linear-gradient(90deg, ${c}, ${c}88);"></div></div>
                <div class="mk-sb-v">${v}</div>
                <div class="mk-sb-info"><b>${ch}</b><span>${note}</span></div>
              </div>`).join('')}
          </div>
          <div class="mk-sb-side">
            <div class="mk-side-h">本周跨层火花 TOP 3</div>
            <div class="mk-spark">⚡ 推理稀疏度反控电源液冷 <span>L4 × L1</span></div>
            <div class="mk-spark">⚡ DWDM 光网 × 昇腾超节点协同 <span>L3 × L2</span></div>
            <div class="mk-spark">⚡ 5G-A 无线 × 云核心网智能体会话 <span>智能体网络</span></div>
            <div class="mk-side-h" style="margin-top:12px;">建议动作</div>
            <div class="mk-warn" style="background:#ecfdf5;border-color:#a7f3d0;color:#065f46;">向「能源」「AI研发」各 3 位专家发起圆桌邀请（待你审批）</div>
          </div>
        </div>`);
    },

    /* ---------- P11 / P12 · L5 数字分身控制台 ---------- */
    mock_twin(host) {
      host.innerHTML = win('数字分身控制台 · 首席架构师 李工', '概念界面 · 2030', `
        <div class="mk-tw">
          <div class="mk-tw-left">
            <div class="mk-tw-id"><div class="mk-tw-av">李</div><div><b>李工的数字分身</b><span>思想体系模型 v3.2 · 训练语料 1,284 篇</span></div><span class="mk-on">● 授权中</span></div>
            <div class="mk-side-h">授权边界</div>
            <div class="mk-perm ok">✓ 参与 AI DC 跨频道技术预评审</div>
            <div class="mk-perm ok">✓ 回答常规架构质疑（密级 ≤ 内部公开）</div>
            <div class="mk-perm no">✕ 发帖 / 对外承诺 / 资源审批</div>
            <div class="mk-perm no">✕ 访问超出本人密级的资料</div>
          </div>
          <div class="mk-tw-right">
            <div class="mk-side-h">今日代理活动（全程可审计）</div>
            <div class="mk-log"><span>09:12</span>与「光」频道陈博分身预碰撞 DWDM 跨 DC 全光互联方案，达成 3 点共识</div>
            <div class="mk-log"><span>11:40</span>回复 2 条超节点拓扑常规质疑（已附原帖引用）</div>
            <div class="mk-log warn"><span>14:05</span>发现与「能源」分身存在关键分歧：液冷冗余等级 → 待本人拍板</div>
            <div class="mk-log"><span>16:30</span>生成《跨层预评审纪要》草稿</div>
            <div class="mk-hitl">🛡 1 项关键分歧等待你终审 <span class="mk-btn pri">查看并拍板</span></div>
          </div>
        </div>`);
    },

    /* ---------- P07 · 幕后：夜间巡检与早报 ---------- */
    mock_backstage(host) {
      host.innerHTML = win('小稼 · 幕后任务队列（夜间巡检）', '概念界面 · 2028', `
        <div class="mk-tw">
          <div class="mk-tw-left">
            <div class="mk-side-h">昨夜 00:00–08:00 自动巡检</div>
            <div class="mk-q done">✓ 扫描「海外研究所」新论文 12 篇 → 2 篇与你相关</div>
            <div class="mk-q done">✓ 「供应链」光模块产能预警 1 条</div>
            <div class="mk-q done">✓ 「AI研发」新模型通信特征变化</div>
            <div class="mk-q run">⟳ 异步深研：液冷冗余等级对比（62%）</div>
          </div>
          <div class="mk-tw-right">
            <div class="mk-side-h">08:30 · 3 分钟早报</div>
            <div class="mk-brief"><b>① 欧洲研究所新互联拓扑论文</b><span>可使超节点跨机柜时延 -18%，与你的 v2 架构直接相关。</span></div>
            <div class="mk-brief"><b>② 2027Q2 高速光传输器件产能偏紧</b><span>DWDM 跨 DC 互联方案需评估供应韧性，已附供应链曲线。</span></div>
            <div class="mk-hitl">🛡 已拟好 2 份跨部门圆桌邀约 <span class="mk-btn pri">一键审批</span></div>
          </div>
        </div>`);
    },
  };

  window.JX_MOCKUPS = MOCKS;
})();
