import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/liquid_glass_theme.dart';
import 'community_avatar.dart';

enum _RoundtableStage { idle, clustered, invited, extracted, approved }

class AiRoundtableCard extends StatefulWidget {
  const AiRoundtableCard({
    super.key,
    required this.postTitle,
    required this.commentCount,
    this.onExpertsJoined,
  });

  final String postTitle;
  final int commentCount;
  final ValueChanged<List<String>>? onExpertsJoined;

  @override
  State<AiRoundtableCard> createState() => _AiRoundtableCardState();
}

class _AiRoundtableCardState extends State<AiRoundtableCard> {
  _RoundtableStage _stage = _RoundtableStage.idle;

  int get _displayCount => widget.commentCount < 82 ? 82 : widget.commentCount;

  void _advance(_RoundtableStage next) {
    HapticFeedback.selectionClick();
    setState(() => _stage = next);
    if (next == _RoundtableStage.invited) {
      widget.onExpertsJoined?.call(const [
        '段明哲 · 制造部：采用真空钎焊 + 氦质谱微漏全检方案，200kW 微流道冷板量产气密良率稳达 99.4%。',
        '齐衡远 · 知识产权部：交叉检索全球液冷互联专利，标出 3 项高价值系统级专利空白点。',
      ]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6FBFF), Color(0xFFEAF4FF)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.28)),
      ),
      child: _stage == _RoundtableStage.idle
          ? _buildIdleBanner()
          : _buildStageFlow(),
    );
  }

  Widget _buildIdleBanner() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _pill('✦ AI 主持跨界圆桌辩论', const Color(0xFF007AFF)),
        const SizedBox(height: 8),
        Text(
          '已扫描 $_displayCount 条跨部门评论，检测到 2 个缺位产业视角（制造部、知识产权部）',
          style: const TextStyle(
            fontSize: 13.5,
            height: 1.45,
            fontWeight: FontWeight.w600,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: const Color(0xFF007AFF),
            borderRadius: BorderRadius.circular(999),
            onPressed: () => _advance(_RoundtableStage.clustered),
            child: const Text(
              '✦ 开启 AI 跨界圆桌',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStageFlow() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _pill('✦ AI 跨界圆桌 · 运行中', const Color(0xFF007AFF)),
            const Spacer(),
            GestureDetector(
              onTap: () => _advance(_RoundtableStage.idle),
              child: const Text(
                '重置',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: JiaxianColors.inkMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        // STEP 01
        _stepCard(
          step: 'STEP 01',
          title: '聚类共识与核心分歧',
          child: Column(
            children: [
              _toneBox(
                bg: const Color(0xFFF0FDF4),
                border: const Color(0x4016A34A),
                label: '✓ 已达成共识（2 条）',
                body: '推理稀疏度前馈可削平 3× 功耗波峰；KV-Cache 需分级卸载',
              ),
              const SizedBox(height: 8),
              _toneBox(
                bg: const Color(0xFFFFFBEB),
                border: const Color(0x55F59E0B),
                label: '⚡ 核心分歧（1 条）',
                body: '200kW 冷板微流道在量产装配下的气密良率边界未定',
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        // STEP 02
        _stepCard(
          step: 'STEP 02',
          title: '识别视角盲区 · 定向摇人补位',
          child: _stage == _RoundtableStage.clustered
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '检测到缺位产业：制造部（良率边界）、知识产权部（专利布局）',
                      style: TextStyle(
                        fontSize: 13,
                        color: JiaxianColors.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: CupertinoButton(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        color: const Color(0xFF007AFF),
                        borderRadius: BorderRadius.circular(999),
                        onPressed: () => _advance(_RoundtableStage.invited),
                        child: const Text(
                          '🎯 定向摇人补位（制造 / 知识产权）',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    _expertRow(
                      name: '段明哲',
                      dept: '制造部',
                      body: '真空钎焊 + 氦质谱全检，冷板量产气密良率稳达 99.4%。',
                    ),
                    const SizedBox(height: 8),
                    _expertRow(
                      name: '齐衡远',
                      dept: '知识产权部',
                      body: '标出 3 项高价值系统级液冷专利空白点，建议联合布局。',
                    ),
                  ],
                ),
        ),
        if (_stage.index >= _RoundtableStage.invited.index) ...[
          const SizedBox(height: 10),
          // STEP 03
          _stepCard(
            step: 'STEP 03',
            title: '一键萃取可立项联合预研提案',
            child: _stage == _RoundtableStage.invited
                ? SizedBox(
                    width: double.infinity,
                    child: CupertinoButton(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      color: const Color(0xFF007AFF),
                      borderRadius: BorderRadius.circular(999),
                      onPressed: () => _advance(_RoundtableStage.extracted),
                      child: const Text(
                        '✨ 一键萃取联合预研提案',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '《AI DC 五层能效与液冷良率联合预研提案 v1》',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: JiaxianColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        '5 产业共振 · 挂载 7 篇出处 · 6 位专家署名 · 3周→3天',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF007AFF),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (_stage == _RoundtableStage.approved)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '✅ 人工已确认提交预研评审 · #PR-2026-0842',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        )
                      else
                        SizedBox(
                          width: double.infinity,
                          child: CupertinoButton(
                            padding: const EdgeInsets.symmetric(vertical: 9),
                            color: Color(0xFF007AFF),
                            borderRadius: BorderRadius.circular(999),
                            onPressed: () =>
                                _advance(_RoundtableStage.approved),
                            child: const Text(
                              '✓ 人工确认并提交预研评审',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ],
    );
  }

  Widget _pill(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget _stepCard({
    required String step,
    required String title,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withValues(alpha: 0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF007AFF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  step,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: JiaxianColors.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          child,
        ],
      ),
    );
  }

  Widget _toneBox({
    required Color bg,
    required Color border,
    required String label,
    required String body,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: JiaxianColors.inkSecondary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            body,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: JiaxianColors.ink,
            ),
          ),
        ],
      ),
    );
  }

  Widget _expertRow({
    required String name,
    required String dept,
    required String body,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: const Color(0xFF007AFF).withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CommunityAvatar(name: name, size: 32),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '$name · $dept',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: JiaxianColors.ink,
                      ),
                    ),
                    const Spacer(),
                    const Text(
                      '✓ 已补位',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF059669),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.4,
                    color: JiaxianColors.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
