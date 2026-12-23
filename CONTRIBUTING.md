# Making a plugin

A plugin is a folder with a `plugin.json` and some QML. The shell loads it from *Nexus → Plugins*;
nothing in the shell has to change for a new one.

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
| `api` | The plugin API it is written for, now `1`. A shell that is too old for it does not start it |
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

The file for a slot is an `Item` that fills the place it is in and has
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

## A launcher command

`"launcher"` in `provides` is a QML object rather than an item, with:

- `command`: the word typed after the launcher's prefix, and `name`, `icon` and `description`
- `results(search)`: a list of `{ name, desc, icon, onClicked: list => … }`
- `opened()`: optional, called when the command is typed

`plugins/supergfxctl` is a whole plugin made of one of these.

## A service

The `service` file runs for as long as the plugin is installed. All of these are optional:

- `setUp()`: called once, just after it is installed
- `teardown(done)`: called before it is removed. Call `done(true)` to go ahead, or `done(false)` to stay
  installed, for example when the password prompt was cancelled
- `progress`: a word or two to show on the plugin's button while it is busy, or `""`

`plugins/scheduling` uses all three.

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
