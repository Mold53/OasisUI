# Changelog

All notable changes to this project are documented here.
The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses
[Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.16.0] - 2026-12-28

### Added

- **Hide from list / Show in list** in a card's menu and in a key's menu (right-click, or hold on touch): keeps that bind
  out of the keybind list, saved with the config. Binds with `Listed = false` never show and don't have the entry.
  `binding:SetListed(on)` sets it from a script.

## [1.15.0] - 2026-12-25

### Added

- `List({ Reorder = function(items) … end })`: the rows are numbered and dragged into another order, with the mouse
  anywhere on the row, by touch on its grip. The list scrolls while a row is held near its ends. The callback gets
  the items in their new order after a drop that changed it.
- `Panel({ Remember = false })`: the panel does not keep the position it was dragged to; it opens next to the window
  every time, on the side with room and always on screen.

## [1.14.1] - 2026-12-10

### Fixed

- Card titles, row titles and Label values were sometimes cut short ("Target…") with room to spare: a width
  measured by `AutomaticSize` before the font face had loaded could keep the fallback font's width. They now take
  their width from the font itself and measure again when their text, font or size changes.

## [1.14.0] - 2026-12-08

### Added

- `Dialog({ Toggles = { { Title, Default, Callback(on, dialog) }, … } })`: switch rows under the fields and the pick
  list; a click anywhere on a row flips it. `dialog:GetToggle(i)` / `SetToggle(i, on)` (no `Callback` then).

## [1.13.0] - 2026-12-04

### Added

- `Media({ Actions = { { Icon, Tooltip, Side, Callback(button), Active(), Visible() } } })`: extra icon buttons in
  the controls row, after the toggles or with `Side = "Left"` before shuffle; accent while `Active()`, hidden while
  `Visible()` returns false. `Media:Refresh()` repaints them.
- `Media` state `HasLyrics`: the lyric block stays while it is true and shows dots between lines.
- `Toggle({ Action = { Title, Icon, Tooltip, Callback(toggle) } })`: a button in the row before the switch, e.g. to
  pick the value the switch applies. A press never flips the switch.
- `Dialog({ Inputs = { { Title, Default, Placeholder, MaxLength, ReadOnly, Changed(text, dialog) }, … } })`: several
  one-line fields, each with an optional title above it; Tab moves to the next one, Shift+Tab back, Enter in any
  presses the primary button. An entry that is a list of fields puts them side by side in one row, sharing its
  width; fields are numbered left to right, top to bottom. `dialog:GetValue(i)` / `SetValue(i, text)` (no `Changed`
  then).
- `Dialog({ Options = { Title, Values, Default, MaxVisible, Empty, Callback(value, dialog) } })`: a pick list of
  strings or `{ Title, Value, Icon }`, one row selected or none (a second click clears it). `dialog:GetOption()` /
  `SetOption(value)`.
- Icon: `id-card`.

### Fixed

- `Dialog`: Enter presses the primary button also when a danger button comes after it.

### Changed

- `Media`: the play button stays in the middle of the controls whatever each side holds.
- `Media` lyrics: a block of fixed height (two rows for the line, one for the next), so the seek bar no longer
  moves when a line wraps; a line too long for two rows shrinks to fit. A new line slides in from below while the
  last one slides out, the next line fades in.

## [1.12.0] - 2026-12-03

### Added

- `List({ Expand = true })`: a click opens a row and its `Actions` show below it as labelled buttons (`Title`, else
  `Tooltip`; accent while `Active(item)`), wrapping onto more lines; a second click closes it, one row is open at a
  time. Without `Expand` the actions stay icon buttons in the row.
- `Input:SetPlaceholder(text)`: changes the hint of an empty box at runtime.
- Showcase: an expandable list of friends in the Content tab.

## [1.11.0] - 2026-12-03

### Added

- `List` element: rows with an optional picture or icon, a title, a subtitle and a value, row buttons
  (`Actions`, accent while `Active(item)`), a click selects a row. Grows with its rows up to `MaxHeight` or keeps a
  fixed `Height`.
- `Chat` element: a conversation in bubbles (user, assistant, note), a status line with animated dots while busy,
  a message box that sends on Enter, a send button that turns into a stop button while busy.
- `Media` element: now playing with cover, title, subtitle, source, level bars (`SetLevel` every frame), the current
  and next lyric line, a seek bar that can be dragged, play / previous / next and shuffle, repeat (off, all, one)
  and like toggles. Works on a card and in a panel, so a HUD panel can be a music player.
