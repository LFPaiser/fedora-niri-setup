## ADDED Requirements

### Requirement: kitty hides the pointer while typing

The shipped kitty configuration SHALL hide the mouse pointer as soon as text
is typed, and show it again on mouse activity, matching Ghostty's
`mouse-hide-while-typing = true`.

#### Scenario: Typing hides the pointer

- **WHEN** the user types in a kitty window with the pointer over it
- **THEN** the pointer is hidden immediately

#### Scenario: Moving the mouse shows the pointer

- **WHEN** the pointer is hidden after typing and the user moves the mouse
- **THEN** the pointer is shown again

#### Scenario: kitty reads the setting

- **WHEN** kitty loads `dotfiles/config/kitty/kitty.conf`
- **THEN** its `mouse_hide_wait` has a negative `hide_wait`
