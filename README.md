# UniCGP · 掌上客货邮

“掌上客货邮”跨平台客户端的开发仓库。应用使用 Flutter 从零设计，目标平台为 Android、iOS、HarmonyOS 5.0.5+（API 17）及最新 HarmonyOS 版本；`UniCGP` 仅作为仓库和工程标识。

## 当前产品形态

当前为内置数据版本，不依赖服务器。客户和司机使用固定账号，数据与商品图片随应用内置；演示说明集中在应用内“我的 → 关于”，其他页面以实际功能和交互为主。

- 客户：`13800138000` / `123456`
- 司机：`13900139000` / `123456`
- 短信验证码：`123456`

## 已实现功能

- 游客首页、公开商城、可关闭的登录悬浮提示。
- 客户/司机固定账号与快捷登录、会话恢复和退出。
- 商品详情、收藏、数量选择、下单、购物订单、取消订单。
- 智能导购文字/系统语音输入、真实内置农户商品匹配、客货邮路线与配送答复。
- 家庭聚餐场景组单、数量增减、商品移除、人数联动、预算提示、合并运费与组合订单。
- 商品采摘/净重/保存/售后问答与实际批次溯源。
- 售后问题类型、描述、图片凭证、处理中状态与已有申请查看。
- 下单截单、生鲜取货和合并配载提醒。
- 口味与自提点偏好、时令推荐和站内上新提醒。
- 个人资料编辑、Android 系统图片头像、修改本机演示密码与快捷登录联动。
- 寄件货物类型、体积、生鲜标记、照片、地址簿回填、站点交换、费用计算和本地草稿。
- 寄货/购物列表、单号查询、最近查询、复制单号、物流时间线、联运路径与取件二维码。
- 收藏管理、角色快速切换与演示数据重置；资料、偏好、收藏、最近查询、密码和草稿保存在本机。
- 公交线路、经停站、车辆与到站时间。
- 消息全部/未读/寄件/购物筛选、订单事件跳转、地址管理、意见反馈、深色模式、大字模式、关于与开源许可。
- 商品、货物、售后和司机凭证图片支持缩放预览；商品与订单支持系统分享，不支持的平台可复制内容。
- 司机班次发车/完成、装车/妥投凭证、排班、收益、交接凭证和消息。
- 鸿蒙原生导航、设置开关和司机菜单，运单服务卡片、系统意图、深链与 Live View Kit 接入。

功能仍在继续补齐，详细边界见 [开发计划](docs/development-plan.md)。不能把当前版本称为小程序全量功能对齐完成。

## 技术基线

- Flutter `3.41.9`（Android / iOS，iOS 15+）
- Flutter-OH `3.27.4+ohos-1.1.1`
- HarmonyOS Command Line Tools `26.0.1.450`，目标 SDK 26，最低运行版本 `5.0.5(17)`
- Riverpod、go_router；版本锁定在 `pubspec.lock`

## 本地命令

SDK 与缓存位于 `.toolchains/`，启动脚本会自动配置项目级 JDK、Android SDK、HarmonyOS SDK、内置 Node 和 Pub 缓存。

```bat
tool\flutter.bat pub get
tool\flutter.bat analyze
tool\flutter.bat test
tool\flutter.bat build apk --debug
tool\flutter.bat oh build hap --debug --target-platform ohos-arm64
tool\flutter.bat oh build hap --debug --target-platform ohos-x64
```

Git Bash 使用 `bash tool/flutter.sh`，鸿蒙命令使用 `bash tool/flutter.sh oh ...`。Android 的 `pub get` 会移除共享插件清单中的 `ohos` 项，因此鸿蒙打包前应显式执行 `oh pub get`，之后的构建可使用 `--no-pub`。

macOS 的 iOS 模拟器 Debug 构建使用 `bash tool/flutter.sh build ios --simulator --debug`，脚本会优先使用 `/Applications/Xcode.app`；首次构建前需在 Xcode 中接受许可并安装 iOS 模拟器运行时。`tool/prepare_ios_flutter.py` 处理 Flutter 3.41.9 在 Xcode 27.3 下的 `lipo -verify_arch` 多架构调用兼容，启动脚本会自动执行，无需手工修改缓存目录。

iOS 26 及以上使用 SwiftUI 原生 `TabView` 悬浮底栏，由系统提供 Liquid Glass 材质和滚动收起行为；更早系统使用 Flutter Material 底栏，宽屏继续使用导航轨。业务页面仍由同一个 FlutterEngine 和 Flutter 路由管理，原生通道同步四个标签的选中状态与深浅色。

