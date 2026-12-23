"""python3 tests/test_claudito.py"""
import datetime as dt
import json
import os
import re
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True   # new files in the plugin folder reload the shell

import tempfile
import time
import unittest

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, ROOT)

import activity  # noqa: E402
import answers  # noqa: E402
import chimes  # noqa: E402
import focus  # noqa: E402
import insights  # noqa: E402
import limits  # noqa: E402
import seasons  # noqa: E402
import wake  # noqa: E402

HOOK = os.path.join(ROOT, "claudito-hook")
NOW = 1_000_000.0
MARKUP = "/usr/share/omarchy/shell/plugins/notifications/Markup.js"
BASH = {"tool_name": "Bash", "tool_input": {"command": "make", "description": "Build"}}
GREP = {"tool_name": "Grep", "tool_input": {"pattern": "x"}}


class Hook(unittest.TestCase):
    """Runs the real hook in a process of its own, in an empty folder."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = tmp.name
        self.env = {**os.environ, "XDG_RUNTIME_DIR": self.dir}

    def send(self, event, **fields):
        ev = {"hook_event_name": event, "session_id": "s", "cwd": "/x/proj", **fields}
        self.run_hook(json.dumps(ev).encode())
        return self.state()

    def run_hook(self, data):
        r = subprocess.run([sys.executable, HOOK], input=data, env=self.env, capture_output=True, timeout=20)
        self.assertEqual((r.returncode, r.stdout, r.stderr), (0, b"", b""))

    def state(self):
        try:
            with open(os.path.join(self.dir, "claudito", "state.json"), encoding="utf-8") as f:
                return json.load(f)["sessions"]["s"]
        except FileNotFoundError:
            return {}

    def test_idle_notification_is_not_waiting(self):
        self.send("Stop")
        s = self.send("Notification", notification_type="idle_prompt", message="Claude is waiting for your input")
        self.assertEqual(s["mode"], "done")

    def test_idle_notification_without_type(self):
        self.send("Stop")
        self.assertEqual(self.send("Notification", message="Claude is waiting for your input")["mode"], "done")
        self.assertEqual(self.send("Notification", message="Claude needs your permission")["mode"], "waiting")

    def test_informative_notifications(self):
        self.send("UserPromptSubmit")
        for kind in ("auth_success", "agent_completed", "something_new"):
            self.assertEqual(self.send("Notification", notification_type=kind)["mode"], "thinking")

    def test_permission(self):
        self.send("PreToolUse", **BASH)
        s = self.send("PermissionRequest", **BASH)
        self.assertEqual((s["mode"], s["tool"], s["detail"], s["resume"]), ("waiting", "Bash", "Build", "terminal"))
        again = self.send("Notification", notification_type="permission_prompt", message="Claude needs permission")
        self.assertEqual(again, s)   # the reminder changes nothing
        self.assertEqual(self.send("PostToolUse", **BASH)["mode"], "thinking")

    def test_late_pretooluse_does_not_hide_permission(self):
        self.send("PermissionRequest", **BASH)
        self.assertEqual(self.send("PreToolUse", **BASH)["mode"], "waiting")

    def test_parallel_tool_does_not_hide_permission(self):
        self.send("PermissionRequest", **BASH)
        self.assertEqual(self.send("PostToolUse", **GREP)["mode"], "waiting")

    def test_subagent_does_not_hide_permission(self):
        self.send("PermissionRequest", **BASH)
        self.assertEqual(self.send("PreToolUse", agent_id="a1", **GREP)["mode"], "waiting")
        self.assertEqual(self.send("PreToolUse", **GREP)["mode"], "search")   # you said no; it went on

    def test_stop_and_prompt_always_win(self):
        self.send("PermissionRequest", agent_id="a1", **BASH)
        self.assertEqual(self.send("UserPromptSubmit")["mode"], "thinking")
        self.send("PermissionRequest", agent_id="a1", **BASH)
        self.assertEqual(self.send("Stop")["mode"], "done")

    def test_answered_question(self):
        q = {"tool_name": "AskUserQuestion", "tool_input": {"questions": []}}
        self.assertEqual(self.send("PreToolUse", **q)["mode"], "waiting")
        self.assertEqual(self.send("PostToolUse", **q)["mode"], "thinking")

    def test_turn_is_kept(self):
        turn = self.send("UserPromptSubmit")["turn"]
        self.send("PreToolUse", **GREP)
        self.assertEqual(self.send("Stop")["turn"], turn)


    def project(self, cwd, root=None):
        self.env.pop("CLAUDE_PROJECT_DIR", None)
        if root:
            self.env["CLAUDE_PROJECT_DIR"] = root
        return self.send("PreToolUse", **{**GREP, "cwd": cwd})["project"]

    def test_project_is_where_the_session_started(self):
        a = os.path.join(self.dir, "proj")
        os.makedirs(os.path.join(a, "src", "deep"))
        self.assertEqual(self.project(a, root=a), "proj")
        self.assertEqual(self.project(os.path.join(a, "src", "deep"), root=a), "proj")
        self.assertEqual(self.project(a + os.sep), "proj")   # older Claude Code: no variable

    def test_project_of_a_session_started_at_home(self):
        home = os.path.join(self.dir, "someone")
        repo, other = os.path.join(home, "src", "repo"), os.path.join(home, "notes")
        os.makedirs(os.path.join(repo, ".git"))
        os.makedirs(os.path.join(repo, "sub"))
        os.makedirs(other)
        os.makedirs(os.path.join(home, ".git"))   # dotfiles in git: not a project
        self.env.update(HOME=home)
        self.assertEqual(self.project(home, root=home), "someone")
        self.assertEqual(self.project(os.path.join(repo, "sub"), root=home), "repo")
        self.assertEqual(self.project(other, root=home), "repo")   # it stays
        self.assertEqual(self.project(home, root=home), "repo")

    def log(self):
        try:
            with open(os.path.join(self.dir, "claudito", "hook.log"), encoding="utf-8") as f:
                return f.read()
        except FileNotFoundError:
            return ""

    def test_errors_are_logged_without_the_event(self):
        self.send("Stop")
        self.assertEqual(self.log(), "")
        self.run_hook(b'{"secret-thing": ')
        self.run_hook(b'["secret-thing"]')
        self.assertIn("JSONDecodeError", self.log())
        self.assertIn("AttributeError", self.log())
        self.assertNotIn("secret-thing", self.log())


    # ----- compacting, subagents and the summary of a turn -----
    def test_compact(self):
        self.send("UserPromptSubmit")
        self.assertEqual(self.send("PreCompact", trigger="auto")["mode"], "compact")
        self.assertEqual(self.send("SessionStart", source="compact")["mode"], "thinking")
        self.send("PreCompact", trigger="manual")
        self.assertEqual(self.send("SessionStart", source="compact")["mode"], "idle")
        self.assertEqual(self.send("SessionStart", source="startup")["mode"], "wake")

    def test_subagents(self):
        self.send("PreToolUse", tool_name="Agent", tool_input={"description": "Review"})
        self.send("SubagentStart", agent_id="a1", agent_type="Explore")
        s = self.send("PreToolUse", agent_id="a1", **GREP)
        self.assertEqual((s["mode"], s["detail"]), ("lead", "Review"))   # Claudito goes on leading
        self.assertEqual(s["agents"]["a1"]["mode"], "search")
        self.assertEqual(s["agents"]["a1"]["type"], "Explore")
        self.send("PreToolUse", agent_id="a2", **BASH)
        s = self.send("SubagentStop", agent_id="a1")
        self.assertEqual(list(s["agents"]), ["a2"])
        self.assertNotIn("agents", self.send("SessionEnd"))

    def test_subagent_permission_still_waits(self):
        s = self.send("PermissionRequest", agent_id="a1", **BASH)
        self.assertEqual(s["mode"], "waiting")
        self.assertEqual(self.send("PreToolUse", agent_id="a2", **GREP)["mode"], "waiting")

    def test_stats_of_a_turn(self):
        self.send("UserPromptSubmit")
        edit = {"tool_name": "Edit", "tool_input": {"file_path": "/x/a.py", "old_string": "a\nb\nc", "new_string": "a\nB\nc\nd"}}
        self.send("PostToolUse", **edit)
        self.send("PostToolUse", **edit)
        self.send("PostToolUse", tool_name="Write", tool_input={"file_path": "/x/b.py", "content": "1\n2\n3"})
        self.send("PostToolUse", **BASH)
        self.send("PostToolUseFailure", **BASH)
        s = self.send("Stop")
        self.assertEqual(s["stats"], {"add": 7, "del": 2, "files": ["/x/a.py", "/x/b.py"], "cmds": 1, "errs": 1})
        self.assertNotIn("stats", self.send("UserPromptSubmit"))

    def test_stats_count_while_waiting(self):
        self.send("UserPromptSubmit")
        self.send("PermissionRequest", **BASH)
        s = self.send("PostToolUse", tool_name="Write", tool_input={"file_path": "/x/c", "content": "x"})
        self.assertEqual((s["mode"], s["stats"]["add"]), ("waiting", 1))


class StatusLine(unittest.TestCase):
    def test_many_at_once(self):
        with tempfile.TemporaryDirectory() as d:
            folder = os.path.join(d, "claudito")
            os.makedirs(folder)
            stale = os.path.join(folder, ".statusline-old.tmp")
            open(stale, "w").close()
            os.utime(stale, (time.time() - 600,) * 2)
            env = {**os.environ, "XDG_RUNTIME_DIR": d}
            script = os.path.join(ROOT, "claudito-statusline")
            running = [subprocess.Popen([sys.executable, script], stdin=subprocess.PIPE, stdout=subprocess.PIPE,
                                        stderr=subprocess.PIPE, env=env) for _ in range(12)]
            for i, p in enumerate(running):
                p.stdin.write(json.dumps({"session_id": str(i), "model": {"display_name": "M"}, "pad": "x" * 50_000}).encode())
                p.stdin.close()
            for p in running:
                self.assertEqual((p.stdout.read().strip(), p.stderr.read(), p.wait(20)), (b"M", b"", 0))
                p.stdout.close()
                p.stderr.close()
            self.assertEqual(os.listdir(folder), ["statusline.json"])
            with open(os.path.join(folder, "statusline.json"), encoding="utf-8") as f:
                self.assertEqual(len(json.load(f)["pad"]), 50_000)


class Wake(unittest.TestCase):
    def timed(self, w, timeout, during=None):
        start = time.monotonic()
        if during:
            import threading
            threading.Timer(0.1, during).start()
        w.wait(timeout)
        return time.monotonic() - start

    def test_wakes_for_wanted_files_only(self):
        with tempfile.TemporaryDirectory() as d:
            w = wake.Watch([d], want=lambda folder, name: name == "state.json")
            self.assertTrue(w.live)

            def write(name):
                tmp = os.path.join(d, ".tmp")
                with open(tmp, "w") as f:
                    f.write("x")
                os.replace(tmp, os.path.join(d, name))

            self.assertLess(self.timed(w, 5, lambda: write("state.json")), 2)
            self.assertGreaterEqual(self.timed(w, 0.4, lambda: write("view.json")), 0.4)

    def test_poke_and_timeout(self):
        with tempfile.TemporaryDirectory() as d:
            w = wake.Watch([d])
            self.assertLess(self.timed(w, 5, w.poke), 2)
            self.assertGreaterEqual(self.timed(w, 0.2), 0.2)

    def test_folder_that_shows_up_later(self):
        with tempfile.TemporaryDirectory() as d:
            later = os.path.join(d, "later")
            w = wake.Watch([later], missing=0.2)
            self.assertLess(self.timed(w, 5), 1)   # missing: short waits until it exists
            os.mkdir(later)
            w.wait(0)
            self.assertLess(self.timed(w, 5, lambda: open(os.path.join(later, "a"), "w").close()), 2)


class LimitWarning(unittest.TestCase):
    RESET = NOW + 2 * 3600

    def samples(self, *points):
        out = []
        for ago, pct in points:
            out = insights.record(out, NOW - ago, pct, self.RESET)
        return out

    def test_pace_reaching_it_soon_warns_with_the_time(self):
        s = self.samples((1200, 50), (600, 60))   # 60 %/hour: 100 % in 30 min
        w = insights.limit_warning(s, NOW, 70, self.RESET, None)
        self.assertAlmostEqual(w["at"], NOW + 30 * 60, delta=1)
        self.assertEqual((w["pct"], w["resetsAt"]), (70, self.RESET))

    def test_slow_pace_waits_for_90(self):
        s = self.samples((1200, 50), (600, 51))
        self.assertIsNone(insights.limit_warning(s, NOW, 52, self.RESET, None))
        w = insights.limit_warning([], NOW, 91, self.RESET, None)
        self.assertEqual((w["pct"], w["at"]), (91, None))

    def test_once_per_window(self):
        self.assertIsNone(insights.limit_warning([], NOW, 95, self.RESET, self.RESET + 30))
        self.assertIsNotNone(insights.limit_warning([], NOW, 95, self.RESET, self.RESET - 5 * 3600))

    def test_nothing_to_warn_about(self):
        self.assertIsNone(insights.limit_warning([], NOW, 100, self.RESET, None))   # already there
        self.assertIsNone(insights.limit_warning([], NOW, 95, None, None))
        self.assertIsNone(insights.limit_warning([], NOW, None, self.RESET, None))

    def test_five_hour_from_the_status_line(self):
        data = {"rate_limits": {"five_hour": {"used_percentage": 42, "resets_at": NOW + 60},
                                "seven_day": {"used_percentage": 90, "resets_at": NOW + 600}}}
        self.assertEqual(limits.five_hour(data, NOW), (42.0, NOW + 60))
        self.assertEqual(limits.five_hour(data, NOW + 120), (0, None))   # it reset since
        self.assertIsNone(limits.five_hour({"rate_limits": {}}, NOW))
        self.assertIsNone(limits.five_hour(None, NOW))


class WeekPace(unittest.TestCase):
    def test_even_pace_halfway(self):
        p = insights.week_pace(50, NOW + 3.5 * 86400, NOW)
        self.assertEqual((p["expected"], p["ahead"], p["daysLeft"]), (50.0, 0.0, 3.5))
        self.assertAlmostEqual(p["perDay"], 50 / 3.5, places=1)

    def test_ahead_warns_once_per_week(self):
        reset = NOW + 3.5 * 86400
        w = insights.week_warning(62, reset, NOW, None)
        self.assertEqual((w["pct"], w["ahead"], w["resetsAt"]), (62, 12.0, reset))
        self.assertIsNone(insights.week_warning(62, reset, NOW, reset + 30))
        self.assertIsNone(insights.week_warning(55, reset, NOW, None))    # only 5 points over
        self.assertIsNone(insights.week_warning(20, NOW + 6.5 * 86400, NOW, None))   # too early to tell

    def test_nothing_to_go_by(self):
        self.assertIsNone(insights.week_pace(50, None, NOW))
        self.assertIsNone(insights.week_pace(50, NOW - 1, NOW))
        self.assertIsNone(insights.week_pace(None, NOW + 60, NOW))
        self.assertIsNone(insights.week_warning(100, NOW + 86400, NOW, None))
        self.assertEqual(insights.week_pace(100, NOW + 86400, NOW)["perDay"], 0.0)

    def test_seven_day_from_the_status_line(self):
        data = {"rate_limits": {"seven_day": {"used_percentage": 90, "resets_at": NOW + 600}}}
        self.assertEqual(limits.seven_day(data, NOW), (90.0, NOW + 600))
        self.assertIsNone(limits.seven_day({}, NOW))


class Watch(unittest.TestCase):
    def test_warns_once_before_the_limit(self):
        with tempfile.TemporaryDirectory() as d:
            folder = os.path.join(d, "claudito")
            os.makedirs(folder, mode=0o700)
            env = {**os.environ, "XDG_RUNTIME_DIR": d, "CLAUDE_CONFIG_DIR": os.path.join(d, "none"), "HOME": d}
            resets = time.time() + 3600

            def report(pct):
                tmp = os.path.join(folder, ".s.tmp")
                with open(tmp, "w") as f:
                    json.dump({"rate_limits": {"five_hour": {"used_percentage": pct, "resets_at": resets}}}, f)
                os.replace(tmp, os.path.join(folder, "statusline.json"))

            def view():
                try:
                    with open(os.path.join(folder, "view.json"), encoding="utf-8") as f:
                        return json.load(f)
                except (OSError, ValueError):
                    return {}

            report(92)
            p = subprocess.Popen([sys.executable, os.path.join(ROOT, "claudito-watch")], env=env,
                                 stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                for _ in range(50):
                    if view().get("limitWarn"):
                        break
                    time.sleep(0.1)
                self.assertAlmostEqual(view()["limitWarn"], resets, delta=1)
                report(95)   # same window: no second warning
                time.sleep(1)
            finally:
                p.terminate()
                out, err = p.communicate(timeout=10)
            lines = [json.loads(l) for l in out.decode().splitlines()]
            self.assertEqual([(l["kind"], l["pct"], l["at"]) for l in lines], [("limit", 92.0, None)])
            self.assertEqual(err, b"")
            with open(os.path.join(folder, "limit-warned.json"), encoding="utf-8") as f:
                self.assertAlmostEqual(json.load(f)["resetsAt"], resets, delta=1)

    def test_follows_and_cleans_up(self):
        with tempfile.TemporaryDirectory() as d:
            folder = os.path.join(d, "claudito")
            env = {**os.environ, "XDG_RUNTIME_DIR": d, "CLAUDE_CONFIG_DIR": os.path.join(d, "none"), "HOME": d}
            view = os.path.join(folder, "view.json")
            day = os.path.join(d, ".local", "state", "claudito", "today.json")
            p = subprocess.Popen([sys.executable, os.path.join(ROOT, "claudito-watch")], env=env,
                                 stdout=subprocess.PIPE, stderr=subprocess.PIPE)
            try:
                def wait(mode):
                    for _ in range(50):
                        try:
                            with open(view, encoding="utf-8") as f:
                                v = json.load(f)
                            if v["mode"] == mode:
                                return v
                        except FileNotFoundError:
                            pass
                        time.sleep(0.1)
                    self.fail("never " + mode)

                self.assertIn(wait("sleep")["season"], seasons.SEASONS)
                subprocess.run([sys.executable, HOOK], env=env, check=True, input=json.dumps(
                    {"hook_event_name": "PreToolUse", "session_id": "s", "cwd": "/x/proj", **BASH}).encode())
                v = wait("terminal")
                self.assertEqual((v["detail"], v["project"]), ("Build", "proj"))
                self.assertEqual((v["others"], v["more"], v["agents"], v["limit"]), ([], 0, [], {}))
                for name in chimes.TUNES:
                    with open(os.path.join(folder, f"sound-{name}.wav"), "rb") as f:
                        self.assertEqual(f.read(4), b"RIFF")
            finally:
                p.terminate()
                out, err = p.communicate(timeout=10)
            self.assertEqual((p.returncode, out, err), (0, b"", b""))
            self.assertFalse(os.path.exists(view))
            with open(day, encoding="utf-8") as f:
                self.assertEqual([s[2:4] for s in json.load(f)["spans"]], [["terminal", "proj"]])


class SessionMode(unittest.TestCase):
    def mode(self, mode, age, status=None, since=None, **kw):
        live = {"status": status, "since": NOW - since} if status else None
        extra = {k: kw.pop(k) for k in ("resume",) if k in kw}
        return activity.session_mode({"mode": mode, "ts": NOW - age, **extra}, NOW, live, **kw)

    def test_accepted_permission(self):
        self.assertEqual(self.mode("waiting", 20, "waiting", 19.9, resume="terminal"), "waiting")
        self.assertEqual(self.mode("waiting", 20, "busy", 5, resume="terminal"), "terminal")

    def test_stale_busy_is_not_an_answer(self):
        self.assertEqual(self.mode("waiting", 5, "busy", 60), "waiting")

    def test_rejected_or_escaped(self):
        self.assertEqual(self.mode("waiting", 20, "idle", 5), "idle")
        self.assertEqual(self.mode("thinking", 20, "idle", 5), "idle")
        self.assertEqual(self.mode("terminal", 900, "idle", 700), "sleep")

    def test_idle_just_before_stop_does_not_flicker(self):
        self.assertEqual(self.mode("thinking", 3, "idle", 0.5), "thinking")
        self.assertEqual(self.mode("waiting", 3, "idle", 0.5), "waiting")
        self.assertEqual(self.mode("thinking", 3, "idle", 1.6), "idle")

    def test_waiting_expires(self):
        self.assertEqual(self.mode("waiting", 1700), "waiting")
        self.assertEqual(self.mode("waiting", 1900), "sleep")
        self.assertEqual(self.mode("waiting", 9000, "waiting", 9000), "waiting")   # still there
        self.assertEqual(self.mode("waiting", 5, gone=True), "sleep")

    def test_long_tool(self):
        self.assertEqual(self.mode("terminal", 2000), "sleep")
        self.assertEqual(self.mode("terminal", 2000, "busy", 2100), "terminal")

    def test_ages(self):
        for mode, age, want in (("done", 3, "done"), ("done", 60, "idle"), ("done", 700, "sleep"),
                                ("wake", 1, "wake"), ("wake", 60, "idle"),
                                ("oops", 1, "oops"), ("oops", 10, "thinking"), ("sleep", 0, "sleep")):
            self.assertEqual(self.mode(mode, age), want, (mode, age))


class Tracker(unittest.TestCase):
    def show(self, t, now=NOW, registry=None, **sessions):
        return t.update(json.dumps({"sessions": sessions}), registry, now)[0]

    def test_desktop_session(self):
        s = {"mode": "waiting", "ts": NOW}
        live = {"status": "waiting", "since": NOW}
        self.assertTrue(self.show(activity.Tracker(), registry={"a": {**live, "desktop": True}}, a=s)["desktop"])
        self.assertFalse(self.show(activity.Tracker(), registry={"a": live}, a=s)["desktop"])
        self.assertFalse(self.show(activity.Tracker(), a=s)["desktop"])

    def test_waiting_beats_newer_work(self):
        v = self.show(activity.Tracker(), a={"mode": "waiting", "ts": NOW - 60, "project": "p"},
                      b={"mode": "build", "ts": NOW})
        self.assertEqual((v["mode"], v["project"]), ("waiting", "p"))

    def test_work_beats_idle(self):
        v = self.show(activity.Tracker(), a={"mode": "build", "ts": NOW - 60}, b={"mode": "done", "ts": NOW - 30})
        self.assertEqual(v["mode"], "build")

    def test_hat_gap(self):
        t = activity.Tracker()
        self.show(t, a={"mode": "build", "detail": "f", "ts": NOW - 1})
        self.assertEqual(self.show(t, a={"mode": "thinking", "ts": NOW})["mode"], "build")
        self.assertEqual(self.show(t, now=NOW + 2, a={"mode": "thinking", "ts": NOW})["mode"], "thinking")

    def test_closed_terminal(self):
        t = activity.Tracker()
        live = {"a": {"status": "waiting", "since": NOW}}
        s = {"mode": "waiting", "ts": NOW}
        self.assertEqual(self.show(t, registry=live, a=s)["mode"], "waiting")
        self.assertEqual(self.show(t, now=NOW + 1, registry={}, a=s)["mode"], "waiting")   # a blip
        self.assertEqual(self.show(t, now=NOW + 6, registry={}, a=s)["mode"], "sleep")

    def test_never_registered_is_not_closed(self):
        v = self.show(activity.Tracker(), registry={}, a={"mode": "build", "ts": NOW})
        self.assertEqual(v["mode"], "build")

    def test_bad_files(self):
        t = activity.Tracker()
        self.show(t, a={"mode": "build", "ts": NOW})
        self.assertEqual(t.update('{"sess', None, NOW)[0]["mode"], "build")
        self.assertEqual(t.update("[]", None, NOW)[0]["mode"], "build")
        self.assertEqual(t.update("", None, NOW)[0]["mode"], "sleep")
        self.assertEqual(t.update('{"sessions": {"a": 3, "b": {"ts": "x"}}}', None, NOW)[0]["mode"], "sleep")


class Registry(unittest.TestCase):
    def test_read(self):
        with tempfile.TemporaryDirectory() as d:
            def put(name, text):
                with open(os.path.join(d, name), "w", encoding="utf-8") as f:
                    f.write(text)
            put("1.json", json.dumps({"sessionId": "a", "status": "busy", "statusUpdatedAt": 5000}))
            put("2.json", json.dumps({"sessionId": "dead", "status": "busy"}))
            put("3.json", "{half")
            put("4.json", "[]")
            put("5.secret.key", "x")
            got = activity.read_registry(d, alive=lambda pid, started: pid != 2)
            self.assertEqual(got, {"a": {"status": "busy", "since": 5.0, "desktop": False, "pid": 1,
                                         "project": "", "name": ""}})
            put("1.json", json.dumps({"sessionId": "a", "entrypoint": "claude-desktop"}))
            self.assertTrue(activity.read_registry(d, alive=lambda pid, started: pid == 1)["a"]["desktop"])
        self.assertIsNone(activity.read_registry(os.path.join(d, "nope")))

    def test_process_alive(self):
        self.assertTrue(activity.process_alive(os.getpid()))
        p = subprocess.Popen([sys.executable, "-c", ""])
        p.wait()
        self.assertFalse(activity.process_alive(p.pid))
        self.assertFalse(activity.process_alive(os.getpid(), "1"))   # reused pid
        with open("/proc/self/stat") as f:
            started = f.read().rpartition(")")[2].split()[19]
        self.assertTrue(activity.process_alive(os.getpid(), started))

    def test_other_machine(self):
        ns = os.readlink("/proc/self/ns/pid")
        self.assertFalse(activity.other_machine("linux:abc:" + ns))
        self.assertTrue(activity.other_machine("linux:abc:pid:[1]"))
        self.assertFalse(activity.other_machine(None))


class Notify(unittest.TestCase):
    def view(self, mode, ts, turn=0):
        return {"s": {"mode": mode, "ts": ts, "turn": turn, "tool": "", "detail": "", "project": ""}}

    def test_waiting_once_after_a_while(self):
        n = activity.Notifier(NOW)
        v = self.view("waiting", NOW + 1)
        self.assertEqual(n.update(v, NOW + 1), [])
        self.assertEqual(n.update(v, NOW + 5), [])
        self.assertEqual([x[0] for x in n.update(v, NOW + 6)], ["waiting"])
        self.assertEqual(n.update(v, NOW + 60), [])

    def test_desktop_app_permissions(self):
        """The app has its own notifications for permissions, not for the rest."""
        for desktop, tool, told in ((True, "PowerShell", False), (True, "AskUserQuestion", True),
                                    (True, "ExitPlanMode", True), (True, "", True), (False, "PowerShell", True)):
            n = activity.Notifier(NOW)
            v = self.view("waiting", NOW + 1)
            v["s"].update(desktop=desktop, tool=tool)
            n.update(v, NOW + 1)
            self.assertEqual(bool(n.update(v, NOW + 9)), told, (desktop, tool))
        n = activity.Notifier(NOW)
        v = self.view("done", NOW + 200, NOW + 100)
        v["s"]["desktop"] = True
        self.assertEqual(len(n.update(v, NOW + 200)), 1)

    def test_answered_at_once(self):
        n = activity.Notifier(NOW)
        n.update(self.view("waiting", NOW + 1), NOW + 1)
        n.update(self.view("terminal", NOW + 1), NOW + 3)
        self.assertEqual(n.update(self.view("terminal", NOW + 1), NOW + 9), [])

    def test_nothing_about_the_past(self):
        n = activity.Notifier(NOW)
        n.update(self.view("waiting", NOW - 100), NOW)
        self.assertEqual(n.update(self.view("waiting", NOW - 100), NOW + 30), [])
        self.assertEqual(n.update(self.view("done", NOW - 2, NOW - 900), NOW), [])

    def test_only_long_tasks(self):
        n = activity.Notifier(NOW)
        self.assertEqual(n.update(self.view("done", NOW + 30, NOW + 1), NOW + 30), [])
        got = n.update(self.view("done", NOW + 200, NOW + 100), NOW + 200)
        self.assertEqual([(k, s) for k, _, s in got], [("done", 100)])
        self.assertEqual(n.update(self.view("done", NOW + 200, NOW + 100), NOW + 201), [])


@unittest.skipUnless(shutil.which("node") and os.path.exists(MARKUP), "needs node and Omarchy")
class NotificationText(unittest.TestCase):
    def test_no_markup_survives(self):
        """Through Omarchy's own rendering of notification bodies."""
        script = '''
          const fs = require("fs"), vm = require("vm");
          const load = f => fs.readFileSync(f, "utf8").replace(/^\\.(pragma|import).*$/gm, "");
          const ctx = {Security: {}};
          vm.createContext(ctx);
          vm.createContext(ctx.Security);
          vm.runInContext(load(process.argv[1].replace("Markup", "Security")), ctx.Security);
          vm.runInContext(load(process.argv[1]), ctx);
          vm.runInContext(load(process.argv[2]), ctx);
          const bad = ["<b>x</b>", "&lt;b&gt;x", "&amp;lt;b&amp;gt;x", "<br/>", "<u>x</u>"];
          console.log(JSON.stringify(bad.map(t => [ctx.render(t), ctx.render(ctx.plain(t))])));
        '''
        r = subprocess.run(["node", "-e", script, MARKUP, os.path.join(ROOT, "code", "plain.js")],
                           capture_output=True, text=True)
        self.assertEqual(r.stderr, "")
        tag = re.compile(r"<\w")
        for raw, plain in json.loads(r.stdout):
            self.assertRegex(raw, tag)   # or this test proves nothing
            self.assertNotRegex(plain, tag)


