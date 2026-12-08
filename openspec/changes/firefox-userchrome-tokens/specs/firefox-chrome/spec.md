## ADDED Requirements

### Requirement: userChrome.css sets only tokens Firefox reads

Every custom property `dotfiles/firefox/chrome/userChrome.css` sets, other than
its own `--umbra-*` palette variables, SHALL appear in at least one `var(--…)`
in the CSS of the installed Firefox's `omni.ja` or `browser/omni.ja`. The file
SHALL name, in a header comment, the Firefox version the names were checked
against.

#### Scenario: names checked against the installed Firefox

- **WHEN** the CSS files of `/usr/lib64/firefox/omni.ja` and `/usr/lib64/firefox/browser/omni.ja` are extracted and grepped for each non-`--umbra-` property set in `userChrome.css`
- **THEN** each one has at least one match for `var\(--name[,) ]`, anchored so that a name does not pass on a longer name's prefix
- **AND** the header comment names Firefox 161

### Requirement: Umbra chrome without the AMO theme

With `userChrome.css` installed and the Umbra AMO theme disabled, the toolbar,
URL bar and panels SHALL show the Umbra palette.

#### Scenario: theme turned off

- **WHEN** the Umbra theme is disabled in `about:addons` and Firefox is restarted with the profile's `chrome/userChrome.css` from this repo
- **THEN** the tab strip is crust, the toolbar base, the URL bar mantle with a surface1 border, and crust with an amber border when focused
- **AND** menus and panels are mantle with cream text
- **AND** the selected tab is surface1 with an amber outline

### Requirement: palette names match the shared palette

The `--umbra-*` variables in `userChrome.css` SHALL use the names in
`dotfiles/config/waybar/colors.css` for the same colours.

#### Scenario: surface1 is not called violet

- **WHEN** `userChrome.css` is read
- **THEN** `#57235a` is `--umbra-surface1`, `#3a1544` is `--umbra-surface0`, `#d9c4b8` is `--umbra-subtext`, `#e0a050` is `--umbra-amber`
- **AND** no `--umbra-violet`, `--umbra-surface`, `--umbra-sub` or `--umbra-gold` remains