- `Input({ Password = true })`: the value shows as dots while the box is not being typed in.
- Icons: `pause`, `skip-back`, `skip-forward`, `repeat`, `repeat-1`, `list-music`, `disc-3`, `headphones`,
  `mic-off`, `volume-1`, `volume-x`, `list-plus`, `user-x`, `user-search`, `heart-off`, `brain`, `message-circle`,
  `bot-message-square`.
- Showcase: a Content tab (a song queue in a `List`, a `Chat` that answers, a `Media` player running the queue) and
  a password input.

## [1.10.0] - 2026-11-21

### Added

- Controller buttons as keys, shown as `Pad A`, `Pad B`, `L1`, `R2`, `L3`, `Start`, `D-Up`, … (the sticks are
  no buttons and are ignored). Settings > Behaviour > Binding keys > **Allow controller buttons** (on by
  default): off, controller buttons can neither be bound nor fire a bind. Per bind: `AllowController = false`.
- Touch devices without a keyboard show key pills and key rows only while a controller is connected and
  controller buttons are allowed; they appear and hide as a controller connects or disconnects. A button with a
  key takes the full row while its pill is hidden. `Keybind` rows follow this by default (`NeedsKeys = false`
  keeps one shown), groups with `NeedsKeys = true` too. The card menu offers "Bind key" only then.

## [1.9.1] - 2026-11-20

### Fixed

- Settings > Configs and Settings > Themes: Import works on executors that cannot read the clipboard (no
  `getclipboard`). It still imports straight from the clipboard where it can; otherwise, or when the clipboard
  holds no config or theme, it opens a dialog to paste the text into. A wrong paste shows the error in the
  dialog, which stays open.

## [1.9.0] - 2026-11-08

### Added

- `CreateWindow({ Visible = false })`: the window starts hidden, with no open animation and no blur, and the menu
  key opens it. A script that hides its menu on start no longer shows it while its tabs are built.

### Changed

- The README pins versions through the tag's `dist/OasisUI.lua` (raw.githubusercontent, jsDelivr as a mirror):
  release asset links redirect, and some executors' `HttpGet` does not follow the redirect.

## [1.8.1] - 2026-11-08

### Fixed

- A label's value no longer runs over its title or out of the row: it gets the room the title leaves on its
  line (at least 40 % of the row) and a longer value ends in "…". The title's offset also accounts for a
  scaled panel.
- Settings > Configs: the picked config no longer jumps back to the loaded one whenever auto save writes it.
  The pick follows a load, a save under another name and a rename. `Config.Changed` passes `"load"` after a load.

## [1.8.0] - 2026-11-02

Performance update: the same settings cost less, and opening or closing the menu no longer drops frames.
Measured in a hub of about 10,000 instances: the worst frame while opening went from 26 ms to 10 ms with
animations on (the animation itself from ~18 ms frames to ~3.4 ms) and from 25 ms to 10 ms with animations off.

### Changed

- The window slides a few pixels when it opens and closes instead of scaling. Every scale step made Roblox lay
  out every element of every tab again, hidden tabs included. With animations off nothing moves or scales.
- A hidden page keeps its last pixel size, so resizing the window and the compact sidebar animation lay out
  the shown page only (worst frame 16 ms → 6 ms).
- The animated title moves 30 times a second and stops while the menu is hidden; each move redraws the
  window, which was the whole idle cost of an open menu.
- A search repaints the titles of rows only, not the whole theme.
- Theme repaints are cheaper (no closure per property, one `Font` per family, weight and style): a full
  repaint takes about a third less time.
- The keybind list keeps its rows when only on / off states change and recolours them in place; a key press
  that changes nothing leaves it alone.
- Lock overlays, lock icons and element descriptions are built when first needed (about 10 % fewer instances).
- On-screen buttons repaint only when their state changes; the poll ten times a second started four tweens
  per button every time.

### Fixed

- Window blur repainted the whole theme, re-set every theme control in Settings and saved `ui.json` on
  every open and close.

## [1.7.0] - 2026-10-18

### Added

- Notification `Id`: a notification with the `Id` of one still on screen updates it in place (title, content,
  colour, icon) and starts its timer over, so fast repeats do not stack. `handle:Update(options)` does the same.
  `Color` (a theme token or a Color3) overrides the colour of `Type`.
