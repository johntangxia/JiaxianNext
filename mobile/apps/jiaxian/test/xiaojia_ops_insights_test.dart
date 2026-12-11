import 'dart:convert';
import 'dart:io';

import 'package:app_foundation/app_foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jiaxian/data/jiaxian_models.dart';
import 'package:jiaxian/data/jiaxian_store.dart';
import 'package:jiaxian/features/assistant/xiaojia_models.dart';
import 'package:jiaxian/features/assistant/xiaojia_ops_insights.dart';
import 'package:jiaxian/features/assistant/xiaojia_store.dart';
import 'package:jiaxian/features/assistant/xiaojia_workbench_screen.dart';

const _dataDir = 'assets/community_data';

List<OpsPostStat> _loadRealPostStats() {
  final manifest = jsonDecode(
    File('$_dataDir/manifest.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final out = <OpsPostStat>[];
  for (final key in (manifest['channels'] as List).cast<String>()) {
    final list = jsonDecode(
      File('$_dataDir/$key.json').readAsStringSync(),
    ) as List<dynamic>;
    for (final item in list.whereType<Map<String, dynamic>>()) {
      out.add(OpsPostStat.fromJson(key, item));
    }
  }
  return out;
}

Map<String, dynamic> _loadSnapshot() =>
    jsonDecode(File('$_dataDir/ops_snapshot.json').readAsStringSync())
        as Map<String, dynamic>;

OpsBoardFacts _factsFrom(Map<String, dynamic> snap) => OpsBoardFacts(
  totals: snap['totals'] as Map<String, dynamic>,
  visits: ((snap['visitFlow'] as Map<String, dynamic>)['visits'] as List)
      .whereType<Map<String, dynamic>>()
      .toList(),
  kolTop: (snap['kolTop'] as List).whereType<Map<String, dynamic>>().toList(),
  usersTop: (snap['usersTop'] as List)
      .whereType<Map<String, dynamic>>()
      .toList(),
  openAlertCount: 2,
  openAlertChannels: const ['无线', '服务软件'],
  doingTaskCount: 1,
  totalTaskCount: 3,
);

void main() {
  group('classifyXiaoJiaIntent', () {
    test('routes ops skills and keeps legacy scenarios', () {
      expect(classifyXiaoJiaIntent('解读当前看板'), XiaoJiaIntent.opsBoardExplain);
      expect(
        classifyXiaoJiaIntent('诊断频道异常：对比全部频道前后两个等长窗口的浏览量'),
        XiaoJiaIntent.channelAnomaly,
      );
      expect(
        classifyXiaoJiaIntent('生成全频道晨报：各频道浏览涨跌 Top 3'),
        XiaoJiaIntent.allChannelBrief,
      );
      expect(
        classifyXiaoJiaIntent('生成运营周报并归档到产物库'),
        XiaoJiaIntent.weeklyReport,
      );
      // Every ops quick-skill chip maps to a dedicated intent.
      expect(
        XiaoJiaOpsInsights.opsSkills
            .map((s) => classifyXiaoJiaIntent(s.prompt))
            .toList(),
        [
          XiaoJiaIntent.opsBoardExplain,
          XiaoJiaIntent.channelAnomaly,
          XiaoJiaIntent.allChannelBrief,
          XiaoJiaIntent.weeklyReport,
        ],
      );

      // Legacy routes are unchanged.
      expect(
        classifyXiaoJiaIntent('帮我把这段零散笔记整理成一篇发到计算频道的专栏草稿'),
        XiaoJiaIntent.draft,
      );
      expect(
        classifyXiaoJiaIntent('诊断当前运营大盘的核心异常频道，给出三选一处置方案并帮我起草增长任务'),
        XiaoJiaIntent.opsDiagnosis,
      );
      expect(
        classifyXiaoJiaIntent('帮我起草一条针对无线频道的约稿增长任务'),
        XiaoJiaIntent.opsDiagnosis,
      );
      expect(
        classifyXiaoJiaIntent('帮我生成一份本周稼先社区经营周报并归档到产物库'),
        XiaoJiaIntent.weeklyReport,
      );
      expect(
        classifyXiaoJiaIntent('把我收藏夹和社区里关于万卡训练与 Agent 工作流的核心帖子做个横向对比表'),
        XiaoJiaIntent.compare,
      );
      expect(
        classifyXiaoJiaIntent('帮我生成今天的 3 分钟稼先晨报'),
        XiaoJiaIntent.morningBrief,
      );
      expect(classifyXiaoJiaIntent('昇腾'), XiaoJiaIntent.general);
    });
  });

  group('XiaoJiaOpsInsights', () {
    test('district grouping and labels', () {
      expect(XiaoJiaOpsInsights.districtOf('2012'), '战略与研究');
      expect(XiaoJiaOpsInsights.districtOf('compute'), 'ICT基础设施');
      expect(XiaoJiaOpsInsights.districtOf('ai-learning'), '云与AI');
      expect(XiaoJiaOpsInsights.districtOf('smart-car'), '终端与汽车');
      expect(XiaoJiaOpsInsights.labelOf('devices'), '终端');
      expect(XiaoJiaOpsInsights.labelOf('cloud-core'), '云核');
      expect(XiaoJiaOpsInsights.fmtInt(115147), '115,147');
      expect(XiaoJiaOpsInsights.fmtPct(-35.6), '-35.6%');
      expect(XiaoJiaOpsInsights.fmtPct(35), '+35.0%');
    });

    test('equal windows ending at the latest publish day (synthetic)', () {
      OpsPostStat p(String ch, String day, int views) => OpsPostStat(
        channelKey: ch,
        publishedAt: '${day}T08:00:00',
        views: views,
        likes: 1,
        replies: 0,
      );
      // span = 5 days (01..05) -> N = 2; early = 02..03, late = 04..05.
      final r = XiaoJiaOpsInsights.computeChannelWindows([
        p('compute', '2026-12-01', 999), // outside both windows
        p('compute', '2026-12-02', 100),
        p('compute', '2026-12-05', 300),
        p('storage', '2026-12-03', 200),
        p('storage', '2026-12-04', 100),
        p('datacom', '2026-12-02', 100),
        p('datacom', '2026-12-04', 80),
      ])!;
      expect(r.halfDays, 2);
      expect(r.earlyLabel, '12-02~12-03');
      expect(r.lateLabel, '12-04~12-05');
      expect(r.largestDrop.key, 'storage');
      expect(r.largestDrop.changePct, -50.0);
      expect(r.largestDrop.lateSilentDays, 1);
      expect(r.peerDrop!.key, 'datacom');
      expect(r.biggestRiser.key, 'compute');
      expect(r.biggestRiser.changePct, 200.0);
      expect(XiaoJiaOpsInsights.computeChannelWindows(const []), isNull);
    });

    test('real bundled data: largest drop, same-district peer, riser', () {
      final r = XiaoJiaOpsInsights.computeChannelWindows(_loadRealPostStats())!;
      expect(r.channels.length, 22);
      expect(r.halfDays, 4);
      expect(r.earlyLabel, '11-30~12-03');
      expect(r.lateLabel, '12-04~12-07');

      final drop = r.largestDrop;
      expect(drop.key, '2012');
      expect(drop.earlyViews, 1792);
      expect(drop.lateViews, 1154);
      expect(drop.changePct, -35.6);

      final peer = r.peerDrop!;
      expect(peer.key, 'overseas');
      expect(peer.district, '战略与研究');
      expect(peer.changePct, -35.2);

      final riser = r.biggestRiser;
      expect(riser.key, 'compute');
      expect(riser.earlyViews, 1502);
      expect(riser.lateViews, 2028);
      expect(riser.changePct, 35.0);

      expect(r.topRisers(3).map((c) => c.label), ['计算', '终端', '无线']);
      expect(r.topFallers(3).map((c) => c.label), ['2012', '海外研究所', '知识产权']);

      final anomaly = XiaoJiaOpsInsights.channelAnomalyText(r);
      expect(anomaly, contains('2012（战略与研究）1,792 → 1,154'));
      expect(anomaly, contains('-35.6%'));
      expect(anomaly, contains('海外研究所'));
      expect(anomaly, contains('计算（ICT基础设施）1,502 → 2,028'));
      expect(anomaly, contains('子智能体'));
      expect(anomaly, contains('多智能体协同沙盘'));

      final brief = XiaoJiaOpsInsights.allChannelBriefText(r);
      expect(brief, contains('上涨 Top 3'));
      expect(brief, contains('下滑 Top 3'));
      expect(brief, contains('+35.0%'));
      expect(brief, contains('知识产权'));

      expect(
        XiaoJiaOpsInsights.weeklyOpsSection(r, tabTitle: '总览趋势'),
        contains('频道真实浏览涨跌'),
      );
      expect(XiaoJiaOpsInsights.channelAnomalyText(null), contains('尚未加载'));
    });

    test('explainBoard covers all 6 ops tabs with real numbers', () {
      final facts = _factsFrom(_loadSnapshot());
      final w = XiaoJiaOpsInsights.computeChannelWindows(_loadRealPostStats());
      String explain(String? id) =>
          XiaoJiaOpsInsights.explainBoard(id, facts, windows: w);

      expect(explain('management'), contains('管理者看板'));
      expect(explain('management'), contains('115,147'));
      expect(explain('management'), contains('2012'));
      expect(explain('overview'), contains('总览趋势'));
      expect(explain('overview'), contains('97.7'));
      expect(explain('visit-flow'), contains('访问流向'));
      expect(explain('visit-flow'), contains('332 次访问会话'));
      expect(explain('visit-flow'), contains('直接访问 72 次'));
      expect(explain('channels'), contains('频道与竞赛'));
      expect(explain('channels'), contains('战略与研究'));
      expect(explain('people'), contains('人群360'));
      expect(explain('people'), contains('1,181'));
      expect(explain('growth'), contains('增长与KOL'));
      expect(explain('growth'), contains('闫佳宇'));
      // Unknown / missing tab falls back to the management board.
      expect(explain(null), contains('管理者看板'));
      expect(
        XiaoJiaOpsInsights.explainBoard('growth', const OpsBoardFacts()),
        contains('尚未加载'),
      );
    });
  });

  group('XiaoJiaStore ops capabilities', () {
    test('ops context + 4 ops skills grounded in real data', () async {
      final backend = MemoryLocalStore();
      final jiaxian = await JiaxianStore.load(backend: backend);
      final xj = await XiaoJiaStore.load(jiaxian: jiaxian, backend: backend);
      addTearDown(() {
        xj.dispose();
        jiaxian.dispose();
      });
      jiaxian.debugSeedOpsData(
        postStats: _loadRealPostStats(),
        snapshot: _loadSnapshot(),
      );

      expect(xj.hasOpsContext, isFalse);
      xj.setOpsContext('visit-flow');
      expect(xj.hasOpsContext, isTrue);
      expect(xj.opsTabTitle, '访问流向');

      await xj.sendUserPrompt('解读当前看板');
      expect(xj.messages.last.text, contains('访问流向'));
      expect(xj.messages.last.text, contains('332'));

      final tasksBefore = jiaxian.growthTasks.length;
      await xj.sendUserPrompt('诊断频道异常');
      final anomaly = xj.messages.last;
      expect(anomaly.text, contains('2012'));
      expect(anomaly.text, contains('多智能体协同沙盘'));
      final approval = xj.approvalById(anomaly.approvalId)!;
      expect(approval.type, XiaoJiaApprovalType.createGrowthTask);
      expect(approval.payload['channelName'], '2012');
      expect(approval.payload['targetValue'], 1792.0);
      final msg = await xj.approveAction(approval.id);
      expect(msg, contains('2012'));
      expect(jiaxian.growthTasks.length, tasksBefore + 1);
      expect(jiaxian.growthTasks.first.channelName, '2012');

      await xj.sendUserPrompt('生成全频道晨报');
      expect(xj.messages.last.text, contains('上涨 Top 3'));

      final artifactsBefore = xj.artifacts.length;
      await xj.sendUserPrompt('生成运营周报并归档到产物库');
      expect(xj.artifacts.length, artifactsBefore + 1);
      expect(xj.messages.last.text, contains('频道真实浏览涨跌'));
      expect(xj.messages.last.text, contains('访问流向'));

      xj.clearOpsContext();
      expect(xj.hasOpsContext, isFalse);
    });
  });

  testWidgets('Workbench shows ops quick-skill chips only with ops context', (
    tester,
  ) async {
    final backend = MemoryLocalStore();
    final jiaxian = await JiaxianStore.load(backend: backend);
    final xj = await XiaoJiaStore.load(jiaxian: jiaxian, backend: backend);
    addTearDown(() {
      xj.dispose();
      jiaxian.dispose();
    });

    await tester.pumpWidget(
      MaterialApp(home: XiaoJiaWorkbenchScreen(store: xj)),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('xiaojia.ops_context')), findsNothing);

    xj.setOpsContext('channels');
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('xiaojia.ops_context')), findsOneWidget);
    expect(find.text('解读当前看板'), findsOneWidget);
    expect(find.text('诊断频道异常'), findsOneWidget);
    expect(find.text('全频道晨报'), findsOneWidget);
    expect(find.text('生成运营周报'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));
  });
}
