import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../design/liquid_glass_surface.dart';
import '../../design/liquid_glass_theme.dart';
import '../agent_terminal/agent_hub_service.dart';
import '../agent_terminal/agent_permission_models.dart';
import '../agent_terminal/agent_terminal_screen.dart';

typedef HitlDecisionCallback = Future<String?> Function(
  String approvalId,
  String decision,
);

/// 跨端 L3_CONFIRM HITL 审批卡片（仅对 L0 管理员渲染，375px 窄屏零溢出）。
class HitlApprovalCard extends StatelessWidget {
  const HitlApprovalCard({
    super.key,
    required this.approvals,
    required this.canOperate,
    this.onDecide,
    this.title = '🛡 L3 高危动作 · 跨端安全审批队列',
  });

  final List<HitlApprovalItem> approvals;
  final bool canOperate;
  final HitlDecisionCallback? onDecide;
  final String title;

  Color _statusBg(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFFEF3C7);
      case 'approved':
        return const Color(0xFFD1FAE5);
      case 'consumed':
        return const Color(0xFFE0F2FE);
      default:
        return const Color(0xFFFEE2E2);
    }
  }

  Color _statusFg(String status) {
    switch (status) {
      case 'pending':
        return const Color(0xFFB45309);
      case 'approved':
        return const Color(0xFF047857);
      case 'consumed':
        return const Color(0xFF0369A1);
      default:
        return const Color(0xFFDC2626);
    }
  }

  Future<void> _handleDecision(
    BuildContext context,
    HitlApprovalItem item,
    String decision,
  ) async {
    final handler = onDecide ??
        (id, dec) => AgentHubController.instance.decideHitlApproval(id, dec);
    final err = await handler(item.id, decision);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          err ??
              (decision == 'approved'
                  ? '已批准执行 #${item.id}，已写入全链路审计日志'
                  : '已驳回 #${item.id} 并拦截执行'),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = approvals.where((a) => a.isPending).length;
    return JiaxianCard(
      key: const Key('hitl.approval_card'),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: JiaxianColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: pendingCount > 0
                      ? const Color(0xFFFEF3C7)
                      : JiaxianColors.surfaceGrouped,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  pendingCount > 0 ? '待审 $pendingCount' : '已清零',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: pendingCount > 0
                        ? const Color(0xFFB45309)
                        : JiaxianColors.inkMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (approvals.isEmpty)
            const Text(
              '暂无跨端 L3 待确认请求。当 Agent 触发跨频道 PDCA 派单或高危写操作时，将同步推送至此与系统消息中心。',
              style: TextStyle(
                fontSize: 12,
                height: 1.45,
                color: JiaxianColors.inkMuted,
              ),
            )
          else
            for (var i = 0; i < approvals.length; i++) ...[
              if (i > 0) const Divider(height: 16),
              _HitlItemTile(
                item: approvals[i],
                canOperate: canOperate,
                statusBg: _statusBg(approvals[i].status),
                statusFg: _statusFg(approvals[i].status),
                onApprove: () => _handleDecision(context, approvals[i], 'approved'),
                onReject: () => _handleDecision(context, approvals[i], 'rejected'),
              ),
            ],
        ],
      ),
    );
  }
}

class _HitlItemTile extends StatelessWidget {
  const _HitlItemTile({
    required this.item,
    required this.canOperate,
    required this.statusBg,
    required this.statusFg,
    required this.onApprove,
    required this.onReject,
  });

  final HitlApprovalItem item;
  final bool canOperate;
  final Color statusBg;
  final Color statusFg;
  final VoidCallback onApprove;
  final VoidCallback onReject;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                item.scope,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: statusBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                item.statusLabel,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: statusFg,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          item.action,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w700,
            color: JiaxianColors.ink,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          '发起：${item.requesterName}（${item.requesterActorType == 'agent' ? 'Agent' : '人类'}）· ${item.payloadSummary.isNotEmpty ? item.payloadSummary : item.actionType}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 11.5,
            color: JiaxianColors.inkSecondary,
          ),
        ),
        if (item.isPending) ...[
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  key: const Key('hitl.approve_btn'),
                  style: FilledButton.styleFrom(
                    backgroundColor: JiaxianColors.primary,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: canOperate ? onApprove : null,
                  icon: const Icon(CupertinoIcons.checkmark_alt, size: 15),
                  label: const Text(
                    '批准执行',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  key: const Key('hitl.reject_btn'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                    side: const BorderSide(color: Color(0xFFFCA5A5)),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    shape: const StadiumBorder(),
                  ),
                  onPressed: canOperate ? onReject : null,
                  icon: const Icon(CupertinoIcons.xmark, size: 14),
                  label: const Text(
                    '驳回',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

/// 弹出跨端 L3_CONFIRM HITL 审批底部弹窗（与 Web 安全审计中心实时同步）。
Future<void> showHitlApprovalSheet(
  BuildContext context, {
  HitlDecisionCallback? onDecide,
}) async {
  AgentTerminalScreen.modalSheetCount.value += 1;
  try {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return SafeArea(
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(ctx).height * 0.78,
            ),
            decoration: const BoxDecoration(
              color: Color(0xFFF7F9FC),
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: ListenableBuilder(
              listenable: AgentHubController.instance,
              builder: (context, _) {
                final hub = AgentHubController.instance;
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.black26,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                      HitlApprovalCard(
                        approvals: hub.pendingApprovals,
                        canOperate: hub.canMutate('admin.permissions.manage'),
                        onDecide: onDecide,
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  } finally {
    final next = AgentTerminalScreen.modalSheetCount.value - 1;
    AgentTerminalScreen.modalSheetCount.value = next < 0 ? 0 : next;
  }
}
