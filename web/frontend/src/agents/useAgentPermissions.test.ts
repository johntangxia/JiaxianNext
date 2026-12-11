import { afterEach, describe, expect, it } from 'vitest';
import {
  buildDefaultAdminManifest,
  canAccessPath,
  canMutate,
  defaultLandingPath,
  hasCapability,
  resetPermissionsForTest,
  setManifestForTest,
} from './useAgentPermissions';
import { useXiaoJia } from '../assistant/useXiaoJia';
import type { PermissionManifest } from './permissionClient';

function buildMemberManifest(): PermissionManifest {
  return {
    accountId: 'acc_member_ai-rd_01',
    displayName: '苏晴',
    title: 'AI研发社区全栈开发者',
    roleBucket: 'member',
    roleTierLabel: '普通用户 (L2)',
    contextId: 'personal:acc_member_ai-rd_01',
    tier: 'L2_PERSONAL',
    manifestVersion: 2,
    memoryNamespace: 'personal:acc_member_ai-rd_01',
    dataScope: {
      level: 'self',
      channelIds: [],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
    },
    capabilities: ['personal.assistant'],
    actionPolicy: { 'personal.assistant': 'L1_AUTO' },
    uiProfile: {
      agentName: '苏晴的个人分身',
      roleTitle: '稼先社区个人助手',
      mascotType: 'personal',
      mascotId: 'corgi',
      allowSkinPicker: true,
      allowedTabs: ['feed', 'chat', 'skills', 'brain'],
      defaultQuickPrompts: ['生成今日 3 分钟社区精选干货简报'],
    },
  };
}

function buildChannelLeadManifest(): PermissionManifest {
  return {
    accountId: 'acc_lead_semiconductor',
    displayName: '陈明轩',
    title: '半导体频道负责人',
    roleBucket: 'lead',
    roleTierLabel: '频道负责人 (L1)',
    contextId: 'channel:semiconductor',
    tier: 'L1_CHANNEL',
    manifestVersion: 2,
    memoryNamespace: 'channel:semiconductor',
    dataScope: {
      level: 'channel',
      channelIds: ['semiconductor'],
      canViewGlobalMetrics: false,
      canViewAuditLog: false,
    },
    capabilities: [
      'analytics.channel.read',
      'sandbox.view',
      'sandbox.demo_seat',
      'pdca.channel.execute',
      'seminar.invite_expert',
      'seminar.participate',
      'personal.assistant',
    ],
    actionPolicy: {
      'analytics.channel.read': 'L1_AUTO',
      'sandbox.view': 'L1_AUTO',
      'sandbox.demo_seat': 'L1_AUTO',
      'pdca.channel.execute': 'L2_DRAFT',
      'seminar.invite_expert': 'L2_DRAFT',
      'seminar.participate': 'L1_AUTO',
      'personal.assistant': 'L1_AUTO',
    },
    uiProfile: {
      agentName: '半导体 Agent',
      roleTitle: '半导体频道负责人 1+1 搭档 · 晶圆小白熊',
      mascotType: 'channel',
      mascotId: 'semiconductor',
      allowSkinPicker: false,
      allowedTabs: ['feed', 'chat', 'pdca', 'skills', 'brain'],
      defaultQuickPrompts: ['播报半导体频道近 4 天访问趋势'],
    },
  };
}

describe('useAgentPermissions & DataScope gating (Phase 1)', () => {
  afterEach(() => {
    resetPermissionsForTest();
    useXiaoJia().resetForTest();
  });

  it('enforces route access and landing paths across L0 / L1 / L2 roles', () => {
    // L0 Admin
    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
    expect(canAccessPath('/admin/agent-permissions')).toBe(true);
    expect(canAccessPath('/management')).toBe(true);
    expect(canAccessPath('/agent-sandbox')).toBe(true);
    expect(defaultLandingPath()).toBe('/management');

    // L1 Channel Lead
    setManifestForTest(buildChannelLeadManifest(), { hubOnline: true });
    expect(canAccessPath('/admin/agent-permissions')).toBe(false);
    expect(canAccessPath('/management')).toBe(false);
    expect(canAccessPath('/agent-sandbox')).toBe(true);
    expect(canAccessPath('/channels')).toBe(true);
    expect(canAccessPath('/community')).toBe(true);
    expect(defaultLandingPath()).toBe('/agent-sandbox');

    // L2 Regular Member
    setManifestForTest(buildMemberManifest(), { hubOnline: true });
    expect(canAccessPath('/admin/agent-permissions')).toBe(false);
    expect(canAccessPath('/agent-sandbox')).toBe(false);
    expect(canAccessPath('/management')).toBe(false);
    expect(canAccessPath('/community')).toBe(true);
    expect(defaultLandingPath()).toBe('/community');
  });

  it('enforces Fail-Closed on L3_CONFIRM and L4_FORBIDDEN writes when offline', () => {
    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: true });
    expect(canMutate('pdca.global.manage')).toBe(true);
    expect(canMutate('sandbox.dispatch')).toBe(true);

    // Offline Fail-Closed
    setManifestForTest(buildDefaultAdminManifest(), { hubOnline: false });
    expect(hasCapability('pdca.global.manage')).toBe(true);
    expect(canMutate('pdca.global.manage')).toBe(false);
    expect(canMutate('sandbox.dispatch')).toBe(false);
    expect(canMutate('admin.permissions.manage')).toBe(false);
    // Read-only L1_AUTO remains available in offline read-only cache
    expect(canMutate('personal.assistant')).toBe(true);
  });

  it('prevents global ops alert leaks in useXiaoJia for L2 regular members', async () => {
    setManifestForTest(buildMemberManifest(), { hubOnline: true });
    const xj = useXiaoJia();
    xj.resetForTest();

    // Connectors must not include ops/growth
    expect(xj.connectors.value.map(c => c.id)).not.toContain('conn_ops');
    expect(xj.connectors.value.map(c => c.id)).not.toContain('conn_growth');

    // Static feed/skills/automations filtered for non-ops member
    expect(xj.state.feed.some(f => f.id === 'feed_ops_alert')).toBe(false);
    expect(xj.state.skills.some(s => s.id === 'skill_ops' || s.id === 'skill_kol')).toBe(false);
    expect(xj.state.automations.some(a => a.id === 'auto_ops_patrol')).toBe(false);

    // Asking for ops diagnosis must NOT leak alerts or create growth task approval
    await xj.sendPrompt('诊断当前运营大盘的核心异常频道，帮我起草增长任务');
    const lastMsg = xj.state.messages[xj.state.messages.length - 1]!;
    expect(lastMsg.content).toContain('未授予运营分析大盘权限');
    expect(lastMsg.content).not.toContain('56.0%');
    expect(xj.state.approvals.some(a => a.type === 'createGrowthTask')).toBe(false);
  });
});
