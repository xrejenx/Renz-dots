# Making a plugin

A plugin is a folder with a `plugin.json` and some QML. The shell loads it from *Nexus → Plugins*;
nothing in the shell has to change for a new one.

The paths below are relative to `plugins/` in [Renz-dots](https://github.com/xrejenx/Renz-dots):
the store is `plugins/plugins/`, the template `plugins/template/` and the check `plugins/check.py`.

## Start from the template

```sh
mkdir -p ~/.local/share/caelestia/plugins-local
cp -r template ~/.local/share/caelestia/plugins-local/my-plugin
caelestia shell restart
```

It is installed straight away and shows in *Nexus → Plugins*. A folder in `plugins-local` takes the
place of a published plugin with the same id, so it is also how to work on one that already exists.
Restart the shell after changing a file. If a plugin does not load, its page says why.

The folder's name is the plugin's id: small letters, numbers and dashes, and the same in `plugin.json`.

## plugin.json

| Key | |
|---|---|
| `id` | The folder's name |
| `api` | The plugin API it is written for, now `3`. A shell that is too old for it does not start it, so use the lowest that will do: `3` for a dashboard tab, `2` for an action, activity, sidebar tab or widget, `1` without any of those |
| `name`, `author`, `summary`, `description` | What the store shows |
| `icon` | A [Material Symbols](https://fonts.google.com/icons) name |
| `tint` | The card's colour, as `#rrggbb` |
| `category` | `media`, `tools`, `system`, `fun` or `festive` |
| `features` | Optional. Up to three short points |
| `usage` | Optional. How to use it once it is installed |
| `settings` | Optional. A QML file shown on the plugin's page |
| `service` | Optional. A QML file with no picture, run while the plugin is installed |
| `provides` | Which file goes in which slot, below |

## Slots

Some slots hold something drawn, and some an object that says what to add. Colours, fonts and sizes
come from the shell either way.

### Drawn

The file for one of these is an `Item` that fills the place it is in and has
`required property QtObject host`.

| Slot | Where it is | `host` has |
|---|---|---|
| `background` | On the wallpaper, behind the widgets | the desktop's, below |
| `desktop` | Over the desktop's icons and widgets | the desktop's, below |
| `overlay` | Above windows, under the shell's panels. Clicks go through it, and it is only there while the item's own `shown` property is true | `screen`, `desk` (the desktop's host) |
| `frame` | Around the edge of the screen, with the bar and border | `screen`, `fullscreen` |
| `settingsWindow` | Over the settings window | |
| `festiveBanner` | The banner at the top of the plugins page | |

The desktop's host has:

- `screen`, and `covered`: whether windows hide the desktop. Stop animating while they do
- `pointerActive` and `pointer`: where the pointer is
- `dragging`, `dragStarted(x, y)`, `dragMoved(x, y)` and `dragEnded()`: a left drag over the wallpaper
- `widgetEdges`: the top edges of the widgets, as `[{ key, x, y, w }]`, or null
- `widgetsHidden`, `widgetsOpacity`, `floorInset`, and `aboveWidgets`, an item to draw over the widgets in

### An action

`"action"` is something the user can do. One object puts it in the launcher, the desktop's right-click
menu and the utilities buttons:

- `name`, `icon`, `description`
- `run(screen)`: does it. `screen` is the name of the screen the menu was opened on, or `""`
- `command`: the word for it in the launcher
- `places`: optional, which of `"launcher"`, `"menu"` and `"utilities"` it is offered in. All, if left out
- `active`: optional, whether its button is lit
- `keybind`: optional, such as `"SUPER + SHIFT + Q"`. It is only taken while the plugin is installed, and
  takes the place of whatever had it. Without one it can still be bound to `caelestia:plugin-<id>`
- `capturesScreen`: optional, true to wait for the menu to be gone first

`plugins/webcam` and `plugins/qrscan` are both made of one of these.

### An activity

`"activity"` is something going on that has an end: a build, an upload. It is a bubble beside the
notch, and a mark in the taskbar whenever the notch cannot show it.

- `name`: what the taskbar's layout page calls it
- `shown`: whether it is going on
- `urgent`: optional, true to bring the notch down with it held open, for news
- `bubble`: the file for the notch, an item with `expandProg` (0 closed, 1 open), `mirrored` and
  `detailWidth`, how much room it needs when open
- `bar`: the file for the taskbar, as big as `Tokens.sizes.bar.innerWidth`
- `details`: optional, a file for the panel that opens when the taskbar's is hovered

Files are given as `Qt.resolvedUrl("Bubble.qml")`. `plugins/builds` has all of them.

### A desktop widget

`"widget"` has a `name`, an `icon`, `source`, the card's file, and `types`, its styles, as
`[{ id, name, height, width }]` in grid cells (`width` is 8 if left out). The card is a `WidgetCard` from
`qs.modules.background`, and its `variant` is the style's id. See `plugins/builds/BuildsCard.qml`.

### A sidebar tab

`"sidebar"` has a `name`, an `icon`, `source`, the tab's file, and optionally:

- `enabled`, whether the tab is there
- `leading`, true to come straight after the notifications rather than last
- `footer`, a file for what stays under the tab, such as player controls

The tab's file is an item with `open`, whether the tab is the one on show, and `screenState`. It is only
loaded the first time it is opened. See `plugins/ai` and `plugins/music`.

### A settings page

`"page"` puts a page of its own in the settings window. It has a `name`, `icon`, `description`, a
`category` for the group it goes in (`appearance`, `shell`, `connectivity`, `devices` or `system`), optional
`keywords` for the search, and `pages`, a list of files: the page, then the ones it opens with
`nState.openSubPage(1)` and up. Each is a `PageBase` from `qs.modules.nexus.common`. See
`plugins/screentime`. A few settings belong in `settings` in `plugin.json` instead.

### A utilities card

`"card"` has a `name`, `icon`, `description` and `source`, a file with a `screenState`. Optional are `shown`,
to hide it while it has nothing to say, and `takesFiles`, to open the panel when files are dragged to it.

### A panel over the sidebar

`"panel"` has a `source`, an item with a `screenState` and an `argument`. It takes the whole sidebar over
when `screenState.pluginPanel` is set to the plugin's id, with `screenState.pluginPanelArgument` as its
argument, and goes away when that is set back to `""`. `plugins/phone` has both of these.

### A dashboard tab

`"dashboardTab"` has a `name`, an `icon`, `component`, a `Component` with what the tab shows, and optionally
`enabled`, whether the tab is there. It needs `api` `3`. It starts after the shell's own tabs, and can be
dragged somewhere else like them.

The dashboard takes the size of the tab on show, so give the item an `implicitWidth` and `implicitHeight`.
Every tab is loaded for as long as the dashboard is open. If the item has a `current` property
(`property bool current`), it is true while the tab is the one on show: stop timers and animations while
it is not.

### In the media tab

`"mediaPanel"` has a `name`, an `icon` for its button in the dashboard's media tab, and `source`, an item that
takes the tab over. The item has `controlsActive`, whether it is on show, and a `closed()` signal.

### Sound, batteries and players

These hand the shell something rather than adding anything of their own:

- `"audio"`: for a plugin all the sound goes through, so the shell's controls still show the real device.
  It has `isInternal(node)`, `device`, `waiting` and `choose(node)`. See `plugins/equalizer`
- `"batteries"`: `devices`, as `[{ name, detail, icon, value, charging }]` with `value` from 0 to 1, for the
  batteries widget
- `"player"`: `player`, an object with everything in the shell's `services/Music.qml`. See `plugins/music`

### A launcher command

`"launcher"` is for a command with results of its own, where an action only does one thing:

- `command`: the word typed after the launcher's prefix, and `name`, `icon` and `description`
- `results(search)`: a list of `{ name, desc, icon, onClicked: list => … }`
- `opened()`: optional, called when the command is typed
- `item`: optional, a `Component` that draws a result itself, with the list in `ListView.view`

`plugins/supergfxctl` is a whole plugin made of one of these, and `plugins/ai` draws its own.

## A service

The `service` file runs for as long as the plugin is installed. All of these are optional:

- `setUp()`: called once, just after it is installed
- `teardown(done)`: called before it is removed. Call `done(true)` to go ahead, or `done(false)` to stay
  installed, for example when the password prompt was cancelled
- `progress`: a word or two to show on the plugin's button while it is busy, or `""`

- `stop()`: called before a new version starts and once the plugin has been removed, but not when the
  shell closes. For anything two versions would fight over

`plugins/scheduling` uses the first three, and `plugins/equalizer` the last.

## Settings

Make a singleton from `PluginSettings`, as `template/MySettings.qml` does, and list it in a `qmldir`.
Each property is saved in `~/.config/caelestia/plugins/<id>.json`, and stays there if the plugin is
removed. The rows for a settings page are in `qs.modules.nexus.common`.

## What a plugin can use

Everything the shell has: `qs.components`, `qs.services`, `Caelestia.Config`, `Colours` and the rest.
These are the shell's own and can change; when a change would break plugins, the `api` number goes up.

A plugin runs with the same access to your files as the shell does, so read one before you install it
from anywhere but here.

## Sending it in

Copy the folder to `plugins/<id>/`, run `python3 check.py` and open a pull request. Say what it does
and add a picture. Once it is merged, it is in everyone's store.

## Sharing it from your own repository

A plugin does not have to be in this store. Anyone can paste the address of a public git repository
under "Add from a link" in Nexus → Plugins and install what is in it, after a warning that nobody at
novae has checked it. The shell looks for `plugin.json` in these places:

- at the top of the repository, when the repository is one plugin
- in a folder of its own, as `<folder>/plugin.json` or `plugins/<folder>/plugin.json`, when there are
  several

It uses the newest commit on the default branch, and the address has to start with `https://`. An `id`
that a plugin in this store has cannot be used, and neither can links to files outside the plugin. When you
push a change, people are offered it as an update and get it when they press Update. Keep the `id`
and the folder as they are, or their copy can no longer be updated.
