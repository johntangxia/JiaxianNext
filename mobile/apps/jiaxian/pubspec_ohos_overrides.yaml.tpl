# HarmonyOS 临时插件覆写模板（由 mobile/scripts/build_ohos.sh 在构建期自动写入 mobile/pubspec_overrides.yaml，
# 构建结束后自动删除并还原 mobile/pubspec.lock，确保 iOS / Android 官方 Flutter 3.47.6 零污染）。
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