class Seasons(unittest.TestCase):
    def test_dates(self):
        for month, day, want in ((1, 1, "winter"), (3, 19, "winter"), (3, 20, "spring"), (6, 20, "spring"),
                                 (6, 21, "summer"), (9, 21, "summer"), (9, 22, "autumn"), (11, 23, "autumn"),
                                 (12, 20, "autumn"), (12, 21, "winter"), (12, 31, "winter"), (2, 29, "winter")):
            self.assertEqual(seasons.season_on(dt.date(2028, month, day)), want, (month, day))

    def test_south(self):
        self.assertEqual(seasons.season_on(dt.date(2026, 11, 23), southern=True), "spring")
        self.assertEqual(seasons.season_on(dt.date(2026, 1, 1), southern=True), "summer")
        self.assertIn("AR", seasons.SOUTHERN)
        self.assertNotIn("MX", seasons.SOUTHERN)

    def test_country(self):
        self.assertEqual(seasons.country("America/Mexico_City"), "MX")
        self.assertEqual(seasons.country("Australia/Sydney"), "AU")
        old = {k: os.environ.pop(k, None) for k in ("LC_ALL", "LC_TIME", "LANG")}
        try:
            os.environ["LANG"] = "es_CL.UTF-8"
            self.assertEqual(seasons.country("UTC"), "CL")
            self.assertEqual(seasons.country("", "/nonexistent"), "CL")
            os.environ["LANG"] = "C"
            self.assertEqual(seasons.country(""), "")
        finally:
            os.environ.pop("LANG")
            os.environ.update({k: v for k, v in old.items() if v is not None})

    def test_mini_sprites(self):
        """The same for the bar icon, 16 wide and ending on the right row."""
        with open(os.path.join(ROOT, "code", "mini.js"), encoding="utf-8") as f:
            hats, outfits = f.read().split("var OUTFITS")
        for part, top, last in ((hats, -3, 0), (outfits, 8, 10)):
            for season in seasons.SEASONS:
                m = re.search(r"\n  %s: \{(.*?)\n  \}" % season, part, re.S)
                self.assertTrue(m, season)
                colors = set(re.findall(r"(\w): \"#", m[1]))
                rows = re.findall(r'^ +"([^"]+)",?$', m[1], re.M)
                self.assertEqual({len(r) for r in rows}, {16}, season)
                self.assertEqual(top + len(rows) - 1, last, season)
                self.assertLessEqual(set("".join(rows)) - {"."}, colors, season)

    def test_sprites(self):
        """Every season has a hat and an outfit, with even rows and known colors."""
        path = os.path.join(ROOT, "code", "sprites.js")
        with open(path, encoding="utf-8") as f:
            text = f.read()
        hats, outfits = text.split("var OUTFITS")
        for part in (hats, outfits.split("\n}\n")[0]):
            for season in seasons.SEASONS:
                m = re.search(r"\n  %s: \{(.*?)\n  \}" % season, part, re.S)
                self.assertTrue(m, season)
                colors = set(re.findall(r"(\w): \"#", m[1].split("palette", 1)[1]))
                rows = re.findall(r'^ +"([^"]+)",?$', m[1], re.M)
                self.assertTrue(rows)
                self.assertEqual({len(r) for r in rows}, {26}, season)
                self.assertLessEqual(set("".join(rows)) - {"."}, colors, season)


