# Copera AgentAwake

Menu bar app with one switch: `pmset -a disablesleep 1|0`. Keep it that small: no agent
detection, idle timers, battery rules or fan control.

- `Packages/AwakeKit`: all logic and tests (`AwakeController`, `SudoRule`, `SystemSleepBackend`).
- `CoperaAgentAwake`: thin AppKit/SwiftUI layer (menu, login item, Sparkle).
- `project.yml` is the source of truth; never edit the generated project or Info.plist.
- Done means `make build`, `make test` and `make lint` pass.
- The UI shows the state macOS reports, never the one requested. Launch never asks for a password.
- User-facing text is localized in `Localizable.xcstrings` (en, pt-BR).
- Screenshots: `-UITestState on|off -UITestOpenMenu YES` (Debug only, fake backend).
- Releases: bump `MARKETING_VERSION`, add a `CHANGELOG.md` section, commit, push, then
  `make publish VERSION=x.y.z YES=1`. Signed by the Copera team (`.team-id`, profile
  `copera-notary`); Sparkle key in the login keychain, account `copera-agentawake`.
- Never print or commit the team id or the Sparkle private key.
