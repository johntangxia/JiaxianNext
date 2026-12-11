import { describe, expect, it } from 'vitest';
import type { DeviceRole, MultiDeviceRoomState } from './multiDeviceClient';
import type { PdcaLoop } from './pdcaClient';

describe('HarmonyOS 4-device protocol compatibility', () => {
  it('supports both legacy 3-device and upgraded 4-device MultiDeviceRoomState snapshots', () => {
    const roles: DeviceRole[] = ['mac', 'iphone', 'android', 'harmony'];
    expect(roles).toContain('harmony');

    const threeDeviceSnap: MultiDeviceRoomState = {
      seq: 1,
      lanIp: '192.168.100.104',
      scenarioId: 'l1',
      scenarioGroup: 'ops',
      partnerRole: 'ops',
      participants: ['semiconductor', 'compute'],
      scenarios: [],
      phase: 'idle',
      iphoneChecked: false,
      androidChecked: false,
      androidChoice: null,
      decision: null,
      iphoneAcked: false,
      androidAcked: false,
      devices: {
        mac: { online: true, agentId: 'xiaojia', autoPilot: false },
        iphone: { online: true, agentId: 'semiconductor', autoPilot: false, partnerName: '陈明轩', partnerMode: 'human' },
        android: { online: true, agentId: 'compute', autoPilot: false, partnerName: '周毅', partnerMode: 'human' },
      },
      prompts: {
        mac: { title: '待命', body: '', buttons: [] },
        iphone: { title: '待命', body: '', buttons: [] },
        android: { title: '待命', body: '', buttons: [] },
      },
      messages: [],
    };
    expect(threeDeviceSnap.devices.harmony).toBeUndefined();

    const fourDeviceSnap: MultiDeviceRoomState = {
      ...threeDeviceSnap,
      harmonyAcked: true,
      harmonyJoined: true,
      devices: {
        ...threeDeviceSnap.devices,
        harmony: { online: true, agentId: 'terminal', autoPilot: false, partnerName: '叶明瑶', partnerMode: 'human' },
      },
      prompts: {
        ...threeDeviceSnap.prompts,
        harmony: { title: '在岗值守中', body: '鸿蒙端值守', buttons: [{ id: 'ack', label: '确认签收', tone: 'primary' }] },
      },
    };
    expect(fourDeviceSnap.devices.harmony?.online).toBe(true);
    expect(fourDeviceSnap.devices.harmony?.agentId).toBe('terminal');
    expect(fourDeviceSnap.prompts.harmony?.buttons).toHaveLength(1);
  });

  it('supports optional harmonyAcked on PdcaLoop without breaking existing fields', () => {
    const loop: PdcaLoop = {
      id: 'pdca-1',
      cycle: 1,
      stage: 'do',
      sourcePage: '/management',
      sourceLabel: '管理者看板',
      title: '半导体修复',
      signal: '浏览下滑',
      primaryAgent: 'semiconductor',
      peerAgent: 'compute',
      planSummary: '互推',
      metricLabel: '浏览',
      baselineValue: 1000,
      targetValue: 1150,
      targetHint: '+15%',
      currentValue: 1000,
      checkMode: null,
      checkPassed: null,
      checkNote: '',
      actResult: '',
      playbookSaved: false,
      iphoneAcked: true,
      androidAcked: true,
      harmonyAcked: false,
      createdAt: 1,
      updatedAt: 1,
    };
    expect(loop.harmonyAcked).toBe(false);
  });
});
