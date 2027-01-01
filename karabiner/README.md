# Keyboard shortcuts and Universal Control

Karabiner recognizes the key sequence. Command actions become reserved key combinations, which Universal Control forwards to the focused Mac. Hammerspoon receives the combination and performs the action there. SSH is used for setup only.

## Files

| File | Role |
| --- | --- |
| `rules.ts`, `utils.ts` | Shortcut sequences and actions |
| `command-routing.ts` | Explicit command-to-key registry and generator transformation |
| `karabiner.json` | Generated Karabiner configuration |
| `command-receiver.json` | Generated Hammerspoon command dictionary |
| `../hammerspoon/init.lua` | Loads the receiver and enables launch at login |
| `../hammerspoon/command_receiver.lua` | Registers receiver hotkeys and executes commands |
| `../hammerspoon/directional_focus.lua` | Directional window focus and edge wrapping |

`command-receiver.json` is committed and identical on both Macs. The active
`karabiner.json` and `hyper-guide-menu.json` are generated locally and ignored by
Git. Edit the TypeScript sources or `../local/keyboard.json`, then run `yarn build`.
Do not edit generated files directly. The generator writes the whole Default
profile, including the ANSI keyboard setting; review device/profile differences
before rebuilding on another machine.

For example, `{"remove": [["o", "h"]]}` in `../local/keyboard.json` removes
Hyper O H from this Mac's keymap and guide. It does not change the shared receiver
registry or the other Mac. Run `yarn test` to verify both generated variants.

## Set up a Mac

Clone this repository at `~/.config`. Install Karabiner-Elements, Hammerspoon, Node.js and Yarn. Apps and Raycast extensions used by shortcuts must also be installed on that Mac.

```sh
cd ~/.config/karabiner
yarn install --frozen-lockfile
yarn build
python3 ../hammerspoon/install.py
python3 ../hammerspoon/install.py --check
open -a Hammerspoon
```

Enable Hammerspoon in System Settings > Privacy & Security > Accessibility. Then reload its configuration from the menu bar. The installer links the runtime Lua modules into `~/.hammerspoon`; it preserves replaced files under `~/.hammerspoon/backups/`. Repeated runs leave correct links alone. Logs and other Hammerspoon runtime files stay outside this repository.

## Shortcuts

Hold Caps Lock to use the existing Hyper layers. Option + Shift + H/J/K/L focuses left/down/up/right across the current visible desktops. Navigation wraps at the edges without moving windows. Minimized, hidden and fully covered windows are excluded.

Hyper + A is unassigned. Hyper + O, then 3 opens T3 Code Nightly from Daily apps. Agent Orchestrator has no active binding.

Hyper + V is the Arrows & scrolling layer: H/J/K/L sends left/down/up/right, U/I sends page down/up, and N/M scrolls down/up. Hyper + O, then V opens Grok Build on both Macs. Hyper + O, then R opens Grok Bot. Hyper + I, then V opens IntelliJ IDEA OSS on Personal Mac; Work Mac removes that binding locally. Hold the layer key while pressing the final key. The full guide is in `../hammerspoon/HYPER_GUIDE.md`.

App, window, and Raycast commands use the shared receiver. Guide and Skills signals use separate reserved chords defined in `hyper-guide.py` and decoded from the generated menu by the focused Mac. Existing ordinary keystrokes, mouse and media outputs remain unchanged.

### Dictation

Hold Fn, Right Option, Right Command, Left Control + Left Option or Left Control + Left Command to dictate. Double-tap to keep recording, then tap once to finish. Esc discards. Pressing another key while holding, such as Right Command + C, discards the recording and performs the shortcut.

Karabiner sends separate press and release signals, and `../hammerspoon/dictation.lua` runs `hex dictation` on the focused Mac. In Hex on both Macs, keep `second_dictation_hotkey` at `none` and `extra_dictation_hotkeys` at `[]`. Hex requires a `dictation_hotkey`, so park it on `control+option+shift+command+f16`, which nothing sends. Hex hears keys on the keyboard's Mac even while Universal Control sends them to the other one, so any Hex shortcut records on both.

Do not use F20 for these signals. With Caps Lock remapped to F20 for a Hyper Key, as on Personal Mac, F20 arrives as bare modifiers and never reaches Hammerspoon.

## Update both Macs

Keep the command/key registry identical on both Macs: different dictionaries can dispatch the wrong action. Add new commands to `command-routing.ts` when adding definitions in `rules.ts` or `utils.ts`. The build rejects unmapped commands and unused registry entries.

Commit once, push once, then update the other checkout to the same commit. Back up and reconcile any dirty files before pulling. Run `yarn build`, verify the generated diff, and reload Hammerspoon on each Mac after receiver changes. Git does not grant Accessibility or Automation permissions.

## Verification and rollback

The reserved-key probe followed focus in both keyboard-host directions. Physical Universal Control tests passed for app launching, Rectangle placement, directional focus and Raycast emoji picker. Every action was not executed individually; app availability and permissions remain machine-specific. Synthetic key injection did not provide a valid receiver test.

The September 10 migration backups are local under `uc-command-backup-20260910/`. Restoring that backup's Karabiner files and Hammerspoon `init.lua`, then reloading Hammerspoon, returns to local command execution. Account for later edits before restoring old files.
