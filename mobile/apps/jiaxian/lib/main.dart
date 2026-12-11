import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'data/jiaxian_store.dart';
import 'features/agent_terminal/agent_notifications.dart';
import 'features/assistant/xiaojia_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AgentNotificationService.instance.init();
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  final store = await JiaxianStore.load();
  final xiaoJiaStore = await XiaoJiaStore.load(jiaxian: store);
  runApp(JiaxianApp(store: store, xiaoJiaStore: xiaoJiaStore));
}
