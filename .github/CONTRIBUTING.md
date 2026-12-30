# Contributing

There are only a few rules:
- Follow the commit convention as follows:
  - The name of the commit should be `module: change`
  - Try to be consistent with the module names; you can look at existing commits for the module names I use
  - If there is more than one change, the change in the commit name should be the most impactful change
  - Put other changes in the description
- Format your code
  - I use the vscode qml extension with default arguments to format the code, however you do not have to use it
  - Just try to follow the code style of the rest of the code and ensure that there is:
    - no trailing whitespace on any lines
    - a single space between operators
- No AI slop allowed
  - AI readme/docs slop = instant block
- PLEASE TEST YOUR PRS
  - I can't believe I have to put this here, but please test your PRs before submitting them
  - Your PR must not break anything currently existing, or specify in the description if it does
- PR descriptions should be descriptive
  - Please explain what the PR does and how to use it in your PR description
  - Also include any breaking changes and/or side effects of the PR

## The repository

Renz-dots is one repository for what used to be five: the dotfiles and the installer at the root,
the shell in `shell/`, caelestia-lib in `lib/`, the `caelestia` command in `cli/` and the add-ons in
`plugins/`. The internal names (`caelestia`, `Caelestia.*`, `novae`) are kept on purpose, so please
do not rename them.

A pull request title is `type(scope): change`, where the type is one of `build`, `chore`, `ci`,
`docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style` or `test`, and the scope is one of the
names in [`scopes.txt`](scopes.txt), or several separated by commas. The scopes are grouped there
by the part of the repository they belong to: the root (the installer, `manifest`, `hypr`,
`monitors` and the themed apps), the shell's modules and its internals, the plugins, the library
and the cli, and a few that apply anywhere (`build`, `ci`, `docs`). A few names are used by more
than one part (`config`, `scheme`, `wallpaper`, `shell`), so say which part you mean in the part
after the colon. A check on every pull request reads the list, and the scopes you use in commits
are the same ones.

To build by hand, go in the order the parts depend on each other: `lib/` first, then `cli/`, then
the shell's plugin in `shell/` (each README says how), which is what `./install-deps.sh` and
`./install.sh` at the root do for you.

The workflows under [`workflows/`](workflows) run on every pull request and push to `main`:

- *Build* builds the library, the cli and the shell's plugin in that order, in an Arch Linux
  container, and runs the library's and the cli's test suites.
- *Lint* runs qmllint over the QML files, shellcheck over the shell scripts, clang-format over the
  C++ files a change touched, the translation check, and the checks on `manifest.toml` and the
  plugins' `plugin.json` files. Where a tool already had something to say about a file, only what
  a change added counts against it.

Before you open a pull request, the same tools by hand tell you what those will: `bash -n` and
shellcheck on the scripts you changed, `qmllint` on the QML files, `clang-format --dry-run
--Werror` on the C++ you changed (clang-format 23.1.8, the version the workflow pins), and a parse
of the TOML and JSON files.

## Translations

The shell translates with gettext catalogs in `shell/plugin/src/Caelestia/I18n/trs`.

- Wrap user-facing strings in `Tr.tr()`, `Tr.trCtx()`, `Tr.trN()` or `Tr.trCtxN()`, and add
  `import Caelestia.I18n`. C++ uses `util::i18n::mark`. `shell/scripts/trs-check.py` reports missing imports
  and unwrapped strings
- `fish shell/scripts/trs.fish raw` regenerates `raw.pot` from the sources; it is gitignored, so a fresh clone
  generates it on first use
- `fish shell/scripts/trs.fish <lang>` starts a catalog from the template, and `shell/scripts/trs.fish compile` builds
  one the way the build does. Both need `fish` and `gettext`
- Name the catalog after the language, not the region (`id.po`, not `id_ID.po`). The shell matches the
  system locale against `QLocale::uiLanguages()`, so `id` also matches `id_ID` and `id_Latn_ID`, while
  `id_ID` only matches an exact tag
- List the file in `po_files` in `shell/plugin/src/Caelestia/I18n/CMakeLists.txt`. The build compiles it with
  `msgfmt --check-format`, so a broken format specifier fails the build