- The bell on a module card: while it is on, every on / off of the card shows one notification ("On" in green,
  "Off" in red) that the next flip replaces. Saved per card; module option `Notify` sets the default,
  `Module:SetNotify(bool)` and the card's right-click menu switch it. Toggle option `Notify` does the same for a
  toggle row. A config load never notifies.
- Settings > Menu > Notifications: position (with the test bell), duration (50-300 %), how many show at once,
  the bell's on / off messages (always, only while the menu is hidden, off) and the "Config loaded" message.
  `Window.NotifySettings` is that group, for a script's own rows.

### Fixed

- A dropdown stayed open and stopped working when its callback ran game code that changed the thread's
  identity (it lost access to the gui, so closing it failed). Callbacks now run on a thread of their own;
  one that finishes without yielding still runs before the next line of the library.

## [1.6.0] - 2026-10-13

### Added

- Toggle `Color`: a colour swatch in the toggle's own row (ColorPicker options with their own `Flag`),
  `toggle.Color` is the ColorPicker. Module `Color`: the same next to the card's switch.
- `ColorPicker:RenderInline(parent, maid, props)`: the swatch alone, for another element's row.

### Fixed

- Multiline inputs and dialog inputs did not scroll past their visible height: a text box sized
  automatically inside a scrolling frame stops at the frame's canvas, so long text was cut off. The text
  area is sized from its measured text now, scrolls with the mouse wheel and follows the caret while
  typing (at the end of the text the view stays at the bottom).

## [1.5.0] - 2026-10-12

### Added

- `Window:ScreenButton(def)`: on-screen buttons for touch screens. A pill in the hud layer with a title, an
  icon and an active state (`Active()`, polled); while the menu is hidden a press runs `Press` and its end
  `Release`, while it is open the buttons are dimmed and can be dragged. Positions are saved per `Id`;
  `Window:SetScreenButtonStyle(scale, transparency)` sizes all of them.
- Window option `AutoSave`: the default of Settings > Configs > Auto save.
- Window option `DefaultConfig`: on the first run (no autoload, no config of that name) the defaults are saved
  under this name and set as autoload, so changes are kept without opening the config manager.
- `OasisUI:IsCapturing()`: true while a bind waits for its key.

### Fixed

- Auto save never took effect on a window without the Settings tab (`Settings = false`); it is read when the
  window is created now.

## [1.4.0] - 2026-10-12

### Added

- Combo keybinds: hold Ctrl, Shift or Alt (left or right) while binding and the next key completes the bind,
  e.g. `LCtrl + L`; let go and the modifier alone is the key. The pill shows the held part while it waits.
  `ComboKeys` (keys per bind, 1 turns combos off) per bind, as the window default `ComboKeys` and in
  Settings → Behaviour. A press fires the most specific match, so `LCtrl + L` does not also fire `L`.
- Dropdown `Action = { Icon, Tooltip, Callback }`: a square button right of the field.
- Window option `SearchShortcut = false`: the search bar stays, Ctrl+F is left to the script.
- Settings: Tooltips on/off (Behaviour) and Card descriptions on/off (Layout) for a calmer, smaller window.

### Changed

- Fewer always-visible hints: section descriptions, the "Backspace or Delete always clears a key" line and
  the "Ctrl F" label in the search bar are gone; the few that explain something are short tooltips.
- Fewer hover tooltips: none on chevrons and panel buttons; the key pill only mentions its mode menu.
  Tooltips wait 0.5 s (`Tooltip.Delay`).
- Settings → Menu: the notification test is a bell button next to the position dropdown, so Center and Reset
  layout have room.

### Fixed

- Dragging stacked panels or overlays moved all of them; only the one drawn on top moves now.
- Ctrl+F focused the hidden search box when the window had `Search = false`.
- An enabled card without settings showed an empty strip under its header, taller than its neighbours.

## [1.3.0] - 2026-10-12

### Added

- Toggle `Field`: a value box in the toggle's own row, settable while the toggle is off, with its own `Flag`,
  validation and number shorthand (`toggle.Field` is an Input).
- Code: a preview of `Lines` lines (default 6) with a "+ n more lines" hint; a click opens the whole text in a
  scrolling dialog with Copy. `Editable = true` turns it into an editor whose Save runs `OnSave(text)` first
  (`false, message` keeps it open and shows the message). `Code:Open()`.
- Dialog input options `Multiline`, `Height`, `Monospace` and `ReadOnly`; a multiline input scrolls. Dialogs are
  never wider or taller than their window.
