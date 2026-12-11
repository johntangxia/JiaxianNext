<script setup lang="ts">
import { computed, onMounted, reactive, ref, watch } from 'vue';
import { CHANNEL_AGENTS } from '../../agents/roster';
import { useAgentPermissions } from '../../agents/useAgentPermissions';
import { useSeminarA2A } from '../../agents/useSeminarA2A';
import { useXiaoJia } from '../../assistant/useXiaoJia';

const perms = useAgentPermissions();
const sem = useSeminarA2A();
const xj = useXiaoJia();

const selectedChannel = ref('semiconductor');
const selectedExpertId = ref('');
const topicInput = ref('');
const questionInput = ref('');
const draftEdits = reactive<Record<string, string>>({});
const saveToPersonalMap = reactive<Record<string, boolean>>({});

const availableChannels = computed(() => {
  const m = perms.manifest.value;
  if (m.tier === 'L0_GLOBAL') return CHANNEL_AGENTS;
  const ids = new Set(m.dataScope.channelIds);
  return CHANNEL_AGENTS.filter((c) => ids.has(c.id));
});

function syncDefaultChannel() {
  const list = availableChannels.value;
  if (list.length > 0 && !list.some((c) => c.id === selectedChannel.value)) {
    selectedChannel.value = list[0].id;
  }
}

async function reloadExpertsForSelected() {
  if (!sem.canInviteExpert.value) return;
  syncDefaultChannel();
  if (!selectedChannel.value) return;
  await sem.loadChannelExperts(selectedChannel.value);
  if (!sem.state.experts.some((e) => e.accountId === selectedExpertId.value)) {
    selectedExpertId.value = sem.state.experts[0]?.accountId ?? '';
  }
}

watch(
  () => [perms.manifest.value.accountId, perms.manifest.value.contextId, sem.canInviteExpert.value] as const,
  () => {
    void sem.refreshSeminarInvitations();
    void reloadExpertsForSelected();
  },
  { immediate: true },
);

watch(selectedChannel, () => {
  void reloadExpertsForSelected();
});

watch(
  () => sem.state.invitations,
  (list) => {
    for (const inv of list) {
      if (inv.expertAccountId === perms.manifest.value.accountId) {
        if (typeof draftEdits[inv.id] === 'undefined' || (!draftEdits[inv.id] && inv.draftText)) {
          draftEdits[inv.id] = inv.draftText || '';
        }
        if (typeof saveToPersonalMap[inv.id] === 'undefined') {
          saveToPersonalMap[inv.id] = true;
        }
      }
    }
  },
  { deep: true, immediate: true },
);

onMounted(() => {
  void sem.refreshSeminarInvitations();
  void reloadExpertsForSelected();
});

async function handleInviteSubmit() {
  if (!selectedChannel.value || !selectedExpertId.value || !topicInput.value.trim()) return;
  const ok = await sem.inviteExpertToSeminar({
    channelId: selectedChannel.value,
    expertAccountId: selectedExpertId.value,
    topic: topicInput.value.trim(),
    question: questionInput.value.trim(),
  });
  if (ok) {
    topicInput.value = '';
    questionInput.value = '';
  }
}

async function handlePreResearch(invId: string) {
  const updated = await sem.runExpertPreResearch(invId);
  if (updated?.draftText) {
    draftEdits[invId] = updated.draftText;
  }
}

async function handleSubmitResponse(invId: string) {
  const text = (draftEdits[invId] || '').trim();
  if (!text) return;
  const savePersonal = saveToPersonalMap[invId] !== false;
  const ok = await sem.submitExpertSeminarResponse(invId, text, savePersonal);
  if (ok && savePersonal) {
    void xj.syncMemoriesFromHub();
  }
}

async function handleAdopt(invId: string) {
  const ok = await sem.adoptExpertSeminarResponse(invId);
  if (ok) {
    void xj.syncMemoriesFromHub();
  }
}

