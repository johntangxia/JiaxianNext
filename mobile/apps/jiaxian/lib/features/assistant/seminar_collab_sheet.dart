import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_permission_models.dart';
import '../agent_terminal/agent_terminal_screen.dart';

/// 移动端 L1↔L2 课题研讨预研协同紧凑卡片（严格门控：仅 canInviteExpert || canParticipateSeminar 渲染，普通用户 L2 零渲染）。
class SeminarCollabCard extends StatelessWidget {
  const SeminarCollabCard({
    super.key,
    this.onPreResearchOverride,
    this.onSubmitOverride,
  });

  final Future<String?> Function(SeminarInvitation inv)? onPreResearchOverride;
  final Future<String?> Function(SeminarInvitation inv, String finalText)?
      onSubmitOverride;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: AgentHubController.instance,
      builder: (context, _) {
        final hub = AgentHubController.instance;
        final canInvite = hub.manifest.canInviteExpert;
        final canParticipate = hub.manifest.canParticipateSeminar;
        if (!canInvite && !canParticipate) {
          return const SizedBox.shrink();
        }
        final pending = hub.pendingSeminarInviteCount;
        final invs = hub.seminarInvitations;

        return JiaxianCard(
          key: const Key('seminar.collab_card'),
          padding: const EdgeInsets.all(14),
          borderColor: pending > 0
              ? const Color(0xFFEA580C).withValues(alpha: 0.4)
              : JiaxianColors.primary.withValues(alpha: 0.22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '🎓 L1↔L2 课题研讨协同（1+1 预研）',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (pending > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFF3B30),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '$pending 待响应',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                invs.isEmpty
                    ? (canInvite
                        ? '可邀请本领域认证专家个人分身基于私有记忆预研，确认后回传采纳。'
                        : '收到频道研讨邀请后，个人分身将仅基于你的私有记忆生成待确认草稿。')
                    : '最新课题：《${invs.first.topic}》（${invs.first.statusLabel}）',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: JiaxianColors.inkSecondary,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    showSeminarCollabSheet(
                      context,
                      onPreResearchOverride: onPreResearchOverride,
                      onSubmitOverride: onSubmitOverride,
                    );
                  },
                  icon: const Icon(CupertinoIcons.chat_bubble_2_fill, size: 15),
                  label: Text(
                    pending > 0
                        ? '立即打开预研草稿与本人确认回传'
                        : (canInvite ? '发起专家预研 / 查看研讨回传' : '查看我的课题研讨邀请'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

void showSeminarCollabSheet(
  BuildContext context, {
  Future<String?> Function(SeminarInvitation inv)? onPreResearchOverride,
  Future<String?> Function(SeminarInvitation inv, String finalText)?
      onSubmitOverride,
}) {
  final hub = AgentHubController.instance;
  final topicCtrl = TextEditingController();
  final draftCtrls = <String, TextEditingController>{};
  String? selectedExpertId;
  bool loadingExperts = false;
  bool initialized = false;

  AgentTerminalScreen.modalSheetCount.value += 1;
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        if (!initialized) {
          initialized = true;
          Future.microtask(() async {
            await hub.fetchSeminarInvitations();
            if (hub.manifest.canInviteExpert) {
              setSheetState(() => loadingExperts = true);
              final cid = hub.manifest.channelIds.isNotEmpty &&
                      hub.manifest.channelIds.first != '*'
                  ? hub.manifest.channelIds.first
                  : 'semiconductor';
              final list = await hub.fetchChannelExperts(cid);
              if (ctx.mounted) {
                setSheetState(() {
                  loadingExperts = false;
                  selectedExpertId =
                      list.isNotEmpty ? list.first.accountId : null;
                });
              }
            }
          });
        }

        return ListenableBuilder(
          listenable: hub,
          builder: (ctx, _) {
            final invs = hub.seminarInvitations;
            final canInvite = hub.manifest.canInviteExpert;
            final activeChannelId = hub.manifest.channelIds.isNotEmpty &&
                    hub.manifest.channelIds.first != '*'
                ? hub.manifest.channelIds.first
                : 'semiconductor';

            for (final inv in invs) {
              final ctrl = draftCtrls.putIfAbsent(
                inv.id,
                () => TextEditingController(text: inv.draftText),
              );
              if (ctrl.text.isEmpty && inv.draftText.isNotEmpty) {
                ctrl.text = inv.draftText;
              }
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              maxChildSize: 0.92,
              minChildSize: 0.5,
              builder: (_, sc) => Padding(
                padding: EdgeInsets.fromLTRB(
                  10,
                  0,
                  10,
                  MediaQuery.viewInsetsOf(ctx).bottom + 10,
                ),
                child: LiquidGlassSurface(
                  radius: 26,
                  padding: const EdgeInsets.all(16),
                  child: ListView(
                    controller: sc,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              '🎓 L1↔L2 课题研讨协同（1+1 闭环）',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.xmark_circle_fill,
                              size: 22,
                            ),
                            onPressed: () => Navigator.of(ctx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (canInvite) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: JiaxianColors.surfaceGrouped,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '邀请本领域认证专家个人分身预研',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (loadingExperts)
                                const CupertinoActivityIndicator()
                              else if (hub.channelExperts.isNotEmpty)
                                DropdownButton<String>(
                                  isExpanded: true,
                                  value: selectedExpertId ??
                                      hub.channelExperts.first.accountId,
                                  items: [
                                    for (final e in hub.channelExperts)
                                      DropdownMenuItem(
                                        value: e.accountId,
                                        child: Text(
                                          '${e.displayName} · ${e.title}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (v) => setSheetState(
                                    () => selectedExpertId = v,
                                  ),
                                ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: topicCtrl,
                                decoration: InputDecoration(
                                  hintText: '输入跨领域研讨课题…',
                                  isDense: true,
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton(
                                  onPressed: () async {
                                    final expId = selectedExpertId ??
                                        (hub.channelExperts.isNotEmpty
                                            ? hub.channelExperts.first.accountId
                                            : '');
                                    if (expId.isEmpty ||
                                        topicCtrl.text.trim().isEmpty) {
                                      return;
                                    }
                                    final err =
                                        await hub.createSeminarInvitation(
                                      channelId: activeChannelId,
                                      expertAccountId: expId,
                                      topic: topicCtrl.text,
                                    );
                                    if (!ctx.mounted) return;
                                    if (err == null) {
                                      topicCtrl.clear();
                                    }
                                    ScaffoldMessenger.of(ctx).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          err ?? '已向认证专家发出 1+1 预研邀请',
                                        ),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  },
                                  child: const Text('发起专家预研邀请'),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (invs.isEmpty)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 28),
                          child: Center(
                            child: Text(
                              '暂无课题研讨记录',
                              style: TextStyle(
                                fontSize: 13,
                                color: JiaxianColors.inkMuted,
                              ),
                            ),
                          ),
                        ),
                      for (final inv in invs) ...[
                        Container(
                          margin: const EdgeInsets.only(bottom: 10),
                          padding: const EdgeInsets.all(13),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: JiaxianColors.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${inv.channelName}频道 · ${inv.inviterName} → ${inv.expertName}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: JiaxianColors.inkSecondary,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: JiaxianColors.primarySoft,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      inv.statusLabel,
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: JiaxianColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                inv.topic,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                inv.question,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: JiaxianColors.inkSecondary,
                                ),
                              ),
                              if (inv.expertAccountId == hub.accountId &&
                                  inv.isPendingForExpert) ...[
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  key: const Key('seminar.preresearch_btn'),
                                  onPressed: () async {
                                    if (onPreResearchOverride != null) {
                                      final txt =
                                          await onPreResearchOverride(inv);
                                      if (txt != null) {
                                        setSheetState(
                                          () => draftCtrls[inv.id]!.text = txt,
                                        );
                                      }
                                      return;
                                    }
                                    final updated = await hub
                                        .preResearchInvitation(inv.id);
                                    if (updated != null && ctx.mounted) {
                                      setSheetState(() {
                                        draftCtrls[inv.id]!.text =
                                            updated.draftText;
                                      });
                                    }
                                  },
                                  icon: const Icon(
                                    CupertinoIcons.sparkles,
                                    size: 14,
                                  ),
                                  label: const Text('个人分身基于私有记忆预研'),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: draftCtrls[inv.id],
                                  maxLines: 4,
                                  style: const TextStyle(fontSize: 12.5),
                                  decoration: InputDecoration(
                                    hintText: '编辑预研观点（本人确认前绝不外发公域）…',
                                    filled: true,
                                    fillColor: JiaxianColors.surfaceGrouped,
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(10),
                                      borderSide: BorderSide.none,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                SizedBox(
                                  width: double.infinity,
                                  child: FilledButton(
                                    key: const Key('seminar.submit_btn'),
                                    onPressed: () async {
                                      final txt =
                                          draftCtrls[inv.id]!.text.trim();
                                      if (txt.isEmpty) return;
                                      final err = onSubmitOverride != null
                                          ? await onSubmitOverride(inv, txt)
                                          : await hub.submitSeminarResponse(
                                              inv.id,
                                              txt,
                                            );
                                      if (!ctx.mounted) return;
                                      ScaffoldMessenger.of(ctx).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            err ?? '已由本人确认回传至${inv.channelName}研讨室！',
                                          ),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    },
                                    child: const Text('✅ 本人确认回传研讨室'),
                                  ),
                                ),
                              ],
                              if (inv.finalText.isNotEmpty) ...[
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: JiaxianColors.primarySoft
                                        .withValues(alpha: 0.55),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '专家确认观点：${inv.finalText}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      height: 1.45,
                                    ),
                                  ),
                                ),
                                if (inv.status == 'submitted' && canInvite) ...[
                                  const SizedBox(height: 8),
                                  SizedBox(
                                    width: double.infinity,
                                    child: FilledButton(
                                      key: const Key('seminar.adopt_btn'),
                                      onPressed: () async {
                                        final err = await hub
                                            .adoptSeminarResponse(inv.id);
                                        if (!ctx.mounted) return;
                                        ScaffoldMessenger.of(ctx).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              err ??
                                                  '已采纳并沉淀至「${inv.channelName}频道组织资产」记忆！',
                                            ),
                                            behavior: SnackBarBehavior.floating,
                                          ),
                                        );
                                      },
                                      child: Text(
                                        '✅ 采纳入${inv.channelName}频道组织资产',
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    ),
  ).whenComplete(() {
    final next = AgentTerminalScreen.modalSheetCount.value - 1;
    AgentTerminalScreen.modalSheetCount.value = next < 0 ? 0 : next;
  });
}
