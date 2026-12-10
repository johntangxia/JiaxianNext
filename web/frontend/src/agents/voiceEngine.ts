/**
 * 稼先多智能体沙盘 · 活泼流畅多音色语音引擎：
 * 1. 优先走本地 edge-tts 神经网络代理（/tts-api/tts），按 27 个角色人设分配不同自然声线，HTML5 Audio 流式播放，永不卡断。
 * 2. 若本地 TTS 服务未启动或离线，自动无缝降级到「方案 A」：屏蔽 macOS 机械音（Eddy/Flo 等）+ 分句防截断队列 + 口语化洗稿。
 */
import { XIAOJIA_ID, type AgentId } from './roster';

export interface VoiceCasting {
  neuralVoice: string;
  neuralRate: string;
  neuralPitch: string;
  fallbackRate: number;
  fallbackPitch: number;
  label: string;
}

const LIVELY_CHANNELS = new Set([
  'trending',
  'videos',
  'live',
  'lab-2012',
  'terminal',
  'ai-learning',
  'overseas',
  'optical',
  'core-net',
  'storage',
  'supply-chain',
]);

const AUTHORITATIVE_CHANNELS = new Set(['strategy', 'ip', 'quality']);

/** 按角色人设分配最贴合的神经网络声线与活力语调 */
export function voiceCastingOf(agentId: AgentId): VoiceCasting {
  if (agentId === XIAOJIA_ID) {
    return {
      neuralVoice: 'zh-CN-XiaoxiaoNeural',
      neuralRate: '+5%',
      neuralPitch: '+2Hz',
      fallbackRate: 1.08,
      fallbackPitch: 1.12,
      label: '晓晓 · 元气总控',
    };
  }
  if (LIVELY_CHANNELS.has(agentId)) {
    return {
      neuralVoice: 'zh-CN-XiaoyiNeural',
      neuralRate: '+6%',
      neuralPitch: '+4Hz',
      fallbackRate: 1.1,
      fallbackPitch: 1.16,
      label: '晓伊 · 活泼萌宠',
    };
  }
  if (AUTHORITATIVE_CHANNELS.has(agentId)) {
    return {
      neuralVoice: 'zh-CN-YunyangNeural',
      neuralRate: '+3%',
      neuralPitch: '+0Hz',
      fallbackRate: 1.04,
      fallbackPitch: 1.02,
      label: '云扬 · 专业洞察',
    };
  }
  return {
    neuralVoice: 'zh-CN-YunxiNeural',
    neuralRate: '+5%',
    neuralPitch: '+2Hz',
    fallbackRate: 1.07,
    fallbackPitch: 1.06,
    label: '云希 · 阳光极客',
  };
}

/** 口语化洗稿器：仅用于语音朗读，消除符号断气与机械念报表感 */
export function normalizeForSpeech(raw: string): string {
  return raw
    .replace(/(\d),(\d{3})/g, '$1$2')
    .replace(/(\d),(\d{3})/g, '$1$2')
    .replace(/\+(\d+(?:\.\d+)?)%/g, '上升百分之$1')
    .replace(/-(\d+(?:\.\d+)?)%/g, '下降百分之$1')
    .replace(/(\d+(?:\.\d+)?)%/g, '百分之$1')
    .replace(/PV\s*\/\s*UV/gi, '浏览量和访客数')
    .replace(/\bPV\b/gi, '浏览量')
    .replace(/\bUV\b/gi, '访客数')
    .replace(/\bAI\b/g, '人工智能')
    .replace(/\bADN\b/g, '自动驾驶网络')
    .replace(/\bICT\b/g, '通信基础设施')
    .replace(/\bROI\b/gi, '投入产出比')
    .replace(/\bVIP\b/gi, '审批')
    .replace(/[「」『』《》【】]/g, '')
    .replace(/×/g, '和')
    .replace(/——/g, '，')
    .replace(/~/g, '到')
    .replace(/\s+/g, ' ')
    .trim();
}

const ROBOTIC_VOICE_BLACKLIST = /\b(eddy|flo|grandma|grandpa|reed|rocko|sandy|shelley|albert|bad news|bahh|bells|boing|bubbles|cellos|good news|jester|organ|superstar|trinoids|whisper|wobble|zarvox)\b/i;

function pickBestBrowserVoice(): SpeechSynthesisVoice | null {
  if (typeof window === 'undefined' || !('speechSynthesis' in window)) return null;
  const voices = window.speechSynthesis.getVoices();
  const zh = voices.filter(v => v.lang.toLowerCase().startsWith('zh') && !ROBOTIC_VOICE_BLACKLIST.test(v.name));
  if (!zh.length) return null;
  const preferred = [
    /xiaoxiao|xiaoyi|yunxi/i,
    /google\s*普通话|google.*zh/i,
    /tingting|meijia|sinji/i,
  ];
  for (const rule of preferred) {
    const match = zh.find(v => rule.test(v.name));
    if (match) return match;
  }
  return zh[0] ?? null;
}

function splitSpeechChunks(text: string): string[] {
  const parts = text
    .split(/(?<=[。！？；\n])/)
    .map(s => s.trim())
    .filter(Boolean);
  return parts.length ? parts : [text];
}

export class SandboxVoiceEngine {
  private currentAudio: HTMLAudioElement | null = null;
  private currentAbort: AbortController | null = null;
  private currentBlobUrl: string | null = null;
  private fallbackTimer: ReturnType<typeof setTimeout> | null = null;
  private sessionSeq = 0;