function statusBadgeLabel(status: string): string {
  if (status === 'invited') return '待预研';
  if (status === 'draft_ready') return '预研草稿就绪（仅本人可见）';
  if (status === 'submitted') return '专家已确认回传';
  if (status === 'adopted') return '已采纳入频道资产';
  return status;
}
</script>

<template>
  <section
    v-if="sem.showSeminarPanel.value"
    class="xj-seminar-box"
    data-testid="seminar-panel"
  >
    <div class="xj-sem-head">
      <div>
        <strong>🎓 L1↔L2 课题研讨协同（1+1 专家预研闭环）</strong>
        <p class="xj-sem-sub">
          {{
            sem.canInviteExpert.value
              ? '邀请本领域认证专家个人分身基于私有记忆预研，经专家本人确认后回传采纳。'
              : '你的个人分身仅基于你的私有记忆生成私密草稿，确认前绝不外发公域。'
          }}
        </p>
      </div>
      <span v-if="sem.pendingInviteCount.value > 0" class="xj-sem-badge">
        {{ sem.pendingInviteCount.value }} 条待响应
      </span>
    </div>

    <div v-if="sem.state.lastError" class="xj-sem-banner is-err">{{ sem.state.lastError }}</div>
    <div v-if="sem.state.lastNotice" class="xj-sem-banner is-ok" data-testid="seminar-notice">
      {{ sem.state.lastNotice }}
    </div>

    <!-- L1 / L0: 发起本领域认证专家研讨邀请 -->
    <form
      v-if="sem.canInviteExpert.value"
      class="xj-sem-form"
      data-testid="seminar-invite-form"
      @submit.prevent="handleInviteSubmit"
    >
      <div class="xj-sem-row">
        <select
          v-model="selectedChannel"
          class="xj-sem-input"
          data-testid="seminar-channel-select"
          :disabled="availableChannels.length <= 1"
        >
          <option v-for="ch in availableChannels" :key="ch.id" :value="ch.id">
            {{ ch.name }}频道
          </option>
        </select>
        <select
          v-model="selectedExpertId"
          class="xj-sem-input"
          data-testid="seminar-expert-select"
        >
          <option v-for="exp in sem.state.experts" :key="exp.accountId" :value="exp.accountId">
            {{ exp.displayName }}（{{ exp.title }}）
          </option>
        </select>
      </div>
      <input
        v-model="topicInput"
        class="xj-sem-input"
        data-testid="seminar-topic-input"
        placeholder="输入跨领域研讨课题（如：AI DC 2.5D 封装热阻与良率权衡）"
        required
      />
      <div class="xj-sem-row">
        <input
          v-model="questionInput"
          class="xj-sem-input"
          data-testid="seminar-question-input"
          placeholder="可选：补充聚焦问题…"
        />
        <button
          type="submit"
          class="xj-sem-primary-btn"
          data-testid="seminar-invite-submit"
          :disabled="sem.state.busyId === 'create' || !selectedExpertId || !topicInput.trim()"
        >
          {{ sem.state.busyId === 'create' ? '派发中…' : '邀请专家预研' }}
        </button>
      </div>
    </form>

    <!-- 邀请列表：L2+ 受邀专家预研确认 / L1 采纳闭环 -->
    <div v-if="sem.state.invitations.length === 0" class="xj-sem-empty">
      {{ sem.canInviteExpert.value ? '暂无研讨邀请，可在上方邀请本频道认证专家参与 1+1 预研。' : '当前暂无待处理的课题研讨邀请。' }}
    </div>

    <div v-else class="xj-sem-list">
      <article
        v-for="inv in sem.state.invitations"
        :key="inv.id"
        class="xj-sem-card"
        data-testid="seminar-invite-card"
      >
        <div class="xj-sem-card-top">
          <span class="xj-sem-ch">{{ inv.channelName }}频道 · {{ inv.inviterName }} 邀约 {{ inv.expertName }}</span>
          <span class="xj-sem-status" :class="`st-${inv.status}`">{{ statusBadgeLabel(inv.status) }}</span>
        </div>
        <h4 class="xj-sem-topic">{{ inv.topic }}</h4>
        <p class="xj-sem-q">{{ inv.question }}</p>

        <!-- 受邀专家本人视角：私密预研 + 编辑 + 人类确认回传 -->
        <div
          v-if="inv.expertAccountId === perms.manifest.value.accountId && (inv.status === 'invited' || inv.status === 'draft_ready')"
          class="xj-sem-expert-box"
        >
          <div class="xj-sem-actions">
            <button
              type="button"
              class="xj-sem-soft-btn"
              data-testid="seminar-preresearch-btn"
              :disabled="sem.state.busyId === inv.id"
              @click="handlePreResearch(inv.id)"
            >
              🧠 {{ inv.status === 'draft_ready' ? '重新基于私有记忆预研' : '个人分身基于私有记忆预研' }}
            </button>
          </div>

          <textarea
            v-model="draftEdits[inv.id]"
            class="xj-sem-textarea"
            rows="4"
            data-testid="seminar-draft-textarea"
            placeholder="点击上方由个人分身结合私有记忆生成预研草稿，或直接输入你的专家观点（本人确认前绝不外发）…"
          />

          <div class="xj-sem-submit-row">
            <label class="xj-sem-check">
              <input v-model="saveToPersonalMap[inv.id]" type="checkbox" />
              <span>同步沉淀至我的私有笔记</span>
            </label>
            <button
              type="button"
              class="xj-sem-primary-btn"
              data-testid="seminar-submit-btn"
              :disabled="sem.state.busyId === inv.id || !(draftEdits[inv.id] || '').trim()"
              @click="handleSubmitResponse(inv.id)"
            >
              ✅ 本人确认回传研讨室
            </button>
          </div>
        </div>

        <!-- 已回传 / 已采纳公开结论 -->
        <div v-if="inv.finalText" class="xj-sem-final">
          <div class="xj-sem-final-label">专家确认观点（L2 → L1 已回传）：</div>
          <p>{{ inv.finalText }}</p>
          <div
            v-if="inv.status === 'submitted' && sem.canInviteExpert.value"
            class="xj-sem-actions"
          >
            <button
              type="button"
              class="xj-sem-primary-btn"
              data-testid="seminar-adopt-btn"
              :disabled="sem.state.busyId === inv.id"
              @click="handleAdopt(inv.id)"
            >
              ✅ 采纳入「{{ inv.channelName }}频道组织资产」
            </button>
          </div>
        </div>
      </article>
    </div>
  </section>
