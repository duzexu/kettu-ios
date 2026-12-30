# Kettu iOS 15–17 通用控件查询手册

[适配方案](strategy.md) · [更新与适配计划](plan.md) · [检索与维护](#检索与维护)

**查询方法**　按下表找用途，或用 ⌘F 搜原 API 和兼容符号。也可[在终端检索源码](#检索与维护)。先打开定义，再对照同类页面的调用点。示例中的变量、绑定、回调和子视图均取自原页面，沿用原有修饰器顺序。

**收录范围**　下表给出主应用中可复用的界面和实际调用。文中的版本指源码选择的实现分支。给扩展复用前，先确认文件的目标成员关系及扩展的最低系统版本。主应用、分享、通知服务及本地包从 iOS 15 起支持，小组件扩展从 iOS 17 起支持。

| 要做什么 | 搜原 API | 先查这里 |
|---|---|---|
| 行、组头及电脑标签拖排 | `UIDragInteraction`、`UIDropInteraction`、`UICollectionReusableView` | [跨页选择与拖排](#跨页选择与拖排) · `ListDragReorder`、`DirectDragReorder` |
| 短菜单、长列表搜索及分栏跳转 | `PopButton`、`NavigationLink(value:)` | [跨页选择与拖排](#跨页选择与拖排) · `PickButton`、`RouteRow` |
| 会话原位展开 | `Layout`、`geometryGroup` | [跨页选择与拖排](#跨页选择与拖排) · `GlideLayout`、`LegacyGlideLayout` |
| 主机时差、令牌计数刷新 | `ObservationRegistrar`、`Observable` | [变化通知与观察](#变化通知与观察) · `measuredChanges`、`tokenUnitChanges` |
| 会话与产物顶部渐变、导航栏阴影 | `toolbarBackground`、`UINavigationBarAppearance` | [导航与栏位](#导航与栏位) · `TopBarGround`、`LegacyBackStyle` |
| 市场搜索与分段栏的间距 | `Form`、`contentMargins` | [弹层与列表间距](#弹层与列表间距) · `marketTopMargin`、`marketSearchInset` |
| 主标签、总览与收件箱切换、请求栏、新建和返回 | `TabRole`、`tabViewBottomAccessory`、`backButtonDisplayMode` | [导航与栏位](#导航与栏位) · `RootTabs`、`requestBarInset`、`requestBarAccessory`、`LegacyBackStyle` |
| 数字端口、地址与端口、Bot 聊天改名 | `alert`、`TextField`、`numberPad` | [输入与系统呈现](#输入与系统呈现) · `kettuNameAlert`、`additionalNumber`、`cancel` |
| 窗口共享状态、动态对象、网络拓扑、抽屉与菜单 | `Observation`、`overlay`、`PopButton` | [变化通知与观察](#变化通知与观察) · `observingReads`、`observingProperties` |
| 终端、设备、归档列表和延迟标签 | `Observation`、`ForEach`、`sheet` | [变化通知与观察](#变化通知与观察) · `observingProperties`、`observingReads` |
| 条件工具栏、相邻操作与间隔 | `ToolbarContentBuilder`、`ToolbarSpacer` | [导航与栏位](#导航与栏位) · `kettuToolbarItem`、`kettuTrailingItems` |
| 导航栏右侧圆形图标 | `ToolbarItem(placement: .topBarTrailing)` | [导航与栏位](#导航与栏位) · `KettuTrailingIcon`、`kettuTrailingIcon`、`kettuBarIcon`、`LegacyBarIconLabel` |
| 列表行按压与选中 | `List`、`Form`、`ButtonStyleConfiguration.isPressed` | [表单与卡片](#表单与卡片) · `kettuQuietListRows`、`kettuRowPressed` |
| 时长、倒计时与时间单位 | `Duration.formatted`、`Text(timerInterval:)` | [文字与图标](#文字与图标) · `KettuTimeText`、`LiveInterval` |
| 选区回复、侧聊和表格引用 | `editMenuForTextIn`、`UIMenuController` | [输入与系统呈现](#输入与系统呈现) · `SelectableReplyText`、`ReplyTextCoordinator` |
| 作品卡片、跨电脑列表与延迟弹窗 | `@Observable`、`Binding(get:set:)`、`ForEach` | [变化通知与观察](#变化通知与观察) · `observingReads`、`observingProperties` |
| Markdown 图示、站点图标和引用更新 | `Observation`、`ForEach` | [变化通知与观察](#变化通知与观察) · `observingReads`、`ObservedByKey` |
| 编辑器测高、提及标签和光标 | `ProposedViewSize`、`UITextView.textLayoutManager` | [输入与系统呈现](#输入与系统呈现) · `PlainTextView.measure`、`ComposerChipFragment.drawChips` |
| 按路由值进入电脑、项目或 Bot 子页 | `NavigationLink(value:)` | [导航与栏位](#导航与栏位) · `KettuRouteLink` |
| 标签和值、设置行与辅助字号换行 | `LabeledContent`、`Layout`、`AnyLayout` | [表单与卡片](#表单与卡片) · `KettuLabeledContent`、`SetRow`、`KettuAdaptiveStack` |
| 相册单选、多选及视频导入 | `PhotosPicker`、`PhotosPickerItem` | [输入与系统呈现](#输入与系统呈现) · `kettuPhotosPicker`、`KettuPhotosPicker`、`KettuPhotoItem` |
| 预留行高、收件箱回复及恢复 | `reservesSpace`、`submitLabel(.send)` | [输入与系统呈现](#输入与系统呈现) · `kettuReservedLines`、`InboxReplyFooter` |
| 本地化文案与插值 | `LocalizedStringResource` | [输入与系统呈现](#输入与系统呈现) · `KettuTextResource` |
| 自动增高输入框、输入行数范围 | `TextField(axis: .vertical)`、`lineLimit` | [输入与系统呈现](#输入与系统呈现) · `KettuMultilineField` |
| 网格、跨行标签对齐 | `Grid`、`GridRow` | [换行与自适应布局](#换行与自适应布局) · `KettuGrid`、`KettuGridRow`、`kettuGridColumn` |
| 终端、文件、会话、文件夹或仓库命名 | `alert` 中的 `TextField` | [输入与系统呈现](#输入与系统呈现) · `kettuNameAlert` |
| 普通滚动页下拉刷新 | `ScrollView.refreshable` | [滚动容器与测量](#滚动容器与测量) · `kettuScrollRefreshable` |
| 文字编辑器底色、滚动开关和列表指示器 | `scrollContentBackground`、`scrollDisabled`、`scrollIndicators` | [滚动容器与测量](#滚动容器与测量) · `kettuEditorBackground`、`kettuScrollEnabled`、`kettuHideListIndicators` |
| 标签、工具、附件自动换行 | `WrapLayout`、`BotChipFlow`、`MarketFlow`、`UsageWrap`、`TrailingWrapLayout` | [换行与自适应布局](#换行与自适应布局) · `KettuFlow`、`kettuFlowItem` |
| 宽窄候选、双按钮、徽章限宽、菜单按内容限高 | `ViewThatFits`、`Layout` | [换行与自适应布局](#换行与自适应布局) · `KettuHorizontalFit`、`LegacyMeasuredPair`、`KettuWidthCap`、`MenuCard`、`KettuMenuHeight` |
| 市场发布者、折叠行、路径缩写、画布状态 | `ViewThatFits(in: .horizontal)` | [按序选择宽度](#按序选择宽度) · `KettuHorizontalChoices`、`LegacyHorizontalChoices` |
| 指针标签、评论钉、柱形及图表裁切 | `UnevenRoundedRectangle` | [按序选择宽度](#按序选择宽度) · `KettuUnevenRoundedRectangle` |
| 分栏、图表脚注、候选圆环 | `Layout`、`Group(subviews:)`、`ViewThatFits` | [用量与文档布局](#用量与文档布局) · `LegacyMeasuredItems`、`UsageFoot`、`LegacyUsageWidth` |
| 横滚表格和可选单元格 | `sizeThatFits`、`Layout`、`scrollIndicators` | [用量与文档布局](#用量与文档布局) · `DocumentTableView`、`TableGridLayout` |
| 图表点按、指针和连续圆角 | `onTapGesture(coordinateSpace:)`、`onContinuousHover`、`RectangleCornerRadii` | [用量与文档布局](#用量与文档布局) · `usageTap`、`UsageReader`、`fillUsageBar` |
| 文字淡入与数字更新 | `contentTransition` | [换行与自适应布局](#换行与自适应布局) · `kettuOpacityTransition`、`kettuNumericTransition` |
| 文件预览、主题、图像和按需导出 | `SharePreview`、`ShareLink`、`FileRepresentation` | [系统分享](#系统分享) · `KettuShareLink`、`KettuImageShareLink`、`KettuFileShareLink` |
| 长按菜单中的分享按钮 | `contextMenu(menuItems:preview:)` | [系统分享](#系统分享) · `kettuShareMenu`，定位在原行或卡片 |
| 单个下载链接、文件或纯文本 | `ShareLink(item:)` | [系统分享](#系统分享) · `KettuShareLink` |
| 推入页面、控制返回、隐藏栏或背景 | `NavigationStack`、`navigationDestination`、`toolbarVisibility` | [导航与栏位](#导航与栏位) · `KettuPathStack` |
| 按内容回弹、滑动收键盘、测量高度 | `scrollBounceBehavior`、`scrollDismissesKeyboard`、`onGeometryChange` | [滚动容器与测量](#滚动容器与测量) · `FittingScrollView` |
| 横滑卡片和标签，保留阴影与边距 | `scrollClipDisabled`、`contentMargins(.horizontal,…)` | [滚动容器与测量](#滚动容器与测量) · `KettuHorizontalScroll` |
| 紧凑屏幕保留气泡 | `presentationCompactAdaptation(.popover)` | [弹层与列表间距](#弹层与列表间距) · `kettuPopover` |
| 按住连发、普通按键 | `buttonRepeatBehavior` | [输入与系统呈现](#输入与系统呈现) · `KettuRepeatingButton` |
| 键盘上方的锚点菜单、二级菜单、撤销提示 | `PopState`、`AccessibilityNotification.Announcement` | [页头与基础控件](#页头与基础控件) · `PopButton`、`ToastView` |
| 会话链接确认与菜单、跳到底部动效、头像转场 | `UITextItem`、`CubicKeyframe`、`safeAreaRegions` | [场景专用实现](#场景专用实现) |
| 输入托盘避让键盘 | `safeAreaInset`、`UIKeyboardLayoutGuide.usesBottomSafeArea` | [输入与系统呈现](#输入与系统呈现) · `KeyboardSafeBottomBar`、`usesSystemKeyboardInset` |
| 布局标识变化时调整当前事务 | `transaction(value:_:)` | [变化通知与观察](#变化通知与观察) · `kettuTransaction` |
| 读偏移、判断滚动阶段或单行露出比例 | `onScrollGeometryChange`、`onScrollPhaseChange`、`onScrollVisibilityChange` | [滚动监听与定位](#滚动监听与定位) · `kettuScrollGeometry` |
| 回顶、横向流程图定位、会话贴底、短内容对齐 | `ScrollPosition`、`defaultScrollAnchor` | [滚动监听与定位](#滚动监听与定位) · `KettuScrollPosition`、`scrollTo(x:)`、`kettuScrollAnchors`、`ThreadListScroller` |
| 显示设置分组、通栏、脚注、卡片分隔线 | `ContainerValues`、`Group(sections:)`、`Group(subviews:)` | [表单与卡片](#表单与卡片) · `formPage`、`LegacyCardRows` |
| 引导底部操作、收缩页头、开关、混色 | `labelsVisibility`、`sensoryFeedback`、`Color.mix` | [页头与基础控件](#页头与基础控件) · `StartPage`、`SoftSwitch`、`kettuMix` |
| 相邻文字拼接、行内配色与图标 | `Text` 插值、`Text.foregroundStyle`、`ImageResource`、`UITraitDefinition` | [文字与图标](#文字与图标) · `Text.kettuJoined`、`kettuTextColor`、`kettuPrimaryText`、`Image(icon:)` |
| 空状态、搜索无结果、重试与恢复 | `ContentUnavailableView`、`.search(text:)` | [空状态](#空状态) · `KettuUnavailableView` |
| 受保护区域的按钮、背景和主题刷新 | `UITraitBridgedEnvironmentKey`、`traitOverrides` | [主题与保护区域](#主题与保护区域) · `kettuPalette`、`kettuThemeStore` |
| 设备画面、远程桌面切屏、隐藏输入框 | `sampleBufferRenderer`、`inlinePredictionType` | [场景专用实现](#场景专用实现) · `DeviceDecoder`、`DeviceKeyboardField` |
| 卡片打开或审批、灵动岛窄布局、无参数组件 | `Button(intent:)`、`AppIntentConfiguration` | [场景专用实现](#场景专用实现) · `SnippetButton`、`InlineAnswers`、`plainConfiguration` |
| 小组件的主屏与锁屏背景 | `containerBackground(for: .widget)`、`widgetRenderingMode`、`AccessoryWidgetBackground` | [场景专用实现](#场景专用实现) · `CardRoot`、`CardFamilies`、`RoundCardGround` |
| 监听值变化、触觉反馈、订阅属性、传递原模型 | `onChange`、`sensoryFeedback`、`@Observable`、`@Environment(AppModel.self)` | [变化通知与观察](#变化通知与观察) · `kettuOnChange`、`observingProperties` |
| 条件读取、按键观察、派生值刷新 | `withObservationTracking`、`@Bindable` | [变化通知与观察](#变化通知与观察) · `observingReads`、`KettuReadTracking` |
| 弹层背景、抓手、高度、列表边距 | `presentationBackground`、`presentationDetents`、`contentMargins` | [弹层与列表间距](#弹层与列表间距) · `kettuSheet`、`FittedSheet`、`kettuListMargin` |
| 输入弹框、扫码、登录呈现、分享、媒体转场 | `alert`、`DataScannerViewController`、`webAuthenticationSession`、`ShareLink`、`navigationTransition` | [输入与系统呈现](#输入与系统呈现) · `TextAlert`、`QRScanner` |
| 图表手势、粘贴、标签页、文字绘制、扩展 | `UIGestureRecognizerRepresentable`、`PasteButton`、`Tab`、`TextRenderer` | [场景专用实现](#场景专用实现) |
| 玻璃背景、双行标题截断、上下滚动边缘、底栏、工具栏 | `glassEffect`、`navigationSubtitle`、`scrollEdgeEffectStyle`、`safeAreaBar`、`ToolbarSpacer` | [原版已有封装](#原版已有封装) · `kettuNavigationTitle`、`kettuScrollEdgeSoftBottom` |

## 导航与栏位

定义见 [CompatibilityNavigation.swift](../../Kettu/Common/CompatibilityNavigation.swift)。先按原页面的路由数据选容器，保留原有目标构造和回写逻辑。

| 原调用或用途 | 共用入口 | 版本与调用边界 | 现有调用 |
|---|---|---|---|
| `NavigationStack { … }` | `KettuNavigationStack { … }` | 16 起使用系统栈，15 用单栏 `NavigationView`。用于无需路径绑定的页面 | [快捷键](../../Kettu/Main/KeyboardShortcuts.swift)、[新建会话](../../Kettu/NewSession/NewSessionView.swift) |
| `NavigationStack(path:)` 与 `navigationDestination(for:)` | `KettuPathStack(path: $path) { … } destination: { route in … }` | 16 起使用系统栈，15 按深度连接 `NavigationLink`。只接收同一类型的 `Binding<[Route]>`，`Route: Hashable`。不接收异构 `NavigationPath` | [手机](../../Kettu/Main/RootTabs.swift)、[平板分栏](../../Kettu/Main/SplitMain.swift)、[工作台](../../Kettu/Main/TabletWorkbench.swift) |
| `NavigationLink(value:)` | `KettuRouteLink(value: route) { label }` | 16 起用原链接，15 向最近的同类型 `KettuPathStack` 写入原路由，须保留该栈及其绑定。普通行默认显示箭头，工具栏和自绘行传 `indicator: false`。局部目的页仍用局部链接 | [添加电脑](../../Kettu/Hosts/AddComputerPage.swift)、[自绘行](../../Kettu/Common/ListParts.swift)、[局部上下文](../../Kettu/Session/ContextSheet.swift) |
| `navigationDestination(isPresented:)` | `.kettuNavigationDestination(isPresented: $shown) { … }` | 16 起原生，15 使用隐藏的 `NavigationLink`。只用于原本由布尔值控制的推入 | [添加电脑完成页](../../Kettu/Pairing/AddedHostView.swift) |
| `navigationDestination(item:)` | `.kettuNavigationDestination(item: $opened) { target in … }` | 保留原 `Binding<Item?>`，要求 `Item: Hashable`。17 起原生，16 用系统布尔目的页，15 用同一布尔封装的隐藏链接。关闭时只清除仍匹配的值，沿用原事务，换项时按值区分目的页 | [文件](../../Kettu/Files/FilesPage.swift)、[任务双入口](../../Kettu/Tasks/TaskScreen.swift)、[市场](../../Kettu/Marketplace/MarketplaceView.swift) |
| 整条导航栏 | [`.kettuNavigationBarHidden(hidden)`](../../Kettu/Common/CompatibilityModifiers.swift) | 默认 `true`。18 起 `toolbarVisibility`，16–17 用 `toolbar`，15 用 `navigationBarHidden`。传 `false` 显示导航栏 | [任务页](../../Kettu/Tasks/TaskScreen.swift) |
| 使用自定义顶栏的主标签容器 | [`.kettuTabRootNavigationBarHidden()`](../../Kettu/Common/CompatibilityNavigation.swift) | 只在 `RootTabs` 外层调用一次。15 的 `NavigationView` 内由 `LegacyBar` 在根页显示与布局时确认系统栏隐藏，退出时恢复。16 起沿用常规隐藏修饰器。各标签继续用 `.tabTopBar()` | [主标签](../../Kettu/Main/RootTabs.swift)、[顶栏](../../Kettu/Main/TabTopBar.swift) |
| 悬浮主标签栏和新建会话 | [`RootTabs.floatingTabs`](../../Kettu/Main/RootTabs.swift)、[`.kettuReplacedTabBar()`](../../Kettu/Common/CompatibilityNavigation.swift) | 仅 15 的主标签页用。保留 `TabView`，在各页的 `safeAreaInset` 内给四个标签和独立新建按钮留位。复用 `TabIcon`、`kettuGlass` 及原选择回调。分栏已有 `SideTabs` 时不加底栏。16 起保留原系统标签栏 | [主标签根页](../../Kettu/Main/RootTabs.swift)、[请求栏](../../Kettu/Requests/RequestBar.swift) |
| 总览切换与请求栏 | [`.requestBarAccessory(!barless)`、`.requestBarInset(true)`](../../Kettu/Requests/RequestBar.swift) | 主应用 26.1 起在有系统标签栏时用 `tabViewBottomAccessory`，否则在根页预留底部安全区。第二标签显示总览与收件箱切换或批量操作，其他标签按请求条件显示。两种容器不能重复挂载 | [标签根页](../../Kettu/Main/RootTabs.swift)、[OverviewBottomAccessory](../../Kettu/Overview/OverviewView.swift) |
| 二级页的圆形返回图标 | [`LegacyBackStyle`](../../Kettu/Common/CompatibilityNavigation.swift) | 15 的 `KettuPathStack` 和 `KettuNavigationStack` 在当前栈设置 `.minimal` 和返回指示图，透明栏沿用同一图标。普通页面直接用原导航入口，不额外添加返回按钮。已有自定义按钮仍由页面控制 | [主栈](../../Kettu/Main/RootTabs.swift)、[收缩页头](../../Kettu/Common/ShrinkingHead.swift)、[带角标的返回键](../../Kettu/Session/SessionBar.swift) |
| 待处理数返回角标 | [SessionBackButton](../../Kettu/Session/SessionBar.swift) | 15 导航栏会丢弃零宽的角标，叠层使用文字固有宽度，按钮仍占 44 点。16 起保留原零宽定位。计数为零时隐藏角标，超过 99 显示 `99+`，辅助功能仍读完整数值 | [会话](../../Kettu/Session/SessionScreen.swift)、[项目](../../Kettu/Projects/ProjectPage.swift)、[分栏](../../Kettu/Main/SplitMain.swift) |
| 单个条件按钮或中间标题 | [Compat](../../Kettu/Common/Compat.swift) 的 `.kettuToolbarItem(placement: .topBarTrailing) { if canEdit { … } }` | 15 在 `ToolbarItemGroup` 内判断，16 起按条件生成原工具栏项。保留原 placement、按钮、禁用与可访问性修饰 | [Bot 记忆](../../Kettu/Bots/BotMemoryView.swift)、[分栏](../../Kettu/Main/SplitMain.swift) |
| 右上角单个图标 | [Compat](../../Kettu/Common/Compat.swift) 的 `KettuTrailingIcon { … }` 或 `.kettuTrailingIcon { if visible { … } }` | 前者放在原 `toolbar` 内，后者用于有条件的单项。15 给原按钮加圆形底和图标样式，常规高度下为 44 点，紧凑高度下为 32 点。文字操作仍用原入口。16 起保留原样式 | [市场](../../Kettu/Marketplace/MarketplaceView.swift)、[模型服务商](../../Kettu/Hosts/ModelProvidersPage.swift) |
| 同组图标和菜单 | 原按钮接 `.kettuBarIcon()` | 原有 `ToolbarItemGroup`、确认栏中的勾号等各自接入。原生 `Menu` 在 15 仅给标签加 `LegacyBarIconLabel`。保留原可见条件、禁用和辅助标签 | [项目](../../Kettu/Projects/ProjectPage.swift)、[浏览器](../../Kettu/Surfaces/BrowserLiveView.swift) |
| 相邻工具栏操作 | `.kettuTrailingItems(spaced: true) { … } last: { … }` | 同一栏按顺序加入两个操作。15 仅在 `hideBackground` 为 `false` 时给末项图标加圆底，首项仅在它也是独立图标时加 `.kettuBarIcon()`。26 起可在第一项之后保留间隔，`hideBackground: true` 用于自绘玻璃按钮 | [文件预览](../../Kettu/Files/FilePreview.swift)、[作品](../../Kettu/Artifacts/ArtifactViewer.swift)、[变更](../../Kettu/Changes/DiffPage.swift) |
| 导航栏底色、深色外观 | `.kettuNavigationBarColor(color)`、`.kettuDarkNavigationBar()` | 16 起系统修饰器，15 在本页显示时设置导航栏，退出恢复 | [完整计划](../../Kettu/Session/FullPlanPage.swift)、[终端](../../Kettu/Terminal/TerminalPage.swift) |
| 导航栏下沿阴影 | [LegacyBackStyle 与 LegacyBar](../../Kettu/Common/CompatibilityNavigation.swift) | 15 在当前导航栈和页面专用外观上设置 `shadowColor = .clear`，保留背景材质与滚动遮罩。使用现有容器即可 | [市场](../../Kettu/Marketplace/MarketplaceView.swift)、[会话](../../Kettu/Session/SessionScreen.swift) |
| 普通会话顶部的半透明渐变 | [TopBarGround](../../Kettu/Common/ListParts.swift) 的 `frosted` 选项 | 15 由 [SessionScreen](../../Kettu/Session/SessionScreen.swift) 统一切换导航栏背景。在原列表顶部叠加系统轻度模糊与渐变，跟随原 `underBar` 显隐。开启“降低透明度”时沿用实色渐隐。Bot 头像、固定分段、收缩页头和代码阅读各自保留原布局 | [`usesFrostedHeader` 的判断与调用](../../Kettu/Session/SessionScreen.swift) |
| 产物查看器的渐变与右侧按钮 | [TopBarGround](../../Kettu/Common/ListParts.swift) 配合 [LegacyBarIconLabel](../../Kettu/Common/Compat.swift) | 15 在页面调用 `.kettuNavigationBackgroundHidden()`，在顶部控件下方叠加 `TopBarGround(shown: !chromeHidden, frosted: true)`，不计入画布留白。按钮标签用 `.modifier(LegacyBarIconLabel())`，保留 `PressScale` 和评论角标，避免圆底投影超出栏高。16 起保留 `GlassButton` 与原导航背景，26 起用系统滚动边缘效果 | [ArtifactViewer](../../Kettu/Artifacts/ArtifactViewer.swift) 的 `viewerButton` 仅用于本页 |
| 标签栏、底部工具栏 | `.kettuHiddenTabBar()`、`.kettuHiddenBottomBar()` | 18 起 `toolbarVisibility`，16–17 用 `toolbar`，15 在对应控制器局部隐藏并恢复。两种栏分别处理 | [会话页](../../Kettu/Session/SessionScreen.swift) |
| 只切换导航栏底色显隐 | `.kettuNavigationBackgroundHidden(hidden)` | 默认 `true`。18 起 `toolbarBackgroundVisibility`，16–17 用 `toolbarBackground`，15 局部处理。传 `false` 恢复自动背景 | [收缩页头](../../Kettu/Common/ShrinkingHead.swift) |
| 设置导航容器背景 | `.kettuNavigationBackground(Palette.card)` | 18 起 `containerBackground(_:for:)`，15–17 用延伸至安全区的背景色 | [上下文面板](../../Kettu/Session/ContextSheet.swift) |

**路径示例**　手机首页沿用原绑定。平板详情有路径切片，侧栏有独立的 setter，工作台使用 `$botPath`，三处都要保留各自的绑定。

```swift
KettuPathStack(path: Binding(get: { app.paths[.home] ?? [] }, set: { app.paths[.home] = $0 })) {
  RootTabs()
} destination: { RouteView(route: $0) }
```

## 跨页选择与拖排

- [RouteRow](../../Kettu/Common/ListParts.swift) 在分栏列表用原 `app.openInPlace`，普通列表按箭头需求复用 `KettuRouteLink` 或 `RowLink`。对照[电脑](../../Kettu/Hosts/ComputerPage.swift)和[全部电脑](../../Kettu/Hosts/AllComputers.swift)。[根标签](../../Kettu/Main/RootTabs.swift)与侧栏都按首页、总览、资料库、电脑排序。保留 `.inbox` 路由，经 [OverviewTabRootView](../../Kettu/Overview/OverviewView.swift) 切到[收件箱](../../Kettu/Overview/InboxView.swift)，在构造延迟标签前读 `app.tabMark(.inbox)`。
- [PickButton](../../Kettu/Common/PickButton.swift) 只统计可选行。六项以内沿用 [PopButton](../../Kettu/Common/PopMenu.swift)，更多时保留抽屉搜索、初次滚到已选项、收键盘和空状态。15 用 `LegacyPopPlace` 定位菜单，16 起用原 `Layout`。核对 [Git](../../Kettu/Changes/GitSheets.swift)、[项目](../../Kettu/Projects/ProjectPage.swift)和[委派](../../Kettu/Session/SessionDelegateSheet.swift)的关闭与回调顺序。
- [ListDragReorder](../../Kettu/Common/DragReorder.swift) 挂在最近的列表行或组头。15 同时识别表格单元和组头，保留原拖动范围、目标、180 毫秒防抖和结束回调。对照[代理](../../Kettu/Hosts/AgentsPages.swift)、[额度规则](../../Kettu/Hosts/AtLimitPage.swift)和首页。`DirectDragReorder` 用于[电脑标签](../../Kettu/Hosts/ComputersTab.swift)及[选择器](../../Kettu/Main/ComputerPicker.swift)，15 只提供当前位置能执行的辅助操作。
- [首页 Bot 行](../../Kettu/Home/HomeBotRow.swift)有未读内容时为右滑操作让出手势。18 起使用原手势，旧版复用 [LegacyUsageGesture](../../Kettu/Usage/UsageParts.swift)，图表仍允许左右滑动。
- [原位展开](../../Kettu/Session/OpenInPlace.swift) 在 16 起沿用 `GlideLayout`，17 起用 `geometryGroup`。15 的 `LegacyGlideLayout` 量取单份内容的自然高度，沿用 `RowHeight.at`、`GlideClip` 与原动效。连点、立即重排、减弱动态和底部锚点要在[会话列表容器](../../Kettu/Session/ThreadListScroller.swift)内验证。

## 滚动容器与测量

定义见 [CompatibilityModifiers.swift](../../Kettu/Common/CompatibilityModifiers.swift)。

| 原调用 | 共用入口 | 版本与调用边界 | 现有调用 |
|---|---|---|---|
| 横向隐藏指示器，可指定裁剪与内容边距 | `KettuHorizontalScroll(margin: 14) { … }`、`KettuHorizontalScroll(margin: 16, unclipped: true) { … }` | 17 起使用原生滚动边距与裁剪。15–16 只给内容加指定水平内边距。默认裁剪，原页面有阴影外溢才传 `unclipped: true`，仅调整最近的 `UIScrollView` 并在离开时恢复。原有行内边距和 `ScrollViewReader` 保留 | [终端标签](../../Kettu/Terminal/TerminalPage.swift)、[电脑标签](../../Kettu/Hosts/ComputersTab.swift)、[资料库](../../Kettu/Library/LibraryView.swift) |
| 纵向 `ScrollView` 配 `scrollBounceBehavior(.basedOnSize)` | `FittingScrollView(showsIndicators: true) { … }` | 默认显示指示器。16.4 起原生，15–16.3 在底层 `UIScrollView` 关闭强制纵向回弹，移除时还原。横向有相同回弹要求时传 `axis: .horizontal`，底层仅调整对应轴 | [项目抽屉](../../Kettu/NewSession/ProjectDrawer.swift)、[引导页](../../Kettu/Welcome/StartParts.swift)、[步骤内容](../../Kettu/Welcome/OnboardingSteps.swift) |
| 横向 `scrollBounceBehavior(.basedOnSize, axes: .horizontal)` | `FittingScrollView(axis: .horizontal, showsIndicators: false) { … }` | 16.4 起保留原生行为。仅有横向边距或阴影需求时继续用 `KettuHorizontalScroll` | [市场流程图](../../Kettu/Marketplace/MarketWorkflowFlow.swift) |
| `scrollDismissesKeyboard` | `.kettuFittingKeyboardDismissal()` 或 `.kettuFittingKeyboardDismissal(immediately: true)` | 默认交互式，传 `true` 在拖动时立即收起。16 起原生，15 由 `FittingScrollView` 读取环境值，需放在该容器或其外层 | [配对请求](../../Kettu/Pairing/PairingRequestSheet.swift)、[新建会话](../../Kettu/NewSession/NewSessionView.swift) |
| 普通滚动页下拉刷新 | `.kettuScrollRefreshable { await model.load() }` | [CompatibilityScroll](../../Kettu/Common/CompatibilityScroll.swift) 在 16 起使用系统刷新。15 保留环境里的 `RefreshAction`，仅在当前滚动视图没有刷新控件时挂接 `UIRefreshControl`。等待期间防止重复下拉，移除时取消任务并还原回弹。`List` 继续用 `.refreshable` | [文件树](../../Kettu/Files/FilesPage.swift)、[电脑文件](../../Kettu/Files/HostFileBrowserPage.swift)、[会话作品](../../Kettu/Session/SessionPanel.swift) |
| 普通滚动容器收键盘 | `.kettuScrollKeyboardDismissal()` 或 `.kettuScrollKeyboardDismissal(immediately: true)` | [CompatibilityScroll](../../Kettu/Common/CompatibilityScroll.swift) 在 16 起调用原生接口，15 只配置当前容器的拖动模式。通过 `DrawerScroll` 进入 `FittingScrollView` 时用 `.kettuFittingKeyboardDismissal()` | [会话](../../Kettu/Session/SessionScreen.swift)、[项目](../../Kettu/Projects/ProjectPage.swift)、[大纲](../../Kettu/Session/SessionOutlineSheet.swift) |
| 编辑器与列表背景 | `.kettuEditorBackground()`、`.kettuPlainListBackground()` | 15 分别定位 `UITextView` 与 `UITableView`。普通编辑器保留原内边距，只有自适应输入框传 `fieldInsets: true`。16 起保留系统隐藏背景 | [委派会话](../../Kettu/Session/SessionDelegateSheet.swift)、[变更页](../../Kettu/Changes/ChangesPage.swift) |
| 收起抽屉时禁滚、隐藏列表指示器 | `.kettuScrollEnabled(pulledUp)`、`.kettuHideListIndicators()` | 传入能否滚动，16 起内部换算为 `scrollDisabled(!enabled)`。15 只操作当前滚动视图，退出恢复。普通纵向 `ScrollView` 可直接使用 `showsIndicators: false` | [看板](../../Kettu/Session/BoardPage.swift)、[子会话](../../Kettu/Session/SubSessionsPage.swift)、[会话](../../Kettu/Session/SessionScreen.swift) |
| `onGeometryChange(for:of:action:)` | `.kettuGeometry(for: CGFloat.self) { $0.size.height } action: { height in … }` | 16 起原生，15 在背景用 `GeometryReader` 和变化通知。转换闭包为 `@Sendable`，结果须符合 `Equatable & Sendable`，回调只收新值 | [新建会话](../../Kettu/NewSession/NewSessionView.swift)、[会话大纲定位](../../Kettu/Session/SessionViewers.swift) |

**组合示例**　测量修饰器放在原来需要测量的子视图上。保留原有的数值处理、宽度约束与键盘模式。

```swift
FittingScrollView {
  opening
    .kettuGeometry(for: CGFloat.self) {
      GeometrySafety.nonNegativeFinite($0.size.height)
    } action: { openingHeight = $0 }
    .frame(maxWidth: wide && workflow == nil ? 370 : 720, alignment: .leading)
    .frame(maxWidth: .infinity)
}
.kettuScrollAnchors(alignment: wide ? .bottom : .top)
.kettuFittingKeyboardDismissal(immediately: true)
```

## 滚动监听与定位

**双向画布与时间线**　[TaskFlowchart](../../Kettu/Tasks/TaskFlowchart.swift) 用 `KettuScrollPosition`、`kettuScrollPosition` 和 `kettuScrollGeometry` 保持视口锚点。15–16 的 `FlowPinchProbe` 仅用于该画布，17 起为 `MagnifyGesture`。普通列表可查[滚动封装](../../Kettu/Common/CompatibilityScroll.swift)。[TaskTimeline](../../Kettu/Tasks/TaskTimeline.swift) 用 `kettuScrollAnchors(initial:alignment:)` 区分初始位置与短内容对齐，拖动及空闲沿用原键盘处理。

定义见 [CompatibilityScroll.swift](../../Kettu/Common/CompatibilityScroll.swift)。除键盘收起和单一默认锚点外，以下入口在 18 起使用原生接口，15–17 在原 `UIScrollView` 上读取或设置对应值。无需另建滚动容器或接管 delegate。

| 原调用 | 共用入口 | 放置位置与参数 | 现有调用 |
|---|---|---|---|
| `scrollDismissesKeyboard` | `.kettuScrollKeyboardDismissal(immediately: true)`，默认交互式 | 16 起原生，15 通过原滚动探针设置 `onDrag` 或 `interactive` 并在离开时恢复。自适应容器仍用 `kettuFittingKeyboardDismissal` | [文件树](../../Kettu/Files/FilesPage.swift)、[电脑文件](../../Kettu/Files/HostFileBrowserPage.swift)、[作品列表](../../Kettu/Artifacts/ArtifactsView.swift) |
| `onScrollGeometryChange` | `.kettuScrollGeometry(for: Bool.self) { … } action: { old, new in … }` | 加在滚动容器上。将 `KettuScrollGeometry` 转成原来关心的 `Equatable` 值。低版本首次采样传入相同的旧值和新值 | [标签页顶栏](../../Kettu/Main/TabTopBar.swift)、[文档](../../Kettu/Artifacts/DocumentViewer.swift) |
| `onScrollPhaseChange` | `.kettuScrollPhase { old, phase in … }` | 加在滚动容器上。`KettuScrollPhase` 对应 `idle`、`tracking`、`interacting`、`decelerating`、`animating` | [首页](../../Kettu/Home/HomeView.swift)、[任务时间线](../../Kettu/Tasks/TaskTimeline.swift) |
| `onScrollVisibilityChange` | `.kettuScrollVisibility(threshold: 0.3) { shown in … }` | 加在需要判断可见性的行上。低版本按与滚动视口相交的面积比例判断，阈值沿用原页面 | [会话中的用户消息行](../../Kettu/Session/SessionViewers.swift) |
| [`ScrollPosition` 与 `scrollPosition`](../../Kettu/Common/CompatibilityScroll.swift) | `@State private var position = KettuScrollPosition(edge: .leading)` 配 `.kettuScrollPosition($position)`，用 `position.scrollTo(x: desired)` 横移 | 主应用 18 起原生。15–17 仅支持默认 `.top` 与横向 `.leading` 起点，容器就绪后按边距限制偏移，横移保留纵坐标。纵向用 `scrollTo(y:)`、`scrollToTop()`，双向用 `scrollTo(point:)`。按 ID 定位仍用原入口 | [总览流程图](../../Kettu/Overview/OverviewFlowViews.swift)、[任务流程图](../../Kettu/Tasks/TaskFlowchart.swift)、[用量](../../Kettu/Usage/UsageView.swift) |
| `defaultScrollAnchor(_:)` | `.kettuDefaultScrollAnchor(.bottom)` | 17 起原生，15–16 共用初始位置、尺寸变化与短内容对齐锚点。横向末端见 `.trailing` | [会话](../../Kettu/Session/SessionScreen.swift)、[用量活动](../../Kettu/Usage/UsageActivity.swift) |
| `defaultScrollAnchor(_:for:)` | `.kettuScrollAnchors(initial: .bottom, changes: .bottom, alignment: .top)` | `alignment` 必填。只控制短内容时仅传它。需要首次定位时传 `initial`，还需随尺寸变化时再传 `changes` | [会话状态](../../Kettu/Session/SessionStates.swift)、[看板](../../Kettu/Session/BoardPage.swift)、[任务时间线](../../Kettu/Tasks/TaskTimeline.swift) |

**总览流程图**　[列表缩略图](../../Kettu/Overview/OverviewFlowViews.swift)用 `OverviewFlowSummaryLayout` 从摘要计算节点，手动拖动后停止自动居中。[详情页](../../Kettu/Overview/OverviewDetailPage.swift)的私有 `measuredStepPanel` 在 18 起读 `.scrollView` 内的双值几何变化，15–17 用 `kettuGeometry` 和命名视口。核对等待面板的底边、可见高度、拖动和任务取消。竖图与[任务页](../../Kettu/Tasks/TaskFlowchart.swift)共用 [KettuKit 的 TaskFlowLayout](../../Packages/KettuKit/Sources/KettuKit/TaskFlowLayout.swift)，不再引用应用内同名定义。

**会话的可变行高列表**　[SessionScreen](../../Kettu/Session/SessionScreen.swift) 的 `threadScrollAnchor()` 在 15 仅用 `.kettuScrollAnchors(alignment: .bottom)` 对齐短内容。首次定位、跟随、查找与跳到最新由 [ThreadListScroller](../../Kettu/Session/ThreadListScroller.swift) 统一处理。15 识别 `UITableView`，16 起识别 `UICollectionView`，两者共用原有行数、窗口、更新状态和手势检查。由原滚动器观察内容尺寸并按 `shouldPinBottom` 判断是否跟随。列表换窗、上滑、跳转和展开时保留原请求代次和取消条件，避免每次估算行高变化都重新滚底。

**容器示例**　顶栏只关心是否越过原有阈值。其余场景可按需读取 `contentOffset`、`contentSize`、`containerSize`、`contentInsets` 和 `visibleRect`。

```swift
.kettuScrollGeometry(for: Bool.self) {
  $0.contentOffset.y + $0.contentInsets.top > 4
} action: { _, now in
  scrolled = now
}
```

**行示例**　会话大纲的 `ReadingMark` 只对用户消息行应用下面的 30% 可见阈值。

```swift
.kettuScrollVisibility(threshold: 0.3) { shown in track.show(item.id, shown) }
```

## 换行与自适应布局

从 [CompatibilityLayout.swift](../../Kettu/Common/CompatibilityLayout.swift) 查定义。下面的布局在 16 起保留原生 `Layout` 或 `ViewThatFits`。15 复用原子视图，宽度和高度来自当前可用空间及原内容。

### 网格与标签列

[Typography.swift](../../Kettu/Theme/Typography.swift) 由主应用和小组件共用。`KettuGrid(alignment: .leadingFirstTextBaseline, horizontalSpacing: 18, verticalSpacing: 9)` 内逐行用 `KettuGridRow`。16 起使用原生网格。15 用原间距和对齐方式排列，需对齐自然宽度的标签加 `.kettuGridColumn(0)`，同一列传相同编号。自适应宽度的内容不标列号。见[上下文](../../Kettu/Session/ContextSheet.swift)、[主机负载](../../Kettu/Hosts/LoadParts.swift)和[概览卡片](../../Kettu/Surfaces/Cards/LimitCards.swift)。

### 一组标签有几行

用 `KettuFlow` 包住原来的子视图。在 `ForEach`、条件分支或单项辅助视图内，将 `.kettuFlowItem()` 贴在**完整的一项**上，包含内边距、按钮样式、图标和点击区。含箭头的整步只标一次。15 依靠每项自己的标识和尺寸按显示顺序排布，16 起标记原样返回子视图。示例取自[插件标签](../../Kettu/Marketplace/PluginParts.swift)。

```swift
KettuFlow(.market, spacing: 5) {
  ForEach(shown) { PluginTagChip(tag: $0).kettuFlowItem() }
}
```

| 原布局 | 样式与间距 | 选用依据与调用 |
|---|---|---|
| `WrapLayout` | 默认 `.wrap`，指定 `spacing` 和 `lineSpacing` | 按最宽一行收拢。[工作流步骤](../../Kettu/Workflows/WorkflowParts.swift)为 5 和 7，[存储图例](../../Kettu/Hosts/StoragePage.swift)为 14 和 6。省略行距时使用横间距 |
| `BotChipFlow` | `.bot`，横纵同距 | 填满可用宽度，过长的按钮由原内容折行。[Bot 请求](../../Kettu/Bots/BotTasksView.swift)和[额度操作](../../Kettu/Session/RateLimitCard.swift)在每个可见按钮上应用 `kettuFlowItem()`，包含有条件显示的查看详情与切换代理按钮。保留顺序和禁用条件 |
| `MarketFlow` | `.market`，横纵同距 | 填满可用宽度，标签按自然宽度排布。[市场标签](../../Kettu/Marketplace/MarketItemPage.swift)与[主题选项](../../Kettu/Marketplace/MarketThemes.swift) |
| `UsageWrap` | `.filters`，行间为 0 | [用量筛选](../../Kettu/Usage/StatsView.swift)按模型、项目的实际显示条件传入完整 UsageChip |
| `TrailingWrapLayout` | `.attachments(fallbackWidth:)` | [已发附件](../../Kettu/Session/ConversationMedia.swift)传入原列数对应的宽度和附件间距。复用 `SentAttachmentsLayout.trailingRowFrames`，每行靠尾端对齐。额外数量按钮也单独标记 |

### 两种排法、宽度上限与菜单

| 用途 | 接入点 | 边界 |
|---|---|---|
| 宽时首选，窄时备用 | `KettuHorizontalFit { … } narrow: { … }`，见[回答区](../../Kettu/Requests/AnswerParts.swift)和[问答标题](../../Kettu/Session/QuestionCardLayout.swift) | 只用于横向二选一。15 测首选的理想宽度，测量内容隐藏、不可点且对辅助功能不可见。候选须能安全重复布局，避免包含焦点、独立任务、呈现层或出现时回调。原本按明确条件切换方向的仍用 `KettuAdaptiveStack` |
| 两项有自己的分宽公式 | `LegacyMeasuredPair` 只放在 15 分支，传入原两个视图和间距，闭包依次取得可用宽、第一项和第二项自然宽 | [问答操作](../../Kettu/Session/QuestionCardLayout.swift)复用 `AdaptiveButtonPairMetrics.arrange`，[输入托盘](../../Kettu/Session/Composer.swift)复用 `ComposerTrayPlaceLayout.allocatePlaceWidths`。标题和字号变化时重新测量。与上一行相同，测量副本只负责尺寸 |
| 短徽章自适应，长徽章有上限 | `KettuWidthCap(maxWidth:)` 包裹单个原标签 | [首页电脑](../../Kettu/Home/HomeRows.swift)和 [Bot 来源](../../Kettu/Bots/BotBadges.swift)沿用各自上限和优先级。16 起共享相同的 `BadgeWidthLayout` |
| 菜单限高和当前行定位 | 用 [MenuCard](../../Kettu/Common/MenuCard.swift) 的 `MenuCard(maxHeight: cap) { rows }`。按需传 `scrollToID` 和固定头尾。[计划清单](../../Kettu/Session/PlanStrip.swift)的独立外壳用 `KettuMenuHeight` 与 `MenuAdaptiveScroll` | 16 起用 `Layout` 和 `ViewThatFits`。15 的私有 `LegacyMenuHeight` 在限高框内测量带内边距的整组内容，外框贴合实际高度。仅挂载一份操作行，超高才滚动和定位。用 [FloatingMenuLayout](../../Packages/KettuKit/Sources/KettuKit/FloatingMenuLayout.swift) 判断固定头尾和可用高度。[产物更多](../../Kettu/Artifacts/ArtifactViewer.swift)在 15 为导航按钮下方留出同一段间距。另见[任务面板](../../Kettu/Tasks/TaskScreen.swift)与[终端添加](../../Kettu/Terminal/SurfacesPage.swift)。字号菜单走 [PopMenu](../../Kettu/Common/PopMenu.swift) |
| 文字与数字过渡 | `.kettuOpacityTransition()`、`.kettuNumericTransition()` | 16 起原生 `contentTransition(.opacity)`、`.numericText()`。15 保留系统文字更新和外围原动画。见[计划进度](../../Kettu/Session/PlanStrip.swift)、[存储计数](../../Kettu/Hosts/StoragePage.swift) |

### 按序选择宽度

[CompatibilityLayout](../../Kettu/Common/CompatibilityLayout.swift) 中的 `KettuHorizontalFit` 处理两项，`KettuHorizontalChoices` 适合一组按优先级排列、由同一闭包生成的行。底层 [LegacyHorizontalChoices](../../Kettu/Theme/Typography.swift) 也供系统卡片预览使用。16 起交给 `ViewThatFits`。15 按提议宽度取首个能完整容纳的候选，否则交给 `fallback`。空数组也走 `fallback`。

在会话输入栏，[模式文字](../../Kettu/Session/ComposerMenus.swift)和[来源与模型名](../../Kettu/Session/ModelTitle.swift)用 `kettuFitLabel()`。15 由隐藏副本以理想宽度测量，显示中的标签优先分配空间，仍可随父行收窄。给显示项也加 `fixedSize()` 会撑宽父行，让选择器误以为能放下完整标签。16 起保留原有固定尺寸与原生选择顺序。只在这类有独立测量副本、需要给紧凑候选让位的标签上使用。

以下取自 [McpPath](../../Kettu/Marketplace/McpParts.swift)。外层保留原等宽字体、单行限制和无障碍标签。

```swift
let shortened = McpWords.short(path)
KettuHorizontalChoices(choices: Self.forms(shortened)) { form in
  Text(verbatim: form).tracking(-0.24).fixedSize()
} fallback: {
  Text(verbatim: shortened).tracking(-0.24).truncationMode(.middle)
}
```

| 场合 | 接入方式 | 使用边界 |
|---|---|---|
| 优先完整名称，再减少末项 | [MarketByLine](../../Kettu/Marketplace/MarketListing.swift) 传原候选长度，[MarketFacts 和 MarketFold](../../Kettu/Marketplace/MarketParts.swift) 分别传前缀索引和原文案数组中除末项外的候选 | 候选顺序由原页面决定。最后的可截断行单独传给 `fallback`。不要改动数组内容或把行外按钮放入候选 |
| 测量时应排除动画和位置登记 | 只在 15 分支使用 `LegacyHorizontalChoices(count:measure:content:)`。`measure` 接收索引，`content` 接收可选索引。没有合适候选时传 `nil` | [作品状态](../../Kettu/Artifacts/ArtifactViewer.swift) 仅按标题加 15 点测宽，[电脑状态](../../Kettu/Hosts/ComputerPage.swift) 按原 7 点标记宽度占位。点阵、连接脉冲和圆心登记只在可见内容中运行 |
| 单元格文字与操作区 | [公式](../../Kettu/Session/ReplyBlocks.swift)、[Bot 新增位置](../../Kettu/Bots/BotAccessPages.swift) 共用 `KettuHorizontalFit` | 保留公式的横滚备选和原始辅助标签。权限栏只切换排法，开关选项、选择数量和添加回调仍在原页面 |
| 各角半径不同的形状 | [`KettuUnevenRoundedRectangle`](../../Kettu/Theme/VectorShape.swift) 接受四角半径，未指定时为 0。见[评论钉](../../Kettu/Artifacts/ArtifactSheets.swift)、[作品卡片](../../Kettu/Artifacts/ArtifactCard.swift)和[工作流图](../../Kettu/Marketplace/MarketWorkflowFlow.swift) | 16 起使用原生连续圆角路径，15 按各角半径缩放系统连续圆角路径，支持 `strokeBorder`。四角分别参与 SwiftUI 插值，见[队列卡片](../../Kettu/Composer/ComposerQueue.swift)。动画效果待运行核对 |
| 界面展示的主机名 | [URL.kettuDisplayHost](../../Kettu/Common/CompatibilityModifiers.swift) 只用于显示文字 | 16 起 `host()`，15 读取 `URLComponents.percentEncodedHost`。打开和校验保留原 URL。[画廊](../../Kettu/Session/ReplyGalleryCard.swift)的域名和路径文字分别用 `kettuHost(percentEncoded: false)` 和 `kettuPath(percentEncoded: false)`。网页准入由原 `webURL(for:)` 单独判断，保留主机不存在和空主机的区别。路径缩写走 [InstalledList.homeShort](../../Kettu/Marketplace/MarketInstalled.swift)，复制仍传原路径 |

### 用量与文档布局

带 `Legacy` 的布局只在 15 缺少相应原生 API 的分支使用。

| 需要的能力 | 复用入口 | 使用边界 |
|---|---|---|
| 同一批真实子视图按实测尺寸排布 | [LegacyMeasuredItems](../../Kettu/Common/CompatibilityLayout.swift) 接收 `spacing`、可选 `idealWidth`、`itemWidth` 和 `positions` | 在每个实际子项上调用一次 `.kettuFlowItem()`。`itemWidth` 按容器宽度和数量给出建议宽，`positions` 按显示顺序对每个实测尺寸返回一个原点。无宽度提议时可以指定原布局的理想宽度。普通标签换行直接用 `KettuFlow` |
| 配额卡片分栏和重排 | [QuotaCardColumns](../../Kettu/Usage/QuotaView.swift) 内部复用 `QuotaColumns.columnWidth` 和 `arrange` | 配额页私有。15 通过 `LegacyMeasuredItems` 保留每张卡的身份，16 起交给 `Layout`。原有重排修饰器放在卡片上，保留命名坐标系和原回调 |
| 有菜单或手势的多种宽度 | [LegacyUsageWidth](../../Kettu/Usage/UsageParts.swift) 取实际可用宽度，`usageRoomWidth` 计算随字号缩放的阈值 | [QuotaFit](../../Kettu/Usage/QuotaView.swift) 按原条件尝试自然宽度、指定宽度与纵排。[UsageTiles](../../Kettu/Usage/UsageTiles.swift) 从 300、240 点和辅助字号决定双卡排列。带菜单的工具行只挂载一个实际控件 |
| 圆环按序试排 | [UsageTiles](../../Kettu/Usage/UsageTiles.swift) 的 `LegacyHorizontalChoices` 配合私有 `RingPosition` | 保留 8、6、4、3、2 的顺序与末项回退。测宽副本隐藏且不参与触摸和辅助功能。只有可见行写入和移除圆心，避免选择定位被测量行覆盖 |
| 图表下方一行或多行文字 | [UsageFoot](../../Kettu/Usage/UsageParts.swift) 内的每个最终 `Text` 调用 `.usageFootItem()`，见[趋势](../../Kettu/Usage/UsageTrend.swift)和[时段](../../Kettu/Usage/UsageActivity.swift) | 18 起保留原生子视图集合，16–17 用 `UsageFootLine`，15 复用实测布局。两项之间至少 20 点，放不下按原顺序纵排，行距 3 点 |
| 图表局部坐标与指针 | [usageTap](../../Kettu/Usage/UsageParts.swift) 仅点按，`usageScrub` 合并点按与横拖，`UsageReader` 负责长按、横拖和悬停 | 16 起点按和悬停使用原 SwiftUI API。15 在现有滚动容器装配 UIKit 识别器，按实际区域传局部点位。离开时结束本次读取，选择判断仍由原页面完成 |
| 柱形与时段底色 | [GraphicsContext.fillUsageBar](../../Kettu/Usage/UsageParts.swift) 传 `rect`、`top`、可选 `bottom` 和 `with` | 16 起用 `RectangleCornerRadii`。15 复用 `KettuUnevenRoundedRectangle` 路径，保留原矩形、透明度及着色 |
| Markdown 表格 | [DocumentTableView](../../Kettu/Artifacts/DocumentViewer.swift) 接收原表格、`selectable`、`onReply`、上下文和引用 | 私有 `TableGridLayout.measured` 和 `places` 同时服务普通文本与 UIKit 选择。15 的 `LegacyPlainTable` 只复制不可交互的文本来测量自然宽，真实单元格测量分栏后尺寸。可选择的 `ReplyTextView` 只挂载一次，15 用 `intrinsicContentSize`，16 起保留 `sizeThatFits` |

测量副本仅用于可重复布局的显示内容。不要把焦点、菜单、选择、弹层、数据任务、手势识别器或出现和消失回调带进副本。

## 表单与卡片

**电脑表单**　用 [formPage(_:computer:)](../../Kettu/Common/FormParts.swift) 时，主机图标和名称在副标题闭包内读取。沿用原 `Form` 和 `Section` 层级。加载、离线与读取失败复用 [LoadingRow](../../Kettu/Hosts/HostParts.swift)。需要在链接标签内更新连接方式、端口数或收件箱时，可对照 [RemoteControlPage](../../Kettu/Hosts/RemoteControlPage.swift)。

**整页先用 [FormParts.swift](../../Kettu/Common/FormParts.swift) 的共用入口。** 原来的 `Form`、`Section`、行绑定和交互都保留。18 起沿用 `Group(sections:)`、`ContainerValues` 和卡片切片，16–17 用分组 `List` 承载原内容，15 保留系统 `Form` 并设置字体与最小行高。

| 需要的外观 | 共用入口 | 用法与参照 |
|---|---|---|
| 15 的系统列表行按压 | [ScrollProbe](../../Kettu/Common/CompatibilityScroll.swift) | `deskForm`、`plainList`、`botList` 已经接入。单独保留系统底色的表单用 `.kettuQuietListRows()`。仅用于由页面自己绘制持久选择的行。保留原表格代理、索引和编辑交互。见[闲置 Bot](../../Kettu/Home/IdleBotsSheet.swift) |
| 自绘列表行按压 | [configuration.kettuRowPressed](../../Kettu/Common/ListParts.swift) | 15 不画按压底色，16 起取原 `isPressed`。选中、勾选、展开等保留原值。独立操作按钮沿用自身样式。见[会话行](../../Kettu/Home/HomeRows.swift)、[面板](../../Kettu/Session/PanelParts.swift) |
| 标签与值 | `KettuLabeledContent("Name", value: name)`、`KettuLabeledContent { value } label: { title }` | 本地化标题、动态字符串和自绘内容分开传。16 起原控件。15 在 `deskForm` 内复用 `FormValueRow`，标题优先，最小间隔 12 点，值为 15 点次色单行。表单外用环境字体。见[存储](../../Kettu/Hosts/StoragePage.swift)和[中继](../../Kettu/Hosts/OwnRelayDiscoveryView.swift) |
| 产品名与设备名分组标题 | `Text("…").kettuFormHeading()` | 在分组的 header 内使用。15 复用原表单标题的字色、字号和大小写。16 起交给已有表单。见[添加电脑](../../Kettu/Hosts/AddComputerPage.swift)、[个人设置](../../Kettu/Settings/YouView.swift) |
| 设置行带菜单、开关或值 | [SetRow](../../Kettu/Hosts/SetRow.swift) 及原 `SetLink`、`SetMenu`、`SetSwitch` | 保留原标签、尾部控件与动作。16 起原 Layout，15 在原控件上测量。两支共用 `SetRowWidths`。辅助字号且尾部宽于行宽四分之一时换到文字下方 |
| 横排或纵排同一内容 | [KettuAdaptiveStack](../../Kettu/Theme/Typography.swift)`(vertical: below, alignment: .center, rowSpacing: 5, columnSpacing: 3) { … }`。横排默认居中，[子会话](../../Kettu/Session/SubSessionsPage.swift) 使用 `rowAlignment: .firstTextBaseline` | `vertical` 使用原条件，竖排默认前缘对齐。横排取 rowSpacing，竖排取 columnSpacing。16 起 AnyLayout，15 使用单个 HStack 或 VStack。见[用量卡](../../Kettu/Surfaces/Cards/LimitCards.swift)、[任务行](../../Kettu/Routines/RoutineStrip.swift) |
| 仅套用表单样式 | `.deskForm(.regular, wideIcons: false)` | 默认可写 `.deskForm()`。`FormDensity` 的 `.regular`、`.compact` 对应最小行高 50、46 点。宽图标列为 30 点。见[电脑列表](../../Kettu/Hosts/ComputersTab.swift) |
| 带标题的表单 | `.formPage(title)`、`.formPage(title, subtitle: subtitle)`、`.formPage(title, computer: host)`、`.formPage(title) { subtitleView }` | 标题为 `Text`，支持 `density:` 和 `wideIcons:`。已包含 `deskForm`。见[连接页](../../Kettu/Network/ConnectionPage.swift)、[个人设置](../../Kettu/Settings/YouView.swift) |
| 原页有大图标与名称，滚动后移入顶栏 | `.heroPage(name) { mark }` | 原大标题继续留在内容区，复用已有的滚动阈值和减弱动态效果分支。见[代理页](../../Kettu/Hosts/AgentPage.swift) |
| 卡片外的独立行 | `.formBareRow()` | 透明底、隐藏分隔线、左右各 16 点。见[连接页](../../Kettu/Network/ConnectionPage.swift) |
| 零边距通栏 | `.marketEdgeRow()`，内部用 `.kettuFormBare()` | [市场页](../../Kettu/Marketplace/MarketplaceView.swift)自行设置零边距、透明底和分隔线。`kettuFormBare` 仅在 18 起写入容器标记，低版本直接返回原视图 |
| 个别行的内边距、底色 | `.formRowInsets(insets)`、`.formRowFill(fill)` | 分别传 `EdgeInsets`、`Color`。18 起写容器值，15–17 用 `listRowInsets` 和 `listRowBackground`。见[例程页](../../Kettu/Routines/RoutinePage.swift)、[个人设置](../../Kettu/Settings/YouView.swift) |
| 分组脚注 | `FormFootnoteMark { … }` | 18 起标记给卡片容器，15–17 直接使用脚注样式。保留原分组和出现条件。见[新建例程](../../Kettu/Routines/NewRoutinePage.swift) |

**独立卡片的简单行分隔**　[LegacyCardRows](../../Kettu/Common/CompatibilityModifiers.swift) 只用于 15–17 分支。18 起由调用方保留原 `Group(subviews:)`。优先复用现成卡片，例如 [SetFieldCard](../../Kettu/Hosts/SetRow.swift)。需要子项 ID、排序或独立动作的地方仍逐项对照原组件。

| 对照样式 | 低版本调用片段 |
|---|---|
| [电脑设置](../../Kettu/Hosts/SetRow.swift) | `LegacyCardRows(inset: 14, horizontal: 14, vertical: 9, minimum: 48, spacing: 0.5) { content }` |
| [资料库](../../Kettu/Library/DeskParts.swift)、[市场](../../Kettu/Marketplace/MarketParts.swift) | 资料库用 `LegacyCardRows(inset: inset, spacing: 0.5) { content }`，市场用 `LegacyCardRows(inset: 14, horizontal: 14, spacing: 0.5) { content }` |
| [请求回答](../../Kettu/Requests/AnswerParts.swift) | `LegacyCardRows(minimum: 36) { content }` |
| [MCP 操作区](../../Kettu/Requests/McpDocks.swift)、[发布卡片](../../Kettu/Session/PublishCard.swift) | `LegacyCardRows(alignment: .leading) { content }` |

`alignment` 默认居中，数值参数默认 0。`inset` 控制分隔线前端缩进，`horizontal`、`vertical` 控制行内容边距，`minimum` 控制最小行高，`spacing` 控制行间距。复核首行、条件行隐藏、空卡片与多行文字。

## 页头与基础控件

| 用途与定义 | 推荐调用 | 版本与边界 | 现有调用 |
|---|---|---|---|
| [引导与配对页框架](../../Kettu/Welcome/StartParts.swift) | `StartPage { … } actions: { … }`，可传 `floating: true` | 内部复用 `FittingScrollView`，16.4 前由 UIKit 处理回弹。正文与底部操作宽度上限 560 点，操作区走底部安全区。沿用 `StartHead`、`StartPoint` 等原有子视图 | [本地网络说明](../../Kettu/Welcome/LocalNetworkNoteView.swift)、[配对步骤](../../Kettu/Pairing/PairingSteps.swift) |
| [收缩页头](../../Kettu/Common/ShrinkingHead.swift) | 列表内放 `ShrinkingHeadRoom(name: name)`，外层用 `.shrinkingHead(name, note: note) { picture }` | 复用滚动几何和导航背景显隐。26 起用系统边缘效果，早期沿用原叠层。自定义 `look:` 时内外保持一致。用 `kettuGeometry` 量占位、名称、备注和导航栏，图层订阅位置，覆盖层只订阅 `docked` | [个人设置](../../Kettu/Settings/YouView.swift)、[机器人资料](../../Kettu/Bots/BotAboutView.swift) |
| [锚点菜单](../../Kettu/Common/PopMenu.swift) | 原 `.popHost()` 内使用 `PopButton(items: items) { label }`，设置项优先复用 [SetMenu](../../Kettu/Hosts/SetRow.swift) | 15 用私有 `LegacyPopPlace`，16 起用 `Layout`，共用 [FloatingMenuLayout](../../Packages/KettuKit/Sources/KettuKit/FloatingMenuLayout.swift) 的可用上下界。打开期间按当前窗口的键盘通知、布局指南和安全区定位，避免重复扣除。15–16 显式观察，17 起原生。保留长按、主动作和 `stays` | [输入设置](../../Kettu/Settings/InputSettingsView.swift)、[远程桌面](../../Kettu/RemoteDesktop/RemoteDesktopToolbar.swift) |
| [电脑列](../../Kettu/Common/DrawerRail.swift) | `ComputerRail(start: selectedHost) { … }`，行保留 `.id` | 浏览项和正在使用项独立。保留数量、警示与离线状态。16.4 前用局部回弹适配 | [项目抽屉](../../Kettu/NewSession/ProjectDrawer.swift)、[Bot](../../Kettu/Bots/BotAccessPages.swift) |
| [提示及朗读](../../Kettu/Common/ToastView.swift) | `ToastView(toast: toast) { … }` | 15–16 用 `UIAccessibility.post`，17 起用 `AccessibilityNotification.Announcement`。沿用原动作和关闭时机 | [主界面](../../Kettu/Main/MainView.swift) |
| [开关](../../Kettu/Common/SoftSwitch.swift) | `Toggle(title, isOn: $on).toggleStyle(.soft)`，原来只露开关时加 `.kettuToggleLabelsHidden()` | 18 起读 `labelsVisibility`，15–17 额外传隐藏标记。17 起 `sensoryFeedback`，15–16 用 UIKit 选择反馈。保留标签给 VoiceOver。独立旋钮入口为 `SoftSwitch(on: $on)` | [引导通知](../../Kettu/Welcome/OnboardingSteps.swift)、[例程页](../../Kettu/Routines/RoutinePage.swift) |
| [动态颜色混合](../../Kettu/Theme/Palette.swift) | `color.kettuMix(with: other, by: fraction)`，原来用 `.device` 时加 `deviceRGB: true` | 18 起 `Color.mix`，15–17 依据同一外观解析动态颜色并插值，默认感知色彩空间。保留比例与透明度 | [引导插画](../../Kettu/Welcome/OnboardingStage.swift)、[卡片圆点](../../Kettu/Surfaces/Cards/SurfaceParts.swift)、[终端按键](../../Kettu/Terminal/KeyBar.swift) |

## 文字与图标

**相邻的文字片段**　iOS 15.5 上，连续插入两个 `Text` 时，画面和辅助功能标签都可能把第二段显示为 `1`，即使该段为空。对按固定顺序紧邻的两段或三段，使用 [Text.kettuJoined](../../Kettu/Common/Compat.swift)。15 用 `Text + Text` 保留单个文本的基线、换行和各段样式，16 起仍用原插值。见[用量数字与单位](../../Kettu/Usage/UsageTiles.swift)、[Star 提示](../../Kettu/Star/StarViews.swift)和[浏览器状态](../../Kettu/Surfaces/BrowserLiveView.swift)。归并长文本时保持原平衡归并顺序。

**保留整句翻译**　带本地化前缀时保留原键和参数位置。[设置变更](../../Kettu/Session/RecordLines.swift)和[小模型选项](../../Kettu/Hosts/GeneralSettingsPage.swift)在 15 只把原来无样式的 `Text(verbatim:)` 参数传成字符串，保留另一段的字重和颜色。16 起保持两个 `Text`。已有分隔符的用量脚注仍使用整句插值。

| 原需求 | 复用入口 | 版本与适用范围 |
|---|---|---|
| 时长单位与分秒 | [KettuTimeText](../../Kettu/Theme/Typography.swift) 的 `units(_:allowed:width:maximumUnitCount:)`、`minuteSecond(_:)`。参见[任务](../../Kettu/Tasks/TaskWords.swift)及[配对倒计时](../../Kettu/Pairing/PairingRequestSheet.swift) | 16 起原生时长格式，15 用 `DateComponentsFormatter`。传原单位序列、单位上限和宽度。系统卡片的区间计时见 [LiveInterval](../../Kettu/Surfaces/Cards/LiveCards.swift) |
| 字重、间距、下划线与删除线 | 优先在原 `Text` 上应用 `fontWeight`、`kerning`、`tracking`、`underline`、`strikethrough`，然后再加容器修饰 | 15 的普通 `View` 缺少对应接口。标签和输入框继承原字体时可用 [kettuMediumWeight](../../Kettu/Common/CompatibilityModifiers.swift)。两处输入框的 `kettuFieldKerning` 在 15 使用系统字距 |
| 给插值中的文字、图标或需要返回 `Text` 的片段着色 | [Palette](../../Kettu/Theme/Palette.swift) 提供 `text.kettuTextColor(color)` 和 `text.kettuPrimaryText()`。见[分组数量](../../Kettu/Common/ListParts.swift)、[引导步骤](../../Kettu/Welcome/OnboardingSteps.swift)、[命令补全](../../Kettu/NewSession/NewSessionView.swift)、[项目卡片](../../Kettu/Surfaces/Cards/ProjectCards.swift) | 17 起用原 `Text.foregroundStyle`，15–16 用 `Text.foregroundColor`。`kettuTextColor` 传原 `Color`，`kettuPrimaryText` 专用于原来的 `.primary`。普通视图的 `View.foregroundStyle` 从 15 已可用，保留原调用。渐变单独核对 |
| 插值中的 `.secondary` 和 `.tertiary` | [Palette](../../Kettu/Theme/Palette.swift) 的 `kettuSecondaryText()` 和 `kettuTertiaryText()`。见[命令卡](../../Kettu/Session/CommandBlock.swift)、[文件预览](../../Kettu/Files/FilePreview.swift) | 17 起保留原层级，15–16 对应应用根的 `ink2` 和 `ink3`。局部改了层级色时核对该处环境。渐变见 [StarCard](../../Kettu/Star/StarViews.swift) 的后缀继承方案 |
| 显示工具图标、菜单固定色、独立图标的朗读文案 | [IconImage](../../Kettu/Theme/IconImage.swift) 的 `Image(icon: .scan)`、`Image(icon: icon, tint: tint)`、`Image(icon: icon, label: title)` | 优先用原 [IconNames](../../Kettu/Theme/IconNames.swift)。图标与文字一起出现时使用装饰图。图标单独承载含义时传 `label`。菜单固定色用 `tint`，并保留原按钮的辅助功能标签 |
| 图像资源与本地化标签、按钮 | [CompatibilityModifiers](../../Kettu/Common/CompatibilityModifiers.swift) 支持原写法 `Label("Scan", image: .scan)`、`Label(title, image: icon)`、`Button("Delete", image: .trash, role: .destructive) { … }`。见[引导](../../Kettu/Welcome/OnboardingSteps.swift)和[通知](../../Kettu/Notifications/HostNotificationsPage.swift) | 17 起短签名优先选系统重载。15–16 的 Label 支持本地化键和动态字符串，Button 支持本地化键和可选角色，内部共用 `Image(icon:)`。保留原标题类型、动作和角色。动态 Button 标题或其他签名要另核 |
| 电脑、项目和代理标志 | [HostIcon](../../Kettu/Theme/HostIcon.swift)、[ProjectIconMark](../../Kettu/Theme/ProjectIconMark.swift)、[AgentMark](../../Kettu/Theme/AgentMark.swift) | 按现有调用传平台、仓库标记、尺寸、是否随字号变化及单色参数。方形标志用 `kettuMarkImage(mark, side: size, scale: scale)`。16 起用 ImageRenderer，15 用 UIHostingController 和 UIGraphicsImageRenderer 绘制同一视图。保留原外观、倍率和缓存。扩展不能假定已有主程序的 SVG 渲染器 |
| 动态色、主题更新与保护区域 | [Palette](../../Kettu/Theme/Palette.swift)、[主题更新](../../Kettu/Theme/ThemeStore.swift) | 先确认原版在哪一层设置保护标记，再按[主题与保护区域](#主题与保护区域)选取颜色 |

## 主题与保护区域

| 场景 | 复用方法 | 适用边界与源码 |
|---|---|---|
| 传递现有主题 | 根部 `.kettuThemeStore(themeStore)`，需要主题的子页用 `@EnvironmentObject private var themes: ThemeStore` | [入口](../../Kettu/KettuApp.swift)与[通知声音](../../Kettu/Settings/NotificationSoundsView.swift)。17 起保留按类型注入。15–16 用同一实例，按 generation 刷新已接入的颜色，保留原导航栈 |
| 在受保护与普通页面共用的控件 | `@Environment(\.kettuPalette) private var surfaceColors`，例如 `.foregroundStyle(surfaceColors.ink)` | [按钮](../../Kettu/Common/Controls.swift)、[开关](../../Kettu/Common/SoftSwitch.swift)、[背景与阴影](../../Kettu/Theme/Shadows.swift)。17 起保留原动态色，15–16 由祖先传入保护标记。显式填色优先 |
| 控件本身为内容添加保护标记 | 原位置保留 `.kettuProtectedSurface()`。在同一层构造的内容若显式用色，可写 `SurfacePalette.protected.ink` | [账号配对](../../Kettu/Pairing/AccountPairSheet.swift)、[配对请求](../../Kettu/Pairing/PairingRequestSheet.swift)。环境只向下传递。局部恢复块外的内容仍跟随原主题，不扩大标记范围 |
| 半径和背景图 | `@Environment(\.kettuProtectedSurface)`，按原条件交给 `Palette.radii(dark:protected:)`、`ThemeBackgroundLayer` | [提示条和卡片](../../Kettu/Common/KitParts.swift)及[背景层](../../Kettu/Theme/ThemeBackgroundView.swift)。沿用减少透明度、减少动态效果及区域回退 |
| UIKit 自绘 | 17 起保留 `registerForTraitChanges`。低版在 `traitCollectionDidChange` 只比较原来监听的特征。曾监听主题变化的图层可接收 `.kettuPaletteChanged` | [循环图层](../../Kettu/Common/LoopLayers.swift)、[表格线](../../Kettu/Artifacts/DocumentViewer.swift)、[终端承载层](../../Kettu/Terminal/TerminalScreen.swift)。终端用自身环境传递保护值。通知只用于重绘 |

[LanguageStage](../../Kettu/KettuApp.swift) 在 17 起使用系统动画完成回调，15–16 通过 [kettuLegacyCompletion](../../Kettu/Common/CompatibilityModifiers.swift) 在原语言淡出结束后切换文字。[字号](../../Kettu/Settings/AppearanceView.swift)沿用 `TextSizeChoice` 的七档与跟随系统选择，根部处理低版本 SwiftUI 字号环境。两处均属于页面私有实现。

## 空状态

[主应用 KettuUnavailableView](../../Kettu/Common/KitParts.swift) 在 17 起使用原生控件，15–16 复用传入的标签、说明、按钮及其原有闭包。保留调用处的布局、可操作条件和点击范围。

| 原用法 | 兼容写法 | 实际入口 |
|---|---|---|
| 标题、图标与可选说明 | `KettuUnavailableView("No sessions yet", image: .sessions, description: emptyNote)` | [项目](../../Kettu/Projects/ProjectPage.swift) |
| 搜索无结果 | `KettuUnavailableView.search(text: filter)` | [资料库](../../Kettu/Artifacts/ArtifactsView.swift)，低版使用现有本地化查询提示 |
| 自定义标签、说明、重试或恢复 | `KettuUnavailableView { … } description: { … } actions: { … }`，缺省说明或操作时保留原省略方式 | [会话](../../Kettu/Session/SessionScreen.swift)与[任务](../../Kettu/Tasks/TaskScreen.swift) |
| 分享扩展 | 继续用原目标已有空状态 | [ShareView](../../KettuShare/ShareView.swift)，主应用的 KitParts 不属于该扩展 |

## 变化通知与观察

**跨页读值**　主机时差用 [HostClock](../../Packages/KettuKit/Sources/KettuKit/HostClock.swift) 的 `measuredChanges` 补固定订阅，见[项目行](../../Kettu/Projects/ProjectRows.swift)。在稍后构造的行或标签上用 `observingReads`，见[最近删除](../../Kettu/Artifacts/RecentlyDeletedView.swift)。[外观设置](../../Kettu/Settings/AppearanceView.swift)的 `tokenUnitChanges` 只在 15–16 订阅原设置绑定的界面变化，见[用量](../../Kettu/Usage/StatsView.swift)和[会话上下文](../../Kettu/Session/ContextSheet.swift)。保留原存储读取及组件刷新。17 起沿用原生观察。跨目标卡片在主应用的[预览入口](../../Kettu/Surfaces/CardGallery.swift)订阅。

**按读取时机选位置**　从 [PropertyObservation](../../Kettu/Common/PropertyObservation.swift) 查入口。15–16 订阅实际读取的属性，17 起由 SwiftUI 观察。对照原页面区分同步读取、延迟构建的行和稍后执行的绑定。

| 读取位置 | 用法与例子 |
|---|---|
| 已知的固定属性 | [直连页](../../Kettu/Hosts/DirectConnectionsPage.swift) 使用 `observingProperties([admin.$settings, admin.$remote, host.$info]) { directContent }`。保留原实例，不把这些值复制到页面状态。 |
| 由当前行或条件决定的属性 | [网络页](../../Kettu/Network/NetworkPage.swift) 在每个电脑框内用 `observingReads { box(host: computer.host) }`，原宽度和坐标继续作用于该行。 |
| 延迟构建的工具栏、菜单、浮层 | 先查真正执行闭包的位置。[PopCard](../../Kettu/Common/PopMenu.swift) 在展开菜单时已观察菜单内容。[连接设置](../../Kettu/Settings/RelayView.swift) 在电脑行和分组地区行各自读取。保留已有对象通知、任务、按钮回调和取消顺序。 |

**终端和归档**　[TerminalPage](../../Kettu/Terminal/TerminalPage.swift) 和 [SurfacesPage](../../Kettu/Terminal/SurfacesPage.swift) 在原有 `displayChanges` 旁列入主机连接、权限和锁状态，保留原 `task(id:)` 及 `kettuOnChange` 条件。延迟创建的浏览器标签和弹层可查 [BrowserLiveView](../../Kettu/Surfaces/BrowserLiveView.swift) 的 `observingReads`。[ArchivedSessionsView](../../Kettu/Hosts/ArchivedSessionsView.swift) 在页内观察会话、项目和代理，在按钮标签内跟踪 Bot 来源、父会话和项目名。只读底栏独立观察连接属性。各处传入原模型及绑定。

**按键读取**　[MarkdownText](../../Kettu/Session/MarkdownText.swift) 对正文分段、[表格](../../Kettu/Artifacts/DocumentViewer.swift) 对选区单元格集合或单个普通单元格、[图示](../../Kettu/Session/ReplyBlocks.swift) 对原渲染结果使用 `observingReads`。在 `ForEach`、菜单标签等延迟构造的内容内包住同步读值。命中排版缓存时也沿用 `ReplyLookups.current`。15–16 只订阅实际读到的 [ObservedByKey](../../Kettu/Common/ObservedByKey.swift) 槽位，17 起原生跟踪。任务、缓存和抓取仍留在原位置。

**弹层绑定**　当值直到 `Binding.get` 才读取时，在呈现修饰器上用 `observingProperties` 接原属性。例如 [SessionScreen](../../Kettu/Session/SessionScreen.swift) 中的 `model.$viewing` 和 `model.$reportDraft`。继续用原 `Binding` 传递和清空目标。抽屉如需按优先级读取多个可选来源，参照 [SessionDrawers](../../Kettu/Session/SessionDrawers.swift) 的 `current` 和内容分发两处。

**按目的选择。** 值变化后执行既有动作时用 `kettuOnChange`。让视图在所读属性变化时重新绘制时用 `observingProperties`。两者可出现在同一页面。

| 原 API 与定义 | 共用入口 | 版本与边界 | 现有调用 |
|---|---|---|---|
| [`transaction(value:_:)`](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuTransaction(value: plan.detailLayoutIdentity) { transaction in … }` | 17 起原生，15–16 仅比较前后 UI 标识。首次绘制和相同标识保留原事务，变化时执行调用方的原闭包。只用于 `Equatable` 标识 | [分栏详情](../../Kettu/Main/SplitMain.swift) |
| [`onChange(of:initial:)`](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuOnChange(of: value) { old, new in … }` 或 `.kettuOnChange(of: value, initial: true) { … }` | 值须为 `Equatable`，`initial` 默认 `false`。17 起原生，15–16 用旧版 `onChange`，启用初始回调时由 `onAppear` 传相同的旧值与新值。按原页面决定是否启用，注意重复出现 | [应用入口](../../Kettu/KettuApp.swift)、[欢迎页](../../Kettu/Welcome/WelcomeView.swift) |
| [按属性观察](../../Kettu/Common/PropertyObservation.swift) | `observingProperties([model.$step]) { … }` | 17 起保留原生读取跟踪，15–16 合并所列的 `ObservableObjectPublisher?`。围绕实际读取属性的最小视图订阅，逐项核对派生值和嵌套对象 | [配对阶段](../../Kettu/Pairing/PairingView.swift)、[首页](../../Kettu/Home/HomeView.swift) |
| [按实际读取观察](../../Kettu/Common/PropertyObservation.swift) | `observingReads { drawerContent }` | 用于条件分支或键随内容改变的同步读取。17 起由 SwiftUI 观察，15–16 仅保存本次读取的通知订阅。异步回调与延迟构造的行在实际读取处单独接入 | [请求抽屉](../../Kettu/Requests/RequestSheet.swift)、[总览延迟行](../../Kettu/Overview/OverviewView.swift)、[电脑行](../../Kettu/Hosts/AllComputers.swift) |
| [派生值的读取](../../Packages/KettuKit/Sources/KettuKit/KettuTracked.swift) | `tracking.read(make) { … }` | 仅用于原先已有的界面派生观察，每个独立计算保留自己的跟踪实例。17 起使用 `withObservationTracking`，15–16 每次同步读取后只响应首次变更，沿用原刷新时机与比较 | [首页列表](../../Kettu/Home/HomeBoard.swift)、[派生值](../../Kettu/Common/Derived.swift) |
| [原对象绑定](../../Kettu/Hosts/AllComputers.swift) | `@ObservedObject var discovery: ComputerDiscovery` 配 `$discovery.pairing` | 用于已有 `ObservableObject` 投影的原实例，保持上层所有权。只需一个字段时可配合 `observingProperties` 和原字段读写的 `Binding` | [主窗口抽屉](../../Kettu/Main/MainView.swift)、[回答草稿](../../Kettu/Requests/RequestDock.swift)、[会话查找](../../Kettu/Session/FindBar.swift)、[会话输入](../../Kettu/Session/Composer.swift) |
| [环境注入](../../Kettu/Common/PropertyObservation.swift) | 父级 `.kettuApplication(app)`，子级 `@EnvironmentObject private var app: AppModel` | 17 起同时注入 `.environment(app)` 和 `.environmentObject(app)`，15–16 用后者。每个窗口注入自己的 `AppModel`，由 [SharedCore](../../Kettu/App/AppModel.swift) 共享主机和账号。保留原窗口导航，配对名变化沿用 [deviceNameChanges](../../Kettu/Pairing/PairingSteps.swift) | [应用入口](../../Kettu/KettuApp.swift)、[添加电脑完成页](../../Kettu/Pairing/AddedHostView.swift) |
| [可选的应用环境](../../Kettu/Common/PropertyObservation.swift) | `@Environment(\.kettuOptionalApplication) private var app` | 只用于原来允许 `nil` 的位置。17 起取按类型注入的值，15–16 由同一 `kettuApplication` 传入。未注入时保持空值 | [终端](../../Kettu/Terminal/TerminalPage.swift)、[记忆](../../Kettu/Hosts/MemoryPage.swift) |
| [观察通知设置](../../Kettu/Notifications/NotificationsModel.swift) | `@ObservedObject private var notifications = NotificationsModel.shared`，开关使用 `$notifications.liveActivity` | 原实例和原读写入口。17 起原生按属性追踪，15–16 合并四项存储属性和显式偏好变化通知。仅在界面读取处观察，动作继续直接调用原方法 | [通知引导](../../Kettu/Welcome/OnboardingSteps.swift)、[通知设置](../../Kettu/Settings/YouNotificationsView.swift) |
| [触觉反馈](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuSensoryFeedback(.success, trigger: copied) { _, new in new }`，无条件时省略末尾闭包 | 17 起用原 `sensoryFeedback`。15–16 仅在原触发值变化且条件满足时调用 UIKit。`.selection` 选中，`.success` 成功，`.lightImpact` 轻撞。开关直接复用，勿再叠加反馈 | [SoftSwitch](../../Kettu/Common/SoftSwitch.swift)、[复制提示](../../Kettu/Session/PluginThread.swift) |

**观察放在哪里**　[RouteView](../../Kettu/Main/MainView.swift) 在 `observingReads { destination }` 内同步选择目的页。同文件的窗口提示通过 `Binding` 延迟读取各主机的错误，窗口用 `observingProperties` 订阅原账号、拒绝账号及错误属性，保持原绑定读写。

**多台电脑与独立行**　[资料库](../../Kettu/Library/LibraryView.swift)的作品模型已经通过 `@ObservedObject` 提供列表和发布状态，另用 `observingProperties(hosts.map { $0.$state }) { artifactSection }` 接入当前电脑的连接状态。[市场提示](../../Kettu/Marketplace/MarketFleet.swift)同理只观察各模型的 `$toast`。所属主机集合由调用方传入，沿用原实例和顺序。

**步骤和额度**　[StepPickSheet](../../Kettu/Tasks/StepPickSheet.swift) 在主体读取代理列表和努力选项，在 `ForEach` 的代理组和模型行分别用 `observingReads` 读取实际选项与额度。多个电脑共用额度时，保持原 `planLimits` 查询。固定的忙碌和代理属性可参考 [TaskNeedDock](../../Kettu/Tasks/TaskDock.swift) 的 `observingProperties`，随条件变化的额度说明由 `observingReads { headTrail }` 单独读取。[任务](../../Kettu/Tasks/TaskScreen.swift)、[新建会话](../../Kettu/NewSession/NewSessionView.swift)、[工作流卡片](../../Kettu/Session/WorkflowCards.swift)和[市场](../../Kettu/Marketplace/WorkflowPage.swift)各自传入当前选择、自动选项、审阅条件和回调。

**延迟读取**　[作品卡片](../../Kettu/Artifacts/ArtifactCard.swift)只在代理标志处用 `observingReads` 读取原会话键。[任务行](../../Kettu/Tasks/TaskListRow.swift)在行体读取任务状态，在延迟执行的标签里读取说明。[作品列表](../../Kettu/Artifacts/ArtifactsView.swift)把 `$actionError` 和 `$sharing` 交给 `observingProperties`，覆盖稍后执行的弹窗绑定和分享信息。原条件、动作与数据归属不变。

**抽屉和行**　[更改页](../../Kettu/Changes/ChangesPage.swift)在分支抽屉内读取当前会话的工作树，在 PR 抽屉内读取已知状态。[项目页](../../Kettu/Projects/ProjectPage.swift)在构造会话行时读取原待答请求。[工作树设置](../../Kettu/Projects/WorktreeSettingsPage.swift)只在已加载分支用 `observingReads { fields }`，保持管理员设置的原读取时机。

[会话作品](../../Kettu/Session/SessionPanel.swift)的共享权限到 `ForEach` 内部构造按钮标签时才读取。[电脑重连](../../Kettu/Main/ComputerPicker.swift)的连接描述在 `TimelineView` 内计算。这两处都在闭包内用 `observingReads`，保留原行标识、点击回调和定时周期。

**订阅示例**　[扫码页](../../Kettu/Pairing/ScannerView.swift)只为相关视图订阅原模型中的四个属性。

```swift
observingProperties([model.$step, model.$scans, model.$notACode, model.$showsLocalNetworkNote]) {
  scanner
}
```

[KettuTracked](../../Packages/KettuKit/Sources/KettuKit/KettuTracked.swift) 的 `model.$step` 投影提供可选发布者，不能当作控件的 `Binding`。写操作继续走原有绑定或回调。复用时保留原模型、忽略属性、`didSet` 和显式通知。分享扩展的 [ShareView](../../KettuShare/ShareView.swift) 通过 `@ObservedObject` 读取原 [ShareModel](../../KettuShare/ShareModel.swift)，单独核对其目标范围。

## 弹层与列表间距

[市场页](../../Kettu/Marketplace/MarketplaceView.swift)的 `marketTopMargin` 和 `marketSearchInset` 只适用于该页。iOS 15 的分组表单自带首段页头和水平内边距。页面抵消页头高度，保留分段栏下方 4 点间距，搜索框随内容滚动。其他列表从自身容器的默认边距测起。

| 原 API 与定义 | 共用入口 | 系统版本与用途 | 现有调用 |
|---|---|---|---|
| [弹层档位与抓手](../../Kettu/Common/SheetParts.swift) | `.kettuSheetFraction(0.88)`、`.kettuSheetGrabber()` | 16 起原生档位与抓手，15 支持中、大两档，按原入口显示抓手 | [配对](../../Kettu/Pairing/PairingRequestSheet.swift)、[决策卡](../../Kettu/Requests/DecisionCards.swift) |
| [系统菜单和选择器](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuFixedMenuOrder()`、`.kettuNavigationPicker()` | 15 保留菜单声明顺序，由系统控制呈现方向。导航表单内走默认选择器样式。16 起固定顺序与导航样式 | [命令](../../Kettu/Session/CommandBlock.swift)、[共享设置](../../Kettu/Hosts/SharingSettingsPage.swift) |
| [抽屉](../../Kettu/Common/Drawer.swift) | `.drawer(isPresented: $shown)` 或 `.drawer(item: $item)`，内部 `.drawerHeight(.fit)`、`.half` 或 `.full` | 分栏复用锚点卡片。16.4 前只清当前全屏宿主底色，17 前沿用原弹簧并以 `kettuLegacyCompletion(finished:)` 等待结束。内容用原 `putAway` 关闭 | [用量](../../Kettu/Usage/UsageView.swift)、[重置确认](../../Kettu/Usage/UsageReset.swift) |
| [底部安全区](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuBottomPadding(64)` | 17 起 `safeAreaPadding(.bottom, …)`，15–16 以透明 `safeAreaInset` 占位。滚动内容边距另用 `kettuListMargin`，负值通过旧系统的 inset 间距传入 | [文件预览](../../Kettu/Files/FilePreview.swift)、[抽屉](../../Kettu/Common/Drawer.swift) |
| [紧凑屏幕气泡](../../Kettu/Common/CompatibilityModifiers.swift) | `.kettuPopover(isPresented: $open, arrowEdge: .top) { … }` | 16.4 起原生 `popover` 与 `presentationCompactAdaptation(.popover)`。15–16.3 使用锚定原控件的 UIKit 气泡，传入原环境、内容、布尔绑定。未指定箭头时由系统选边。仅原气泡指定表面色时传 `background:` | [计划条](../../Kettu/Session/PlanStrip.swift)、[子代理列表](../../Kettu/Home/SubagentBadge.swift)、[上下文](../../Kettu/Session/SubagentBar.swift)、[协作时间线](../../Kettu/Swarm/SwarmLanesView.swift)、[选目录](../../Kettu/Projects/HostFolderBrowser.swift) |
| [弹层背景、抓手与圆角](../../Kettu/Common/SheetParts.swift) | `.kettuSheet(desk: true)` 或 `.kettuSheetSurface(Palette.card)` | 原页面有 `popHost` 和套件圆角时用前者，单独设置表面时用后者。16.4 起原生，15–16.3 只设置当前 UIKit 弹层。保留原卡片或桌面色 | [配对请求](../../Kettu/Pairing/PairingRequestSheet.swift)、[链接确认](../../Kettu/Common/LinkConfirmation.swift) |
| [大档或中大两档](../../Kettu/Common/SheetParts.swift) | `.kettuSheetSizes()`、`.kettuSheetSizes(includesMedium: true)` | 16 起保留 `presentationDetents`。15 仅大档沿用系统默认，原来有中档才接入 `SheetDetents` | [快捷键](../../Kettu/Main/KeyboardShortcuts.swift)、[首页菜单](../../Kettu/Home/HomeMenu.swift) |
| [内容高度](../../Kettu/Common/SheetParts.swift) | `.kettuSheetHeight(height)` | 16 起使用原固定高度。15 的系统弹层有中档与最高档，需要验证长内容和横屏 | [链接确认](../../Kettu/Common/LinkConfirmation.swift) |
| [按内容自适应](../../Kettu/Common/FittedSheet.swift) | `FittedSheet { … } content: { … }` | 原标题固定，正文纵向滚动。16 起保留内容实测高度与用户拉高选择，15 提供中档与最高档。按原页面选择 `desk` | [文件新建](../../Kettu/Files/FilesPage.swift)、[全部浏览器标签](../../Kettu/Surfaces/BrowserLiveView.swift) |
| [列表留白和分隔线](../../Kettu/Common/ListParts.swift) | `.kettuContiguousSections()`、`.kettuListMargin(.bottom, 24)`、`.kettuSeparatorLeading(offset: -2)` | 普通列表按原顺序应用。17 起原生分组间距和垂直内容边距，15–16 用普通分组与安全区留白。可选边距允许 `nil`，在安全区内调整占位以保留滚动视图。16 起保留行分隔线对齐，15 用原生分隔线 | [首页](../../Kettu/Home/HomeView.swift)、[添加电脑](../../Kettu/Hosts/AddComputerPage.swift)、[账号电脑行](../../Kettu/Hosts/AccountComputerParts.swift) |
| [拖至最高后才允许滚动](../../Kettu/Common/CompatibilityModifiers.swift) | `FittingScrollView(showsIndicators: false, scrolling: pulledUp) { … }` | `scrolling` 参数只给 15 的回退分支使用。16 起沿用 `scrollDisabled(!pulledUp)`，16.4 起用原生回弹。原抽屉可直接复用 `DrawerScroll` | [电脑抽屉](../../Kettu/Main/ComputerPicker.swift)、[工作树分支](../../Kettu/NewSession/WorktreeDrawer.swift) |

## 输入与系统呈现

**数字和双字段弹窗**　沿用 [kettuNameAlert](../../Kettu/Common/PlainText.swift)。16 起由 SwiftUI 呈现，15 用 UIKit 的 `TextAlert`。仅在需要时传入第二个字段。键盘类型只影响输入方式，校验、去重与保存继续由原页面负责。

| 场景 | 原绑定与可选参数 | 确认与取消 |
|---|---|---|
| [直连端口](../../Kettu/Hosts/DirectConnectionsPage.swift) | `text: $draft`、`numberPad: true` | `action: savePort`，原取消为空闭包 |
| [新增地址](../../Kettu/Hosts/DirectConnectionsPage.swift) | `text: $draftHost`、`additionalNumber: ("Port", $draftPort)` | 先让两项绑定反映最终值，再由 `addAddress` 处理 |
| [Bot 聊天改名](../../Kettu/Bots/BotChatView.swift) | `text: $renameDraft`、`verbatimInput: false`、`cancel: { renameTarget = nil }` | 保存闭包仍读取选中的聊天。15 的绑定式弹窗在确认回调之后再清呈现绑定。 |

原有的仓库可见性选项用 `alternative`，输入禁用条件用 `disabled`。配对码仍走 [PairingCodeAlert](../../Kettu/Pairing/ScannerView.swift) 的原输入、清空与提交方式。

**终端重命名**　[主机与项目](../../Kettu/Terminal/TerminalPage.swift) 和 [会话工作台](../../Kettu/Terminal/SurfacesPage.swift) 共用 [kettuNameAlert](../../Kettu/Common/PlainText.swift)。传入原 `isPresented`、`$newName`、占位词和确认闭包，`verbatimInput: false` 保持默认键盘行为。原页面未要求的文件名校验不要带入。15 使用 `TextAlert`，确认先提交再关闭，取消只关闭。16 起使用 SwiftUI 输入框。

**终端按键与窗口**　长按重复见 [KeyBar](../../Kettu/Terminal/KeyBar.swift) 的 `KettuRepeatingButton`。键盘已覆盖底部安全区，按键栏从 16.4 起将宿主的 `safeAreaRegions` 置空，之前在同一行内容使用 `ignoresSafeArea()`。核对终端末行与按键栏边界。需要保留每个标签的滚动记录时，对照 [TerminalHolder](../../Kettu/Terminal/TerminalScreen.swift) 复用 UIKit 视图，在切换与卸载时处理首响应者。高度按键盘指南和整行计算。

**新建会话的键盘避让**　[新建页](../../Kettu/NewSession/NewSessionView.swift)仅在 15 窄栏给 [KeyboardSafeBottomBar](../../Kettu/Common/KeyboardSafeBottomInset.swift) 传 `usesSystemKeyboardInset: true`。此时保留 `.safeAreaInset(edge: .bottom, spacing: 0)` 的系统键盘安全区，省去手动占位。键盘显示时取消托盘下沉，收起后恢复。保留同一个 `KeyboardInsetAnchor` 做焦点与模态切换后的同步。宽栏、16 起的新建页及其他调用保留默认 `false`，由父级忽略底部键盘安全区，托盘内的 `KeyboardInsetSpacer` 负责占位。两种方式不能叠加。

**底部输入与安全区**　[任务页](../../Kettu/Tasks/TaskScreen.swift)让流程图和时间线共用同一个 [KeyboardInsetObserver](../../Kettu/Common/KeyboardSafeBottomInset.swift)。锚点放在页面背景，流程图用 `KeyboardInsetSpacer`，时间线用内含间距的 `KeyboardSafeBottomBar`。由原观察器处理窗口、模态覆盖和键盘关闭。15 的多行输入通过 `KettuMultilineField` 传入原绑定、提示及行数，具体见[操作栏](../../Kettu/Tasks/TaskDock.swift)和[评论](../../Kettu/Tasks/TaskDocumentScreen.swift)。

**选区回复与侧聊**　正文使用 [SelectableReplyText](../../Kettu/Session/ReplyText.swift)，传原富文本和 `onReply`。可选表格共用 `ReplyTextView` 和 `ReplyTextCoordinator`。只读页保留 `nil`，侧聊沿用 `sideChatPassage` 环境。两种菜单都经 `passage(in:range:)` 检查选区并沿用原纯文本转换。网页点击与长按另见[链接确认](#场景专用实现)。

- 16 起走 `UITextViewDelegate.textView(_:editMenuForTextIn:suggestedActions:)`。15 仅在当前覆盖层成为第一响应者时由 `LegacyReplySelection` 附加系统菜单项，失焦或离窗移除自己加入的项。系统决定菜单顺序和图标呈现。页面无需另挂菜单。
- 15 的选择层使用 TextKit 1，选中时下层段落仅绘制原代码背景和引用线，覆盖层负责文字。复用 `CodeGroundFragment.drawGround`。16 起继续由 TextKit 2 片段绘制。链接长按和文字选区分开，见[会话链接预览](#场景专用实现)。

**会话长回复与行内高亮**　15 没有 `UIViewRepresentable.sizeThatFits`。[AgentMessage](../../Kettu/Session/EntryViews.swift) 只把会话可用列宽 `threadReplyWidth` 传给 [MarkdownText](../../Kettu/Session/MarkdownText.swift) 的整列连续正文，供 `ReplyTextView.intrinsicContentSize` 首次测高。布局后按 TextKit 实际绘制宽度测高。实际宽度与估算或上次布局不同时，通知列表重新测量，避免多折出的一行盖住下一条工具摘要。嵌套卡片和表格按各自容器测量。

15 的 `locationForCharacter(at:)` 已含悬挂缩进，绘制底色时只计一次。段落上下间距取原富文本的段前距和行距。思考详情等混排文本保留平衡归并顺序，15 用 `Text + Text` 拼接。检查[文本视图](../../Kettu/Session/ReplyText.swift)的首帧和切换思考详情后的行高与底色对齐，分别在静止和滚动时验证。

**会话输入与可选文本**　[PlainTextEditor](../../Kettu/Common/PlainText.swift) 复用 `PlainTextView.measure`，16 起接收 SwiftUI 宽度提案。15 通过 `KeyTextView.intrinsicContentSize` 回传高度，编辑时刷新测量，使用 `fixedSize(horizontal: false, vertical: true)` 让输入框按实际宽度换行、按测量高度显示。调用处只传原有行数范围。两条路径共用行数限制、组合输入协作和光标滚动。标签位置和断行复用 [ComposerChipFragment.drawChips](../../Kettu/Common/ComposerChips.swift) 与 `mayBreak`。长回复沿用 [ReplyTextView](../../Kettu/Session/ReplyText.swift) 的自然尺寸和基线。

**头像与首帧**　方形位图复用 [kettuMarkImage](../../Kettu/Theme/AgentMark.swift)，传入原视图、边长、像素倍率和透明设置。视频使用现有生成器的 [kettuFirstFrame](../../Kettu/Session/ThreadMedia.swift)，保留原方向和尺寸设置。保留原写入位置、缓存和失败分支。

**系统相册**　[CompatibilityPhotos](../../Kettu/Common/CompatibilityPhotos.swift) 在 16 起用原生选择器，15 通过 `PHPickerViewController` 返回 `KettuPhotoItem`。只给选择控件传原绑定。取消不发出新选择。已有相机、文件导入、图片处理和上传继续走原调用。

| 入口 | 传参及回调 |
|---|---|
| [会话附件](../../Kettu/Session/AttachmentTray.swift) | `.kettuPhotosPicker(isPresented:selection:maxSelectionCount:matching:preferredItemEncoding:)`。沿用剩余容量、图片和视频、`.compatible`。按返回顺序处理，图片通过 `PickedImageTransfer` 在提供器回调内调用 `readTransferredImage` 检查原大小上限，视频在文件回调内先调用 `stageTransferredVideo`，再由原入口完成命名和清理 |
| [Bot 头像](../../Kettu/Bots/BotAvatarPicker.swift) | `.kettuPhotosPicker(isPresented:selection:matching:)` 绑定可选单项，仅选图片，回到原 `uploadPhoto` |
| [反馈截图](../../Kettu/Report/PhoneReportPage.swift) | `KettuPhotosPicker(selection: $pickedItems, maxSelectionCount: Self.maxScreenshots - screenshots.count, matching: .images) { AddScreenshotLabel() }`，沿用原 `loadScreenshots` |

**本地化文字**　[ShownStrings](../../Kettu/App/ShownStrings.swift) 的 `KettuTextResource` 保存键、默认值、插值与地区，16 起转为 `LocalizedStringResource`。15 使用 `String.LocalizationValue`。视图传 `Text(resource)`，字符串和带格式文字分别读 `.string`、`.attributed`。原先显式选择显示语言的位置保留 `.shown`。见[输入设置](../../Kettu/Settings/InputSettingsView.swift)、[收件箱](../../Kettu/Overview/OverviewParts.swift)、[会话分组](../../Kettu/Sessions/SessionListView.swift)。系统意图声明和业务模板单独核对。

**保留行高**　在 `.font(.callout)` 之前使用 [`.kettuReservedLines(2)`](../../Kettu/Common/CompatibilityModifiers.swift)，让可见文字与 15 的测高文字继承同一字体。16 起使用 `lineLimit(_:reservesSpace:)`。见[会话](../../Kettu/Session/Composer.swift)、[Bot](../../Kettu/Bots/BotChatView.swift)与[任务](../../Kettu/Tasks/TaskScreen.swift)的离线提示。

**普通多行输入**　[KettuMultilineField](../../Kettu/Common/PlainText.swift) 接收原 `Text` 标题、文字绑定、可选 `prompt` 和行数，例如 `KettuMultilineField(Text("Summary"), text: $subject, lines: 1...3)`。只设下限可用 `lines: 8...`。省略行数沿用默认增长。键盘类型、焦点、禁用及边距继续放在原调用处。16 起使用系统 `TextField`。15 通过原绑定接入 `TextEditor`，按原字体、行距与末尾空行测高，达到上限后内部滚动。格式化字段的 `vertical: false` 保留单行。见 [Git 表单](../../Kettu/Changes/GitSheets.swift)、[请求参数](../../Kettu/Session/ElicitationCards.swift)和[例行任务](../../Kettu/Routines/NewRoutinePage.swift)。

**收件箱回复**　[InboxReplyFooter](../../Kettu/Overview/InboxDetailPage.swift) 为页面私有实现，保持同一单行 `TextField`、草稿绑定和焦点，16 起设置字距，15 保留系统字距。建议横向滚动，最多六项。沿用选项、空白、忙碌状态和连接条件，区分交接完成、审批、正常回复与回复后恢复归档。

**分享扩展备注**　该目标没有编入主应用的输入文件。[ShareView](../../KettuShare/ShareView.swift) 内部的 `ShareNoteEditor` 仅供 15 的备注呈现，绑定原 `model.note`，按 1–6 行增长，表单拖动时收键盘。16 起保留系统输入。

| 用途与定义 | 调用方式 | 版本与边界 | 现有调用 |
|---|---|---|---|
| [按住连发](../../Kettu/Common/CompatibilityModifiers.swift) | `KettuRepeatingButton(repeats: repeats, action: action) { label }`，保留原样式和辅助标签 | 17 起 `buttonRepeatBehavior`。15–16 用系统长按手势和可取消任务，0.45 秒后每 85 毫秒调用原动作。单击由按钮处理，仅用于原来允许重复的键 | [终端方向键](../../Kettu/Terminal/KeyBar.swift)、[桌面退格与方向键](../../Kettu/RemoteDesktop/RemoteDesktopToolbar.swift) |
| [键盘与底部托盘](../../Kettu/Common/KeyboardSafeBottomInset.swift) | `KeyboardSafeBottomBar(observer: keyboard) { … }` 配同一实例的 `KeyboardInsetAnchor(observer: keyboard)` | 17 起沿用 `usesBottomSafeArea = false`，较早系统沿用原安全区计算。托盘读底部下沉量。默认由 `KeyboardInsetSpacer` 读键盘高度和显隐。15 窄栏新建页改用上文的系统避让，由托盘观察显隐。只有依赖显隐的外层布局订阅 `keyboard.$isVisible`，不要重复加高度。会话用 `.modifier(KeyboardDismissUnanimated(observer: keyboard))` 与 `KeyboardShowFollow(observer: keyboard) { … }` 处理收起与首次显示 | [新建会话](../../Kettu/NewSession/NewSessionView.swift)、[会话页](../../Kettu/Session/SessionScreen.swift)、[Bot 聊天](../../Kettu/Bots/BotChatView.swift) |
| [带原草稿的名称弹窗](../../Kettu/Common/PlainText.swift) | `.kettuNameAlert("Rename", isPresented: $shown, text: $draft, placeholder: "Name", confirm: "Rename", disabled: invalid, action: rename)` | 16 起 SwiftUI 直接呈现输入框。15 复用 `TextAlert`，初值与逐次编辑回传同一绑定，按原条件控制主按钮。确认先取原目标，取消只关闭。会话标题用 `verbatimInput: false` 保留键盘默认设置。可选 `alternative` 只传原第二动作 | [文件重命名](../../Kettu/Files/FilesPage.swift)、[新建文件夹](../../Kettu/Projects/HostFolderBrowser.swift)、[会话标题](../../Kettu/Home/HomeMenu.swift)、[仓库可见性](../../Kettu/Changes/ChangesPage.swift) |
| [单输入框弹窗](../../Kettu/Common/PlainText.swift) | `.background(TextAlert(…))` | UIKit 的 `UIAlertController`。配对页 16 起保留原生 `alert` 加 `TextField`，15 使用此入口。布尔值负责呈现，`text` 给初值，确认回调接收最终输入 | [扫码页](../../Kettu/Pairing/ScannerView.swift) |
| [二维码取景](../../Kettu/Pairing/QRScanner.swift) | `QRScanner(scans: model.scans, paused: !model.takesCodes) { model.read($0) }` | 16 起走 VisionKit，15 走 AVFoundation。沿用 `CameraAccess.request()` 和原 `checking`、`ready`、`denied`、`unsupported` 分支，仅在 `ready` 呈现。由原模型决定能否识别。配对处理中或本地网络说明遮挡时暂停，恢复时沿用原重扫计数和结果回调。15 同时检查取景页可见性，忽略暂停期间到达的识别结果 | [扫码页](../../Kettu/Pairing/ScannerView.swift) |
| [网页登录呈现](../../Kettu/Account/KettuWebAuthenticationSession.swift) | `@Environment(\.kettuWebAuthenticationSession) private var webAuthenticationSession` | 17.4 起原 `callback:` 重载，16.4–17.3 用 `callbackURLScheme:`，15–16.3 用 `ASWebAuthenticationSession`。欢迎页沿用 `await app.account.signIn(using: webAuthenticationSession)`，保留原取消与结果处理 | [欢迎页](../../Kettu/Welcome/WelcomeView.swift)、[配对](../../Kettu/Pairing/PairingSteps.swift)、[账号](../../Kettu/Settings/AccountView.swift) |
| 网页绘制与 PDF | [BlockRenderer](../../Kettu/Session/BlockRenderer.swift) 和[作品导出](../../Kettu/Artifacts/ArtifactActions.swift) | 模拟器编译时使用 `WKWebView` 的公开 Objective-C 接口。Swift 对 `NS_REFINED_FOR_SWIFT` 的导入名带双下划线。保留原脚本、参数、隔离域、回调、超时和 PDF 默认配置。设备沿用 Swift 接口 | [评论钉](../../Kettu/Artifacts/ArtifactWeb.swift)、[缩略图](../../Kettu/Artifacts/ArtifactThumbnails.swift)。[生成式界面](../../Kettu/Session/GenUiHtmlView.swift)原有的双参数调用无需替换 |
| [单 URL 或纯文本分享](../../Kettu/Files/QuickLookPreview.swift) | `KettuShareLink(item: url) { label }` 或 `KettuShareLink(item: markdown) { label }` | 16 起原 ShareLink，15 用 ActivityShareSheet。文件和网络地址传 URL，纯文本传 String。保留原按钮。带主题、预览或按需导出的调用见[系统分享](#系统分享) | [添加电脑](../../Kettu/Hosts/AddComputerPage.swift)、[会话导出](../../Kettu/Session/SessionExportSheet.swift)、[安装步骤](../../Kettu/Welcome/OnboardingSteps.swift) |
| [缩略图与媒体查看器](../../Kettu/Media/MediaItem.swift) | 源视图 `.mediaZoomSource(item)`，目标 `.mediaZoomTransition(target, in: mediaZoom)` | 18 起 `matchedTransitionSource` 与 `navigationTransition(.zoom)`，15–17 沿用系统默认呈现。保留同一命名空间、原条目与索引 | [缩略图](../../Kettu/Session/ThreadMedia.swift)、[呈现与环境传递](../../Kettu/Session/SessionScreen.swift) |

**弹窗示例**　以下片段用于原低版本分支，`submit` 接收 `String`，`configure` 接收 `UITextField`。沿用原本地化文案、输入框配置和取消回调。`message`、`configure`、`cancel` 均可省略。

```swift
.background(
  TextAlert(
    title: title, placeholder: placeholder, confirm: confirm,
    isPresented: $isPresented, text: input, action: submit,
    message: message, configure: configure, cancel: cancel
  )
)
```

## 系统分享

[共享实现](../../Kettu/Files/QuickLookPreview.swift) · [文件树](../../Kettu/Files/FilesPage.swift) · [作品](../../Kettu/Artifacts/ArtifactsView.swift)

| 分享内容 | 用法 | 原入口和边界 |
|---|---|---|
| 已有 URL 或下载好的文件 | `KettuShareLink(item: url, preview: name) { label }` | [文件预览](../../Kettu/Files/FilePreview.swift)、[电脑文件](../../Kettu/Files/HostFileBrowserPage.swift)。预览名可省略，传给系统的一直是原 URL |
| 纯文本，可带邮件主题 | `KettuShareLink(item: text, subject: entry.name) { label }` | [Bot 文件](../../Kettu/Bots/BotSpaceView.swift)。正文仍是原字符串，主题单独传递 |
| 图像本身和缩略图 | `KettuImageShareLink(image: image, title: title)` | [全屏图表](../../Kettu/Session/ReplyBlocks.swift)。传原 UIImage，SVG 工具栏的原始文件另走下一项 |
| 收到系统请求才生成的文件 | `KettuFileShareLink(item: export, preview: title) { label }` | [文件与 ZIP](../../Kettu/Files/FileRows.swift)、[作品](../../Kettu/Artifacts/ArtifactActions.swift)。原导出对象遵循 `KettuFileExport`，声明原 `contentType` 并复用 `file()`。保留原导出时机与错误处理 |
| 由下载完成回调主动弹出 | `.sheet(item: $sharingFile) { ActivityShareSheet(url: $0.url) }` | 沿用原 `SharedFileItem`、准备进度、关闭与清理顺序。保留原回调 |
| 长按菜单 | `.kettuShareMenu { menuShare in … }`，在内部将同一个 `menuShare` 传给文件链接 | [文件树](../../Kettu/Files/FilesPage.swift)与[作品卡片](../../Kettu/Artifacts/ArtifactsView.swift)。15 由原行持有弹窗，系统长按预览抬起原行。16 起保留原自定义预览与原生分享。查看器自绘菜单保留其自身动作 |

iOS 15 使用 `UIActivityViewController`。`LegacyShareButton` 和 `LegacyShareMenu` 通过 `SharePresentation` 呈现，常规宽度锚定原触发区域，紧凑宽度支持中等和完整高度。[文件预览](../../Kettu/Files/FilePreview.swift)已通过 `.sheet(item:)` 呈现，沿用原弹层。预览图和名称只作为元数据。16 起继续用 `ShareLink` 与 `FileRepresentation`。

按需文件在 15 使用 [ExportActivityItem](../../Kettu/Files/QuickLookPreview.swift)。占位项只声明原内容类型。系统选定操作后，`UIActivityItemProvider` 异步调用原 `file()`，把本次导出独立生成的临时文件 URL 交给系统。保留实际文件名和扩展名，禁止用预览标题拼接文件名或传入源文件、共享缓存。取消通过 `Progress` 传给生成任务，失败通过原类型的 `NSItemProvider` 回传错误。不要在创建行、打开菜单或生成预览标题时读文件。

在 15.5 上，“存储到文件”可能在文件表示的临时副本失效后才使用 URL，标记和打印还需要拿到实际文件。核验时分别检查位置选择器、标记正文和打印预览。已有下载 URL 仍直接分享，[交付文件和已发附件](../../Kettu/Files/DeliveredFileSheet.swift)使用 `keeping:` 持有原临时副本至分享结束。

## 场景专用实现

下表区分可在同类场景复用的入口和仅供参考的分支。遇到 `private` 或 `fileprivate` 时从现有外层控件进入，不跨文件调用内部类型。

| 作用域与入口 | 源码位置 | 已有替代与复用边界 |
|---|---|---|
| 辅助功能播报 | [kettuAnnounce](../../Kettu/Common/CompatibilityModifiers.swift)、[用量提示](../../Kettu/Usage/UsageView.swift)、[发送提示](../../Kettu/Composer/CacheNotices.swift) | `kettuAnnounce(message)`。17 起 `AccessibilityNotification.Announcement`，15–16 用 `UIAccessibility.post`，保留原触发位置和同一字符串 |
| 填充后内描边 | [kettuFill](../../Kettu/Common/CompatibilityModifiers.swift)、[变更勾选框](../../Kettu/Changes/ChangesPage.swift)、[重置单选](../../Kettu/Usage/UsageReset.swift) | `shape.kettuFill(fill, border: border, lineWidth: 1.5)`。限 `InsettableShape` 与 Color。17 前在同形状上覆盖原内描边 |
| 保持多选菜单展开 | [ElicitationFormCard](../../Kettu/Session/ElicitationCards.swift)、[PopButton](../../Kettu/Common/PopMenu.swift) | 16.4 起原 `menuActionDismissBehavior(.disabled)`。早期在原 `popHost` 内用 `PopItem.row(…, on: on, stays: true)`，共用同一选择动作 |
| 图表点选与双指缩放 | [InstallsChart](../../Kettu/Marketplace/MarketPublished.swift)、[TaskFlowchart](../../Kettu/Tasks/TaskFlowchart.swift) | 市场安装图在 15 由 `bars` 绘制柱形，用 `usageTap` 复用 `select`。16 用 `chartOverlay`，17 起用 `chartGesture`。任务流 17 前由所属滚动视图的 `UIPinchGestureRecognizer` 传初始锚点和倍率，不能丢弃锚点 |
| 用量动画 | [UsageSpin](../../Kettu/Usage/UsageView.swift)、[UsagePulse](../../Kettu/Usage/UsageParts.swift) | 15–16 分别用 `repeatForever` 实现线性 0.9 秒旋转和 0.75 秒透明度往返，17 起 `phaseAnimator`。仅供这两处参照，保留减弱动态效果条件 |
| 会话链接点击、长按和引用预览 | [ReplyText](../../Kettu/Session/ReplyText.swift) 与 [ThreadRefCard](../../Kettu/Session/ThreadReferences.swift) | 17 起用 `UITextItem`，15–16 用文本代理和 `UIContextMenuInteraction`。共用 [ReplyLinkSafety](../../Packages/KettuKit/Sources/KettuKit/ReplyLinkSafety.swift) 与 `webLinkMenu`。网页经 `LinkConfirmation.shared.ask(url)` 在[根页](../../Kettu/KettuApp.swift)的 [`.linkConfirmation()`](../../Kettu/Common/LinkConfirmation.swift) 确认，长按不预取网页。保留文件、引用和邮件各自的菜单及准入 |
| 跳到最新的轻弹与抖动 | [JumpButton](../../Kettu/Session/JumpButton.swift) | 17 起保留 `CubicKeyframe`。15–16 的 `JumpGlyph` 通过 `CAKeyframeAnimation` 承接图标的两段位移，保留触发、时长和减弱动态效果设置 |
| 头像转场和视频安全区 | [FaceFlight](../../Kettu/Bots/FaceFlight.swift)、[MediaViewer](../../Kettu/Media/MediaViewer.swift) | 16.4 起原宿主清空 `safeAreaRegions`。更早仅在对应内容忽略安全区 |
| 作品版本与画布控件 | [ArtifactViewer](../../Kettu/Artifacts/ArtifactViewer.swift)、[评论](../../Kettu/Artifacts/ArtifactSheets.swift) | `model.versionChanges` 汇集同一作品实例的版本相关通知。评论、分享、画布和任务文档按需订阅其他属性，不复制所选版本 |
| 用量图表可复用 `.usageReading($day, count: count, width: width, inset: 14)` | [UsageParts](../../Kettu/Usage/UsageParts.swift) → [用量卡片](../../Kettu/Usage/UsageTiles.swift)、[统计](../../Kettu/Usage/StatsView.swift) | 传 `Binding<Int?>`、分段数和实际宽度，默认水平内缩 14 点。18 起 `UIGestureRecognizerRepresentable`，早期经 `LegacyUsageGesture` 传递长按与横拖 |
| 用量图表可复用 `.usageScrub { point, tapped in … }` | [UsageParts](../../Kettu/Usage/UsageParts.swift) → [趋势图](../../Kettu/Usage/UsageTrend.swift)、[活动图](../../Kettu/Usage/UsageActivity.swift) | 回传局部坐标与是否点按。横拖同上，点按走 `usageTap`，详见[用量与文档布局](#用量与文档布局)。配额长按 `quotaHold` 限于 [QuotaView](../../Kettu/Usage/QuotaView.swift) |
| 用量脚注与 MCP 动作布局 | [UsageFoot](../../Kettu/Usage/UsageParts.swift)、[McpParts](../../Kettu/Marketplace/McpParts.swift) | 18 起保留 `Group(subviews:)`。用量脚注在 16–17 借助私有 `UsageFootLine` 与 `Layout` 排版，15 见[实测布局](#用量与文档布局)。MCP 早期分支将上边距放到动作上，检查空动作时的间距 |
| 应用内本地网络说明 | [localNetworkNote](../../Kettu/KettuApp.swift) → [LocalNetworkNoteView](../../Kettu/Welcome/LocalNetworkNoteView.swift) | `.localNetworkNote(isPresented: binding) { … }` 复用原 `fullScreenCover` 和 `StartPage`。根视图与[扫码页](../../Kettu/Pairing/ScannerView.swift)各用原绑定和继续回调。引导中的网络步骤另走原路由 |
| 外部 Bot 密钥 `ExternalKeyField` | [ExternalSignIn](../../Kettu/Bots/ExternalSignIn.swift) | 16 起使用原 `PasteButton`。15 只用类型可用态控制按钮，点按后将原文本交给同一粘贴回调，保留去除首尾空白及原提交动作 |
| 配对私有 `PairingCodeAlert`、`PairingPasteButton` | [ScannerView](../../Kettu/Pairing/ScannerView.swift) | 16 起原生输入弹框和 `PasteButton`。15 输入复用 `TextAlert`，粘贴按钮用 `hasStrings` 和通知更新可用态，仅点按时读剪贴板文本 |
| 主标签页容器 `RootTabs` | [RootTabs](../../Kettu/Main/RootTabs.swift) | 18 起使用 `Tab` 和 `TabRole`。16–17 用 `tabItem` 和 `tag`。15 保留 `TabView` 并隐藏系统栏，手机布局在每个根页的 `safeAreaInset` 放置 `floatingTabs`。共用页面、图标和选择绑定，保留新建会话触发与回选时序 |
| 标签根页上方的浮层 | [AboveTabBar](../../Kettu/Main/AboveTabBar.swift)、[MainView](../../Kettu/Main/MainView.swift) | 窗口 `.measuresWindowBottom(bars)`，根页 `.measuresTabBar(section)`，外层 `.kettuBottomBars(bars)` 注入同一实例，提示用 `.aboveTabBar(otherwise:)`。17 起按类型注入，早期订阅原测量值。保留原弹簧参数和偏移 |
| 会话行的展开观察 | [WorkViews](../../Kettu/Session/WorkViews.swift)、[EntryViews](../../Kettu/Session/EntryViews.swift) → [SessionModel](../../Kettu/App/SessionModel.swift) | `workDisclosureChanges` 和 `toolDisclosureChanges` 配合 `observingProperties`，按原组或行 ID 订阅。展开状态继续由原 [SessionDisclosureStore](../../Packages/KettuKit/Sources/KettuKit/SessionDisclosureStore.swift) 持有 |
| 会话文字标记 | [SentChips](../../Kettu/Session/SentChips.swift)、[MarkdownText](../../Kettu/Session/MarkdownText.swift) | 18 起保留 `TextRenderer` 与 `ChipRenderer`，15–17 对可设置属性的片段加底色。沿用原文字、图标、链接及解析结果 |
| 分享扩展空状态 | [ShareView](../../KettuShare/ShareView.swift) | 17 起 `ContentUnavailableView`，15–16 使用同一标题和说明组成 `VStack`。区分未添加与全部离线 |
| 设备与远程桌面上屏 | [DeviceDecoder](../../Kettu/Devices/DeviceDecoder.swift)、[DeviceScreenView](../../Kettu/Devices/DeviceScreenView.swift)、[RemoteDesktopCanvasView](../../Kettu/RemoteDesktop/RemoteDesktopCanvasView.swift) | 宿主继续挂载 `stream.decoder.layer`。17 起使用独立 renderer，15–16 由原解码串行队列同步交给主线程的显示层。`display` 只从解码队列调用，先检查失败状态再入队。[远程桌面切屏](../../Kettu/RemoteDesktop/RemoteDesktopStream.swift)私有清屏逻辑在 17 起调用 `sampleBufferRenderer.flush(removingDisplayedImage:completionHandler:)`，15–16 用 `flushAndRemoveImage()`，保留切屏代次。键盘沿用原 `DeviceKeyboardField`，仅在 17 起关闭行内预测 |
| Siri 摘要内打开应用 | [SnippetButton](../../Kettu/Intents/SiriSnippetViews.swift)、[CardLink](../../Kettu/Surfaces/Cards/SurfaceParts.swift) | 文件内传 `SnippetAction`、`destination` 和标签。17 起通过 `intent.native` 构造 `OpenKettuFromSnippetIntent`，16 使用已有 `Link`。项目用 `project.url`，会话或任务用 `row.url`，Bot 用 `write(toBot:)`，限额用 `usage(hostId:)`。只导航 |
| 请求操作和活动关闭 | [InlineAnswers](../../Kettu/Surfaces/Cards/SurfaceParts.swift)、[LiveAnswers.Buttons](../../Kettu/Surfaces/Cards/LiveCards.swift) | 传原 `row` 或 `shown`。17 起保留原许可、拒绝、单选、更多、验证及关闭条件。较早系统复用 `row.url` 或 `shown.url` 到原页面操作，活动使用系统划除。不要构造直接审批的链接 |
| 无参数小组件 | [plainConfiguration](../../KettuWidgets/HomeWidgets.swift) | 仅供 `bots`、`projects`、`usage`。实际交付使用 `AppIntentConfiguration` 和 `GlanceProvider<PlainIntent>`。源码中保留的低版本 `StaticConfiguration` 不改变整个扩展最低 17.0 的限制 |
| 主屏和锁屏小组件的背景 | [CardRoot](../../KettuWidgets/HomeWidgets.swift) | [九个入口](../../KettuWidgets/KettuWidgets.swift)共用 `CardRoot(date: entry.date) { … } ground: { … }`。17 起系统托管背景。15 全彩主屏和 16 原背景仅为视图分支，15–16 不提供此扩展 |
| 主屏与锁屏的尺寸及圆形背景 | [CardFamilies 与 RoundCardGround](../../KettuWidgets/HomeWidgets.swift) | `botAndSessions`、`project`、`limits` 按原顺序列出尺寸。锁屏尺寸及圆形底图的 API 从 16 起可用。锁屏新建会话仅有圆形，复用项目选项，随扩展从 17 起提供 |
| 小组件与实时活动布局 | [ControlWidgets](../../KettuWidgets/ControlWidgets.swift)、[IslandWidth](../../Kettu/Surfaces/Cards/LiveCards.swift) | `ControlWidget` 仅限 18 起。灵动岛窄宽度读取需要编译器 6.4 及 iOS 27 起，16 起用 `ViewThatFits` 按原顺序选取宽度，15 的应用内预览用 `LegacyHorizontalChoices` 测量同一组内容。`IslandCount` 的窄版标记用 `.environment(\.islandMotion, .still)` 避免重复归档计时器。[实际活动界面](../../KettuWidgets/WaitingRequestsActivity.swift)随扩展从 17 起提供 |
| 锁屏与灵动岛的活动展示 | [注册](../../KettuWidgets/KettuWidgets.swift)、[活动视图](../../KettuWidgets/WaitingRequestsActivity.swift) | 等待请求和跟进活动的注册声明要求 16.1，包含它们的扩展要求 17.0。文件内 `context.kettuIsStale` 在 16.2 起读原过期标记，16.1 使用系统最近提供的内容。仅供该文件视图使用，不用于更改数据、订阅或推送 |

## 原版已有封装

以下入口位于 [Compat.swift](../../Kettu/Common/Compat.swift)。`AnchoredBottomBarModifier` 通过 `kettuListMargin` 预留空间，用 `kettuGeometry` 测量高度。先确认页面是否已经处理键盘与安全区，避免重复留白。

| 用途 | 入口与版本分支 | 参照 |
|---|---|---|
| 玻璃和材质 | `.kettuGlass(in: shape, interactive: false, tint: nil, fallback: .surface)`。26 起原生，早期按普通表面 `.surface`、输入托盘 `.tray`、深色遮罩 `.darkOverlay` 取材质 | [新建会话](../../Kettu/NewSession/NewSessionView.swift)、[媒体查看器](../../Kettu/Media/MediaViewer.swift) |
| 双行标题 | `.kettuNavigationTitle(title, subtitle: subtitle, subtitleTruncation: .tail)`。文本副标题默认为 `.middle`，空字符串省略，自定义视图用尾随闭包。26 起在侧置栏分支用副标题槽，其余用 `.principal` | [总览详情](../../Kettu/Overview/OverviewDetailPage.swift)、[收件箱详情](../../Kettu/Overview/InboxDetailPage.swift) |
| 上下滚动边缘 | `.kettuScrollEdgeSoftTop()`、`.kettuScrollEdgeSoftBottom()`、`.kettuScrollEdgeTopHidden(flag)`。26 起按边设置柔和效果或隐藏顶部效果。15 的普通会话另用[顶部渐变](#导航与栏位)，其余保留系统表现 | [总览](../../Kettu/Overview/OverviewView.swift)、[收件箱](../../Kettu/Overview/InboxView.swift)、[会话](../../Kettu/Session/SessionScreen.swift) |
| 顶部安全区与固定底栏 | `.kettuSafeAreaBar(edge: .top) { … }`，顶部 26 起原生，早期用零间距 `safeAreaInset`。底部统一转入 `.kettuAnchoredBottomBar(extraBottomMargin: 0, ignoresKeyboardOnContent: true) { … }`，测高并预留空间 | [任务页](../../Kettu/Tasks/TaskScreen.swift)、[带搜索的归档列表](../../Kettu/Hosts/ArchivedSessionsView.swift) |
| 标签栏与工具栏 | `.kettuTabBarMinimizeOnScrollDown()` 在 26 起生效。工具栏玻璃与固定间隔已并入[条件工具栏](#导航与栏位)，使用 `hideBackground`、`spaced`，保留早期系统样式 | [主标签页](../../Kettu/Main/RootTabs.swift)、[完整计划](../../Kettu/Session/FullPlanPage.swift) |
| 外屏竖栏 | `.kettuOnVerticalBarEdgeChange { edge in … }`、`.kettuVerticalBarDisabled()`。编译器 6.4.1 及 iOS 27.1 起启用，其他情况保留原视图 | [扫码页](../../Kettu/Pairing/ScannerView.swift) |

## 检索与维护

从 Git 仓库根目录检索。以下示例以滚动监听为例，依次查表、定位定义与使用处，再核对官方基线和新增文件。官方更新后，按[适配计划](plan.md)选择对应提交。

```sh
rg -n 'onScrollGeometryChange|kettuScrollGeometry|滚动监听' docs/ios15/controls.md
rg -n -g '*.swift' 'onScrollGeometryChange|kettuScrollGeometry' Kettu KettuShare KettuWidgets KettuNotifications Packages/KettuKit/Sources
git show 73a98c5c7cb5c3165c8412671b0b52abec4b8848:Kettu/Main/TabTopBar.swift
git ls-files --others --exclude-standard -- '*.swift'
```

1. 从正式入口查到实际读取或呈现位置，对照定义与同类页面的调用。确认修饰器顺序、绑定、回调、目标归属和版本范围。
2. 共用入口新增、改名或移除时，同步维护顶部索引、原 API、复用符号、版本选择、定义文件和真实调用链接。页面私有实现标明作用域。
3. 原版新增了等效封装时，先核实各调用方的系统版本、回调和结果，再合并重复的界面实现。按[适配方案](strategy.md)处理涉及业务、系统调用或自定义动画的改动。
