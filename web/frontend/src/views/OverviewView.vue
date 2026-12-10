<script setup lang="ts">
import { simulationDates } from "../simulation/runScope";
import { computed, onMounted, ref, watch } from "vue";
import { fetchChannels, fetchPvRange, fetchTrend } from "../api/analytics";
import type { ChannelOption, PvRange } from "../api/types";
import AsyncBlock from "../components/AsyncBlock.vue";
import { useAsync } from "../composables/useAsync";
import { domainChannels } from "../utils/channels";
import { defaultRange } from "../utils/dateRange";
import { deriveKpis } from "../utils/kpi";
import KpiCards from "./overview/KpiCards.vue";
import PvFilterBar from "./overview/PvFilterBar.vue";
import TopPanel from "./overview/TopPanel.vue";
import TrendPanel from "./overview/TrendPanel.vue";
import { filterOf, type OverviewQuery } from "./overview/types";
import PdcaTriggerButton from "../components/pdca/PdcaTriggerButton.vue";
import { pickPeerAgent, resolveAgentIdByChannelName, type PdcaCreateInput } from "../agents/pdcaClient";

const pvRange = ref<PvRange | null>(null);
const channels = ref<ChannelOption[]>([]);
const query = ref<OverviewQuery | null>(null);
const initializing = ref(true);
const initError = ref<string | null>(null);
const noData = ref(false);

const trend = useAsync((q: OverviewQuery) =>
  fetchTrend({
    granularity: q.granularity,
    from: q.range.from,
    to: q.range.to,
    forecastPeriods: q.forecastPeriods,
    ...filterOf(q),
  }),
);

onMounted(async () => {
  try {
    const [range, channelList] = await Promise.all([fetchPvRange(), fetchChannels()]);
    channels.value = domainChannels(channelList);
    if (!range.from || !range.to) {
      noData.value = true;
    } else {
      pvRange.value = range;
      const simulation = simulationDates();
      query.value = simulation
        ? { granularity: "DAY", range: simulation, forecastPeriods: 0 }
        : { granularity: "MONTH", range: defaultRange("MONTH", range), forecastPeriods: 3 };
    }
  } catch (e) {
    initError.value = e instanceof Error ? e.message : String(e);
  } finally {
    initializing.value = false;
  }
});

// 查询条件任何变化（包括初始化时第一次赋值）都重新取趋势
watch(
  query,
  (q) => {
    if (q) {
      void trend.run(q);
    }
  },
  { deep: true },
);

const kpis = computed(() => (trend.data.value ? deriveKpis(trend.data.value) : null));
const overviewPdcaDraft = computed<PdcaCreateInput>(() => {
  const chOpt = query.value?.channelId ? channels.value.find(c => c.id === query.value?.channelId) : undefined;
  const chName = chOpt?.name ?? "全站大盘";
  const primary = chOpt ? resolveAgentIdByChannelName(chOpt.name, "semiconductor") : "semiconductor";
  const peer = pickPeerAgent(primary);
  const basePv = Math.round(kpis.value?.latest?.pv ?? kpis.value?.totalPv ?? 12000);
  const pts = trend.data.value?.points ?? [];
  const prevPv = pts.length >= 2 ? pts[pts.length - 2]!.pv : 0;
  const momVal = prevPv > 0 ? (basePv - prevPv) / prevPv : null;
  const momStr = momVal != null ? `${momVal >= 0 ? "+" : ""}${(momVal * 100).toFixed(1)}%` : "波动";
  return {
    sourcePage: "/",
    sourceLabel: "总览看板",
    title: `${chName} PV 趋势增长 PDCA`,
    signal: `总览看板监测「${chName}」当前周期 PV ${basePv.toLocaleString("zh-CN")}（环比 ${momStr}），可由小稼联动核心频道拉升大盘`,
    primaryAgent: primary,
    peerAgent: peer,
    planSummary: `小稼基于总览趋势协调相关领域（1+1）与热点频道发起「热帖置顶 + 跨频道互推」增长行动，目标拉升 +15%`,
    metricLabel: `${chName} PV`,
    baselineValue: basePv,
    targetValue: Math.round(basePv * 1.15),
    targetHint: "+15.0%",
  };
});
</script>

<template>
  <div class="page">
    <AsyncBlock
      :loading="initializing"
      :error="initError"
      :empty="noData"
      empty-text="暂无 PV 数据，请先在后台回填并重算汇总"
    >
      <div v-if="query" class="page">
        <PvFilterBar v-model="query" :pv-range="pvRange" :channels="channels" />

        <AsyncBlock :loading="trend.loading.value" :error="trend.error.value" :empty="false">
          <div v-if="trend.data.value && kpis" class="page">
            <div style="display:flex;justify-content:flex-end">
              <PdcaTriggerButton :draft="overviewPdcaDraft" label="✨ 交给小稼发起大盘 PDCA" />
            </div>
            <KpiCards :kpis="kpis" :granularity="trend.data.value.granularity" />
            <TrendPanel :trend="trend.data.value" />
          </div>
        </AsyncBlock>

        <TopPanel :query="query" />
      </div>
    </AsyncBlock>
  </div>
</template>
