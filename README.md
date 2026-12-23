# Claudito for Omarchy

A pixel-art buddy for [Omarchy](https://omarchy.org/) that shows what
[Claude Code](https://claude.com/claude-code) is doing, with a different hat
or helmet for each kind of work, plus a bar widget with your Claude plan
limits and usage.

*[Leer en español](README.es.md)*

![Claudito on the desktop and its bar panel](preview.png)

This is the Omarchy-only version of
[Claudito](https://github.com/coricogit/claudito), which also has KDE Plasma 6
widgets.

| Claude Code is… | Hat | Animation |
|---|---|---|
| Thinking about your message | Propeller beanie | Propeller spins, looks up, "…" |
| Editing or writing files | Construction hard hat | Hammers away |
| Running terminal commands | Miner's helmet | Types fast, lamp beam |
| Reading or searching code | Detective deerstalker | Magnifier sweep |
| Searching the web | Pith helmet | Walks in place |
| Running subagents | Captain's cap | Points ahead |
| Planning / tracking tasks | Wizard hat | Sparkles |
| Making artifacts, skills, MCP calls | Beret | Paints |
| Tidying up the conversation (compacting) | — | Squashes a box of papers |
| Waiting for your permission or answer | (keeps its hat) | Waves, "!" bubble with what it wants to do ("Wants to run" and the command) |
| A tool failed | — | Sweat drop |
| Finished | Party hat | Jumps with stars |
| Nothing going on for 10 min | Nightcap | Zzz |

## What you get

- **In the bar**: a tiny Claudito and how much of the 5-hour window you've
  used. It hops while Claude Code works, sweats from 80 % of a plan limit and
  shows an orange **!** when Claude Code is waiting for you. Hover it for both
  limits and when they reset. At the pace of the last half hour it also works
  out when you'll hit 100 % of the 5-hour window: if that comes before it
  resets, the bar shows the time (`62% → 15:40`) and Claudito starts sweating
  early. Click it for:
  - your plan and account (email hidden until you click it)
  - plan limits: 5-hour window and week, with when each one resets
  - the week's pace: a mark shows where an even pace to the reset would be, and
    under it how much you can spend a day and whether you are over or under.
    10 points over (past 25 %), Claudito sweats and tells you once that week
  - the current Claude Code session: name, model, project, context used, time,
    lines changed and API-equivalent cost
  - today's timeline: a strip with what Claude Code did and when, in the
    color of each hat, and how long it spent on each
  - tokens written/read, replies and sessions for today, 7 and 30 days, a
    14-day chart and the projects and models you use most
  - an activity calendar of the last 20 weeks, your streak of days in a row
    and a few achievements
  - the settings of the desktop buddy, its look, its seasonal clothes, the
    notifications and the sounds
- **On the desktop**: Claudito in a corner of the screen, under your windows
  like a desktop widget, with a speech bubble saying what it's doing and in
  which project (or the classic caption under it, shown always or only when
  something happens). From the bar panel you can hide it, keep it above your
  windows, and pick its screen (or all of them), corner, size and colour
  (coral, Kanagawa, mint, midnight or the accent of your Omarchy theme). It
  hides while a full-screen window covers its screen.
  - **A Claudito per session**: the session that needs you most stands in the
    corner and the other awake ones beside it, away from the corner, with their
    project underneath (in orange while one waits for you).
  - **Subagents** follow it as little Clauditos, each with the hat of what it
    is doing.
  - **A wooden sign** when a task ends: how long it took, lines added and
    removed, files, commands and errors.
  - **A battery** over its head with the plan limit closest to running out,
    from 80 % on (or while you point at it). It sweats while it works from
    80 %, and at 100 % it naps until the limit resets, saying when.
  - **Click** a Claudito to go to its session's terminal or app window; the
    main one does that while it waits for you or has just finished, and
    otherwise you just poke it.
- **Seasons & special dates**: Claudito dresses for the season where you live
  (from the country of your time zone, so it is right in both hemispheres), and
  for special dates (Christmas, Halloween, Day of the Dead, Valentine's Day,
  and local holidays). The hat shows when it has no work hat on; the outfit,
  always. The panel picks another season or toggles special dates and each
  piece off.

  | Season | Hat | Outfit |
  |---|---|---|
  | Spring | Flower crown | Gardening overalls |
  | Summer | Straw hat | Hawaiian shirt |
  | Autumn | Acorn cap with a leaf | Knitted sweater |
  | Winter | Bobble hat | Scarf |

- **Task progress**: when Claude Code keeps a to-do list, the bubble says which
  task it is on ("Task 4 of 7").
- **Answer permissions** (off until you turn it on): **Allow once** and **Deny**
  buttons in the bubble and in the panel, with the whole command. The terminal
  asks as always, and whichever you answer first counts. Commands too long to
  show whole, commands with hidden characters and file edits are only answered
  in the terminal, and there is no "always allow".
- **Notifications**, for 5 seconds, when Claude has been waiting for you for
  more than 5 seconds and when a task of a minute or more ends. Permissions in
  the Claude desktop app are left to the app's own notifications.
- **Sounds** (off until you turn them on): little 8-bit tunes, played with
  `pw-play`, when a session starts waiting for you and when a task of 10
  seconds or more ends.
- **Do not disturb**: while notifications are silenced, Claudito hides and
  makes no sound or notification (you can turn that off in the panel).
- **Games**: Claudito steps aside on a monitor showing a game, even one that
  isn't full screen (Omarchy tags game windows; you can turn it off).
- **Several sessions**: one that needs you shows first, then the ones working,
  then the idle ones.

The panel follows the Omarchy theme and language (English and Spanish) and
works with the keyboard (`j`/`k`, `h`/`l`, Enter).

## Install

Needs Omarchy, Python 3 and `jq` (both come with Omarchy).

```bash
omarchy plugin add https://github.com/coricogit/omarchy-claudito.git --enable
```

That adds the plugin and puts it in the bar. Then open its panel and press
**Connect to Claude Code**. Nothing touches your Claude Code settings until you
press it.

Connecting adds `claudito-hook` as an async hook and `claudito-statusline` as
your status line in `~/.claude/settings.json`. Your other settings and hooks
are kept, a status line you already have is left alone, and a private backup
goes to `settings.json.claudito-backup`. From a terminal, the same step is
`~/.config/omarchy/plugins/corico.claudito/setup`.

New Claude Code sessions pick the hooks up on their own. In a session that is
already open, run `/hooks` once.

Coming from an older version? The panel asks you to connect again, to add the
subagent and compacting hooks (`SubagentStart`, `SubagentStop`, `PreCompact`).

Update with `omarchy plugin update corico.claudito`.

To show or hide the buddy from a keybinding, bind
`omarchy-shell corico.claudito toggle`; for `SUPER+ALT+C`, add this to
`~/.config/hypr/bindings.lua`:

```lua
o.bind("SUPER + ALT + C", "Toggle Claudito", "omarchy-shell corico.claudito toggle")
```

 To move it to another screen:
`omarchy-shell corico.claudito monitor DP-2` (names from `hyprctl monitors`),
or `omarchy-shell corico.claudito monitor all` for every screen.

## Remove

```bash
~/.config/omarchy/plugins/corico.claudito/setup --remove
omarchy plugin remove corico.claudito
```

The first line takes the hook and status line out of
`~/.claude/settings.json`. If you skip it, nothing breaks: each command checks
that its script is still there and does nothing once the plugin is gone, so you
can tidy `settings.json` later.

## How it works

`claudito-hook` runs on session, prompt, tool, notification, stop, subagent
and compacting events. It writes the current activity of each session (and of
its subagents, and what its last turn changed) to
`$XDG_RUNTIME_DIR/claudito/state.json` (a RAM folder only your user can read),
and `claudito-watch`, which runs while the plugin does, decides from it what to
show. No hook fires when you answer a permission, press Esc or close the
terminal, so it also looks at the status Claude Code keeps in
`~/.claude/sessions`. That folder is internal to Claude Code: if it changes,
Claudito goes back to the hooks alone. The caption shows file names, search patterns, web domains and
the descriptions of terminal commands, never file contents.

Answering permissions adds one more hook, `claudito-answer`, on
`PermissionRequest`; the panel's switch adds it and takes it out. This one is not
async: it leaves the request in `$XDG_RUNTIME_DIR/claudito/ask` and waits up to
10 minutes for the button, while Claude Code asks in the terminal. If you answer
there, or Claudito isn't running, it ends without deciding anything.

Plan limits and the live session come from Claude Code's status line, which
`claudito-statusline` saves next to it, so they update while Claude Code is
open. The history comes from your local transcripts in `~/.claude/projects`
(read by `claudito-usage`, cached in `~/.cache/claudito`), and the account from
`claude auth status`.

One thing leaves your computer: when no status line has reported for 5
minutes, `planusage.py` asks Anthropic (`api.anthropic.com/api/oauth/usage`)
for the plan limits, at most every 5 minutes, with Claude Code's sign-in and
read-only. Turn it off with **Fetch limits from Anthropic** in the panel.

If the hook fails, it says so in `hook.log`, next to `state.json`.
Tests: `python3 tests/test_claudito.py`.

To go to a session's window, `claudito-watch` passes the session's process
and its parents (from `/proc`) to the shell, which looks for the first of them
that owns a Hyprland window. The activity calendar and achievements count every
transcript kept in `~/.claude/projects`, not only the last 30 days.

Your settings live in `~/.local/state/claudito/omarchy.json`.

## License

[MIT](LICENSE).
