<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/t3-live.svg"><img src="docs/logo/t3-live-light.svg" alt="T3 Live logo" width="96"></picture></p>

# T3 Live

A compact ring for [T3 Code](https://t3.codes) agents in the [Omarchy](https://omarchy.org) bar.

<p align="center"><img src="docs/bar.png" alt="The bar with six threads, a question, a failure, and a finish" width="420"></p>

It speaks the language of T3 Code's own mobile live notification: a ring with one arc per thread, a few words for what the leading one is doing, and a short "Done" when one finishes. Click it for that thread up close and the others below.

<p align="center"><img src="docs/card.png" alt="The card: the leading thread with its turn as a waveform, then a limit that needs you, one that resumes by itself, and a waiting thread" width="471"></p>

> **A fork of [omarchy-t3-live](https://github.com/EhsanulHaqueSiam/omarchy-t3-live) by Ehsanul Haque Siam**, who made the plugin: the T3 states, toasts, resume and snooze, linked machines. This fork redraws the bar and the card and reworks how it reads T3:
>
> - a ring with one arc per thread and a few words, instead of the `T3 3·1·1` island; a card with one thread up close and its turn as a waveform, instead of the list
> - smooth motion at the screen's own rate, and about a quarter of the CPU for drawing
> - threads started by an agent or a schedule show up too, a question is never covered by another thread finishing, and pull requests, archived threads and ended snoozes show within seconds
>
> It keeps the plugin's id, so it takes the original's place: remove that one first.

## Philosophy

- **A glance, not a dashboard.** The bar says one thing: what your agents are doing, in a ring and a few words. Nothing loops or blinks; it moves only when something changes, and it disappears when nothing needs you.
- **Choose, then go.** The list is for deciding where to go next: one row per thread, one line of what is happening now, and only the buttons that state needs.
- **Decisions happen where the context is.** Answering a question, approving a command or settling a thread needs the whole thread, so those open it in T3 Code. The list only does what needs no context: resume, wait for a limit, snooze, dismiss.
- **Mirror T3, don't fork it.** Its words, its colors, its resume message. It reads T3's state and never writes it; the only thing it keeps is a small plan file whose entries end on their own.
- **Fit Omarchy.** Theme surfaces, Omarchy's motion rules (short, ease-out, no bounce, off when animations are off) and plain-text safety for anything that comes from another machine.
- **Left out on purpose:** answering inline, a message box, history, usage meters (Omarchy's Agents widget has those), and settings beyond the few you might actually change.

## Install

```sh
omarchy plugin add https://github.com/beyondDREADFUL/omarchy-t3-live.git --enable
```

It needs T3 Code on the same machine, in `~/.t3` (or `T3CODE_HOME`). `sqlite3` and `jq` come with Omarchy. Resume uses T3's own `t3` command, which T3 installs.

To remove it:

```sh
omarchy plugin remove siam.t3-live
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy-t3-live/plan.json"   # its plan file, if you want it gone too
```

## In the bar

A ring and two or three words: `Running tests`, `Fixing test case`, `Question for you`, `Done`.

- **The ring** has one arc per thread (six at most), each in its state's color. It turns a notch when an agent takes a step, at most every six seconds, and every twelve during a long one. When you are needed it closes into a sign (`?`, `!`, `x`) on a tinted chip; a finish draws a tick.
- **The words** are a verb and what it is about, from the thread's own newest step that says so shortly: a command's description, a subagent's title, a file, or the opening of a thought. Never the raw command. They stay up for at least six seconds, and only the words that differ roll over.
- The thread told about is one that needs you, else the one that started working last. Hover for a line about each. A vertical bar shows the ring alone.

Finishes bounce a little and words roll. For plainer motion, `echo functional > ~/.local/state/omarchy/bar-motion`: words fade in place. Nothing moves when Omarchy's animations are off.

## The card

Click for the leading thread up close: what it is doing, for how long, and its turn as a waveform. One bar per step, the last 36 of them, taller the longer it took (logarithmic) and colored by the kind of work: gray for thinking, blue for commands and tools, green for edits, violet for reading and the web. The newest grows while it runs. Point at a bar to see what that step was.

Its buttons are the ones its state needs (Answer, Approve, Resume, Dismiss, On reset, Snooze), and clicking it opens the thread in T3. The other threads are slim rows: click one to bring it up close, or its arrow to go straight to T3.

## What it does, and what it leaves out

The bar is for a glance and the list is for choosing where to go. Anything that needs the thread's context, answering a question, approving a command, settling a thread, opens the thread in T3 Code, where you have all of it. The list only does what needs no context:

- **Resume** sends the thread T3's own `Continue where you left off.` through the `t3` command on the thread's machine. One click sends once.
- **On reset** resumes a usage-limited thread when its limit resets. If T3's own auto-resume is already armed for it, the plugin leaves it to T3.
- **Snooze** hides a usage-limited thread until its limit resets.
- **Dismiss** hides a failed thread here until it stops again. It does not settle the thread in T3: T3 has no way for other programs to settle a thread, so the plugin doesn't pretend to. Failed threads also leave on their own once you settle them in T3, or after 12 hours.

Plans (on reset, snooze, dismiss) are kept in `~/.local/state/omarchy-t3-live/plan.json` and end on their own when the thread moves on. Everything else is read from T3, never written: there is no inline answering, no message box, no history, and no usage meters (Omarchy's Agents widget has those).

## Colors

By default the phases use T3 Code's own vivid colors, the same ones as its web sidebar and mobile live notification; on a light theme they switch to their darker shades. Everything else, the island, the card, text and borders, follows your Omarchy theme and changes with it. Set the widget's **Colors** setting to **Theme** (`"colors": "Theme"` in its bar entry) to take the phase colors from the theme's palette too. Any color too faint for its background is lifted until it reads.

<p align="center"><img src="docs/colors.png" alt="The same card in T3's own colors (left) and with Colors set to Theme (right)" width="700"><br><sub>T3's colors (left) and <b>Colors: Theme</b> (right), on the same theme.</sub></p>

Rows move rather than jump: a thread that starts waiting on you glides to the top, a new one fades in, a finished one fades out, and colors ease when a state changes.

## Notifications

<img src="docs/toasts.png" alt="Three toasts: a question with Answer, an approval with Approve, a failure with Open and Resume" width="360" align="right">

A toast arrives when a thread starts waiting on you, finishes, fails or hits a usage limit. Clicking a toast opens the thread; its buttons offer Resume, Resume at reset or Snooze where they apply. A question or approval still waiting after 5 minutes gets one more, critical toast. Turn toasts off with the widget's **Notifications** setting (`"notify": false` in its bar entry). A thread that starts waiting on a pull request or background work gets no toast: nothing needs you yet.

<br clear="right">

## Linked machines

Threads from T3 Code's linked environments show up on their own: the plugin asks T3 which environments are linked (`t3 environment list`), matches each one's address to an ssh alias in `~/.ssh/config` (or uses the address itself), and reads that machine's threads over key-based ssh. Turn this off with the widget's **Linked machines** setting. T3 itself doesn't let other programs read a linked environment, so a machine you can't ssh into isn't shown.

To add a machine by hand, put its ssh host in the widget's **Other machines** setting, or in its bar entry in `~/.config/omarchy/shell.json`:

```json
{ "id": "siam.t3-live", "sshHosts": "mac, server" }
```

Each host needs key-based ssh (the plugin connects with `BatchMode=yes`), T3 Code, `sqlite3` (macOS has it) and the `t3` command for Resume. Nothing gets installed there. A machine that stops answering shows its threads as offline for 10 minutes, and the plugin keeps trying every 30 seconds.

Opening a thread from another machine goes through the T3 Code desktop app, which knows your linked machines. Without the desktop app, it opens in this machine's T3 web UI, which only knows this machine's threads.

## Keyboard

`omarchy-shell siam.t3-live toggle` opens the list on the focused monitor. To bind it, add a line like this to `~/.config/hypr/bindings.conf`:

```
bindd = SUPER ALT, T, T3 agents, exec, omarchy-shell siam.t3-live toggle
```

`omarchy-shell siam.t3-live status` prints the counts and threads as JSON.

## How it works

`feed.sh` reads T3 Code's database (opened read-only) at most every 3 seconds, only when its files changed, and in full only when something shown changed; it prints a line only then. It runs once on this machine, and on each ssh host over one long-lived `ssh host sh -s`. If its query keeps failing (T3 changed its database), it stops, and that machine shows as offline instead of frozen. All bars share one set of feeds.

## Limits

- English only for now; other languages fall back to English.
- Numbers and layout don't yet follow right-to-left languages.
- It reads T3's internal database, so a T3 update can change what it can see; the feed then shows the machine as offline rather than guessing.

## Development

```sh
node tests/model.test.mjs   # the model: parsing, states, colors, plans
sh tests/feed.test.sh       # feed.sh against a fixture database: waiting, Done after a wait
omarchy plugin validate .
```

After editing the QML, run `omarchy-restart-shell`. Hot reload can keep the old widget.

MIT licensed, like the original.
