<p align="center">
  <img src="docs/images/icon.png" width="128" height="128" alt="Trivium icon">
</p>

<h1 align="center">Trivium</h1>

<p align="center">
  <b>A browser for every app.</b><br>
  Slack links open in Chrome, WeChat links in Safari. Set it once, and it just works.
</p>

<p align="center">
  <a href="https://github.com/Yanwright/trivium/releases/latest"><b>Download ›</b></a>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="#install">How to install ›</a>
  &nbsp;&nbsp;&nbsp;&nbsp;
  <a href="README.md">中文 ›</a>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/hero-dark.png">
    <img src="docs/images/hero-light.png" width="100%" alt="Links from Slack and VS Code pass through Trivium to Chrome, links from WeChat and Telegram go to Safari">
  </picture>
</p>

<p align="center">
  <sub>Free and open source · 1.2 MB download · Never goes online, no data collection · Apple silicon and Intel · macOS 14 or later</sub>
</p>

<br>

<h2 align="center">Your Mac gives you one default browser.<br>Now you can have more.</h2>

<p align="center">
  You work in Chrome and browse in Safari, but the links you click don't know that.<br>
  Trivium sees which app a link came from and hands it to the browser you picked for that app.
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/before-after-dark-en.png">
    <img src="docs/images/before-after-light-en.png" width="100%" alt="Left: with one default browser, links from three apps all open in Safari. Right: with Trivium, links from Slack and VS Code open in Chrome and links from WeChat open in Safari">
  </picture>
</p>

<br>

<h2 align="center">Click. Pick.<br>That's it.</h2>

<p align="center">
  Your apps are all in one list. Choose a browser on the right.<br>
  Apps without a rule use your fallback browser, so you only set up the few that matter.
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/images/settings-dark-en.png">
    <img src="docs/images/settings-light-en.png" width="620" alt="The Trivium window: the current rules drawn at the top, the fallback browser in the middle, and a list of apps with the browser each one uses">
  </picture>
</p>

<br>

<h2 align="center">Set it up.<br>Forget it's there.</h2>

<p align="center">
  No Dock icon, no menu bar icon. While it's running, passing on a link takes about 0.1 seconds.<br>
  If it isn't running, macOS starts it when you click a link. It does its job quietly, with no window.
</p>

<br>

<h2 align="center">Links pass through.<br>They don't stay.</h2>

<p align="center">
  Trivium never goes online and keeps no history: addresses are not logged and not saved to disk.<br>
  Your rules live in one file you can open and read. The code is MIT licensed, with no third-party dependencies.
</p>

<br>

## Install

Requires macOS 14 (Sonoma) or later. One download covers both Apple silicon and Intel.