class Forecast(unittest.TestCase):
    RESET = NOW + 4 * 3600

    def samples(self, *points):
        out = []
        for ago, pct in points:
            out = insights.record(out, NOW - ago, pct, self.RESET)
        return out

    def test_before_reset(self):
        s = self.samples((1200, 10), (600, 16))
        f = insights.forecast(s, NOW, 22, self.RESET)
        self.assertAlmostEqual(f["perHour"], 36.0)
        self.assertAlmostEqual(f["at"], NOW + 78 / 36 * 3600, delta=1)
        self.assertTrue(f["beforeReset"])

    def test_after_reset(self):
        s = self.samples((1800, 10))
        f = insights.forecast(s, NOW, 12, self.RESET)
        self.assertFalse(f["beforeReset"])

    def test_not_climbing_or_too_little(self):
        self.assertIsNone(insights.forecast(self.samples((1200, 30)), NOW, 30, self.RESET))
        self.assertIsNone(insights.forecast(self.samples((60, 10)), NOW, 20, self.RESET))
        self.assertIsNone(insights.forecast([], NOW, 20, self.RESET))
        self.assertIsNone(insights.forecast(self.samples((1200, 10)), NOW, 100, self.RESET))

    def test_ignores_the_last_window(self):
        old = insights.record([], NOW - 1200, 90, NOW - 600)
        self.assertIsNone(insights.forecast(old, NOW, 5, self.RESET))

    def test_record_drops_old_bad_and_repeated(self):
        s = [[NOW - 7 * 3600, 1, None], "junk", [NOW - 30, 5, None]]
        s = insights.record(s, NOW, 5, None)
        self.assertEqual(s, [[NOW - 30, 5, None]])
        self.assertEqual(insights.record(s, NOW, None, None), s)