  constructor() {
    if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
      window.speechSynthesis.getVoices();
      window.speechSynthesis.addEventListener?.('voiceschanged', () => {
        window.speechSynthesis.getVoices();
      });
    }
  }

  stop(): void {
    this.sessionSeq += 1;
    if (this.fallbackTimer) {
      clearTimeout(this.fallbackTimer);
      this.fallbackTimer = null;
    }
    if (this.currentAbort) {
      this.currentAbort.abort();
      this.currentAbort = null;
    }
    if (this.currentAudio) {
      this.currentAudio.onended = null;
      this.currentAudio.onerror = null;
      this.currentAudio.pause();
      this.currentAudio.src = '';
      this.currentAudio = null;
    }
    if (this.currentBlobUrl) {
      URL.revokeObjectURL(this.currentBlobUrl);
      this.currentBlobUrl = null;
    }
    if (typeof window !== 'undefined' && 'speechSynthesis' in window) {
      try {
        window.speechSynthesis.cancel();
      } catch {
        // 忽略取消异常
      }
    }
  }

  async speak(
    agentId: AgentId,
    rawText: string,
    callbacks?: { onStart?: () => void; onEnd?: () => void },
  ): Promise<void> {
    this.stop();
    const seq = this.sessionSeq;
    const spoken = normalizeForSpeech(rawText);
    if (!spoken) {
      callbacks?.onEnd?.();
      return;
    }
    const casting = voiceCastingOf(agentId);

    // 1. 优先尝试本地 edge-tts 神经网络代理（MP3 流式播放，绝不卡断）
    const ok = await this.playNeural(spoken, casting, seq, callbacks);
    if (ok || seq !== this.sessionSeq) return;

    // 2. 自动无缝降级至方案 A（去机械音 + 60ms 缓冲 + 分句连播防截断）
    this.playBrowserFallback(spoken, casting, seq, callbacks);
  }

  private async playNeural(
    text: string,
    casting: VoiceCasting,
    seq: number,
    callbacks?: { onStart?: () => void; onEnd?: () => void },
  ): Promise<boolean> {
    if (typeof fetch === 'undefined' || typeof Audio === 'undefined') return false;
    const controller = new AbortController();
    this.currentAbort = controller;
    const timeout = setTimeout(() => controller.abort(), 5500);
    try {
      const qs = new URLSearchParams({
        text,
        voice: casting.neuralVoice,
        rate: casting.neuralRate,
        pitch: casting.neuralPitch,
      });
      const res = await fetch(`/tts-api/tts?${qs.toString()}`, { signal: controller.signal });
      clearTimeout(timeout);
      if (!res.ok || seq !== this.sessionSeq) return false;
      const contentType = res.headers.get('content-type') ?? '';
      if (!contentType.includes('audio')) return false;
      const blob = await res.blob();
      if (blob.size < 256 || seq !== this.sessionSeq) return false;

      const url = URL.createObjectURL(blob);
      this.currentBlobUrl = url;
      const audio = new Audio(url);
      this.currentAudio = audio;

      return await new Promise<boolean>(resolve => {
        let settled = false;
        const finish = (played: boolean) => {
          if (settled) return;
          settled = true;
          resolve(played);
        };
        audio.onplay = () => {
          if (seq === this.sessionSeq) callbacks?.onStart?.();
          finish(true);
        };
        audio.onended = () => {
          if (seq === this.sessionSeq) {
            callbacks?.onEnd?.();
          }
          finish(true);
        };
        audio.onerror = () => finish(false);
        audio.play().catch(() => finish(false));
      });
    } catch {
      clearTimeout(timeout);
      return false;
    }
  }

  private playBrowserFallback(
    text: string,
    casting: VoiceCasting,
    seq: number,
    callbacks?: { onStart?: () => void; onEnd?: () => void },
  ): void {
    if (typeof window === 'undefined' || !('speechSynthesis' in window)) {
      callbacks?.onEnd?.();
      return;
    }
    const chunks = splitSpeechChunks(text);
    const voice = pickBestBrowserVoice();

    const speakIndex = (idx: number) => {
      if (seq !== this.sessionSeq) return;
      if (idx >= chunks.length) {
        callbacks?.onEnd?.();
        return;
      }
      const utter = new SpeechSynthesisUtterance(chunks[idx]!);
      utter.lang = 'zh-CN';
      utter.rate = casting.fallbackRate;
      utter.pitch = casting.fallbackPitch;
      if (voice) utter.voice = voice;
      if (idx === 0) {
        utter.onstart = () => {
          if (seq === this.sessionSeq) callbacks?.onStart?.();
        };
      }
      utter.onend = () => {
        if (seq === this.sessionSeq) speakIndex(idx + 1);
      };
      utter.onerror = () => {
        if (seq === this.sessionSeq) callbacks?.onEnd?.();
      };
      try {
        window.speechSynthesis.speak(utter);
      } catch {
        callbacks?.onEnd?.();
      }
    };

    // 60ms 缓冲避免 cancel() 后立刻 speak() 导致 Chrome/Safari 吞字卡顿
    this.fallbackTimer = setTimeout(() => {
      this.fallbackTimer = null;
      speakIndex(0);
    }, 60);
  }
}
