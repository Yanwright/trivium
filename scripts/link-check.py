#!/usr/bin/env python3
"""收链接的自检：真的进程对着发。先跑 scripts/build-app.sh，再跑它，约半分钟。

几个小「来源应用」把链接交给我们的 App，App 再转给几个假浏览器，看每条是不是到了该到的那个。
- 用的是打好的包换个 Bundle ID 的副本（….selftest），有自己的规则文件，不碰用户的规则。
- 不改系统默认浏览器：来源应用指名道姓把链接交给这个副本。
- 假浏览器只记不开，没有窗口，不联网。跑完从系统登记里撤掉、进程按记下的进程号停掉、文件删掉。
"""
import json, os, pathlib, plistlib, shutil, subprocess, sys, tempfile, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "build/link-check.noindex")
APP = os.path.join(ROOT, "build/app.noindex/Trivium.app")
ID = "io.github.maxiaoyancn.trivium.selftest"
PAGES = os.path.join(os.path.realpath(tempfile.gettempdir()), "trivium-pages-%d" % os.getpid())
TEST = "test.trivium."
APPS = ["Ruled", "Plain", "Orphan", "Selfish", "Bounced", "Tool", "One", "Two", "Bouncer", "Router"]
HELPER = os.path.join(WORK, "Ruled.app/Contents/Helpers/RuledHelper.app")
DATA = os.path.expanduser("~/Library/Application Support/" + ID)
LSREGISTER = ("/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister")
os.environ.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
WEB = {"CFBundleURLTypes": [{"CFBundleURLName": "web", "CFBundleTypeRole": "Viewer", "CFBundleURLSchemes": ["http", "https"]}],
       "CFBundleDocumentTypes": [{"CFBundleTypeName": "page", "CFBundleTypeRole": "Viewer", "LSHandlerRank": "Alternate",
                                  "LSItemContentTypes": ["public.html"]}]}
failures = 0
defaults = ""


def check(name, passed, detail=""):
    global failures
    failures += not passed
    print(("✓ " if passed else "✗ ") + name + (("  " + detail) if detail and not passed else ""), flush=True)


def run(*command):
    return subprocess.run(command, check=True, capture_output=True, text=True).stdout


def bundle(path, binary, identifier, **extra):
    os.makedirs(os.path.join(path, "Contents/MacOS"))
    shutil.copy(os.path.join(WORK, binary), os.path.join(path, "Contents/MacOS", binary))
    info = {"CFBundleExecutable": binary, "CFBundleIdentifier": identifier, "CFBundlePackageType": "APPL", "LSUIElement": True,
            "CFBundleName": os.path.basename(path)[:-4], **extra}
    with open(os.path.join(path, "Contents/Info.plist"), "wb") as f:
        plistlib.dump(info, f)


def sign(path):
    run("codesign", "--force", "--sign", "-", "--timestamp=none", path)


def app(name):
    return os.path.join(WORK, name + ".app")


def ours():
    """从我们这个目录里跑起来的进程。"""
    out = []
    for line in run("ps", "-axo", "pid=,comm=").splitlines():
        pid, _, path = line.strip().partition(" ")
        if path.strip().startswith(WORK + "/"):
            out.append((int(pid), path.strip()))
    return out


def router_pid():
    return next((pid for pid, path in ours() if path.startswith(app("Router"))), None)


def send(sender, *links, inner="", flags=()):
    """返回发出去的时刻。"""
    out = run(os.path.join(app(sender), inner, "Contents/MacOS/Sender"), *flags, app("Router"), *links)
    return float(out.split()[0])


def received():
    try:
        with open(os.path.join(WORK, "received.log"), encoding="utf-8") as f:
            return [(float(t), who, link) for t, who, link in (line.rstrip("\n").split("\t") for line in f)]
    except FileNotFoundError:
        return []


def wait_for(link, count=1, seconds=12):
    end = time.time() + seconds
    while time.time() < end:
        hits = [(t, who) for t, who, got in received() if got == link]
        if len(hits) >= count:
            return hits
        time.sleep(0.05)
    return [(t, who) for t, who, got in received() if got == link]


