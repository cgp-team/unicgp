# UniCGP · 乡邮智联

“乡邮智联”跨平台客户端的开发仓库。主线是“农户卖得出，居民买得到，班车送得达”，围绕农产品电商、AI 导购与班次交付构建。应用使用 Flutter 开发，目标平台为 Android、iOS、HarmonyOS 5.0.5+（API 17）及最新 HarmonyOS 版本；`UniCGP` 仅作为仓库和工程标识。开发顺序与验收标准见 [开发计划](docs/development-plan.md)。

## 当前产品形态

当前为内置数据版本，不依赖服务器。商品、价格、库存、班次和商品图片均随应用内置；它们用于演示规则，不代表已核验的供给或真实运营线路。支付、退款与到站通知均为本地演示，不发生真实资金变动，也不发送远程推送。演示说明与角色入口集中在“我的 → 关于”，工作区右上角也可进入。

| 角色 | 账号 | 工作区 |
| --- | --- | --- |
| 客户 | `13800138000` | 选购、结算、订单与售后 |
| 司机 | `13900139000` | 班次、交接与凭证 |
| 农户 | `13700137000` | 商品、采摘批次与备货 |
| 站点 | `13600136000` | 班次规则、交接、自提与退款 |
| 合作农户 | `13500135000` | 独立商品与子订单备货 |

五个演示账号的密码均为 `123456`，短信验证码为 `123456`。

## 已实现功能

- 商品规格、价格与采摘批次；购物车数量修改、移除、库存提示与统一结算。
- 按商品、自提点、日期、截单、容量与运价规则报价；临近截单、无可用班次与库存冲突提示。
- 一笔订单按农户拆分子订单，15 分钟锁单及超时释放；演示支付、取消、退款审核与库存和容量释放。
- 农户商品上架/编辑、接单、缺货拒绝和备货；站点支持指定日期、起讫站、运行日、截单、到站、容量、运价和停运维护，以及交接、到站、核验码粘贴识别自提和退款审核；日期、时间使用系统选择器。
- 商品详情显示班次、自提点与取货期限，订单卡显示数量与自提点，批次以可读名称展示；AI 入口固定在页面工具位，不遮挡商品价格。
- 客户订单时间线、自提凭证与退款/售后文字申请；Android、iOS 支持图片凭证，鸿蒙使用文字申请。订单与库存占用、地址、寄件、班次和消息已读在本机版本化保存，重启后恢复。
- 本地规则导购按需求日期、产地、品类与自提点筛选真实内置商品及班次，展示规格、库存、截单、到站和运费；用户确认后才加购。家庭组单复用同一结算流程。
- 客户、司机、农户与站点的固定账号、快捷登录、角色路由守卫及演示角色切换。农户、站点和司机工作台右上角提供“用户页”入口，退出登录统一在各角色用户页完成，工作台首屏不放置退出按钮。
- 寄件辅助、公交查询、收藏、消息、地址、偏好、资料、图片预览、系统分享、深色与大字模式。
- 司机班次发车/完成、购物订单按 `shiftId` 关联班次并随班次推进、逐单装车/到站、寄件装车/妥投凭证、排班与交接凭证；相关任务和凭证在本机恢复，收益页按已完成订单运费提供非结算参考。
- 鸿蒙原生导航、设置开关和司机菜单，运单服务卡片、系统意图、深链与 Live View Kit 接入。

P0–P3 的本地演示功能与后续真实服务边界见 [开发计划](docs/development-plan.md)。相机扫码尚未接入，当前自提采用订单号和核验码手工输入。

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

当前静态分析、85 项 Flutter 自动化测试通过。Android 与鸿蒙交易功能已完成模拟器构建与验收：

`build/app/outputs/flutter-apk/app-debug.apk`

Android 17 模拟器已实测 AI 导购组单、12 件商品统一结算 ¥461.10、演示支付、农户备货、司机装车/到站、站点交接/到站、自提核销、退款审核及重启恢复。退款后班次容量释放为 0/60，司机交接凭证在重启后正确恢复，验收后已重置演示数据。补充复核确认班次起讫站与指定日期编辑可保存并恢复，收益参考按已完成订单运费计算且明确标注非结算金额。

iOS 已在 Xcode 27.3 和 iPhone 17 Pro（iOS 27.3）模拟器上完成冷启动、客户快捷登录、PHPicker 取消与实图选择、图片回显及系统分享取消验证；原生底栏已验证四标签切换、Flutter 快捷入口反向同步、商城分类状态保留和深浅色切换。

本轮模拟器已实际走通 AI 导购可达匹配、确认加购、多农户统一结算、演示支付、两户农户备货、站点交接/到站、自提核销和退款审核。测试订单合计 ¥53.30，退款后班次占用由 2/24 释放为 0/24；验收后已重置本机演示数据。农户/站点工作区白屏已修复，原生容器保持 Flutter 控制器挂载，底栏显隐不再替换容器。iOS 18.7 真机回退和免费签名安装仍待验证，产物为：

`build/ios/iphonesimulator/Runner.app`

HarmonyOS SDK 26、ohpm 和 hvigor 已通过 doctor。本轮 x64 debug HAP 已构建并安装到 `nova 15 Pro`（API 21）模拟器，实测导购、结算、支付、农户备货、司机装车/到站、站点交接/到站、自提核销和退款审核，交接凭证在重启后恢复；退款后班次容量由 12/60 释放为 0/60，验收后已重置演示数据。补充复核确认新增起讫站和指定日期字段可正常保存。arm64 HAP 为既有构建产物，Form Kit 配置和三个 `@InsightIntentLink` 注册文件已检查包内内容：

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
