# Generated application

显示名、native IDs、能力与持久化 namespace 见 app.manifest.json。
由 tools/platform.py create 生成；两个 Tab 和业务状态由此 App 负责，公共能力通过包公开入口使用。

从仓库根执行 tools/flutterw pub get 后，在本 App cwd 执行 ../../tools/flutterw analyze 与 ../../tools/flutterw test。
使用 python3 tools/platform.py run --app jiaxian --device DEVICE_ID；地图 App 还需显式 --region 和 --mode。
构建使用 platform.py build --app jiaxian --target android-debug 或 ios-simulator-debug。

图库/分享、真实地图 Key、真机权限和系统操作需单独验收；编译和 smoke 不代表这些外部能力通过。
