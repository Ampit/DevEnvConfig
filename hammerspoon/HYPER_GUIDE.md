# Hyper Guide

Hold Caps Lock for 500 ms to see the available shortcuts. Hold a group key such as O, I, or W to see that layer. Before the panel opens, changing layers restarts the delay; once visible, it updates in 20 ms. Release Caps Lock to dismiss.

**Hyper + /** toggles the guide when / is released. A brief message confirms the change. The setting is saved separately on each Mac. App, window, and pointer shortcuts continue to work when the guide is off.

## Optional skills reference

Hold Caps Lock until the root panel appears. Keep holding it and tap Right for
Skills. Left and Right change groups, Up and Down show examples, and releasing
Caps closes the panel. These keys apply only while the root or skills panel is
visible. Browsing leaves the foreground application in place and runs no prompts.

The optional `~/.config/local/skills.json` contains a list of groups with a
`title` and up to ten `items`, each with a `name`, `goal` and `example`.
Without a valid local catalog, the regular shortcut guide works as before.

## Current shortcuts

Hyper means holding Caps Lock. For a layer sequence, keep Caps Lock and the layer key held while pressing the action key.

| Shortcut | Action |
| --- | --- |
| Hyper + S, then M | Toggle Fleet Monitor on the focused Mac |
| Hyper + S, then B | Toggle the Fleet stats bar on the focused Mac |
| Hyper + A | Unassigned, reserved for a future shortcut |
| Hyper + O, then 3 | Open T3 Code Nightly from Daily apps |
| Hyper + V, then H/J/K/L | Arrow keys: left/down/up/right |
| Hyper + V, then U/I | Page down/up |
| Hyper + V, then N/M | Scroll down/up |
| Hyper + O, then V | Open IntelliJ IDEA OSS when enabled locally |
| Hyper + I, then V | Open Cursor |

V is the **Arrows & scrolling** layer, not an app launcher by itself. Agent Orchestrator has no active shortcut. App overrides in `local/apps.json` can disable or replace launchers on one Mac; the guide reflects those choices.

## Configuration

- `karabiner/rules.ts` defines the shortcut layers.
- `karabiner/command-routing.ts` assigns app and window actions to the existing receiver keys.
- `karabiner/hyper-guide.py` adds layer notifications and the toggle after command routing, and generates `hyper-guide-menu.json` from the actual mappings.
- `hammerspoon/hyper_guide.lua` draws the panel and handles its toggle.
- `hammerspoon/init.lua` loads Hyper Guide at startup.

Run `yarn build` in `~/.config/karabiner` after editing shortcuts. Reload Hammerspoon after rebuilding to load the updated menu. No extra global modifier shortcut is registered for the guide. The root-only / mapping is checked for conflicts during generation.

## Universal Control

App and window actions still use the existing receiver routing and follow the focused Mac. Guide notifications use local Hammerspoon URLs: the panel and toggle belong to the Mac hosting the physical keyboard. They do not follow Universal Control to the destination Mac. Both Macs have the same guide so either built-in keyboard can use it locally.

The URL notifications are asynchronous. Actual key timing across devices remains a manual check. The original local trial files are no longer the active installation.