- Panels: `AutoSize` (the height follows the content, no scroll area; default for Hud panels), `Scale` and
  `Panel:SetScale(n)`, `Transparency` and `Panel:SetTransparency(n)`, `OnClose` and `Panel.Closed` for a close
  by its x.
- Label `ValueColor` and `Label:SetValueColor(color)` (theme token or Color3).
- `Listed = false` on modules, toggles and keybinds keeps a bind out of the keybind list.
- Range errors of number inputs use short numbers (`0 – 1000b`).
- Touch screens:
  - Tooltips show on a tap of an info icon or a locked control, at the finger, and hide after a moment or with
    the next touch.
  - A long press on a module header or a key pill opens the menu that right-click opens with a mouse.
  - Stars and drag grips on cards stay faintly visible, there is no hover to reveal them.
  - The window keeps its text readable on phones: it shrinks to the screen (down to `MinSize`) instead of
    scaling down with the resolution.
  - Dropdown search and dialogs no longer pop up the keyboard by themselves.

### Changed

- The default font is Ubuntu. Montserrat set letter pairs such as "as" too tight at small sizes; it stays in
  the font list.

### Fixed

- Chevrons never turned: Roblox does not render `Rotation` inside clipping frames, so an open card, group or
  dropdown still showed a down arrow. Open cards and dropdowns now show an up arrow, groups a down arrow.
  The resize grips are drawn without rotation for the same reason.
- A card whose content changed size while it unfolded (wrapped text, code) stayed cut off at the height it had
  when the animation started.
- The first control of a section lost the top edge of its outline.
- Touch: a drag the system cancelled (a scroll area taking the touch over) never ended and dragged its element
  along with the next touch. Drags now end on cancel, and scroll areas hold still while a slider, colour
  picker or card is dragged by touch.
- Touch: hover highlights stayed on after a tap; they end when the touch lifts.
- Card drag autoscroll followed the mouse position instead of the dragging finger.

## [1.2.2] - 2026-10-12

### Fixed

- The mouse wheel did not scroll any page after starting on a tab with sub-tabs (the first tab, or the tab
  remembered from the last run). That tab's own page stayed visible on top of every page once its sub-tabs
  took over, and its empty columns took the mouse wheel. It is hidden now.

## [1.2.1] - 2026-10-12

### Fixed

- Resizing drifted: the window grew around its centre, so the corner ran away from the pointer. The top-left
  corner now stays put and the grip stays under the pointer at every interface scale.
- The outline of the first sub-tab chip was cut off on the left.
- Window blur only made the window more see-through without blurring anything:
  - The game's own depth of field effects overrode it. They are switched off while Window blur is shown and
    restored afterwards.
  - The window only gets more see-through while the blur actually renders.
  - The graphics check also reads the `DFIntDebugFRMQualityLevelOverride` FFlag that bootstrappers set,
    since it overrides the Roblox menu.
  - Settings shows why Window blur cannot render: graphics quality below 8 or that FFlag.

## [1.2.0] - 2026-10-12

### Added

- `Window:SetBlur("Off" | "Screen" | "Window")` and `Window:SetFitScreen(bool)`.

### Changed

- "Acrylic blur" is now "Background blur" with three modes: Off, Screen (a BlurEffect while the menu is open,
  works on every graphics level) and Window (glass behind the window, needs graphics quality 8+; Settings
  warns when it cannot render). A strength slider controls the Screen blur, and Window mode keeps the window
  background see-through enough to show the glass.
- "Fit to screen" scales with the resolution (1080p = 100 %) and keeps the window on screen.
  "Interface scale" is a multiplier on top of it and is never locked. `Window:SetScale(n)` sets that multiplier.
- The font list holds 16 families that render differently, with readable names; the default font is
  Montserrat.
- Documentation and comments no longer refer to other UI libraries.

### Fixed

- The keybind list, the watermark and the mobile button reopened far above their saved spot after
  re-running a script, so the keybind list could vanish off screen: only the pixel part of their position
  was saved. Positions are now stored as absolute pixels and kept on screen, also after a resolution
  change. The window is pulled back on screen the same way.
- Choosing GothamSSm or Montserrat looked identical (Roblox draws Gotham as Montserrat).
- Tooltips of controls under an open dropdown or menu no longer appear or stick to the mouse.
- Scroll areas are sized from the real content height instead of AutomaticCanvasSize, and guis left behind
  by an earlier run with the same name are removed on start.

## [1.1.0] - 2026-10-12

### Added