1. Download `Trivium-<version>.zip` from [Releases](https://github.com/Yanwright/trivium/releases/latest), unzip it and move `Trivium.app` to Applications. The zip also has a “Read Me First” note, which covers step 2 below.
2. macOS blocks it the first time, because the app isn't notarized by Apple (the author has no paid developer account). You only need to allow it once:
   1. Double-click Trivium. When macOS says it can't verify the app, click Done, not Move to Trash.
   2. Open System Settings › Privacy & Security, scroll down and click Open Anyway.
   3. Click Open Anyway or Open again and enter your login password.

   No Open Anyway button? It's only there for about an hour after you try to open the app, so double-click Trivium again. Or skip these steps and run this in Terminal:
   ```bash
   xattr -dr com.apple.quarantine /Applications/Trivium.app
   ```
3. Open it and set up three things in the window:
   - **Fallback browser**: starts out as your current default browser. Leave it if that's what you want.
   - **Apps with their own browser**: pick a different browser for a few apps, such as Chrome for Slack.
   - **Make Default**: click it and confirm in the system dialog. When the dot at the top turns green and says Routing your links, it's working.

Close the window and Trivium keeps running in the background. Open it again whenever you want to change a rule.

**Updating**: Trivium never goes online, so it can't tell you about new versions; check Releases yourself. Press ⌘Q to quit the old version, replace it in Applications with the new one and open it. Your rules stay.

**To remove it**: open Trivium, click Switch Back to …, press ⌘Q, then move it from Applications to the Trash. Your rules are in `~/Library/Application Support/io.github.maxiaoyancn.trivium`; you can delete that folder too.

<sub>Developed and tested on macOS 27 with Apple silicon. Version 0.1.0 also opens and passes its self-checks on macOS 15.8.3, on GitHub's virtual machines (one Apple silicon, one Intel). It has not been tried on macOS 14, macOS 26 or a physical Intel Mac yet; if something goes wrong there, please open an <a href="https://github.com/Yanwright/trivium/issues">issue</a>.</sub>

## FAQ

<details>
<summary>Why does it have to be the default browser?</summary>

macOS only hands links to the default browser. No other app gets to see them. So Trivium takes that spot, receives the link and passes it to a real browser. It never shows web pages itself.

</details>

<details>
<summary>Why did an app's sign-in window move to Safari?</summary>

Some apps ask macOS to show a web window for signing in (Apple's `ASWebAuthenticationSession`). macOS only looks to the default browser for this, and falls back to Safari when the default browser doesn't support it. Trivium has no web window and can't handle a sign-in, so these go to Safari, and you may have to sign in again there.

Rules don't apply to them. Switch back to your previous default browser and they go back too. Apps that simply open a normal web page to sign in are not affected.

</details>

<details>
<summary>Which links can't it route?</summary>

Any link that never reaches the system:

- Links inside an app's own web view, such as articles opened inside WeChat
- Links you click inside a browser
- Apps that are hard-coded to open a specific browser

</details>

<details>
<summary>Why do links from the open command in Terminal sometimes ignore my rules?</summary>

`open` exits less than a millisecond after sending the link, and once it's gone there is no way to tell who ran it. Trivium then can't identify the source and uses your fallback browser. The link is never lost, it just misses the rule. This is more common when Trivium isn't already running.

</details>

<details>
<summary>What if I delete a browser that a rule uses?</summary>

Links still open. Trivium tries, in order: the app's rule, the fallback browser, your previous default browser, Safari, then any other browser installed. The window also marks rules whose browser is gone.

</details>

<details>
<summary>What happens when I double-click an .html file?</summary>

Once Trivium is the default browser, local web pages may be sent to it too. It passes them to your fallback browser unchanged, without looking at the source or applying rules.

</details>

<details>
<summary>Can it route by address, or open a specific Chrome profile?</summary>

Not now. It only goes from "the app you clicked in" to "a browser". If you want finer rules based on addresses, take a look at [Finicky](https://github.com/johnste/finicky), which uses a configuration file.

</details>

## How it works

### Architecture

```mermaid
flowchart TB
    apps["The app you click in<br>Slack, WeChat, Terminal…"] --> mac["macOS<br>uses the default browser"]
    mac -- "links, web pages" --> receiver

    subgraph shell["Sources/Trivium · AppKit shell"]
        receiver["LinkReceiver<br>receives, passes on"] --> source["SourceApp<br>finds the source"]
        system["MacSystem<br>finds apps, sets default"]
    end

    subgraph ui["Sources/RouterUI · SwiftUI interface"]
        view["SettingsView<br>settings window"] --> model["SettingsModel<br>rules and state"]
    end

    subgraph core["Sources/RouterCore · pure logic"]
        accept["WebLink · LocalPage · LoopGuard<br>what to accept, no loops"]
        router["Router<br>which one first"]
        store["RuleStore<br>loads, saves rules"]
    end

    receiver --> model
    receiver --> accept
    model --> router
    model --> store
    model -- "SystemSide" --> system
    receiver -- "NSWorkspace" --> browsers["Browsers<br>Chrome, Safari…"]
```

`RouterCore` decides which browser to use. It touches neither the interface nor the system, so all of it can be unit tested. Whenever `RouterUI` needs something from the system it goes through the `SystemSide` protocol, which tests and screenshots replace with a fake, so they never touch your real default browser.

### The path of a link

```mermaid
sequenceDiagram
    autonumber
    actor user as You
    participant slack as Slack
    participant mac as macOS
    participant recv as LinkReceiver
    participant src as SourceApp
    participant model as SettingsModel · Router
    participant chrome as Chrome

    user->>slack: Click a link
    slack->>mac: Open in the default browser
    Note over mac: Starts Trivium if it isn't running
    mac->>recv: Link event with the sender's process ID
    recv->>src: Which app is this process?
    src-->>recv: Slack
    recv->>model: Who gets links from Slack?
    model-->>recv: Chrome, Safari…, in order
    recv->>mac: Open in Chrome
    mac->>chrome: The link
    Note over recv: If that fails, try the next one
```

### Key ideas

- **The source comes from a process ID.** A link event carries the sender's process ID (`keySenderPIDAttr`). Starting there and walking up through parent processes, the first one registered with the system as an app is the source. A helper inside an app counts as that app, and a command run in a terminal counts as the terminal.
- **Looking for `.app` in the path is not enough.** Some command line tools live inside an `.app` of their own but are not registered as apps. Those have to be skipped, or the source comes out wrong.
- **No window when a link starts it.** `launchIsDefaultUserInfoKey` in the launch notification tells apart you opening the app and macOS starting it for a link. In the second case it passes the link on and stays quiet.
- **Links arrive as events, files through the older API.** Trivium registers for link events itself because it needs the sender's process ID. Implementing the newer `application(_:open:)` would make AppKit take the links as well and the source would be lost, so local web pages use `application(_:openFiles:)`.
- **It never picks itself, and links don't bounce.** Some browsers hand a link back to the system default browser, which brings it back to Trivium. If the same link returns within 3 seconds from the browser it was just given to, the next browser is tried.
- **It only takes what it should.** Links must be `http` or `https`; files must be web pages that exist on this Mac. Nothing else is passed on. Browsers are opened with `NSWorkspace` only, never by building a command.
- **Changing the default, one step at a time.** It asks for `http` first, then checks `https`. macOS usually changes both together, and if so there is no second request and no second dialog.
- **No traces.** Addresses and file names are only ever in memory. When something fails, the log records just the browser's ID and an error code, and links are opened without being added to Recent Items.
- **The signature only depends on the bundle ID.** A local build uses an ad hoc signature whose fingerprint changes every time, so the designated requirement is set to `identifier "io.github.maxiaoyancn.trivium"`. macOS still recognizes a new build as the same app.

For exact behavior and known limits, see [docs/spec.md](docs/spec.md) (Chinese).

### Code layout

| Location | What it does |
|---|---|
| `Sources/RouterCore/Router.swift` | Orders the browsers to try; stops links bouncing back |
| `Sources/RouterCore/WebLink.swift`, `LocalPage.swift` | Which links and files are accepted |
| `Sources/RouterCore/RuleBook.swift`, `RuleStore.swift` | The rules, and loading and saving them |
| `Sources/RouterUI/SettingsModel.swift`, `SystemSide.swift` | State behind the interface; the protocol for everything asked of the system |
| `Sources/RouterUI/SettingsView.swift`, `RouteStrip.swift`, `AppList.swift` | Settings window, the diagram at the top, the app list |
| `Sources/RouterUI/Strings.swift`, `Palette.swift`, `IconView.swift` | Chinese and English text, colors, the app icon |
| `Sources/Trivium/LinkReceiver.swift`, `SourceApp.swift` | Receives links, finds the source, passes them to a browser |
| `Sources/Trivium/MacSystem.swift` | Finds apps and browsers, changes the default browser |
| `Sources/Trivium/AppDelegate.swift`, `SettingsWindow.swift`, `MainMenu.swift` | Launch, window, menus |
| `Sources/Trivium/SelfCheck.swift`, `Snapshots.swift`, `ReadmeImages.swift`, `FakeSystem.swift` | Interface self-check, off-screen images, and the fake system they use |
| `Tests/Harness` | Small apps for the link check: link senders and pretend browsers |

## Development

You need the full [Xcode](https://apps.apple.com/app/xcode/id497799835) (16 or later; the command line tools alone are not enough). No developer account is required.

```bash
git clone https://github.com/Yanwright/trivium.git
cd trivium
scripts/build-app.sh   # build and sign locally
scripts/install.sh     # copy it to Applications
```

| Command | What it does |
|---|---|
| `scripts/check.sh` | Unit tests, plus an interface self-check that clicks through the window with real mouse events, off screen where you can't see it |
| `scripts/build-app.sh` | Builds `build/app.noindex/Trivium.app`. Set `TRIVIUM_UNIVERSAL=1` for both Apple silicon and Intel |
| `scripts/link-check.py` | Link check: real little apps send links to the packaged app, and each link must reach the right browser. About half a minute; your default browser is not changed |
| `scripts/install.sh` | Copies it to Applications. Leaves an existing copy alone unless you add `--replace` |
| `scripts/release.sh` | Runs the checks above and makes the release zip; add `--publish` to create the GitHub release |
| `scripts/snapshot.sh` | Renders the interface off screen into `build/shots` |
| `scripts/readme-images.sh` | Redraws the images on this page |
| `scripts/make-icon.sh` | Redraws the app icon |

Automated tests can't touch the real default browser setting. What to click through by hand before a release is in [docs/self-test.md](docs/self-test.md) (Chinese).

## Acknowledgements

The idea of becoming the default browser and passing links on comes from [Finicky](https://github.com/johnste/finicky) (MIT). Trivium does not use its code.

App icons and names in the images belong to their respective owners and are shown for illustration only.

## License

[MIT](LICENSE)

## Contact

Questions, ideas, or just want to say hi? Find me on X: [@neo_yanxiao](https://x.com/neo_yanxiao), or open an [issue](https://github.com/Yanwright/trivium/issues).

## More apps

- [Tessera](https://github.com/Yanwright/tessera): snap windows into place with a shortcut or a drag.
- [Pictor](https://github.com/Yanwright/pictor): capture, annotate and pin screenshots from the menu bar, plus screen recording, scrolling capture and text recognition.

See everything at [Yanwright](https://github.com/Yanwright).
