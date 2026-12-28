<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="Trivium 图标">
</p>

<h1 align="center">Trivium</h1>

<p align="center">
  <b>每个应用，各有各的浏览器。</b><br>
  Slack 里的链接去 Chrome，微信里的去 Safari。设一次，以后点开就对。
</p>

<p align="center">
  <a href="https://github.com/Yanwright/trivium/releases/latest"><b>下载最新版 ›</b></a>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="#安装">安装说明 ›</a>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="README.en.md">English ›</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
    <img src="docs/images/hero-light.png" width="100%" alt="Slack 和 VS Code 的链接经过 Trivium 去了 Chrome，微信和 Telegram 的链接去了 Safari">
  </picture>
</p>

<p align="center">
  <sub>免费开源 · 下载约 1.2 MB · 不联网，不收集数据 · Apple 芯片和 Intel · macOS 14 或更新</sub>
</p>

<br>

<h2 align="center">Mac 只让你选一个默认浏览器。<br>现在不用只选一个了。</h2>

<p align="center">
  工作用 Chrome，自己上网用 Safari，可点开的链接从来不管这些。<br>
  Trivium 看链接是哪个应用发来的，再用你为它选好的浏览器打开。
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/before-after-dark-zh.png">
    <img src="docs/images/before-after-light-zh.png" width="100%" alt="左：只有一个默认浏览器，三个应用的链接都进 Safari。右：装上 Trivium，Slack 和 VS Code 的去 Chrome，微信的去 Safari">
  </picture>
</p>

<br>

<h2 align="center">点一下，选好。<br>就这么多。</h2>

<p align="center">
  Mac 上的应用都列在这里，在右边给它选一个浏览器。中文名能用拼音搜，打 wx 就找到微信。<br>
  没单独设的，都用兜底浏览器打开，所以只用管那几个特别的。
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark-zh.png">
    <img src="docs/images/settings-light-zh.png" width="620" alt="Trivium 的窗口：顶上画着现在生效的规则，中间是兜底浏览器，下面是应用列表，每个应用右边是它用的浏览器">
  </picture>
</p>

<br>

<h2 align="center">设好以后，<br>就当它不在。</h2>

<p align="center">
  不占 Dock，也没有菜单栏图标。开着的时候，转一条链接大约 0.1 秒。<br>
  没开着也没关系，点链接时系统会把它叫起来，转完安静待着，不弹窗口。
</p>

<br>

<h2 align="center">链接只经过它，<br>不留在它那里。</h2>

<p align="center">
  Trivium 不联网，也不记你打开过什么：网址不写日志，不存硬盘。<br>
  规则存在一个你能直接打开看的文件里。代码以 MIT 许可证开源，没有第三方依赖。
</p>

<br>

## 安装

需要 macOS 14（Sonoma）或更新。Apple 芯片和 Intel 用同一个安装包。

