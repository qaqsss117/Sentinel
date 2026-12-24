# 哨兵客户端 UI 更新

## Pixso「加速」主界面

连接首页、服务器选择、连接详情、隐私与设置这四页采用 [Pixso 设计稿](https://pixso.cn/app/design/Tm9dOYK664Y-pVXKWvwpQQ?icon_type=1&page-id=0%3A1) 的布局和绿色配色。手机使用底部导航，桌面窗口宽度达到 700 时显示侧栏，达到 780 时展开文字并使用双栏。套餐、邀请和客服入口在「隐私与设置」的「更多服务」中。

桌面默认窗口为 1200 × 800，实际尺寸受显示器可用区域限制。已调整的窗口会恢复此前保存的尺寸和位置。高度不足 720 时缩小连接按钮和卡片间距。Windows 预览包含标题栏，调试标识位于窗口控制按钮左侧。可在「隐私与设置」的「更多服务」中切换主题。

| Flutter 渲染预览 | 每页逻辑尺寸 |
| --- | --- |
| [手机浅色](pixso/overview-light-390.png) | 390 × 844 |
| [手机深色](pixso/overview-dark-390.png) | 390 × 844 |
| [桌面浅色，未连接](pixso/desktop-834x585-light-off.png) | 834 × 585 |
| [桌面浅色，已连接](pixso/overview-light-834.png) | 834 × 585 |
| [桌面深色，已连接](pixso/overview-dark-834.png) | 834 × 585 |
| [桌面深色](pixso/overview-dark-1200.png) | 1200 × 800 |

截图由组件测试注入模拟数据生成。应用沿用哨兵品牌与系统中文字体，桌面设置根据移动端分组排成两栏。连接指标来自运行时，安全选项对应现有的切换时断开旧连接、覆写 DNS 和启动时自动连接。

## 启动、协议与登录注册

加载页、首次协议确认、登录、注册和重置密码共用 `EntryPage`，侧栏宽度、品牌位置、标题栏和配色与主界面一致，并跟随已保存的主题。内容在标题下方的空间内居中，放不下时改为滚动。

窗口在隐藏状态下完成尺寸、位置和标题栏设置，首帧绘制后才显示。首次启动即为 1200 × 800 居中，之后恢复上次的尺寸和位置。默认尺寸同时写在 `windows/runner/main.cpp` 和 `lib/common/window.dart`，修改时需保持一致。

| 预览 | 浅色 | 深色 |
| --- | --- | --- |
| 桌面 834 × 585 | [加载、协议、登录、注册](pixso/entry-light-834.png) | [加载、协议、登录、注册](pixso/entry-dark-834.png) |

## 隐私与设置的子页面

套餐、购买与支付、邀请、在线客服和设置弹窗共用主界面的配色与字体。设置页和桌面侧栏的账号卡片仅展示账号、套餐和到期信息。订阅链接页面及其复制入口已移除。

| 预览 | 浅色 | 深色 |
| --- | --- | --- |
| 桌面 834 × 585 | [设置和子页](pixso/svc-review-light.png) | [设置和子页](pixso/svc-review-dark.png) |
| 手机 390 × 844 | [设置和子页](pixso/svc-mobile-light.png) | [设置和子页](pixso/svc-mobile-dark.png) |
| 客服与退款提示 | [手机](pixso/support-page-light-390.png) | [桌面](pixso/support-page-dark-834.png) |

客服页在工单区上方固定显示「所有退款24小时内处理，如果无法原路退回，会使用支付宝口令红包」。后台公告、空工单和工单加载失败都不会改变提示内容。空间不足或字号较大时可点击「退款提示」查看全文。

在安装了微软雅黑的 Windows 机器上，从工程根目录执行以下命令可重新生成单页截图，输出到 `build/layout-previews/`。带有返回按钮的购买和客服截图由设置页交互测试生成。

```powershell
flutter test --no-pub --dart-define=CAPTURE_UI=true test/ui/sentinel_screens_test.dart --name 'desktop |pixso-|settings dialogs|refund |(plans|invite|gateway)-(light|dark)-(834|390)'
```

## 实现范围

| 范围 | 实现 |
| --- | --- |
| 设计体系 | `ServicePageTheme`、`VpnPalette` 与 `style.dart` 的卡片、按钮、弹窗、菜单、导航和标题栏；全应用统一绿色视觉 |
| 首页 | 公告、真实运行状态圆环、节点切换、代理模式、流量和到期信息；主内容宽度 ≥900 使用双栏，最大宽度 1200 |
| 导航 | 首页、套餐、客服、邀请四个 StatefulNavigationShell 分支；Android 始终保留主页面底栏，返回键先回首页；Windows ≥1200 展开侧栏文字 |
| 登录注册 | 共用 760 断点的响应式品牌布局，保留输入、密码选项、验证与焦点状态；支持低窗口和键盘避让 |
| 套餐购买 | 自适应套餐网格、周期、优惠券、金额明细和支付方式；购买页为独立详情路由，返回保留套餐列表 |
| 支付 | 支付等待、取消、失败和成功状态使用统一视觉；显式查询与自动查询仍调用原订单 SDK，只有订单状态 3 显示成功；移除未经查询就提示成功的操作 |
| 邀请客服 | 二维码、统计、钱包、佣金记录；桌面工单列表和会话双栏，窄屏会话与历史入口；输入区、发送中与错误提示继承主题 |
| 其他页面 | 订阅详情、节点入口、公告详情、主题菜单、更新提示、协议及高级配置共用主题；公告翻页和关闭按钮支持键盘、语义提示与 48 像素点击区域 |

连接按钮等待命令完成，阻止重复提交，以运行时状态判定是否连接；未导入有效订阅时禁止启动，运行中仍允许停止。主路由实例保持稳定，切换主题不再重建路由；初始化结束后，已登录会话从加载页进入首页，退出登录后进入登录页。首次协议仍在业务初始化前完成。

后端 API、数据模型、VPN 内核、支付协议均未更改。MSIX 的 TUN 和外部更新等限制仍由原有能力判断控制。Android 调试截图运行于 widget 测试宿主，功能开关由测试构建参数决定；截图中的 TUN 不代表 MSIX 会显示该入口。

## 验证方法与边界

截图来自实际生产页面，通过 provider 和 SDK 接口注入固定的套餐、订阅、节点延迟、邀请和工单数据；支付链接使用 `example.invalid`，浏览器启动由测试替身接管。这部分自动化验证没有使用真实账号，没有发送工单、下单或支付，也没有连接实际 VPN。

覆盖 360×800、390×844、850×600、1440×900，以及 360×640、英文和两倍文字缩放。测试检查布局异常、分支草稿状态、详情返回、Android 返回键分发、Windows 窗口变化、主题配置兼容、键盘避让、连接等待和失败、缺失订阅、减少动画、支付查询结果及大字体弹窗。截图以 1.5× 输出，主要深浅截图使用逻辑尺寸 390×844 和 1440×900。

真实 VPN 连接、支付和工单发送未执行；widget 截图不能替代这些联网流程。真机启动时应用自动恢复设备已有会话，并按原有逻辑读取配置、验证会话和导入订阅；真实数据不放入交付截图。

## 复现

在 Sentinel 工程根目录执行（Flutter 3.47.2、Dart 3.13.2）：

```powershell
flutter --no-version-check test --no-pub
flutter --no-version-check test --no-pub --dart-define=CAPTURE_UI=true test/ui/sentinel_screens_test.dart
dart analyze --format machine lib test
flutter --no-version-check build windows --debug --no-pub
flutter --no-version-check build apk --debug --no-pub
```

截图命令在 Windows 从 `C:/Windows/Fonts/msyh.ttc` 加载中文字体。其他系统运行测试不依赖该字体，导出截图时应提供本地中文字体以避免缺字。首次拉取新增依赖需要先运行 `flutter pub get`。

Windows 运行时需保留 EXE 同目录 DLL 和 data 文件夹；APK 使用独立的 `.debug` 应用 ID。这次交付为调试构建验证，未签发发布包或 MSIX 安装包。
