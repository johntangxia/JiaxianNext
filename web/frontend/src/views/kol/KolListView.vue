<script setup lang="ts">
import GuidanceButton from "../../components/GuidanceButton.vue";
import { computed, onMounted, ref } from "vue";
import { useRouter, useRoute } from "vue-router";
import { fetchBloggers, fetchRuns, type BloggerQuery } from "../../api/kol";
import type { BloggerItem, Segment } from "../../api/types";
import AsyncBlock from "../../components/AsyncBlock.vue";
import { useAsync } from "../../composables/useAsync";
import { formatNumber } from "../../utils/format";
import { segmentTagType } from "../../utils/segment";
import SegmentCards from "./SegmentCards.vue";
import PdcaTriggerButton from "../../components/pdca/PdcaTriggerButton.vue";
import type { PdcaCreateInput } from "../../agents/pdcaClient";

const router = useRouter();
const route = useRoute();

const asOf = ref<string | undefined>();
const segment = ref<Segment | undefined>();
const alertOnly = ref(route.query.alert === "true");
const page = ref(1);
const pageSize = ref(20);

const runs = useAsync(() => fetchRuns());
const list = useAsync((query: BloggerQuery) => fetchBloggers(query));

function reload(): void {
  void list.run({
    asOf: asOf.value,
    segment: segment.value,
    alert: alertOnly.value ? true : undefined,
    limit: pageSize.value,
    offset: (page.value - 1) * pageSize.value,
  });
}

// 任何筛选变化回到第 1 页；翻页只重新取当前页
function onFilterChange(): void {
  page.value = 1;
  reload();
}

function onPage(value: number): void {
  page.value = value;
  reload();
}

function onPageSize(value: number): void {
  pageSize.value = value;
  onFilterChange();
}

function onSegment(value: Segment | undefined): void {
  segment.value = value;
  onFilterChange();
}

onMounted(async () => {
  await runs.run();
  asOf.value = typeof route.query.asOf === "string" && runs.data.value?.includes(route.query.asOf) ? route.query.asOf : runs.data.value?.[0];
  reload();
});

const items = computed<BloggerItem[]>(() => list.data.value?.items ?? []);
const noRuns = computed(() => list.data.value !== null && list.data.value.asOf === null);

function open(row: BloggerItem): void {
  void router.push(`/kol/${row.employeeId}`);
}

function scoreClass(score: number): string {
  return score >= 4 ? "score-high" : score <= 2 ? "score-low" : "score-mid";
}

function kolRowDraft(row: BloggerItem): PdcaCreateInput {
  const pts = Math.round(row.rollingPoints12m || 100);
  return {
    sourcePage: "/kol",
    sourceLabel: "KOL 管理",
    title: `挽留预警 KOL「${row.name}」专项 PDCA`,
    signal: `KOL「${row.name}」（${row.segmentName}）触发流失预警，距今 ${row.recencyDays ?? "较久"} 天未活跃，近 12 月积分 ${pts}`,
    primaryAgent: "delivery",
    peerAgent: "trending",
    planSummary: `小稼协调领域运营（1+1）与热点频道向「${row.name}」发送 1+1 专家课题邀约与定向约稿激励，推动回归发文`,
    metricLabel: `${row.name} 12月积分`,
    baselineValue: pts,
    targetValue: Math.round(Math.max(pts * 1.2, pts + 30)),
    targetHint: "+20.0%",
  };
}

const kolBatchDraft = computed<PdcaCreateInput>(() => {
  const alertItem = items.value.find(r => r.churnAlert) ?? items.value[0];
  if (alertItem) return kolRowDraft(alertItem);
  return {
    sourcePage: "/kol",
    sourceLabel: "KOL 管理",
    title: "核心 KOL 流失预警批量挽留 PDCA",
    signal: `KOL 管理看板发现流失预警群体，需通过小稼批量发起专家课题邀约与定向扶持`,
    primaryAgent: "delivery",
    peerAgent: "trending",
    planSummary: "小稼协调各领域运营（1+1）向预警 KOL 推送专属 1+1 课题研讨邀请函与首页流量加权",
    metricLabel: "活跃 KOL 人数",
    baselineValue: list.data.value?.total ?? 20,
    targetValue: Math.round((list.data.value?.total ?? 20) * 1.15),
    targetHint: "+15.0%",
  };
});
</script>

