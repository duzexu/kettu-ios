# Kettu iOS 15–17 更新与适配计划

[适配方案](strategy.md) · [通用控件查询手册](controls.md) · [工程规则](../../AGENTS.md) · [构建说明](../development.md)

## 同步官方更新

**已集成的官方基线**　`v0.0.10+64`，提交 `73a98c5c7cb5c3165c8412671b0b52abec4b8848`。该基线标记本分支已纳入的官方源码范围。构建、交互和真机验收按下文分别核对。后续完成一次上游同步时，更新这里的标签、完整提交号和下面的 `base` 示例。保留 Git 历史用于追溯。

1. 区分官方仓库 `KettuAI/ios` 和 fork `duzexu/kettu-ios`。先在 GitHub 核对两端 `main`，相同则跳过，落后且能快进时只快进 fork 的 `main`。分叉、缺失或历史不明时暂停，不改本地分支。根据核定的官方标签与 fork 对象锁定完整目标 T。
2. 读取上次已集成基线 B 和 fork 的远端 `refs/heads/compat/ios15` 尖端 C。核对已合入情况和共同基点，在 fork 内用 `git merge-tree --write-tree "$C" "$T"` 模拟。比较 B 到 T 与 B 到 C，区分冲突、重叠自动合并和仅上游改动，覆盖新增、改名、删除、资源和目标成员，计划通过后再实施。
3. 登记原有工作树并复核远端仍为 C。仅在核准且不存在的绝对路径用 `git worktree add --detach "$candidate_dir" "$C"` 建立独立候选，在仓库外登记实际路径、设备号、inode、Git 目录和提交号。确认干净、分离 HEAD 为 C 且无进行中操作后，只在候选内首次执行 `git merge --no-commit --no-ff "$T"`。后续复核 HEAD、唯一 MERGE_HEAD、索引及现有改动后接续，保留未知现场。
4. 对照共同基线、C 的兼容实现和 T 的业务逻辑逐处解决冲突。按 P0–P11 追踪完整增量、调用、扩展和 Debug 分支，交叉核对 C、T 到候选的差异。同步受影响的手册与计划，完整集成并核对后再更新基线。格式化并排除无关差异，记录通过检查的暂存树。返修对照上轮树和测试包列出受影响入口。
5. 仅在用户明确批准最新预览、树和远端旧值仍吻合后提交，保留恰为 `[C, T]` 的双亲顺序，普通快进推回 fork 同一 `refs/heads/compat/ios15`。若远端前进，保留旧候选与提交，重新核定起点和范围，仍用锁定的 T，重新验证、复审及取得预览授权。正常结束时按任务登记逐项核对归属与状态，仅安全清理本任务临时工作树，保留外置交付物、用户检出与任务根目录。

以下为只读检查。从 Git 仓库根目录执行，将 `target_ref`、`C` 分别设置为已锁定的 T 和已核实的兼容分支完整提交号。

```sh
git status --short --branch
git remote -v
base=73a98c5c7cb5c3165c8412671b0b52abec4b8848
target=$(git rev-parse --verify "${target_ref:?请先指定官方标签或完整提交号}^{commit}")
git log --oneline "$base..$target"
git diff --find-renames --name-status "$base" "$target"
git diff --find-renames --name-status "$base" "${C:?请先指定兼容分支完整提交号}"
git diff --name-status HEAD
git ls-files --others --exclude-standard
```

若目标提交无法解析，先确认官方引用，停止使用未解析的变量。遇到上游改名时，用 `git show "${target}:Kettu/Main/RootTabs.swift"` 等命令按**新版本路径**查看原实现。上游和兼容分支名称相同也要核对完整提交号。

## 工程与系统入口