鸿蒙未签名构建会先生成 HAP，再由 Flutter 外层检查签名并退出；未配置签名时以 hvigor 产物为准，无需启用自动签名。新检出环境可复制 `ohos/build-profile.example.json5` 为 `ohos/build-profile.json5`，模板不包含签名，并保留意图注册所需的标准化 URL 配置。物理机需要调试签名时，可只用 DevEco 准备一次材料，随后仍用命令行构建、安装和测试。`ohos/build-profile.json5` 中的本地签名配置不要提交，未配置发布签名。

当前 Flutter-OH 版本在 `useNormalizedOHMUrl` 下需要以命名空间方式导入 `libflutter.so`。`tool/prepare_harmony_native.py` 仅处理该版本归档与已展开依赖中的固定导入语句，`tool/flutter.sh` / `tool/flutter.bat` 的 `oh` 命令会自动执行，无需手工修改缓存目录。该兼容修正已解决 MatePad 上的 Flutter 原生初始化错误。

## 验证与产物

静态分析和 64 项 Flutter 自动化测试、3 项 iOS 原生导航模型测试通过，Android debug APK 已构建；除既有首页、商城、下单和司机流程外，已实测资料与头像、修改密码、寄件草稿恢复、二维码、收藏、消息筛选、系统分享、图片预览、司机凭证和演示重置：

`build/app/outputs/flutter-apk/app-debug.apk`

iOS 已在 Xcode 27.3 和 iPhone 17 Pro（iOS 27.3）模拟器上完成冷启动、客户快捷登录、PHPicker 取消与实图选择、图片回显及系统分享取消验证；原生底栏已验证四标签切换、Flutter 快捷入口反向同步、商城分类状态保留和深浅色切换，产物为：

`build/ios/iphonesimulator/Runner.app`

HarmonyOS SDK 26、ohpm 和 hvigor 已通过 doctor。arm64 与 x64 debug HAP 已构建，Form Kit 配置和三个 `@InsightIntentLink` 注册文件已检查包内内容：

`build/ohos/hap/entry-default-signed.hap`

鸿蒙工程启用 `useNormalizedOHMUrl` 以生成标准意图注册信息，删除该配置会导致意图装饰器无法正确注册。MatePad 使用本地调试签名，API 21 模拟器使用 `ohos/entry/build/default/outputs/default/entry-default-unsigned.hap`。原生光感弹窗已验证，新增导航、卡片、意图和实况窗的设备结果见开发计划。iOS 原生构建仍需 macOS / Xcode。

## 持续集成

`.github/workflows/ci.yml` 在公共 Ubuntu runner 上执行格式化、静态分析、测试和 Android debug 构建。普通 `main` 推送与 PR 不创建 Release。

需要发布演示版本时，先同步 `pubspec.yaml` 中的版本号，再创建并推送对应的版本标签：

```bat
git tag v0.1.0
git push origin v0.1.0
```

标签以 `v` 开头时，CI 通过后自动创建或更新同名 GitHub Release，上传 `unicgp-<版本>-debug.apk`。该文件是内置演示数据的调试安装包，未配置正式发布签名，不等同于应用市场发布版本。重复运行同一标签会覆盖同名 APK，保留已有 Release。

鸿蒙构建依赖项目现有 Flutter-OH、HarmonyOS 工具链与本地签名环境，iOS 需要 macOS / Xcode，两者均保持本地手动构建，不在公共 CI 中运行。

## 设备命令行

模拟器在 DevEco 安装目录的 `tools/emulator` 下启动：

```bat
Emulator -hvd <实例名> -path <实例根目录> -imageRoot <SDK目录>
```

`-path` 指向包含 `<实例名>.ini` 的实例根目录，不是实例子目录；`-imageRoot` 指向包含 `system-image` 的 SDK 根目录。

安装和启动应用（将 `<设备序列号>` 替换为 `hdc list targets` 中的目标）：

```bat
hdc -t <设备序列号> install -r build/ohos/hap/entry-default-signed.hap
hdc -t <设备序列号> shell aa start -A action.system.home -e entity.system.home -a EntryAbility -b com.shanxiang.buspost -m entry
```

模拟器使用未签名包时，安装路径改为 `ohos/entry/build/default/outputs/default/entry-default-unsigned.hap`。截图和点击可使用 `snapshot_display` 与 `uitest`，无需逐步操作 DevEco。
