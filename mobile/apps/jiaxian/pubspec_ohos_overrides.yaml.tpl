# HarmonyOS 临时插件覆写模板（由 mobile/scripts/build_ohos.sh 在构建期自动写入 mobile/pubspec_overrides.yaml，
# 构建结束后自动删除并还原 mobile/pubspec.lock，确保 iOS / Android 官方 Flutter 3.47.6 零污染）。
# 阶段 1 + 阶段 2 完整覆盖：shared_preferences_ohos + path_provider_ohos + audioplayers_ohos + flutter_local_notifications (ohos)
dependency_overrides:
  shared_preferences:
    git:
      url: https://gitcode.com/openharmony-tpc/flutter_packages.git
      path: packages/shared_preferences/shared_preferences
      ref: oh-3.47.7-dev
  shared_preferences_ohos:
    git:
      url: https://gitcode.com/openharmony-tpc/flutter_packages.git
      path: packages/shared_preferences/shared_preferences_ohos
      ref: oh-3.47.7-dev
  path_provider:
    git:
      url: https://gitcode.com/openharmony-tpc/flutter_packages.git
      path: packages/path_provider/path_provider
      ref: oh-3.47.7-dev
  path_provider_ohos:
    git:
      url: https://gitcode.com/openharmony-tpc/flutter_packages.git
      path: packages/path_provider/path_provider_ohos
      ref: oh-3.47.7-dev
  audioplayers:
    git:
      url: https://gitcode.com/openharmony-sig/flutter_audioplayers.git
      path: packages/audioplayers
      ref: br_6.8.1_ohos_dev
  audioplayers_platform_interface:
    git:
      url: https://gitcode.com/openharmony-sig/flutter_audioplayers.git
      path: packages/audioplayers_platform_interface
      ref: br_6.8.1_ohos_dev
  audioplayers_ohos:
    git:
      url: https://gitcode.com/openharmony-sig/flutter_audioplayers.git
      path: packages/audioplayers_ohos
      ref: br_6.8.1_ohos_dev
  flutter_local_notifications:
    git:
      url: https://gitcode.com/openharmony-sig/fluttertpc_flutter_local_notifications.git
      path: flutter_local_notifications
      ref: br_v19.5.0_ohos
