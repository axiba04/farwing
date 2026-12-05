# Farwing iOS

Milestone 3 接入 iOS 16+ 的完整远控会话界面，支持 iPhone / iPad、Metal 视频、触控和外接键鼠、虚拟鼠标、输入法 / PC 键盘、批注、文件传输及显示偏好记忆。非远控页面沿用 Milestone 2 的 UU 风格 SwiftUI 界面。

## 通过 GitHub Actions 构建无签 IPA 并自签安装

1. 将本目录与 `.github/workflows/ios-ipa.yml` 推送到自己的 GitHub 仓库。Fork 仓库需要先在 **Actions** 启用工作流。手动触发前，工作流文件须存在于默认分支。
2. 打开 **Actions → iOS unsigned IPA → Run workflow**，选择分支并运行。修改 `ios/**` 或工作流后 push 也会自动触发。
3. 工作流在 `macos-15` 检查 Xcode 16+、执行 FarwingCore 的 `swift test`、生成 Xcode 工程并构建 Release 真机 App。随后校验可执行文件、Info.plist 和 AppIcon，打包标准 `Payload/Farwing.app`。
4. 成功后在该次运行的 **Artifacts** 下载 `Farwing-ios-unsigned`，解开外层 artifact ZIP，得到 **`Farwing-ios-unsigned.ipa`**。产物保留 30 天；打包日志包含体积和 SHA-256。
5. IPA 尚未签名，需要在自己的设备上重新签名安装：
   - **Sideloadly**：安装官方客户端，连接并信任 iPhone / iPad，将 IPA 拖入窗口，选择设备、登录自己的 Apple ID，开始签名安装。支持免费 Apple ID。参见 [Sideloadly 官方说明](https://sideloadly.io/)。
   - **SideStore / AltStore Classic**：先按各自官方教程完成安装和设备配对，再用 App 中的“+”导入 IPA。需要导入 IPA 本体，而不是外层 artifact ZIP。参见 [SideStore 安装指引](https://docs.sidestore.io/docs/installation/install.html)、[SideStore IPA 导入说明](https://docs.sidestore.io/docs/troubleshooting/common-issues)、[AltStore Classic 文档](https://faq.altstore.io/)。

免费账号签名需要定期刷新；设备的信任证书、开发者模式及刷新步骤按所用工具的提示完成。此工作流无需 Apple 开发者证书、签名密钥或 GitHub Secrets，也不会上传到 App Store。

### 默认空 Entitlements 与可选组播权限

默认 `FarwingApp/Resources/Farwing.entitlements` 是合法空字典，便于 Xcode Personal Team、Sideloadly、SideStore / AltStore 使用免费 Apple ID 签名。服务器连接和局域网 IP:端口直连不依赖组播权限；首次访问局域网仍会出现系统隐私授权提示。

UDP 广播发现 / 广播 WoL 受 Apple 的 multicast entitlement 限制。模板 `FarwingApp/Resources/FarwingMulticast.entitlements` 仅供已取得 Apple 批准、且 provisioning profile 含该权限的付费开发者账号使用。参见 [Apple TN3179](https://developer.apple.com/documentation/technotes/tn3179-understanding-local-network-privacy) 和 [multicast entitlement](https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.developer.networking.multicast)。

启用方式：将 `project.yml` 的 `CODE_SIGN_ENTITLEMENTS` 改为 `FarwingApp/Resources/FarwingMulticast.entitlements` 后重新运行 XcodeGen，或在签名构建时覆盖：

```sh
xcodebuild -project ios/Farwing.xcodeproj -scheme Farwing \
  -configuration Release -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=YES CODE_SIGN_STYLE=Automatic DEVELOPMENT_TEAM=<TEAM_ID> \
  CODE_SIGN_ENTITLEMENTS=FarwingApp/Resources/FarwingMulticast.entitlements build
```

只替换文件不会获得该权限；需同时配置已获批的开发者账号和签名描述文件。默认 CI 产物继续使用空 Entitlements。

## 本地工程与测试

在 macOS 安装 Xcode 16+ 和 XcodeGen，从仓库根目录运行：

```sh
swift test --package-path ios/Packages/FarwingCore
xcodegen generate --spec ios/project.yml --project ios
xcodebuild -project ios/Farwing.xcodeproj -scheme Farwing \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build

# 选择本机实际安装的模拟器，执行 App 层 XCTest。
xcodebuild -project ios/Farwing.xcodeproj -scheme Farwing -showdestinations
xcodebuild -project ios/Farwing.xcodeproj -scheme Farwing \
  -destination 'platform=iOS Simulator,id=<simulator-UDID>' CODE_SIGNING_ALLOWED=NO test
```

`project.yml` 使用 Swift 5 语言模式，本地核心包保持 `swift-tools-version: 5.9`。WebRTC 依赖 `stasel/WebRTC` 从 `125.0.0` 起的兼容版本。`.xcodeproj` 由 XcodeGen 生成，不手工维护。

App 测试与核心包测试分开：IPA 工作流按规范执行核心包测试和 App 真机构建；App 层 XCTest 使用上面的模拟器命令执行。

### 静态检查

```sh
node ios/Packages/FarwingCore/Tools/check-swift-syntax.cjs <parser-node_modules> ios
node ios/Packages/FarwingCore/Tools/check-call-labels.mjs ios
node ios/Packages/FarwingCore/Tools/check-app-contracts.mjs
node ios/Packages/FarwingCore/Tools/check-source-audit.test.mjs
```

`parser-node_modules` 需要 `web-tree-sitter@0.20.8` 和 `tree-sitter-wasms@0.1.13`。检查器跳过 `.build` / `build` 等生成目录，覆盖全部 iOS Swift 源文件的多变量属性包装器声明与已知不兼容 iOS 16.0 的 API；另校验 DTO 构造参数顺序、跨包协议类型和常量。源码检查还覆盖 UIView 子类覆盖继承属性、未显式标注 Void 的 rtcAwait，以及已识别的 WebRTC 包装对象身份比较；这些词法检查不能替代编译器。

本阶段开发环境为 Windows，**没有执行 Swift / Xcode 编译、XCTest 或 IPA 打包**。语法树、源码契约、YAML / plist 检查不替代 Apple SDK 类型检查及真机互通验证。工作流在推送后才会执行真实构建。

本阶段实际检查结果：129 个 Swift 文件语法检查、598 处显式 DTO 构造调用和 351 处协议类型 / 常量引用检查均为 0 个发现；30 个源码检查器回归样例通过。两份 YAML、三份 plist / entitlements XML，以及工作流的 6 段 Bash 脚本语法检查通过。新增 25 个 App XCTest，App 层共 77 个、核心包共 404 个 XCTest 方法，尚待 macOS 执行。

## 会话实现边界

- 光标由主机渲染，客户端不叠加本机指针；只为其他参与者绘制小标记。输入统一通过 FarwingCore，串行派发并在后台、失去控制权或关闭界面时释放按键。
- Metal 通过公共 `MTKView` delegate 和 drawable 回调统计已渲染帧，切屏 / 重绑隔离旧回调；SDK 布局不支持采样时返回无数据。计数不作为真实屏幕呈现延迟。
- 显示、HUD 与输入偏好写回全局设置；帧率、画质 / 自定义 Mbps、显示器、分辨率、缩放、填充按设备记忆。仅观看模式遵循主机单光标策略。
- 输入法优先 FPP `input.text`；旧宿主保留 ASCII HID 与有权限时的剪贴板回退。照片 / 视频经 PHPicker、文件经文档选择器导入。下载保存到 `Documents/Farwing/下载-<任务号>/`，可从 App 的“已接收文件”或 iOS“文件”访问。
- 暂停 / 重试保留会话内缓存与断点；隐藏抽屉不会销毁传输。结束会话统一取消。选择“后台继续”返回 Farwing 首页；切换到其他 App 时仅申请系统允许的有限后台时间，到期暂停，回到会话后可继续，未承诺无限后台运行。
- 重启 / 关机使用已有服务器电源接口并统一确认。按本阶段确认，隐藏协议尚未支持的“隐私屏”和“锁定远端本地输入”。
- 继续沿用默认 WebRTC 工厂、H.264 / AV1、8 bit、4:2:0，不引入 HEVC / HDR / 4:4:4。Keychain、严格 ATS、证书固定与设备身份校验沿用核心包。

## Milestone 3 文件清单

新增 `FarwingApp/Sources/Session/`：

- `SessionScreenView.swift`、`SessionViewModel.swift`、`SessionStyle.swift`
- `MetalVideoStage.swift`、`SessionGestureOverlay.swift`、`SessionInputQueue.swift`
- `FloatingToolbarView.swift`、`ControlDrawerView.swift`、`QosHudOverlayView.swift`
- `SessionConfirmDialog.swift`、`KeyboardSheetView.swift`、`PcKeyboardLayout.swift`
- `AnnotationOverlayView.swift`、`FileTransferSheetView.swift`、`SessionTransferManager.swift`

新增其他文件：

- `FarwingApp/Resources/FarwingMulticast.entitlements`
- `FarwingApp/Tests/SessionInteractionTests.swift`：手势判定、缩放胶囊、PC 布局 / HID、下载路径与枚举、传输失败状态、输入队列次序 / 释放 / 取消。
- `Packages/FarwingCore/Tools/swift-source-audit.mjs`
- `Packages/FarwingCore/Tools/check-source-audit.test.mjs`
- `../.github/workflows/ios-ipa.yml`

修改文件：

- `App/FarwingApp.swift`、`App/SessionCoordinator.swift`：repository 注入、后台传输与会话保留 / 恢复。
- `RTC/ControllerSession.swift`、`RTC/StreamDisplayController.swift`：渲染统计、偏好更新及虚拟屏操作接入。
- `UI/AuthViews.swift`、`UI/DevicesViews.swift`、`UI/AssistAndLanViews.swift`、`UI/ProfileViews.swift`、`UI/DownloadsView.swift`、`UI/SettingsView.swift`、`UI/MainTabView.swift`：拆分 11 处多变量 `@State`；下载页支持任务子目录。
- 删除旧占位 `UI/SessionScreenView.swift`，由 `Session/SessionScreenView.swift` 接替。
- `Resources/Farwing.entitlements`、三个既有静态检查脚本及本 README。

上述 `App/`、`RTC/`、`UI/` 路径均位于 `FarwingApp/Sources/`。本阶段未改 Android / Rust，未执行 git commit。

## Android 交互对齐

工具栏改为四边贴边的四按钮快捷栏：点击收起手柄只展开快捷栏，再点击“操作”打开控制中心。控制中心实现方案逐项列出的 18 个页面与逐级返回；显示参数只要求观看权限，画质使用 Mbps 与 MB/分钟流量估算。旋转使用 iOS 16 场景几何请求，退出会话恢复默认方向范围。外设页通过 GameController 感知键鼠，并支持前台持控时捕获鼠标。

画面尺寸优先采用真实解码帧，软键盘坐标转换到当前窗口后计算遮挡；断线卡片支持重新创建结束的会话，卡顿提示消费 QosLagAdvisor。连接状态与延迟中转重协商已接入，receiverId / trackId 绑定保持不变。协助页、设置页与各列表的独立刷新状态同步调整。

本轮新增文件：

- `FarwingApp/Sources/App/OrientationLockController.swift`
- `FarwingApp/Sources/RTC/RelayNegotiationPolicy.swift`
- `FarwingApp/Sources/Session/SessionParityPolicy.swift`
- `FarwingApp/Sources/Session/SessionPeripherals.swift`
- `FarwingApp/Tests/SessionParityTests.swift`

修改范围：`App/FarwingApp` / `SessionCoordinator`，`RTC/ControllerSession` / `RtcObserver`，会话工具栏、抽屉、样式、ViewModel、画面、键盘、输入与 HUD，`UI/DevicesViews` / `AssistAndLanViews` / `ProfileViews` / `SettingsView` / `Components`，核心包输入与工具栏状态机、两份核心测试，以及源码契约检查器。

本轮新增 24 个 XCTest 方法并调整 1 个既有断言；App 层共 96 个、核心包共 409 个方法。静态检查覆盖 134 个 Swift 文件、604 处构造调用、378 处协议类型与常量引用，均无发现；源码检查器 50 个回归样例通过。Windows 本机未运行 XCTest / Xcode 编译，需在 macOS 验证。没有提交或推送代码。
