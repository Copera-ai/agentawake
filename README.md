<p align="center"><img src="Branding/AppIcon-1024.png" width="128" alt="Copera AgentAwake icon"></p>
<h1 align="center">Copera AgentAwake</h1>
<p align="center">Keep your Mac awake with the lid closed. One switch in the menu bar.</p>
<p align="center">
  <a href="https://github.com/Copera-ai/agentawake/releases/latest"><b>Download for macOS</b></a><br>
  <sub>macOS 26 or later, Apple silicon. Signed and notarized.</sub>
</p>

<p align="center">
  <img src="docs/images/menu-on.png" width="380" alt="Menu with Keep awake turned on">
  <img src="docs/images/menu-off.png" width="380" alt="Menu with Keep awake turned off">
</p>

A MacBook sleeps when you close the lid without an external display, and everything running
on it stops: coding agents, builds, downloads, servers. AgentAwake turns that off until you
turn it back on. No agent detection, timers or fan control.

## Install

1. Download the DMG from the [latest release](https://github.com/Copera-ai/agentawake/releases/latest) and drag the app to Applications.
2. Open it. There is no window: look for the eye in the menu bar.
3. Turn on **Keep awake**. macOS asks for your password this first time only.

An open eye means your Mac stays awake; a closed eye means it sleeps normally.

> [!WARNING]
> While it is on, your Mac never sleeps by itself, **not even inside a bag**, where it can
> overheat and drain the battery. Turn it off before you travel. Closing the lid may also
> leave your session unlocked: press Control-Command-Q to lock the screen first.

## How it works

- The switch runs `pmset -a disablesleep 1` (or `0`), the macOS setting that also covers lid
  close. `caffeinate` and the public power APIs only prevent idle sleep.
- That command needs root. On first use the app installs a sudo rule,
  `/etc/sudoers.d/copera-agentawake-<uid>`, that lets your user run **only those two
  commands** without a password. Any program running as your user can then run them too.
- macOS keeps the setting, not the app: quitting AgentAwake does not change it.
- At login the app compares your last choice with the real state and fixes it if needed.
- `disablesleep` is not documented by Apple. If a macOS update changes it, the menu says the
  change was not applied instead of pretending it was.

The app checks GitHub for updates every hour and has no analytics.

## Uninstall

Choose **Uninstall…** in the menu. It restores normal sleep, removes the sudo rule and the
login item, and moves the app to the Trash. By hand:

```sh
sudo pmset -a disablesleep 0
sudo rm /etc/sudoers.d/copera-agentawake-$(id -u)
```

## Development

Requires Xcode 26+, `brew install xcodegen swiftlint`, and your Apple team id in `.team-id`.

```sh
make build   # signed Debug app ("Copera AgentAwake Dev")
make run
make test    # AwakeKit: all the logic
make lint
make publish VERSION=x.y.z   # notarized DMG, GitHub release and update feed
```

## License

[MIT](LICENSE)
