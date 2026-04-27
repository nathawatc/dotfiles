# Desktop Applications

This directory contains `.desktop` files for the user environment.

## The `nodisplay/` directory

Files within `nodisplay/` include `NoDisplay=true` to hide them from application
launchers (drun). Storing them in a `nodisplay/` subdirectory within this
repository is a strategy to maintain organization.

In real usage, these files must be pasted into `~/.local/share/applications/` to
be effective.