class Day(unittest.TestCase):
    def setUp(self):
        self.t = time.mktime(dt.datetime(2026, 12, 4, 10, 0).timetuple())

    def run_modes(self, *steps):
        log = None
        for offset, mode, project in steps:
            log = insights.track(log, self.t + offset, mode, project)
        return log

    def test_stretches_and_totals(self):
        log = self.run_modes((0, "build", "a"), (60, "build", "a"), (60, "search", "a"),
                             (100, "thinking", "a"), (120, "idle", "a"), (500, "build", "b"))
        self.assertEqual([s[2:4] for s in log["spans"]], [["build", "a"], ["search", "a"], ["build", "b"]])
        self.assertEqual(log["spans"][1][:2], [self.t + 60, self.t + 100])
        totals = insights.summary(log, self.t + 600)["totals"]
        self.assertEqual(totals, {"build": 61, "search": 40})

    def test_sessions_side_by_side(self):
        log = None
        for offset, a_mode, b_mode in ((0, "build", "search"), (60, "build", "search"), (120, "idle", "search"),
                                       (180, "idle", "idle")):
            log = insights.track_all(log, self.t + offset, {"A": {"mode": a_mode, "project": "x"},
                                                           "B": {"mode": b_mode, "project": "y"}})
        self.assertEqual(sorted((s[4], s[2], s[1] - s[0]) for s in log["spans"]),
                         [("A", "build", 60), ("B", "search", 120)])
        day = insights.summary(log, self.t + 200)
        self.assertEqual(day["totals"], {"build": 60, "search": 120})
        self.assertEqual(day["seconds"], 120)   # wall time: the overlap counts once

    def test_a_closed_session_stops(self):
        log = insights.track_all(None, self.t, {"A": {"mode": "build", "project": ""}})
        log = insights.track_all(log, self.t + 60, {})
        self.assertEqual(log["open"], {})
        log = insights.track_all(log, self.t + 600, {"A": {"mode": "build", "project": ""}})
        self.assertEqual(len(log["spans"]), 2)

    def test_old_log_and_wall_time(self):
        log = {"date": insights.day_of(self.t), "spans": [[self.t, self.t + 50, "build", "a"]], "open": True}
        log = insights.track(log, self.t + 60, "build", "a", "S")
        self.assertEqual(len(log["spans"]), 2)
        spans = [{"start": 0, "end": 10}, {"start": 5, "end": 20}, {"start": 30, "end": 40}]
        self.assertEqual(insights.wall_seconds(spans), 30)

    def test_short_gap_joins(self):
        log = self.run_modes((0, "build", "a"), (30, "build", "a"), (40, "idle", "a"), (50, "build", "a"))
        self.assertEqual(len(log["spans"]), 1)

    def test_new_day(self):
        log = self.run_modes((0, "build", "a"))
        log = insights.track(log, self.t + 86400, "plan", "a")
        self.assertEqual([s[2] for s in log["spans"]], ["plan"])
        self.assertEqual(insights.summary(log, self.t)["spans"], [])

    def test_bad_log(self):
        log = {"date": insights.day_of(self.t), "spans": [[1, "x", "build", "a"], [self.t, self.t + 5, "evil", "a"], "junk"]}
        self.assertEqual(insights.summary(log, self.t)["spans"], [])


