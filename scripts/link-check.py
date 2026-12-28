#!/usr/bin/env python3
"""收链接的自检：真的进程对着发。先跑 scripts/build-app.sh，再跑它，约半分钟。

几个小「来源应用」把链接交给我们的 App，App 再转给几个假浏览器，看每条是不是到了该到的那个。
- 用的是打好的包换个 Bundle ID 的副本（….selftest），有自己的规则文件，不碰用户的规则。
- 不改系统默认浏览器：来源应用指名道姓把链接交给这个副本。
- 假浏览器只记不开，没有窗口，不联网。跑完从系统登记里撤掉、进程按记下的进程号停掉、文件删掉。
"""
import json, os, plistlib, re, shutil, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
WORK = os.path.join(ROOT, "build/link-check.noindex")
APP = os.path.join(ROOT, "build/app.noindex/Fenliu.app")
ID = "io.github.maxiaoyancn.fenliu.selftest"
DATA = os.path.expanduser("~/Library/Application Support/" + ID)
LSREGISTER = ("/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister")
os.environ.setdefault("DEVELOPER_DIR", "/Applications/Xcode.app/Contents/Developer")
WEB = [{"CFBundleURLName": "web", "CFBundleTypeRole": "Viewer", "CFBundleURLSchemes": ["http", "https"]}]
failures = 0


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


def prepare():
    shutil.rmtree(WORK, ignore_errors=True)
    os.makedirs(WORK)
    with ThreadPoolExecutor() as pool:
        list(pool.map(lambda name: run("xcrun", "swiftc", "-O", "-swift-version", "5", os.path.join(ROOT, "Tests/Harness", name + ".swift"),
                                       "-o", os.path.join(WORK, name)), ["Sender", "FakeBrowser"]))
    shutil.copytree(APP, app("Router"), symlinks=True)
    plist = os.path.join(app("Router"), "Contents/Info.plist")
    with open(plist, "rb") as f:
        info = plistlib.load(f)
    info["CFBundleIdentifier"] = ID
    with open(plist, "wb") as f:
        plistlib.dump(info, f)
    test = "test.perappbrowser."
    for name in ["Ruled", "Plain", "Orphan", "Selfish", "Bounced"]:
        bundle(app(name), "Sender", test + name.lower())
    helper = os.path.join(app("Ruled"), "Contents/Helpers/RuledHelper.app")
    bundle(helper, "Sender", test + "ruled.helper")
    sign(helper)
    bundle(app("One"), "FakeBrowser", test + "one", CFBundleURLTypes=WEB)
    bundle(app("Two"), "FakeBrowser", test + "two", CFBundleURLTypes=WEB)
    bundle(app("Bouncer"), "FakeBrowser", test + "bouncer", CFBundleURLTypes=WEB, BounceTo=app("Router"))
    apps = ["Ruled", "Plain", "Orphan", "Selfish", "Bounced", "One", "Two", "Bouncer", "Router"]
    with ThreadPoolExecutor() as pool:
        list(pool.map(sign, map(app, apps)))
    for name in ["One", "Two", "Bouncer"]:
        run(LSREGISTER, "-f", app(name))

    def ref(name):
        return {"id": test + name.lower(), "name": name}
    os.makedirs(DATA, exist_ok=True)
    with open(os.path.join(DATA, "rules.json"), "w", encoding="utf-8") as f:
        json.dump({"fallback": ref("One"), "rules": [
            {"app": ref("Ruled"), "browser": ref("Two")},
            {"app": ref("Orphan"), "browser": ref("Deleted")},
            {"app": ref("Selfish"), "browser": {"id": ID, "name": "Router"}},
            {"app": ref("Bounced"), "browser": ref("Bouncer")},
        ]}, f)


def clean():
    for pid, _ in ours():
        try:
            os.kill(pid, 15)
        except ProcessLookupError:
            pass
    for name in ["One", "Two", "Bouncer", "Router", "Ruled", "Plain", "Orphan", "Selfish", "Bounced"]:
        subprocess.run([LSREGISTER, "-u", app(name)], capture_output=True)
    shutil.rmtree(DATA, ignore_errors=True)
    subprocess.run(["defaults", "delete", ID], capture_output=True)
    shutil.rmtree(WORK, ignore_errors=True)


def main():
    mark = "m%d" % int(time.time())
    link = lambda name: "https://example.com/%s/%s?token=secret-%s" % (mark, name, mark)
    began = time.strftime("%Y-%m-%d %H:%M:%S")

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
        "应用跑 open 命令发的：按那个应用的规则": (lambda: send("Ruled", link("cli"), flags=["--via-open"]), "cli", ["Two"]),
        "浏览器把链接又弹回来：换下一个，不来回转": (lambda: send("Bounced", link("bounced")), "bounced", ["Bouncer", "One"]),
    }
    with ThreadPoolExecutor(len(jobs) + 2) as pool:
        running = {name: pool.submit(job[0]) for name, job in jobs.items()}
        pool.submit(send, "Plain", link("pair-1"), link("pair-2"))
        pool.submit(send, "Plain", "ftp://example.com/" + mark, "fenliu-test://" + mark)
    for name, (_, key, expected) in jobs.items():
        hits = wait_for(link(key), len(expected))
        check(name, [w for _, w in hits] == expected, str(hits))
    check("一次发两条，两条都到", all([w for _, w in wait_for(link(k))] == ["One"] for k in ["pair-1", "pair-2"]))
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
    check("每条链接只到一次，没有多出来的", len(everything) == 1 + 6 + 2 + 2 + 3, str(len(everything)))
    check("ftp 和自定义协议没有转出去", not any(not l.startswith("https://") for _, _, l in everything))
    check("一直是同一个进程，没崩过", router_pid() == pid)
    windows = run(os.path.join(WORK, "windows"), str(pid)).strip() if pid else "?"
    check("全程没有弹出窗口", windows == "0", windows)

    # 隐私：规则文件、偏好设置、系统日志里都不能有刚才的链接。
    leaks = [f for f in subprocess.run(["grep", "-rl", mark, DATA, os.path.expanduser("~/Library/Preferences/%s.plist" % ID)],
                                       capture_output=True, text=True).stdout.splitlines()]
    check("网址没有写进规则和偏好设置", not leaks, str(leaks))
    log = subprocess.run(["/usr/bin/log", "show", "--start", began, "--info", "--debug", "--style", "compact",
                          "--predicate", "processIdentifier == %d" % (pid or 0)], capture_output=True, text=True).stdout
    check("系统日志里我们这个进程的 %d 行没有网址" % log.count("\n"), log.count("\n") > 1 and mark not in log)


if not os.path.isdir(APP):
    sys.exit("先跑 scripts/build-app.sh")
try:
    prepare()
    with open(os.path.join(WORK, "windows.swift"), "w") as f:
        f.write('import CoreGraphics\nimport Foundation\nlet pid = Int(CommandLine.arguments[1])!\n'
                'let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []\n'
                'print(all.filter { $0["kCGWindowOwnerPID"] as? Int == pid && $0["kCGWindowLayer"] as? Int == 0 }.count)\n')
    run("xcrun", "swiftc", os.path.join(WORK, "windows.swift"), "-o", os.path.join(WORK, "windows"))
    main()
finally:
    clean()
print("收链接自检全部通过" if not failures else "收链接自检有 %d 项没过" % failures)
sys.exit(1 if failures else 0)