def claude():
    """这个脚本要是从 Claude 桌面应用起的命令行里跑的，返回 Claude 的 Bundle ID，不然返回 None。"""
    pid = os.getpid()
    while pid > 1:
        parent, _, path = run("ps", "-o", "ppid=,comm=", "-p", str(pid)).strip().partition(" ")
        if path.strip().endswith("/Claude.app/Contents/MacOS/Claude"):
            with open(os.path.join(path.strip()[:-len("MacOS/Claude")], "Info.plist"), "rb") as f:
                return plistlib.load(f)["CFBundleIdentifier"]
        pid = int(parent)
    return None


def type_open(link):
    """在这个命令行里直接敲 open，不经过小应用。"""
    run("open", "-g", "-a", app("Router"), link)


def check_open(name, link):
    """open 命令发完不到 1 毫秒就退，来源常常来不及认（docs/spec.md 的已知限制）。
    所以只要求链接到了、只到一次；到的是规则里的 Two 还是兜底 One 都算过，把结果印出来。"""
    hits = [w for _, w in wait_for(link)]
    check(name + "：链接没丢", hits in (["One"], ["Two"]), str(hits))
    print("  这次来源%s" % ("认出来了，按规则走" if hits == ["Two"] else "没认出来，用兜底"))


def ref(name):
    return {"id": TEST + name.lower(), "name": name}


def write_rules(*more):
    os.makedirs(DATA, exist_ok=True)
    with open(os.path.join(DATA, "rules.json"), "w", encoding="utf-8") as f:
        json.dump({"fallback": ref("One"), "rules": [
            {"app": ref("Ruled"), "browser": ref("Two")},
            {"app": ref("Orphan"), "browser": ref("Deleted")},
            {"app": ref("Selfish"), "browser": {"id": ID, "name": "Router"}},
            {"app": ref("Bounced"), "browser": ref("Bouncer")},
            *more,
        ]}, f)


def quit_router(pid):
    os.kill(pid, 15)
    end = time.time() + 5
    while router_pid() and time.time() < end:
        time.sleep(0.05)
    return router_pid() is None


def prepare():
    shutil.rmtree(WORK, ignore_errors=True)
    os.makedirs(WORK)
    with ThreadPoolExecutor() as pool:
        list(pool.map(lambda name: run("xcrun", "swiftc", "-O", "-swift-version", "5", os.path.join(ROOT, "Tests/Harness", name + ".swift"),
                                       "-o", os.path.join(WORK, name)), ["Sender", "FakeBrowser", "Peek"]))
    shutil.copytree(APP, app("Router"), symlinks=True)
    plist = os.path.join(app("Router"), "Contents/Info.plist")
    with open(plist, "rb") as f:
        info = plistlib.load(f)
    info["CFBundleIdentifier"] = ID
    with open(plist, "wb") as f:
        plistlib.dump(info, f)
    for name in ["Ruled", "Plain", "Orphan", "Selfish", "Bounced"]:
        bundle(app(name), "Sender", TEST + name.lower())
    bundle(HELPER, "Sender", TEST + "ruled.helper")
    sign(HELPER)
    bundle(app("Tool"), "Sender", TEST + "tool")
    bundle(app("One"), "FakeBrowser", TEST + "one", **WEB)
    bundle(app("Two"), "FakeBrowser", TEST + "two", **WEB)
    bundle(app("Bouncer"), "FakeBrowser", TEST + "bouncer", **WEB, BounceTo=app("Router"))
    with ThreadPoolExecutor() as pool:
        list(pool.map(sign, map(app, APPS)))
    global defaults
    defaults = peek("defaults")  # 要在登记假浏览器之前问
    for name in ["One", "Two", "Bouncer"]:
        run(LSREGISTER, "-f", app(name))
    write_rules(*[{"app": {"id": id, "name": "Claude"}, "browser": ref("Two")} for id in [claude()] if id])