class Crowd(unittest.TestCase):
    def view(self, sid, mode, ts, **kw):
        return {"session": sid, "mode": mode, "ts": ts, "turn": 0, **kw}

    def test_others_most_urgent_first(self):
        views = {s: self.view(s, m, t) for s, m, t in
                 (("a", "build", 5), ("b", "waiting", 1), ("c", "sleep", 9), ("d", "idle", 8), ("e", "search", 7))}
        others, more = activity.crowd(views, views["b"], limit=2)
        self.assertEqual([v["session"] for v in others], ["e", "a"])
        self.assertEqual(more, 1)   # "d"; the sleeping one doesn't count

    def test_agents_and_stats_in_the_view(self):
        s = {"mode": "lead", "ts": NOW, "agents": {"x": {"mode": "search", "ts": NOW - 5}, "old": {"ts": NOW - 5000},
                                                   "bad": 3},
             "stats": {"add": 3, "files": ["a", "b"]}}
        v = activity.Tracker().update(json.dumps({"sessions": {"s": s}}), {}, NOW)[0]
        self.assertEqual([(a["id"], a["mode"]) for a in v["agents"]], [("x", "search")])
        self.assertEqual(v["stats"], {"add": 3, "del": 0, "files": 2, "cmds": 0, "errs": 0})
        self.assertEqual(activity.agents_of(s, NOW, "sleep"), [])
        self.assertEqual(activity.stats_of({"stats": {}}), {})

    def test_chimes(self):
        c = activity.Chimes(NOW)
        self.assertEqual(c.update({"s": self.view("s", "waiting", NOW - 10)}, NOW), [])   # older than the watcher
        self.assertEqual(c.update({"s": self.view("s", "waiting", NOW + 1)}, NOW + 1), ["waiting"])
        self.assertEqual(c.update({"s": self.view("s", "waiting", NOW + 1)}, NOW + 2), [])   # once
        quick = self.view("s", "done", NOW + 5, turn=NOW + 2)
        self.assertEqual(c.update({"s": quick}, NOW + 5), [])
        long = self.view("t", "done", NOW + 30, turn=NOW + 2)
        self.assertEqual(c.update({"t": long}, NOW + 30), ["done"])


