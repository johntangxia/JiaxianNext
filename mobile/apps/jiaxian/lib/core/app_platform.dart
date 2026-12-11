import 'dart:io';

import 'package:flutter/foundation.dart';

/// 跨端平台识别工具（兼容 Web / macOS 单测 / iOS / Android / HarmonyOS）。
/// 严禁在共享 Dart 代码中引用 `TargetPlatform.ohos`（官方 Flutter 3.47.6 无此枚举），
/// 统一通过 `Platform.operatingSystem == 'ohos'` 运行时识别鸿蒙。
class AppPlatform {
  AppPlatform._();

  /// 仅供单元测试覆写 `Platform.operatingSystem`（如设为 `'ohos'` 实测鸿蒙分支）。
  @visibleForTesting
  static String? debugOperatingSystemOverride;

  static String get _os {
    if (debugOperatingSystemOverride != null) {
      return debugOperatingSystemOverride!;
    }
    if (kIsWeb) return 'web';
    return Platform.operatingSystem;
  }

  static bool get isIOS => !kIsWeb && _os == 'ios';
  static bool get isAndroid => !kIsWeb && _os == 'android';
  static bool get isHarmonyOS => !kIsWeb && _os == 'ohos';

  /// 默认四端协同设备角色：`iphone` / `harmony` / `android`。
  static String get defaultDeviceRole {
    if (isIOS) return 'iphone';
    if (isHarmonyOS) return 'harmony';
    return 'android';
  }

  /// 默认绑定频道 Agent：iOS 半导体 / HarmonyOS 终端 / Android 计算。
  static String get defaultAgentId {
    if (isIOS) return 'semiconductor';
    if (isHarmonyOS) return 'terminal';
    return 'compute';
  }

  /// 默认演示账号（对应 417 账号体系真实频道负责人）。
  static String get defaultAccountId {
    if (isIOS) return 'acc_lead_semiconductor';
    if (isHarmonyOS) return 'acc_lead_terminal';
    return 'acc_lead_compute';
  }
}