- Sub-tabs: `Tab:SubTab({ Title, Icon })` adds a chip bar with one page per sub-tab; the last sub-tab is
  remembered, and search, favorites and "Open in" work across sub-tabs.
- Floating panels: `Window:Panel(def)` holds any element and can be dragged, collapsed, resized and closed;
  HUD panels stay visible while the menu is hidden. New panels open next to the window.
- Keybind list settings: all or active binds, sort order, grouping by mode, column layout, mode text (full,
  short, hidden), key style, size, width, transparency, title bar, menu key, hide while the menu is open,
  reset position. Hold and Always binds light up while their key is down.
- Keybind capture options: `ClickOutside` and `Escape` (`"Keep"` or `"Clear"`), `AllowMouse`, `Blacklist`
  and `CanUnbind`, per bind and as global defaults in Settings → Behaviour.
- Watermark settings (title, frame rate, ping, time, display name, custom text, size) and
  `Window:SetWatermark(text | fn)`.
- Profile card options: `User = { Name, Subtitle, Avatar, Callback }` or `false`, `Window:SetUser`, and
  Settings toggles for the card, the avatar and a streamer mode.
- Window options `SidebarWidth`, `Resizable`, `Draggable`, `Minimizable` and `CloseAction`
  (`"Hide"`, `"Unload"` or `"Confirm"`), plus `Window:SetSize`, `Window:Center`, `Window:Menu`,
  `Window:Modules`.
- `Risky = true` for modules and elements (red title).
- `Log` element: a scrolling list of lines with its own height, optional timestamps and monospace text.
- `Tab:SetVisible`, `Window:SelectTab` by title, `OasisUI:Destroy` as an alias of `Unload`.
- Hover and press feedback on notification, dialog, panel and topbar buttons; notification buttons take a
  `Style` and `KeepOpen`. Enter in a dialog's text field presses its primary button.

### Changed

- The showcase is now a game-independent mock hub (aimbot, silent aim, triggerbot, FOV circle, hitbox, ESP,
  chams, world, crosshair, movement, server tools) with sub-tabs, an event log and a Layouts tab for panels
  and context menus.
- Settings are split into Appearance, Themes, Behaviour, Configs, Menu and Overlays.

### Fixed

- Hovering a sidebar entry outside compact mode raised "Unable to assign property Text. string expected,
  got function": a tooltip callback that returned nothing fell back to the function itself.

## [1.0.0] - 2026-10-12

First public release.

### Added

- Window with a topbar (animated title gradient, tags, global search, minimize, hide), a sidebar (favorites
  with a counter, tab captions, pinned Settings tab, user card, compact mode), resizing, dragging, fit-to-screen
  scaling and a menu button on touch devices.
- Module cards: switch, key pill, star, drag grip, settings that fold out, a context
  menu, middle-click binding and a lock. Sections are cards without a switch.
- Two scrolling columns per tab with drag and drop between them; the layout is saved per tab.
- Favorites page with live mirrors of the pinned modules.
- Search across every tab with highlighted matches.
- Elements: Toggle, Checkbox, Button, ButtonRow, Slider, RangeSlider, Dropdown (single, multi, search,
  icons, descriptions), Input (text, numbers, validation, multiline), Keybind (Toggle, Hold, Always),
  ColorPicker (HSV, alpha, hex, RGB, rainbow), Segmented, Group, Label, Paragraph, Divider, Spacer,
  ProgressBar, Image, Code.
- Locked and hidden states for every element, `DependsOn` for conditional options.
- Theme engine with nine presets and live editing of colours, transparency, corner radius, font, scale,
  animation speed, background gradient and acrylic blur; themes can be saved, exported and imported.
- Config manager: save, load, rename, delete, autoload, auto save, clipboard export and import.
- Keybind list and watermark overlays, notifications, dialogs with text input, tooltips.
- Settings tab built from the library's own elements.
- Build tooling: `build/bundle.mjs`, `build/icons.mjs`, `build/harness.sh`, CI and release workflows.

[1.4.0]: https://github.com/Mold53/OasisUI/compare/v1.3.0...v1.4.0
[1.3.0]: https://github.com/Mold53/OasisUI/compare/v1.2.2...v1.3.0
[1.2.2]: https://github.com/Mold53/OasisUI/compare/v1.2.1...v1.2.2
[1.2.1]: https://github.com/Mold53/OasisUI/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/Mold53/OasisUI/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/Mold53/OasisUI/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/Mold53/OasisUI/releases/tag/v1.0.0