class SoundsLimitsFocus(unittest.TestCase):
    def test_sounds_are_wav(self):
        with tempfile.TemporaryDirectory() as d:
            chimes.write_all(d)
            self.assertEqual(sorted(os.listdir(d)), sorted(f"sound-{n}.wav" for n in chimes.TUNES))
            for name in chimes.TUNES:
                with open(os.path.join(d, f"sound-{name}.wav"), "rb") as f:
                    self.assertEqual(f.read(4), b"RIFF")

    def test_closest_limit(self):
        self.assertEqual(limits.closest([]), {})
        self.assertEqual(limits.closest([(40, 10), (100, 99)]), {"pct": 100, "resetsAt": 99})
        data = {"rate_limits": {"five_hour": {"used_percentage": 85, "resets_at": NOW + 60},
                                "seven_day": {"used_percentage": 99, "resets_at": NOW - 1},   # reset since
                                "bad": "x"}}
        self.assertEqual(limits.closest(limits.rows(data, NOW)), {"pct": 85, "resetsAt": NOW + 60})
        self.assertEqual(limits.rows({"rate_limits": {"five_hour": {"used_percentage": True}}}, NOW), [])
        self.assertEqual(limits.read("/nonexistent/statusline.json", NOW), {})

    def test_ancestors(self):
        table = {10: 9, 9: 8, 8: 1}
        self.assertEqual(focus.ancestors(10, table.get), [10, 9, 8])
        self.assertEqual(focus.ancestors(0, table.get), [])
        self.assertEqual(focus.ancestors(1, {1: 2, 2: 1}.get), [])
        self.assertEqual(focus.ancestors(2, {2: 3, 3: 2}.get), [2, 3])   # a loop stops
        me = focus.ancestors(os.getpid())
        self.assertEqual(me[:2], [os.getpid(), os.getppid()])


