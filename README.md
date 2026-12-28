# Trivium

给 Mac 上不同的应用设不同的浏览器：Slack 里点的链接用 Chrome 开，微信里点的用 Safari 开。规则只存在本机，不联网。还没发布。

## 怎么做到的

macOS 只有一个全局的默认浏览器。所以让这个 App 自己当默认浏览器：系统把链接交给它，它看是哪个应用发来的，再按规则转给真正的浏览器。平时不进 Dock，也没有菜单栏图标，没开着的时候点链接，系统会把它拉起来。

本地的网页文件（.html 这些）双击或者用 `open` 打开时，也可能交到它手里。这种不看来源、不套规则，原样转给兜底浏览器。

管不到的：应用自带的网页窗口、浏览器里点的链接、写死了用某个浏览器的应用。有些应用的登录弹窗会改到 Safari 里。细节见 [docs/spec.md](docs/spec.md)。

思路参考了 [Finicky](https://github.com/johnste/finicky)（MIT），没有用它的代码。

## 编译和打开

需要 macOS 14 以上和完整的 Xcode。

```bash
scripts/build-app.sh && scripts/install.sh && open /Applications/Trivium.app
```

窗口关了它还在后台。再双击一次就能把窗口叫出来。

## 开发

| 命令 | 做什么 |
|---|---|
| `scripts/check.sh` | 单元测试，加上界面自检（真的窗口、真的鼠标事件，窗口在屏幕之外而且全透明） |
| `scripts/link-check.py` | 收链接自检：几个真的小应用对着打好的包发链接，看到没到该到的浏览器。约半分钟，不动系统默认浏览器 |
| `scripts/install.sh` | 把打好的包装进「应用程序」。已经装着的不动，要换新版加 `--replace` |
| `scripts/snapshot.sh` | 把界面离屏画成图，放到 `build/shots` |
| `scripts/make-icon.sh` | 重画 App 图标 |

代码分三层：`RouterCore` 决定用哪个浏览器，`RouterUI` 是界面和状态，`Trivium` 收链接、认来源、打开浏览器。要在真机上点的见 [docs/self-test.md](docs/self-test.md)。

## 存了什么

只有 `~/Library/Application Support/io.github.maxiaoyancn.trivium/rules.json`，能直接打开看：兜底浏览器、原来的默认浏览器、每条规则。要手改，先退出 App。打开过的网址和文件名不存，也不写日志。

代码用 MIT 许可证。
