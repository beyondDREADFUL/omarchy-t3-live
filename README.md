<p align="center"><picture><source media="(prefers-color-scheme: dark)" srcset="docs/logo/t3-live.svg"><img src="docs/logo/t3-live-light.svg" alt="" width="80"></picture></p>

<h1 align="center">T3 Live</h1>

<p align="center">See what your <a href="https://t3.codes">T3 Code</a> agents are doing, right in the <a href="https://omarchy.org">Omarchy</a> bar.</p>

<p align="center"><img src="docs/demo.gif" alt="The bar says Reading auth.ts, then Running tests. The card opens, a question comes in, and the thread ends with Done." width="500"><br><sub>Steps are sped up here.</sub></p>

## Install

You need Omarchy, and T3 Code on the same computer.

```sh
omarchy plugin add https://github.com/beyondDREADFUL/omarchy-t3-live.git --enable
```

Start a thread in T3 Code and the ring appears in your bar. With no threads to show, it hides.

Already have the original T3 Live? Remove it first with `omarchy plugin remove siam.t3-live`. The same command removes this one.

## What the bar tells you

| In the bar | What it means |
|---|---|
| <img src="docs/states/one.png" height="32" alt="A blue ring, Running tests"> | An agent is working, and this is what it's doing |
| <img src="docs/states/six.png" height="32" alt="A ring in six pieces, Running tests"> | Several threads: each piece of the ring is one |
| <img src="docs/states/question.png" height="32" alt="A question mark, Question for you"> | An agent has a question for you |
| <img src="docs/states/approval.png" height="32" alt="An exclamation mark, Approval needed"> | An agent needs your OK to go on |
| <img src="docs/states/failed.png" height="32" alt="A cross, Failed"> | A thread stopped with an error |
| <img src="docs/states/limit.png" height="32" alt="A red clock, Resets 1:56 AM"> | You hit a usage limit, and it resets at this time |
| <img src="docs/states/auto.png" height="32" alt="A gray clock, Resumes 1:56 AM"> | Also a limit, but the thread goes on by itself |
| <img src="docs/states/waiting.png" height="32" alt="A gray ring, Watching PR #76"> | Waiting for something else, such as a pull request |
| <img src="docs/states/done.png" height="32" alt="A green tick, Done"> | A thread just finished |

If several things happen at once, you see the one that needs you.

## Click for more

<p align="center"><img src="docs/card.png" alt="The card, with its four parts numbered" width="503"></p>

1. **The thread**, what it's doing and for how long. Click it to open it in T3 Code.
2. **Its work so far.** Each bar is one step, and a taller bar took longer. Gray is thinking, blue is commands, green is edits, violet is reading. Point at a bar to see the step.
3. **The project** and its pull request.
4. **Your other threads.** Click one to see it up close.

When a thread needs you, its button is here too: **Answer**, **Approve**, **Resume** and so on.

## Notifications

<img src="docs/toasts.png" alt="Three notifications: a question, an approval and a failure, each with its button" width="330" align="right">

You get one when a thread has a question, needs approval, finishes, fails or hits a limit. Click it to open the thread.

If a question waits for 5 minutes, you get one reminder.

<br clear="right">

## Settings

Change a setting with one command:

| To | Run |
|---|---|
| Use your theme's colors | `omarchy bar set siam.t3-live colors Theme` |
| Turn off notifications | `omarchy bar set siam.t3-live notify false --json` |
| Show threads from other computers | `omarchy bar set siam.t3-live sshHosts "mac, server"` |
| Hide T3 Code's linked computers | `omarchy bar set siam.t3-live linked false --json` |

**Open it from the keyboard:** add this line to `~/.config/hypr/bindings.conf`.

```
bindd = SUPER ALT, T, T3 agents, exec, omarchy-shell siam.t3-live toggle
```

**Plainer motion:** the words fade instead of rolling after `echo functional > ~/.local/state/omarchy/bar-motion`. If Omarchy's animations are off, nothing moves.

## More detail

<details>
<summary><b>What each button does</b></summary>
<br>

- **Answer** and **Approve** open the thread in T3 Code, where you can see all of it before you decide.
- **Resume** sends T3's own "Continue where you left off."
- **On reset** resumes the thread when its usage limit resets.
- **Snooze** hides the thread until its limit resets.
- **Dismiss** hides a failed thread here until it stops again. It stays as it is in T3.

</details>

<details>
<summary><b>Threads from other computers</b></summary>
<br>

Computers linked in T3 Code show up on their own if you can reach them with key-based ssh. Add others with the `sshHosts` setting above.

Each one needs T3 Code and `sqlite3`. Nothing gets installed there. One that stops answering shows as offline for 10 minutes, and is tried again every 30 seconds.

To open their threads you need the T3 Code desktop app.

</details>

<details>
<summary><b>How it works, and its limits</b></summary>
<br>

`feed.sh` reads T3 Code's database, read-only, at most every 3 seconds and only when its files have changed. One feed serves all your bars. Nothing is drawn while nothing changes.

It never writes to T3's database. **Resume** goes through T3's own `t3` command. What you snoozed or dismissed is kept in `~/.local/state/omarchy-t3-live/plan.json`, which you can delete if you remove the plugin.

- A T3 Code update can change the database. The plugin then says offline instead of guessing.
- If T3 Code isn't in `~/.t3`, set `T3CODE_HOME`.
- English only for now, and no right-to-left layout.

</details>

<details>
<summary><b>For developers</b></summary>
<br>

```sh
node tests/model.test.mjs   # states, colors, words, plans
sh tests/feed.test.sh       # feed.sh against a made-up database
omarchy plugin validate .
```

Run `omarchy-restart-shell` after editing the QML. `omarchy-shell siam.t3-live status` prints what the plugin sees as JSON.

</details>

## Credits

A fork of [omarchy-t3-live](https://github.com/EhsanulHaqueSiam/omarchy-t3-live) by Ehsanul Haque Siam, who made the plugin. This fork has a new bar and card, smoother motion and lower resource use.

MIT licensed, like the original.