class UsageActivity(unittest.TestCase):
    def test_streak_and_achievements(self):
        import importlib.util
        from importlib.machinery import SourceFileLoader
        path = os.path.join(ROOT, "claudito-usage")
        spec = importlib.util.spec_from_loader("claudito_usage", SourceFileLoader("claudito_usage", path))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        today = dt.date.today()

        def day(n):
            return (today - dt.timedelta(days=n)).isoformat()

        c = {"in": 0, "out": 400_000, "cacheW": 0, "cacheR": 0, "msgs": 3}
        entries = [{"days": {day(n): {"p": {"m": c}} for n in (1, 2, 3, 10, 11)}, "sessions": {}}]
        night = dt.datetime.combine(today, dt.time(3, 0)).timestamp()
        sessions = {"s": {"first": night - 4 * 3600, "last": night}}
        a = mod.activity(entries, sessions, today)
        self.assertEqual(len(a["calendar"]), mod.CALENDAR_DAYS)
        self.assertEqual(a["calendar"][-2]["out"], 400_000)
        self.assertEqual((a["streak"], a["best"]), (3, 3))   # today has nothing yet: counts from yesterday
        got = {x["id"]: x["got"] for x in a["achievements"]}
        self.assertEqual(got, {"streak7": False, "million": True, "sessions100": False, "nightOwl": True, "marathon": True})

    def test_data_since_is_the_first_day_with_a_transcript(self):
        import importlib.util
        from importlib.machinery import SourceFileLoader
        path = os.path.join(ROOT, "claudito-usage")
        spec = importlib.util.spec_from_loader("claudito_usage", SourceFileLoader("claudito_usage", path))
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        today = dt.date.today()
        c = {"in": 1, "out": 2, "cacheW": 0, "cacheR": 0, "msgs": 1}
        entries = [{"days": {(today - dt.timedelta(days=n)).isoformat(): {"p": {"m": c}} for n in (0, 4)}, "sessions": {}},
                   {"days": {(today - dt.timedelta(days=2)).isoformat(): {"p": {"m": c}}}, "sessions": {}}]
        self.assertEqual(mod.totals(entries)["dataSince"], (today - dt.timedelta(days=4)).isoformat())
        self.assertEqual(mod.totals([])["dataSince"], "")


class WindowsPorts(unittest.TestCase):
    def test_holidays_by_date_and_country(self):
        self.assertEqual(seasons.holiday_on(dt.date(2026, 12, 20), "US"), "christmas")
        self.assertEqual(seasons.holiday_on(dt.date(2027, 1, 5), "MX"), "christmas")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 10, 31), "US"), "halloween")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 11, 2), "MX"), "muertos")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 11, 2), "US"), "")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 9, 15), "MX"), "patrias")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 9, 15), "ES"), "")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 2, 14), "US"), "valentine")
        self.assertEqual(seasons.holiday_on(dt.date(2026, 5, 10), "MX"), "")

    def test_worktree_and_scratch_project_names(self):
        with tempfile.TemporaryDirectory() as d:
            repo = os.path.join(d, "my-app")
            wt = os.path.join(d, "wt-random-123")
            os.makedirs(os.path.join(repo, ".git", "worktrees", "wt-random-123"))
            os.makedirs(wt)
            with open(os.path.join(wt, ".git"), "w", encoding="utf-8") as f:
                f.write(f"gitdir: {os.path.join(repo, '.git', 'worktrees', 'wt-random-123')}\n")
            self.assertEqual(activity.main_repo(wt), repo)
            self.assertEqual(activity._project(wt), "my-app")
        self.assertTrue(activity.is_scratch("scratch-2026-12-20-4d58fa"))
        self.assertEqual(activity.project_label("scratch-2026-12-20-4d58fa", {"name": "Quick question"}), "Quick question")
        self.assertEqual(activity.project_label("scratch-2026-12-20-4d58fa", {}), "Claude")

    def test_registry_only_session_appears_in_tracker(self):
        reg = {"s-old": {"status": "busy", "since": NOW, "desktop": False, "pid": 42,
                         "project": "demo", "name": ""}}
        shown, views = activity.Tracker().update("", reg, NOW + 1)
        self.assertEqual(shown["session"], "s-old")
        self.assertEqual(shown["mode"], "thinking")
        self.assertEqual(shown["project"], "demo")
        self.assertIn("s-old", views)

    def test_planusage_parse_cache_problem_and_merge(self):
        import urllib.error
        import planusage

        parsed = planusage.parse({
            "five_hour": {"utilization": 42.5, "resets_at": "2026-12-21T09:49:59.5+00:00"},
            "seven_day": {"utilization": 18, "resets_at": "2026-12-27T00:00:00Z"},
        })
        self.assertEqual(parsed["five_hour"]["percent"], 42.5)
        self.assertIsInstance(parsed["five_hour"]["resetsAt"], float)
        self.assertEqual(parsed["seven_day"]["percent"], 18)

        with tempfile.TemporaryDirectory() as d:
            cache = os.path.join(d, "plan.json")
            calls = []

            def fail(_tok):
                calls.append(1)
                raise urllib.error.HTTPError(planusage.URL, 401, "Unauthorized", {}, None)

            p = planusage.PlanUsage(cache, ask=fail, token_of=lambda _now: "tok")
            p.latest(1000)
            self.assertIsNone(p.problem())
            p.latest(1000 + planusage.AFTER_ERROR)
            self.assertIsNone(p.problem())
            p.latest(1000 + 2 * planusage.AFTER_ERROR)
            prob = p.problem()
            self.assertIsNotNone(prob)
            self.assertEqual(prob["kind"], "signin")
            self.assertEqual(prob["failures"], 3)

            # A good answer clears the problem and merges into live.
            ok = planusage.PlanUsage(
                cache,
                ask=lambda _tok: {"five_hour": {"utilization": 55, "resets_at": "2026-12-21T10:00:00Z"}},
                token_of=lambda _now: "tok",
            )
            lims, at = ok.latest(1000 + 3 * planusage.AFTER_ERROR)
            self.assertIsNone(ok.problem())
            merged = planusage.merge(None, lims, at, at)
            self.assertEqual(merged["limits"]["five_hour"]["percent"], 55)
            self.assertEqual(merged["limitsFrom"], "anthropic")

    def test_daylog_builds_spans_from_transcript(self):
        import daylog
        lines = [
            json.dumps({"type": "user", "timestamp": "2026-12-20T10:00:00Z", "sessionId": "s1",
                        "cwd": "/tmp/app", "message": {"content": "hi"}}),
            json.dumps({"type": "assistant", "timestamp": "2026-12-20T10:00:10Z", "sessionId": "s1",
                        "cwd": "/tmp/app", "message": {"content": [{"type": "tool_use", "name": "Edit"}]}}),
            json.dumps({"type": "user", "timestamp": "2026-12-20T10:00:40Z", "sessionId": "s1",
                        "cwd": "/tmp/app", "message": {"content": [{"type": "tool_result"}]}}),
        ]
        evs = daylog.events(lines)
        start = dt.datetime(2026, 12, 20, 0, 0, tzinfo=dt.timezone.utc).timestamp()
        end = dt.datetime(2026, 12, 20, 23, 59, tzinfo=dt.timezone.utc).timestamp()
        spans = daylog.spans_of(evs, start, end)
        self.assertEqual(len(spans), 2)
        self.assertEqual([(s[2], s[1] - s[0]) for s in spans], [("thinking", 10), ("build", 30)])