def clean():
    for pid, _ in ours():
        try:
            os.kill(pid, 15)
        except ProcessLookupError:
            pass
    for path in [HELPER, *map(app, APPS)]:  # 跑过的都会被系统登记，要赶在删文件之前撤
        subprocess.run([LSREGISTER, "-u", path], capture_output=True)
    shutil.rmtree(DATA, ignore_errors=True)
    subprocess.run(["defaults", "delete", ID], capture_output=True)
    shutil.rmtree(WORK, ignore_errors=True)
    shutil.rmtree(PAGES, ignore_errors=True)


def peek(what, pid=0):
    """问系统一件事：某个进程在屏幕上有几个窗口，或者现在的默认应用是谁。"""
    return run(os.path.join(WORK, "Peek"), what, str(pid)).strip()


def main():
    mark = "m%d" % int(time.time())
    link = lambda name: "https://example.com/%s/%s?token=secret-%s" % (mark, name, mark)
    began = time.strftime("%Y-%m-%d %H:%M:%S")

    # 本地网页文件：放在临时文件夹里，名字故意带空格、中文和 #。
    def page(name, folder=False):
        path = os.path.join(PAGES, "%s %s" % (mark, name))
        os.makedirs(path) if folder else open(path, "w").close()
        return path
    url = lambda path: pathlib.Path(path).as_uri()
    os.makedirs(PAGES, exist_ok=True)

    check("开始时没开着", router_pid() is None)
    sent = send("Ruled", link("cold"))
    hits = wait_for(link("cold"))
    check("App 没开着，点链接把它拉起来，到了规则里的浏览器", [w for _, w in hits] == ["Two"], str(hits))
    if hits:
        print("  首次启动到浏览器收到 %.0f 毫秒（含启动两个应用）" % ((hits[0][0] - sent) * 1000))
    pid = router_pid()
    check("拉起来以后留在后台", pid is not None)

    # 剩下的互不相干，一起发。
    jobs = {
        "有规则：到规则里的浏览器": (lambda: send("Ruled", link("ruled")), "ruled", ["Two"]),
        "没规则：到兜底": (lambda: send("Plain", link("plain")), "plain", ["One"]),
        "规则里的浏览器已经删了：到兜底": (lambda: send("Orphan", link("orphan")), "orphan", ["One"]),
        "规则写成了自己：到兜底，没有死循环": (lambda: send("Selfish", link("selfish")), "selfish", ["One"]),
        "应用里内嵌的 helper 发的：按外层应用的规则": (lambda: send("Ruled", link("helper"), inner="Contents/Helpers/RuledHelper.app"), "helper", ["Two"]),
        "应用跑自带 .app 外壳的命令行工具发的：还是按那个应用的规则":
            (lambda: send("Ruled", link("tool"), flags=["--via-tool", os.path.join(app("Tool"), "Contents/MacOS/Sender")]), "tool", ["Two"]),
        "浏览器把链接又弹回来：换下一个，不来回转": (lambda: send("Bounced", link("bounced")), "bounced", ["Bouncer", "One"]),
    }
    from_claude = claude()
    if from_claude:
        jobs["从 Claude 起的命令行里跑一个不马上退的工具发：认得出是 Claude"] = (
            lambda: run(os.path.join(app("Tool"), "Contents/MacOS/Sender"), "--as-tool", app("Router"), link("claude")), "claude", ["Two"])
    with ThreadPoolExecutor(len(jobs) + 10) as pool:
        running = {name: pool.submit(job[0]) for name, job in jobs.items()}
        pool.submit(send, "Ruled", link("cli"), flags=["--via-open"])
        pool.submit(send, "Plain", link("pair-1"), link("pair-2"))
        pool.submit(send, "Plain", "ftp://example.com/" + mark, "trivium-test://" + mark)
        # 双击：发送方有自己的规则（该去 Two），但文件不看来源，要到兜底。
        report, typed, two = page("报告 #1.html"), page("open.htm"), page("二.xhtml")
        pool.submit(send, "Ruled", url(report))
        pool.submit(send, "Ruled", url(typed), flags=["--via-open"])
        pool.submit(send, "Plain", url(two))
        for path in [page("notes.txt"), page("folder.html", folder=True), os.path.join(PAGES, mark + " gone.html")]:
            pool.submit(send, "Plain", url(path))
    for name, (_, key, expected) in jobs.items():
        hits = wait_for(link(key), len(expected))
        check(name, [w for _, w in hits] == expected, str(hits))
    check_open("应用跑 open 命令发的", link("cli"))
    check("一次发两条，两条都到", all([w for _, w in wait_for(link(k))] == ["One"] for k in ["pair-1", "pair-2"]))
    for name, path in [("双击网页文件：原样到兜底，不套发送方的规则", report), ("终端里 open 网页文件：到兜底", typed), ("xhtml 也收", two)]:
        hits = wait_for("文件 " + path)
        check(name, [w for _, w in hits] == ["One"], str(hits))
    # 已经开着的时候有多快：单独再量几次，取中间值。
    times = []
    for i in range(3):
        sent = send("Ruled", link("speed-%d" % i))
        hits = wait_for(link("speed-%d" % i))
        times += [(hits[0][0] - sent) * 1000] if hits else []
    check("开着的时候转一次的时间量到了", len(times) == 3)
    if times:
        print("  开着的时候，从点链接到浏览器收到 %.0f 毫秒" % sorted(times)[len(times) // 2])
    time.sleep(1)
    everything = received()
    check("每条链接只到一次，没有多出来的", len(everything) == 1 + sum(len(e) for _, _, e in jobs.values()) + 1 + 2 + 3 + 3, str(len(everything)))
    check("ftp 和自定义协议没有转出去", not any("://" in l and not l.startswith("https://") for _, _, l in everything))
    check("不是网页的、文件夹、不存在的文件都没有转出去", not any(w in l for _, _, l in everything for w in ["notes.txt", "folder.html", "gone.html"]))
    check("一直是同一个进程，没崩过", router_pid() == pid)
    check("没有弹出窗口或报错框", peek("windows", pid) == "0")

    # 退出以后双击文件，把它重新拉起来。趁它没开着，把 Claude 那条规则去掉。
    check("退出了", quit_router(pid))
    write_rules()
    cold = page("cold.html")
    send("Ruled", url(cold))
    hits = wait_for("文件 " + cold)
    check("App 没开着，双击网页文件把它拉起来，到兜底", [w for _, w in hits] == ["One"], str(hits))
    again = router_pid()
    time.sleep(1)
    check("这样拉起来也不弹窗口，留在后台", again is not None and peek("windows", again) == "0" and router_pid() == again)
    if from_claude:
        type_open(link("claude-plain"))
        hits = wait_for(link("claude-plain"))
        check("从 Claude 起的命令行里敲 open，Claude 没规则：到兜底", [w for _, w in hits] == ["One"], str(hits))
    else:
        print("- 跳过两项「从 Claude 起的命令行里」：这次不是从 Claude 里跑的")

    check("又退出了", quit_router(again))
    send("Ruled", link("cold-cli"), flags=["--via-open"])
    check_open("App 没开着，应用跑 open 命令把它拉起来", link("cold-cli"))
    last = router_pid()
    check("系统里 http、https、html、xhtml 的默认应用都没变", peek("defaults") == defaults, peek("defaults"))

    # 隐私：规则文件、偏好设置、系统日志里都不能有刚才的链接。
    leaks = [f for f in subprocess.run(["grep", "-rl", mark, DATA, os.path.expanduser("~/Library/Preferences/%s.plist" % ID)],
                                       capture_output=True, text=True).stdout.splitlines()]
    check("网址和文件名没有写进规则和偏好设置", not leaks, str(leaks))
    log = subprocess.run(["/usr/bin/log", "show", "--start", began, "--info", "--debug", "--style", "compact",
                          "--predicate", "processIdentifier IN {%d, %d, %d}" % (pid or 0, again or 0, last or 0)], capture_output=True, text=True).stdout
    check("系统日志里我们这个进程的 %d 行没有网址和文件名" % log.count("\n"), log.count("\n") > 1 and mark not in log)


if not os.path.isdir(APP):
    sys.exit("先跑 scripts/build-app.sh")
try:
    prepare()
    main()
finally:
    clean()
print("收链接自检全部通过" if not failures else "收链接自检有 %d 项没过" % failures)
sys.exit(1 if failures else 0)