</template>

<style scoped>
.xj-seminar-box {
  background: rgba(255, 255, 255, 0.88);
  border: 1px solid rgba(0, 122, 255, 0.16);
  border-radius: 18px;
  padding: 13px 14px;
  margin-bottom: 12px;
  display: flex;
  flex-direction: column;
  gap: 10px;
}
.xj-sem-head {
  display: flex;
  justify-content: space-between;
  align-items: flex-start;
  gap: 8px;
}
.xj-sem-head strong {
  font-size: 13.5px;
  color: #0f172a;
}
.xj-sem-sub {
  margin: 3px 0 0;
  font-size: 11.5px;
  color: #64748b;
  line-height: 1.4;
}
.xj-sem-badge {
  flex-shrink: 0;
  font-size: 11px;
  font-weight: 700;
  padding: 2px 8px;
  border-radius: 999px;
  background: #ff3b30;
  color: #fff;
}
.xj-sem-banner {
  padding: 7px 10px;
  border-radius: 10px;
  font-size: 11.5px;
  font-weight: 600;
}
.xj-sem-banner.is-ok {
  background: rgba(52, 199, 89, 0.14);
  color: #15803d;
}
.xj-sem-banner.is-err {
  background: rgba(239, 68, 68, 0.12);
  color: #b91c1c;
}
.xj-sem-form {
  display: flex;
  flex-direction: column;
  gap: 7px;
  padding: 10px;
  border-radius: 12px;
  background: rgba(241, 245, 249, 0.72);
}
.xj-sem-row {
  display: flex;
  gap: 6px;
}
.xj-sem-input {
  flex: 1;
  min-width: 0;
  height: 32px;
  padding: 0 9px;
  border-radius: 9px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  background: #fff;
  font-size: 12px;
  color: #0f172a;
}
.xj-sem-primary-btn,
.xj-sem-soft-btn {
  height: 32px;
  padding: 0 11px;
  border-radius: 999px;
  font-size: 11.5px;
  font-weight: 650;
  cursor: pointer;
  white-space: nowrap;
}
.xj-sem-primary-btn {
  border: 0;
  background: #007aff;
  color: #fff;
}
.xj-sem-primary-btn:disabled {
  opacity: 0.5;
  cursor: not-allowed;
}
.xj-sem-soft-btn {
  border: 1px solid rgba(0, 122, 255, 0.28);
  background: rgba(0, 122, 255, 0.08);
  color: #007aff;
}
.xj-sem-empty {
  font-size: 12px;
  color: #64748b;
  text-align: center;
  padding: 10px 0 4px;
}
.xj-sem-list {
  display: flex;
  flex-direction: column;
  gap: 9px;
}
.xj-sem-card {
  border-radius: 14px;
  border: 1px solid rgba(15, 23, 42, 0.08);
  background: #fff;
  padding: 11px 12px;
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.xj-sem-card-top {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 6px;
  flex-wrap: wrap;
}
.xj-sem-ch {
  font-size: 11px;
  color: #475569;
  font-weight: 600;
}
.xj-sem-status {
  font-size: 10.5px;
  font-weight: 700;
  padding: 2px 7px;
  border-radius: 999px;
  background: rgba(15, 23, 42, 0.07);
  color: #334155;
}
.xj-sem-status.st-invited {
  background: rgba(255, 149, 0, 0.14);
  color: #b45309;
}
.xj-sem-status.st-draft_ready {
  background: rgba(124, 58, 237, 0.14);
  color: #6d28d9;
}
.xj-sem-status.st-submitted {
  background: rgba(0, 122, 255, 0.14);
  color: #007aff;
}
.xj-sem-status.st-adopted {
  background: rgba(52, 199, 89, 0.16);
  color: #15803d;
}
.xj-sem-topic {
  margin: 0;
  font-size: 13.5px;
  color: #0f172a;
}
.xj-sem-q {
  margin: 0;
  font-size: 12px;
  color: #475569;
  line-height: 1.45;
}
.xj-sem-expert-box {
  display: flex;
  flex-direction: column;
  gap: 7px;
  padding-top: 4px;
}
.xj-sem-textarea {
  width: 100%;
  box-sizing: border-box;
  border-radius: 10px;
  border: 1px solid rgba(15, 23, 42, 0.14);
  padding: 8px 10px;
  font-size: 12px;
  line-height: 1.5;
  resize: vertical;
  font-family: inherit;
}
.xj-sem-submit-row {
  display: flex;
  justify-content: space-between;
  align-items: center;
  gap: 8px;
  flex-wrap: wrap;
}
.xj-sem-check {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  font-size: 11.5px;
  color: #475569;
}
.xj-sem-actions {
  display: flex;
  gap: 6px;
  flex-wrap: wrap;
}
.xj-sem-final {
  margin-top: 2px;
  padding: 8px 10px;
  border-radius: 10px;
  background: rgba(0, 122, 255, 0.06);
  display: flex;
  flex-direction: column;
  gap: 6px;
}
.xj-sem-final-label {
  font-size: 11px;
  font-weight: 700;
  color: #007aff;
}
.xj-sem-final p {
  margin: 0;
  font-size: 12px;
  color: #0f172a;
  white-space: pre-line;
  line-height: 1.5;
}
</style>
