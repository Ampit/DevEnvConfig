# Hyper Guide

Hold Caps Lock for 500 ms to see the available shortcuts. Hold a group key such as O, I, or W to see that layer. Before the panel opens, changing layers restarts the delay; once visible, it updates in 20 ms. Release Caps Lock to dismiss.

**Hyper + /** toggles the guide when / is released. A brief message confirms the change. The setting is saved separately on each Mac. App, window, and pointer shortcuts continue to work when the guide is off.

## Optional skills reference

With a local `~/.config/local/skill-palette.lua` module installed at build time,
press **Hyper + P**. The palette opens when P goes down. Release Hyper to type.
While Skills is open, **Hyper + V + J/K** moves down/up without showing the guide.
The module owns its searchable overlay
until selection or dismissal. Its `open()` and `close()` functions control the
panel, and `active` indicates visibility. Without this module the shortcut is
unassigned. Other layers keep their own P bindings.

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
| Hyper + O, then R | Open Grok Bot |
| Hyper + O, then V | Open Grok Build |
| Hyper + I, then V | Open IntelliJ IDEA OSS when enabled locally |

V is the **Arrows & scrolling** layer, not an app launcher by itself. Agent Orchestrator has no active shortcut. App overrides in `local/apps.json` can disable or replace launchers on one Mac; the guide reflects those choices.

## Configuration

- `karabiner/rules.ts` defines the shortcut layers.
- `karabiner/command-routing.ts` assigns app and window actions to the existing receiver keys.
- `karabiner/hyper-guide.py` adds layer notifications and the toggle after command routing, and generates `hyper-guide-menu.json` from the actual mappings.
- `hammerspoon/hyper_guide.lua` draws the panel and handles its toggle.
- `hammerspoon/init.lua` loads Hyper Guide at startup.

Run `yarn build` in `~/.config/karabiner` after editing shortcuts. Reload Hammerspoon after rebuilding to load the updated menu. No extra global modifier shortcut is registered for the guide. The root-only / mapping is checked for conflicts during generation.

## Universal Control

Move the pointer to the target Mac before holding Caps Lock. The guide, its
toggle and Skills use the receiving Mac’s menu, preferences and focused field.
An open panel does not migrate. Moving the pointer to a screen edge dismisses
it. Release and press Hyper again after switching. A guide left behind by a
missing release closes after 15 seconds without a layer change.

Both Macs need the same signal map. Karabiner waits for a 500 ms hold
before sending guide events. A quick app shortcut sends only its action.
The guide uses F13–F20 with a single modifier to avoid the dictation chord. Hammerspoon consumes them
before ordinary key handling. The guide and palette use the same receiver,
so the navigation layer stays silent while searching. Rebuild and reload both
Macs together. Test physical input in each direction because local injection
cannot verify Universal Control forwarding.