class Tasks(unittest.TestCase):
    """The to-do list behind "task 2 of 3"."""

    setUp, send, run_hook, state = Hook.setUp, Hook.send, Hook.run_hook, Hook.state

    def done(self, tool, args, answer=None, **more):
        return self.send("PostToolUse", tool_name=tool, tool_input=args, tool_response=answer, **more).get("tasks", {})

    def test_todo_write(self):
        todos = [{"content": c, "status": st} for c, st in (("a", "completed"), ("b", "in_progress"), ("c", "pending"))]
        self.done("TodoWrite", {"todos": todos})
        self.assertEqual(activity.tasks_of(self.state()), {"done": 1, "total": 3})

    def test_task_tools(self):
        self.done("TaskCreate", {"subject": "a"}, {"task": {"id": "1", "subject": "a"}})
        self.done("TaskCreate", {"subject": "b"}, "Task #2 created successfully: b")
        self.assertEqual(self.done("TaskUpdate", {"taskId": "1", "status": "completed"}),
                         {"1": "completed", "2": "pending"})
        self.done("TaskUpdate", {"taskId": "9", "status": "completed"})   # never seen being created
        self.done("TaskCreate", {"subject": "c"}, {"task": {"id": "3"}}, agent_id="sub")
        self.assertEqual(self.done("TaskUpdate", {"taskId": "2", "status": "deleted"}), {"1": "completed"})
        self.assertEqual(self.send("UserPromptSubmit").get("tasks", {}), {})   # all of it was finished

    def test_no_list(self):
        self.assertEqual(activity.tasks_of({}), {})
        self.assertEqual(activity.tasks_of({"tasks": "x"}), {})


class Answers(unittest.TestCase):
    """Permission requests answered from Claudito, through the real hook."""

    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.dir = tmp.name
        self.folder = os.path.join(self.dir, "claudito")
        self.asks = os.path.join(self.folder, "ask")
        self.env = {**os.environ, "XDG_RUNTIME_DIR": self.dir, "HOME": self.dir}
        os.makedirs(self.folder)
        self.settings(True)
        with open(os.path.join(self.folder, "view.json"), "w") as f:
            f.write("{}")

    def settings(self, on):
        folder = os.path.join(self.dir, ".local", "state", "claudito")
        os.makedirs(folder, exist_ok=True)
        with open(os.path.join(folder, "omarchy.json"), "w") as f:
            json.dump({"answer": on}, f)

    def ask(self, command="touch x"):
        p = subprocess.Popen([sys.executable, os.path.join(ROOT, "claudito-answer")], env=self.env,
                             stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
        self.addCleanup(p.kill)
        p.stdin.write(json.dumps({"hook_event_name": "PermissionRequest", "session_id": "s", "tool_name": "Bash",
                                  "tool_input": {"command": command}}).encode())
        p.stdin.close()
        p.stdin = None
        for _ in range(100):
            found = [n[:-5] for n in os.listdir(self.asks) if re.fullmatch(r"[0-9a-f]{32}\.json", n)] \
                if os.path.isdir(self.asks) else []
            if found:
                return p, found[0]
            if p.poll() is not None:
                break
            time.sleep(0.05)
        return p, None

    def reply(self, *args):
        return subprocess.run([sys.executable, os.path.join(ROOT, "claudito-answer"), "reply", *args],
                              env=self.env, capture_output=True).returncode

    def test_allow_and_deny(self):
        for answer in ("allow", "deny"):
            p, ask_id = self.ask()
            self.assertEqual(self.reply(ask_id, answer), 0)
            out, err = p.communicate(timeout=10)
            d = json.loads(out)["hookSpecificOutput"]
            self.assertEqual((d["hookEventName"], d["decision"]["behavior"], err), ("PermissionRequest", answer, b""))
            self.assertEqual(os.listdir(self.asks), [])

    def test_answered_in_the_terminal(self):
        p, ask_id = self.ask()
        os.unlink(os.path.join(self.asks, ask_id + ".json"))   # what claudito-watch does
        self.assertEqual(p.communicate(timeout=10), (b"", b""))
        self.assertEqual(self.reply(ask_id, "allow"), 1)

    def test_decides_nothing_when_off(self):
        self.settings(False)
        p, ask_id = self.ask()
        self.assertIsNone(ask_id)
        self.assertEqual((p.communicate(timeout=10), p.returncode), ((b"", b""), 0))

    def test_bad_replies(self):
        for args in (("../../x", "allow"), ("a" * 32, "allow"), ("a" * 32, "always")):
            self.assertEqual(self.reply(*args), 1)

    def test_only_what_can_be_read_whole(self):
        q = answers.question
        self.assertEqual(q("Bash", {"command": "make\nmake install"}), "make\nmake install")
        self.assertIsNone(q("Bash", {"command": "x" * 501}))
        self.assertIsNone(q("Bash", {"command": "\n".join("abcdefghijklmnop")}))
        self.assertIsNone(q("Bash", {"command": "rm \u202egpj.x"}))    # hides what it does
        self.assertIsNone(q("Bash", {"command": "ls", "dangerouslyDisableSandbox": True}))
        self.assertIsNone(q("Edit", {"file_path": "/x"}))
        self.assertIsNone(q("Bash", {}))

    def test_current(self):
        old = answers.ASK_DIR
        self.addCleanup(setattr, answers, "ASK_DIR", old)
        answers.ASK_DIR = self.dir
        for ask_id, session in (("a" * 32, "s"), ("b" * 32, "gone")):
            answers.write(answers.path_of(ask_id, ".json"),
                          json.dumps({"session": session, "tool": "Bash", "text": "ls", "ts": NOW}))
        views = {"s": {"mode": "waiting"}, "gone": {"mode": "thinking"}}
        shown = answers.current({"session": "s"}, views, NOW + 1)
        self.assertEqual(shown, {"id": "a" * 32, "tool": "Bash", "text": "ls"})
        self.assertTrue(os.path.exists(answers.path_of("b" * 32, ".json")))    # its state may be on its way
        answers.current({"session": "s"}, views, NOW + 5)
        self.assertFalse(os.path.exists(answers.path_of("b" * 32, ".json")))


class Setup(unittest.TestCase):
    def test_answer_hook(self):
        with tempfile.TemporaryDirectory() as d:
            env = {**os.environ, "CLAUDE_CONFIG_DIR": d}
            path = os.path.join(d, "settings.json")
            mine = {"hooks": {"PermissionRequest": [{"hooks": [{"type": "command", "command": "mine"}]}]}}
            with open(path, "w") as f:
                json.dump(mine, f)

            def run(*args):
                return subprocess.run([os.path.join(ROOT, "setup"), *args], env=env, capture_output=True).returncode

            def commands():
                with open(path) as f:
                    return [h for e in json.load(f)["hooks"].get("PermissionRequest", []) for h in e["hooks"]]

            self.assertEqual(run(), 0)
            self.assertEqual((run("--answer", "on"), run("--answer", "on"), run()), (0, 0, 0))
            ours = [h for h in commands() if "claudito-answer" in h["command"]]
            self.assertEqual([(h.get("async"), h["timeout"]) for h in ours], [(None, 600)])
            self.assertEqual(run("--check"), 0)
            self.assertEqual(run("--answer", "off"), 0)
            self.assertFalse([h for h in commands() if "claudito-answer" in h["command"]])
            self.assertEqual(run("--check"), 0)
            run("--answer", "on")
            self.assertEqual(run("--remove"), 0)
            with open(path) as f:
                self.assertEqual(json.load(f), mine)


if __name__ == "__main__":
    unittest.main()