| 检查项 | 从哪里开始 | 怎样复核 |
|---|---|---|
| 目标与依赖 | [Xcode 工程](../../Kettu.xcodeproj/project.pbxproj)、[包清单](../../Packages/KettuKit/Package.swift)、[工程锁定版本](../../Kettu.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved)、[包锁定版本](../../Packages/KettuKit/Package.resolved) | 对照[各目标最低版本](strategy.md#系统与目标)。核对目录同步、目标成员、依赖平台、二进制切片、链接与资源。确认上游修改没有意外抬高部署版本。 |
| 启动与路由 | [KettuApp 与 RootView](../../Kettu/KettuApp.swift)、[MainView](../../Kettu/Main/MainView.swift)、[RootTabs](../../Kettu/Main/RootTabs.swift)、[SplitMain](../../Kettu/Main/SplitMain.swift) | 从根视图跟到手机、平板分栏和各目的页。检查深链、通知、表单和菜单是否仍指向相同路由与参数。 |
| 观察与状态 | [AppModel](../../Kettu/App/AppModel.swift)、[属性观察](../../Kettu/Common/PropertyObservation.swift)、[会话展开状态](../../Packages/KettuKit/Sources/KettuKit/SessionDisclosureStore.swift) | 区分视图立即读取、延迟标签与绑定、非界面回调。验证 15–16 的订阅和 17 起的原生观察，核对视图是否按原时机刷新。 |
| 登录与配对 | [登录呈现](../../Kettu/Account/KettuWebAuthenticationSession.swift)、[扫描器](../../Kettu/Pairing/QRScanner.swift) | 分别检查 16.4 的环境入口、17.4 的登录重载、16 起的扫描器及硬件限制。保留账号、本地连接、扫码、粘贴和手动输入路径。 |
| 分享、通知与卡片 | [分享](../../KettuShare/ShareView.swift)、[通知图片](../../KettuNotifications/BotPicture.swift)、[快捷指令](../../Kettu/Intents/KettuAppShortcuts.swift)、[小组件](../../KettuWidgets/KettuWidgets.swift) | 从操作系统实际触发，按目标区分 API 可用、扩展可加载和设备可展示。新增快捷指令检查两种语言的短语和参数。 |

## 实施批次与验收顺序

沿用 P0–P11 便于定位后续更新。页面验收由用户负责，包括默认启动、引导、模拟器操作、真机和返修复测。下表及后文的交互说明供用户自测，实施时分开记录源码、编译、核心测试与用户反馈。每次更新都要用新版本源码确定范围，并补入新增功能。

| 批次 | 实施范围 | 本批必须验证的结果 |
|---|---|---|
| P0　基线与可行性 | 固定原版、核对系统与目标，保存原版启动、主导航、会话和扩展的对照画面与交互。分别按文件和入口建立覆盖记录 | 四个目标及依赖均有明确的最低版本依据与实测状态。区分可直接复用、仅需界面兼容、需另行确认的部分。低版本正式工程尚未运行时，后续可继续核对源码及原版取证。 |
| P1　共用界面与导航 | 从 `KettuApp → RootView` 追入 `Common`、`Theme`、`Main`，检查语言、字号、图标、导航栈、标签、分栏、工具栏、抽屉、菜单、弹层、键盘和安全区 | 用原页面验证推入、重复打开、多层退出、侧滑完成与中途取消、旋转和窗口缩放。核对 [WindowSceneRoot](../../Kettu/KettuApp.swift) 的窗口导航独立、账号与主机共享，四个标签可恢复原选择，新建会话按钮只触发一次，iPad 侧栏、详情和工作台按原规则联动。15 在[任务面板](../../Kettu/Tasks/TaskScreen.swift)、[终端添加](../../Kettu/Terminal/SurfacesPage.swift)和[会话计划](../../Kettu/Session/PlanStrip.swift)交叉核对短菜单收拢、长菜单滚动及当前步骤定位。 |
| P2　首次使用与配对 | `App`、`Welcome`、`Account`、`Pairing`、添加电脑、锁屏遮罩、本地网络提示和外部配对链接 | 分别验证全新安装、引导中断后恢复、完成后重启、未登录移除最后一台电脑后返回欢迎页。账号与本地分支均走通，覆盖扫码、粘贴、确认、取消、失败、重试和解锁后打开。 |
| P3　四个根页面与跨页入口 | 首页、[总览与收件箱](../../Kettu/Overview/OverviewView.swift)、资料库、电脑，顶部账号与用量、搜索、例行任务入口、请求栏、全局提示 | 无电脑、单台、多台、离线、加载、空筛选、分组、拖动、多选和待处理状态均按原条件出现。核对筛选、折叠、离开期间摘要、多选、批量停止与归档、[请求栏](../../Kettu/Requests/RequestBar.swift)互斥和未读角标。由卡片、菜单和搜索进入同一详情时，分别核验参数和返回位置。 |
| P4　电脑与项目 | `Hosts`、`Network`、`Projects`、`Sessions`、主机通知、归档、导入与管理子页 | 从电脑页、首页项目菜单、搜索和外部入口交叉进入。核对[主机更新](../../Kettu/Hosts/HostUpdatesPage.swift)、批量进度与[项目移除](../../Kettu/Projects/ProjectRemoval.swift)失败后的状态。核验其他账号、受限权限、代理与服务配置、无项目、工作树、不同会话筛选及确认弹层的操作结果。 |
| P5　新建、会话与请求 | `NewSession`、`Session`、`Composer`、`Requests`、`Overview`，包括线程、消息卡片、子会话、附件、引用、命令和回答区 | 从空草稿到发送、流式更新、等待回答、结束与再次进入。核验滚动跟随、历史定位、键盘收放、草稿、队列、操作回调次数及详情关闭后的上下文。在[新建会话](../../Kettu/NewSession/NewSessionView.swift)切换九宫格、全键盘和候选栏，检查聚焦、收起及选择器返回后托盘与键盘间距。宽栏另查居中与恢复。对照首页、线程、抽屉和通知中的同一请求。从离开摘要进入待审抽屉，在[工作流详情](../../Kettu/Overview/OverviewDetailPage.swift)核对步骤、交付物和待发送时的撤销。核验[收件箱列表](../../Kettu/Overview/InboxView.swift)中 Bot 直达主聊天，其余发件人进入[消息详情](../../Kettu/Overview/InboxDetailPage.swift)，检查选项、审批、自动归档摘要、恢复回复和断线。 |
| P6　工作台与设备 | 会话面板、分栏工作台、`Files`、`Changes`、`Terminal`、`Devices`、`RemoteDesktop`、`Surfaces`、`Swarm`、`Plugins`、`Media` | 分别由主机、项目、会话工具抽屉和 iPad 工作台进入。核验文件与差异预览、终端锁和键盘、设备与远程画布手势、切屏与重连、[音频中断、恢复和切换后的回调](strategy.md#音频播放代理)、视频和临时文件清理、媒体缩放、浏览器、插件、成员会话及全屏返回。 |
| P7　Bot、任务与自动化 | `Bots`、`Tasks`、`Routines`、`Workflows` | 核验主聊天与指定聊天、预填新建、工作面板与各设置页、任务文档和轮次、日程、运行记录、工作流与会话互跳。从 Bot 资料进入[频道](../../Kettu/Bots/BotChannelPages.swift)和 [Webhook](../../Kettu/Bots/BotWebhookPages.swift) 的创建、详情与密钥抽屉，核对主机和项目选择。对照[任务流程图](../../Kettu/Tasks/TaskFlowchart.swift)与[总览流程图](../../Kettu/Overview/OverviewFlowViews.swift)的步骤和返回路径。 |
| P8　资料库与市场详情 | `Library`、`Artifacts`、`Marketplace`，含文档、画布、网页、表格、演示、插件、MCP、主题和工作流 | 从资料库、会话引用和直达入口分别打开。[产物查看器](../../Kettu/Artifacts/ArtifactViewer.swift)在 15 核对顶部渐变、横竖屏按钮边缘与角标、“更多”菜单和按钮之间的间距、长短菜单高度及导出取消后的操作。核验版本、评论、分享、最近删除、筛选、安装、导入、发布、授权提示与返回，保持原内容与操作可达。 |
| P9　个人设置与用量 | `Settings`、`Usage`、`Report`、账号、应用锁、语言外观、通知、存储、帮助及各层确认 | 对照头像、搜索、用量环、诊断提示等入口。验证切换语言、字号和外观后的导航恢复，账号、权限和配额变化时的可见性与操作状态。经个人页、帮助或崩溃提示进入[反馈报告](../../Kettu/Report/PhoneReportPage.swift)，核对截图、脱敏预览、合并导出与部分提交后重试。 |
| P10　扩展与外部唤起 | 三个扩展、`AppGroup`、`Intents`、`Notifications`、`Surfaces/Cards`、共享资源及 App Delegate。P0 即检查构建，各对应页面完成时联测 | 由系统分享、推送、快捷指令、组件、链接及实时活动实际进入。核验冷启动、热启动、锁定、前后台切换、重复唤起、取消和返回栈，核对[后台回复](../../Kettu/Notifications/BackgroundResponder.swift)超时与去重、[实时活动](../../Kettu/Notifications/LiveActivities.swift)冷态撤回、窄灵动岛和外部链接的目标窗口。 |
| P11　全量复核与交付 | 重扫基线与当前工作树，逐文件回查遗漏、共享调用与版本分支，按交付阶段核验安装包和用户回归结果 | 所有适用项具备源码、画面、操作和设备证据，高版本原有行为通过回归，正式产物通过下文的构建与交付检查后才可判定完成。 |

## 共用入口的交叉核对

- **P1–P4**　对照手机标签和 iPad 侧栏的总览角标、收件箱切换、未读状态与恢复。由首页、项目和全部会话分别展开同一棵子树，检查折叠后的等待、运行与未读汇总。由电脑与会话分别进入额度用尽设置。核对行和组头拖排、取消、空结果和超过六项的选择抽屉。
- **P5–P7**　发送路径沿 [ComposerSendRoute](../../Packages/KettuKit/Sources/KettuKit/ComposerSendRoute.swift) 复核，独立压缩沿 [CompactNow](../../Packages/KettuKit/Sources/KettuKit/CompactNow.swift) 复核。检查指引、排队、请求等待、断线重入和草稿保留。交叉打开[交付文件和已发附件](../../Kettu/Files/DeliveredFileSheet.swift)，验临时文件持有、导出和关闭。会话、任务、Bot 均检查工作树确认页的对象、再次确认与取消。
- **P8–P10**　资料库确认失败优先的前三条例行任务和“查看全部”，作品关闭浮层后再跳会话。联查回复、代码、终端字号及令牌单位。用外部 Bot 标识核对主应用、分享与小组件目标成员。通信通知分别测试更新成功、附件回退和无图片分支。

## 核对非界面调用

- **发送与连接**　沿 [PendingSend 与 SendOnce](../../Packages/KettuKit/Sources/KettuKit/PendingSend.swift) 核对请求 ID、复查间隔、取消和旧主机回退。[后台发送](../../Kettu/Notifications/BackgroundResponder.swift)区分未发出和可能已送达。[中继连接](../../Packages/KettuKit/Sources/KettuKit/Remote/RemoteChannel.swift)分别核对连接超时、主动取消、未结尝试和统计任务。失败计时只影响原诊断日志。
- **请求与文件**　核对外部 Bot 登录后的刷新、准备会话的选项回传、子会话的节流和补查。对照[文件草稿](../../Packages/KettuKit/Sources/KettuKit/FileDrafts.swift)的敏感文件判定和离页写回。核对[分享进度](../../Packages/KettuKit/Sources/KettuKit/AppGroup/PendingShare.swift)先于目标记录写入、上传失败重试与逐文件清理。已发附件临时副本和头像缓存分开验证。
- **匹配与准入**　用缺失次版本、命令边界和 CRLF 对照[模型档位](../../Packages/KettuKit/Sources/KettuKit/AgentProviderRouting.swift)、[空回复](../../Packages/KettuKit/Sources/KettuKit/EmptyReply.swift)和[终端执行条件](../../Packages/KettuKit/Sources/KettuKit/BlockCommand.swift)。[回复画廊](../../Kettu/Session/ReplyGalleryCard.swift)用缺失主机、空主机、编码域名和 IPv6 分别核对网页分流、图标请求及文字显示。

## 逐页核对

1. **从两个方向确定范围。** 同时检查选定官方源码的完整文件树和当前工作树。结合实际磁盘内容、Git 变更、未跟踪文件及 Xcode 目标成员，逐文件找出界面，再从原始入口反查路径。涵盖 UIKit、扩展、包、资源以及在辅助函数内构造的视图。单独识别调试画廊和工具入口。
2. **先跟原版，再跟现版。** 从调用点、参数与条件开始，递归追踪页面、子视图、辅助函数中生成的视图、修饰器、UIKit 宿主、菜单、手势、弹层、目的页和退出回调。逐项记录原版位置与现版位置，覆盖同一组件的不同调用环境。无改动文件同样核对，部分核对一律待核。
3. **按最小范围实施。** 先查[通用控件查询手册](controls.md)、[Compat.swift](../../Kettu/Common/Compat.swift) 和现有共用组件，能复用就传原值、绑定和回调。确需替换时只包住受限控件或修饰器，写明 API、版本和替换范围。切换全部调用方后只删除被取代的界面代码。禁止另建入口、整页副本、平行业务状态或流程。
4. **检查实际差异。** 对照层级、顺序、大小、字体、颜色、图标、文案、间距、对齐、按钮位置、点击范围、焦点、显隐和禁用条件。进入真实目的页，检查回调时机与次数、返回后选中项、草稿、导航栏与滚动位置。只消除适配引入的偏差，原版既有行为原样保留，不建立缺陷记录。

| 系统分界 | 优先检查的原调用 | 允许的最小处理方向 |
|---|---|---|
| 15 缺少 16 起的部分布局与导航 API | `NavigationStack`、`navigationDestination`、`Layout`、`presentationDetents`，见 [RootTabs](../../Kettu/Main/RootTabs.swift)、[FittedSheet](../../Kettu/Common/FittedSheet.swift) | 仅衔接原路径绑定与原目的视图。按需要用系统导航或 UIKit 呈现、测量和排布原内容，保留层级、拖动、关闭、焦点与尺寸规则。 |
| 15–16 缺少 17 起的部分修饰器 | 双值 / 首次触发的 `onChange`、列表边距、触觉反馈以及观察接口 | 只补视图事件与呈现差异，覆盖首次挂载、重复出现、旧值和新值、取消及回调顺序。观察声明按 P0 单独判断。 |
| 15–17 缺少 18 起的部分控件 | `Tab`、`onScrollPhaseChange`、`onScrollGeometryChange`，见 [HomeView](../../Kettu/Home/HomeView.swift)、[SessionScreen](../../Kettu/Session/SessionScreen.swift) | 复用原标签内容与选择绑定，必要时从现有滚动容器获取几何与阶段变化，继续调用原回调。按实际 SDK 重载逐处核实。 |
| 18 及以上原有分支 | 18 的磨砂样式、26 及以上玻璃样式、工具栏和标签角色等 | 保留原可用性分支。系统动画沿用各系统原生行为。引导、Bot 转场、卡片等自定义动画直接复用，无法复用时列明原因与方案，获确认后才能改变。 |

## 主流程与回归验证

- **启动与后续页面分开。** 在真实初始状态上核对首次启动、中断恢复、完成引导和未登录移除最后一台电脑。不强制覆盖引导标记。验证后续页面优先复用已完成引导的环境，直接进入受影响路径。无配对数据只验证空状态，已配对分支另验。
- **核对模拟器动态链接。** 在 iOS 和 iPadOS 18.4 以默认入口冷启动。对照[构建说明](../development.md)检查 WebKit 的加载路径，并分别验证公式与图示、评论钉隔离、缩略图等待和 PDF 渲染。模拟器与设备分别记录。
- **先走主流程。** 从首页切换各标签，进入电脑、项目与历史会话，再返回和重新进入。核验推入与侧滑、导航栏和返回图标、顶部阴影、底部标签与安全区。对照[市场页](../../Kettu/Marketplace/MarketplaceView.swift)的搜索间距、[普通列表](../../Kettu/Common/ListParts.swift)的按压反馈，以及 iPad 侧栏与详情的联动。
- **核对待处理角标。** 从首页和项目历史进入同一会话。对照零、个位、两位及超过 99 的其他会话待处理数，核对[返回按钮](../../Kettu/Session/SessionBar.swift)的可见数字、辅助功能值、标题宽度、点按和边缘侧滑完成与取消。
- **核对连续文字与辅助功能标签。** 从首页进入[用量](../../Kettu/Usage/UsageTiles.swift)，选今天，对照首卡与 Token 卡，长按今天、其他日期及无用量的柱子。在跟随语言和 K / M / B 之间切换，重进后核对中文的万和亿、近 30 天脚注、无单位数字、百分比和计数。未登录时核对[Star 提示](../../Kettu/Star/StarViews.swift)两段文字和后半句渐变。检查[文字与图标](controls.md#文字与图标)中的行内样式和整句翻译，测试后恢复原偏好与日期范围。
- **核对按需导出。** 在 15 和 16 以上系统分别从[作品查看器](../../Kettu/Artifacts/ArtifactViewer.swift)及卡片菜单导出网页 PDF 和文档 Markdown。检查选择操作前无提前生成、文件名和类型、标记正文、打印预览、存储位置选择器、取消后重试和失败返回。按[系统分享](controls.md#系统分享)联查文件树、文本预览、ZIP、SVG 及已下载附件的持有和清理。区分进入选择器与实际写入或发送。
- **会话既查首帧也查交互。** 检查[会话页](../../Kettu/Session/SessionScreen.swift)顶部渐变。让含[行内代码](../../Kettu/Session/ReplyText.swift)的中文段落自然折出短尾行，另测带引用的末行，紧接折叠工具摘要。对照列表实宽、正文所需高度和下一行起点。切换字号与方向，反复开合思考和工具行并中断动画。先在不滚动时确认立即重排，再滚出、滚回和重新打开。
- **核对输入栏边距。** 普通、新建、子会话和 Bot 入口分别核对长来源和模型名、模式退为图标、各按钮点击范围与辅助功能标签。窄屏上[控制行](../../Kettu/Session/Composer.swift)两侧各留托盘 8 点、卡片 5 点和内部 7 点。检查[输入框](../../Kettu/Common/PlainText.swift)空白、换行、清空、键盘收放、下排折叠及附件。收发、写入或其他有外部影响的操作使用获准的测试环境。
- **按版本验收。** 在可用的 iOS / iPadOS 15、16、17 环境覆盖系统分界，保留 18 及更高系统的原生回归。以同等数据、语言、字号、外观、方向和设备宽度对照原版。覆盖紧凑与常规宽度、分屏、空数据、加载、失败、受限、离线、进行中和完成状态。检查键盘、前后台、弹层、手势中断与返回恢复。
- **单列真机结果。** 对照相机、局域网权限、锁定、通知服务、系统分享、链接、快捷指令、组件和实时活动。模拟推送无法证明通知服务扩展已执行。真机安装及低版本系统的实际行为需要相应设备验证。

按入口、状态与环境在仓库外保留源码对应关系、替换依据和覆盖结果。源码、构建、模拟器操作与真机操作分别注明。逐页验收时在等价条件下记录对照画面和交互。只核对了源码、只验证了引导或只走过单一状态，其他范围仍待验。

## 构建与交付

从仓库根目录运行以下检查。使用 Xcode 26 或更高版本。以下两次编译分别验证模拟器与设备目标，设备构建关闭签名，仅用于编译和链接检查。

```sh
xcodebuild -project Kettu.xcodeproj -scheme Kettu -configuration Debug -destination 'generic/platform=iOS Simulator' build
xcodebuild -project Kettu.xcodeproj -scheme Kettu -configuration Debug -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
swift test --package-path Packages/KettuKit
git diff --cached --check
git diff --cached --stat
```

- **适配期间**使用正式 `Kettu` scheme、同一设备目标与目的地、原有 DerivedData、包解析和构建设置，采用 Debug 增量 Swift 编译。需要测试包时从设备产物封装 `Kettu-<版本>-<构建号>-Debug-Test.ipa`。避免常规 clean、清缓存、新建构建目录或反复归档。交付受影响页面和最短入口供用户自行验证，不增加 SwiftUI 布局单元测试。
- **功能稳定后**按工程正常 Release 优化配置构建主应用和三个扩展，导出独立的 `Kettu-<版本>-<构建号>-Release.ipa`。检查归档与包内 `Payload/Kettu.app`、三个 `PlugIns/*.appex` 和所需框架，核对架构、Mach-O 最低系统版本、各 `Info.plist`、嵌入依赖、图标、字体、声音、本地化、渲染资源、签名、描述文件和授权一致性。不得擅改签名或上传。
- **交付判定**用实际交付包安装、冷启动并验证适用入口，复测引导、配对、会话往返、扩展和高版本原有界面。逐文件与逐页记录相互对应，所有适用状态均已核验，系统例外逐项有据，且没有待核、待验或待确认的范围，方可将全项目标记为完成。