<template>
  <div class="page">
    <AsyncBlock :loading="runs.loading.value" :error="runs.error.value" :empty="false">
      <div class="page">
        <div class="lg-surface ios-filter-bar controls">
          <GuidanceButton id="metric.kolAlert" label="KOL 流失预警" /><span class="muted">统计日</span>
          <el-select v-model="asOf" style="width: 150px" placeholder="选择统计日" @change="onFilterChange">
            <el-option v-for="date in runs.data.value ?? []" :key="date" :label="date" :value="date" />
          </el-select>
          <el-switch v-model="alertOnly" active-text="仅看预警" @change="onFilterChange" />
          <PdcaTriggerButton :draft="kolBatchDraft" label="✨ 小稼发起 KOL 挽留 PDCA" style="margin-left:auto" />
        </div>

        <AsyncBlock
          :loading="list.loading.value"
          :error="list.error.value"
          :empty="noRuns"
          empty-text="还没有分层结果，请先在系统管理里运行 KOL 重算"
        >
          <div v-if="list.data.value && !noRuns" class="page">
            <SegmentCards :counts="list.data.value.segmentCounts" :selected="segment" @select="onSegment" />

            <div class="panel">
              <el-table
                :data="items"
                size="small"
                row-key="employeeId"
                row-class-name="clickable-row"
                empty-text="没有符合条件的博主"
                @row-click="open"
              >
                <el-table-column prop="rank" label="名次" width="70" align="center" />
                <el-table-column prop="name" label="姓名" min-width="120" />
                <el-table-column label="分层" min-width="170">
                  <template #default="{ row }">
                    <el-tag :type="segmentTagType(row.segment)" size="small" effect="plain">{{ row.segmentName }}</el-tag>
                    <el-tag v-if="row.churnAlert" type="danger" size="small" effect="dark" style="margin-left: 6px">预警</el-tag>
                  </template>
                </el-table-column>
                <el-table-column label="R / F / M" min-width="150"><template #header>R / F / M <GuidanceButton id="metric.kolRfm" label="KOL 的 RFM" /></template>
                  <template #default="{ row }">
                    <span class="score-chip" :class="scoreClass(row.rScore)">{{ row.rScore }}</span>
                    <span class="score-chip" :class="scoreClass(row.fScore)">{{ row.fScore }}</span>
                    <span class="score-chip" :class="scoreClass(row.mScore)">{{ row.mScore }}</span>
                  </template>
                </el-table-column>
                <el-table-column label="近 12 个月积分" align="right" min-width="120">
                  <template #default="{ row }">{{ formatNumber(row.rollingPoints12m) }}</template>
                </el-table-column>
                <el-table-column label="距今（天）" align="right" min-width="90">
                  <template #default="{ row }">{{ row.recencyDays ?? "—" }}</template>
                </el-table-column>
                <el-table-column label="建议文案" min-width="240" show-overflow-tooltip>
                  <template #default="{ row }">{{ row.recommendation ?? "—" }}</template>
                </el-table-column>
                <el-table-column label="小稼行动" width="132" align="center" fixed="right">
                  <template #default="{ row }">
                    <div @click.stop>
                      <PdcaTriggerButton
                        :draft="kolRowDraft(row as BloggerItem)"
                        :label="row.churnAlert ? '✨ 挽留 PDCA' : '✨ 邀约 PDCA'"
                      />
                    </div>
                  </template>
                </el-table-column>
              </el-table>

              <el-pagination
                class="pager"
                background
                layout="total, sizes, prev, pager, next"
                :total="list.data.value.total"
                :current-page="page"
                :page-size="pageSize"
                :page-sizes="[20, 50, 100]"
                @current-change="onPage"
                @size-change="onPageSize"
              />
            </div>
          </div>
          <div v-else-if="noRuns" class="muted center">
            <router-link to="/admin/simulator">去运行 KOL 重算</router-link>
          </div>
        </AsyncBlock>
      </div>
    </AsyncBlock>
  </div>
</template>

<style scoped>
.controls {
  display: flex;
  align-items: center;
  gap: 12px;
}
.pager {
  margin-top: 12px;
  justify-content: flex-end;
}
.center {
  text-align: center;
}
</style>