1. 到 [Releases](https://github.com/Yanwright/trivium/releases/latest) 下载 `Trivium-<版本>.zip`，解压后把 `Trivium.app` 拖进「应用程序」。压缩包里还有一份「先看这里」，写的就是下面第 2 步。
2. 第一次打开会被系统拦住，因为这个包没有经过 Apple 公证（作者没有付费开发者账号）。放行一次，以后就能正常打开：
   1. 先双击打开一次 Trivium。弹窗说无法验证，点「完成」，别点「移到废纸篓」。
   2. 打开「系统设置 › 隐私与安全性」（macOS 27 里叫「隐私与安全」），滚到页面下方，点「仍要打开」。
   3. 再点一次「仍要打开」或「打开」，输入登录密码。

   找不到「仍要打开」？它只在你试着打开以后的一小时左右出现，回到第 1 步再双击一次。也可以不走上面这几步，直接在终端运行：
   ```bash
   xattr -dr com.apple.quarantine /Applications/Trivium.app
   ```
3. 打开以后，在窗口里设三样：
   - **兜底浏览器**：一开始就是你现在的默认浏览器，不想换就不用动。
   - **单独设的应用**：给几个应用选别的浏览器，比如 Slack 选 Chrome。
   - **设为默认浏览器**：点这个按钮，在系统弹窗里确认。顶上变成绿点「正在分流」，就开始工作了。

窗口关掉以后它还在后台。想改规则，再打开一次 Trivium，窗口就回来。

**更新**：Trivium 不联网，所以不会提示有新版，要自己到 Releases 看。按 ⌘Q 退出旧版，用新版替换「应用程序」里的那份再打开，规则会留着。

**不想用了**：打开 Trivium，点「换回 …」，按 ⌘Q 退出，再把它从「应用程序」移到废纸篓。规则在 `~/Library/Application Support/io.github.maxiaoyancn.trivium`，可以一起删掉。

<sub>在 macOS 27、Apple 芯片上开发和测试。0.1.0 也在 macOS 15.8.3 上试过（GitHub 的虚拟机，Apple 芯片和 Intel 各一台），能打开，自检全过。macOS 14、macOS 26 和 Intel 真机还没试过，遇到问题请提 <a href="https://github.com/Yanwright/trivium/issues">Issue</a>。</sub>

## 常见问题

<details>
<summary>为什么一定要设成默认浏览器？</summary>

macOS 只把链接交给默认浏览器，别的应用拿不到。所以 Trivium 要先坐到这个位置上，收下链接，再转给真正的浏览器。它自己不显示网页。

</details>

<details>
<summary>有个应用的登录窗口，怎么跑到 Safari 去了？</summary>

有些应用登录时，会请系统弹一个网页窗口（苹果的 `ASWebAuthenticationSession`）。系统只找默认浏览器来做这件事，默认浏览器不支持，就交给 Safari。Trivium 没有网页窗口，做不了登录，所以这类登录会到 Safari，可能要重新登录一次。

规则管不到它。换回原来的默认浏览器，它就跟着回去。点登录以后直接打开普通网页的应用不受影响。

</details>

<details>
<summary>哪些链接它管不到？</summary>

不经过系统的都管不到：

- 应用自带的网页窗口，比如微信里直接打开的文章
- 在浏览器里点的链接
- 写死了用某个浏览器打开的应用

</details>

<details>
<summary>在终端里用 open 打开的链接，为什么有时不按规则走？</summary>

`open` 发完链接不到 1 毫秒就退出了，退出以后就查不到是谁跑的它。这时 Trivium 认不出来源，会用兜底浏览器。链接不会丢，只是规则没套上；Trivium 没开着的时候更常见。

</details>

<details>
<summary>规则里的浏览器被我删了，链接会打不开吗？</summary>

不会。它会依次试：这个应用的规则、兜底浏览器、原来的默认浏览器、Safari、其他装着的。窗口里也会标出哪条规则的浏览器不在了。

</details>

<details>
<summary>双击 .html 文件会怎样？</summary>

设成默认浏览器以后，双击本地网页文件也可能交到 Trivium 手里。它会原样转给兜底浏览器，不看来源，也不套规则。

</details>

<details>
<summary>能按网址分吗？能指定 Chrome 的某个用户吗？</summary>

现在都不能，只能按「从哪个应用点的」选到某个浏览器。想按网址写更细的规则，可以看看 [Finicky](https://github.com/johnste/finicky)，它用配置文件来写。

</details>

## 技术实现

### 架构

```mermaid
flowchart TB
    apps["点链接的应用<br>Slack、微信、终端…"] --> mac["macOS<br>交给默认浏览器"]
    mac -- "链接、网页文件" --> receiver

    subgraph shell["Sources/Trivium · AppKit 外壳"]
        receiver["LinkReceiver<br>收链接，转出去"] --> source["SourceApp<br>认来源"]
        system["MacSystem<br>查应用，改默认"]
    end

    subgraph ui["Sources/RouterUI · SwiftUI 界面"]
        view["SettingsView<br>设置窗口"] --> model["SettingsModel<br>规则和状态"]
    end

    subgraph core["Sources/RouterCore · 纯逻辑"]
        accept["WebLink · LocalPage · LoopGuard<br>收不收，防回弹"]
        router["Router<br>先试哪个"]
        store["RuleStore<br>读写规则"]
    end

    receiver --> model
    receiver --> accept
    model --> router
    model --> store
    model -- "SystemSide" --> system
    receiver -- "NSWorkspace" --> browsers["浏览器<br>Chrome、Safari…"]
```

`RouterCore` 决定用哪个浏览器，不碰界面和系统，全部能单测。`RouterUI` 要问系统的事都经过 `SystemSide` 协议，测试和出图时换成假的，不会动到真的默认浏览器设置。

### 一条链接怎么走

```mermaid
sequenceDiagram
    autonumber
    actor user as 你
    participant slack as Slack
    participant mac as macOS
    participant recv as LinkReceiver
    participant src as SourceApp
    participant model as SettingsModel · Router
    participant chrome as Chrome

    user->>slack: 点一条链接
    slack->>mac: 用默认浏览器打开
    Note over mac: Trivium 没开着就先拉起来
    mac->>recv: 链接事件，带着发送方的进程号
    recv->>src: 这个进程是哪个应用？
    src-->>recv: Slack
    recv->>model: Slack 的链接给谁？
    model-->>recv: Chrome、Safari…，按先后排好
    recv->>mac: 用 Chrome 打开
    mac->>chrome: 链接
    Note over recv: 打不开就换下一个
```

### 关键原理

- **来源看进程号。** 链接事件里带着发送方的进程号（`keySenderPIDAttr`）。从这个进程往父进程找，第一个在系统里登记成应用的就是来源。所以应用里嵌着的 helper 算在外层应用头上，终端里跑的命令算在终端头上。
- **只看路径里有没有 `.app` 不够。** 有些命令行工具自己也装在一个 `.app` 里，但没有登记成应用，要跳过去接着找，不然会认错。
- **被链接叫起来时不弹窗口。** 启动通知里的 `launchIsDefaultUserInfoKey` 能分清是你双击打开的，还是系统为了一条链接拉起来的。后一种转完就安静待着。
- **链接走事件，文件走旧接口。** 链接事件自己注册来收，因为要读发送方的进程号。如果实现了新的 `application(_:open:)`，AppKit 会把链接也接过去，来源就丢了，所以本地网页文件用的是 `application(_:openFiles:)`。
- **永远不选自己，也不来回弹。** 有的浏览器收到链接会再交给系统默认浏览器，链接就又回到 Trivium。3 秒之内，同一条链接从刚交给的那个浏览器弹回来，就换下一个。
- **只收该收的。** 链接只收 `http` 和 `https`；文件只收本机上真的存在的网页文件。其他一律不转。打开浏览器只用 `NSWorkspace`，不拼命令。
- **改默认浏览器一次一步。** 先请系统改 `http`，成了再看 `https`。系统通常两个一起改，已经改好就不再请求，免得弹第二次确认。
- **不留痕迹。** 网址和文件名只在内存里经手。出错时日志里只记浏览器的 ID 和错误码，转链接时也不让系统记进「最近使用」。
- **签名只认 Bundle ID。** 本机编译用临时签名，每次的指纹都不一样，所以签名的指定要求写成 `identifier "io.github.maxiaoyancn.trivium"`，换了新版系统还认得是同一个 App。

具体行为和已知限制见 [docs/spec.md](docs/spec.md)。

### 代码结构

| 位置 | 作用 |
|---|---|
| `Sources/RouterCore/Router.swift` | 排出先试哪个浏览器；防止链接来回弹 |
| `Sources/RouterCore/WebLink.swift`、`LocalPage.swift` | 哪些链接和文件能收 |
| `Sources/RouterCore/RuleBook.swift`、`RuleStore.swift` | 规则和它的存取 |
| `Sources/RouterUI/SettingsModel.swift`、`SystemSide.swift` | 界面背后的状态；要问系统的事都从这个协议走 |
| `Sources/RouterUI/SettingsView.swift`、`RouteStrip.swift`、`AppList.swift` | 设置窗口、顶上的示意图、应用列表 |
| `Sources/RouterUI/Strings.swift`、`Palette.swift`、`IconView.swift` | 中英文案、配色、App 图标 |
| `Sources/Trivium/LinkReceiver.swift`、`SourceApp.swift` | 收链接、认来源、转给浏览器 |
| `Sources/Trivium/MacSystem.swift` | 查应用和浏览器，改默认浏览器 |
| `Sources/Trivium/AppDelegate.swift`、`SettingsWindow.swift`、`MainMenu.swift` | 启动、窗口、菜单 |
| `Sources/Trivium/SelfCheck.swift`、`Snapshots.swift`、`ReadmeImages.swift`、`FakeSystem.swift` | 界面自检、离屏出图、它们用的假系统 |
| `Tests/Harness` | 收链接自检用的小应用：发链接的、假浏览器 |

## 开发

需要完整的 [Xcode](https://apps.apple.com/app/xcode/id497799835)（16 或更新，只装命令行工具不够），不用开发者账号。

```bash
git clone https://github.com/Yanwright/trivium.git
cd trivium
scripts/build-app.sh   # 编译，在本机签名
scripts/install.sh     # 装进「应用程序」
```

| 命令 | 做什么 |
|---|---|
| `scripts/check.sh` | 单元测试，加上界面自检（用真的鼠标事件点一遍，窗口在屏幕之外，看不见） |
| `scripts/build-app.sh` | 编译打包到 `build/app.noindex/Trivium.app`。加 `TRIVIUM_UNIVERSAL=1` 编 Apple 芯片和 Intel 两种 |
| `scripts/link-check.py` | 收链接自检：几个真的小应用对着打好的包发链接，看每条到没到该到的浏览器。约半分钟，不改你的默认浏览器 |
| `scripts/install.sh` | 装进「应用程序」。已经装着的不动，换新版加 `--replace` |
| `scripts/release.sh` | 跑完上面的检查，打成发版用的 zip；加 `--publish` 发到 GitHub Release |
| `scripts/snapshot.sh` | 把界面离屏画成图，放到 `build/shots` |
| `scripts/readme-images.sh` | 重画本页的图 |
| `scripts/make-icon.sh` | 重画 App 图标 |

自动测试碰不到真的默认浏览器设置，发版前要在真机上点的见 [docs/self-test.md](docs/self-test.md)。

## 致谢

「自己当默认浏览器，再把链接转出去」这个思路来自 [Finicky](https://github.com/johnste/finicky)（MIT）。Trivium 没有用它的代码。

图里的应用图标和名字属于各自的公司，这里只用来示意。

## 许可证

[MIT](LICENSE)

## 联系作者

有问题、建议，或者只是想聊聊，来 X 找我：[@neo_yanxiao](https://x.com/neo_yanxiao)，也可以直接提 [Issue](https://github.com/Yanwright/trivium/issues)。

## 更多 App

- [Tessera](https://github.com/Yanwright/tessera)：窗口贴靠，一个快捷键把窗口摆整齐。
- [Pictor](https://github.com/Yanwright/pictor)：截图标注，菜单栏里截图、原地标注、贴图，还能录屏、长截图、识别文字。

全部作品见 [Yanwright](https://github.com/Yanwright)。
