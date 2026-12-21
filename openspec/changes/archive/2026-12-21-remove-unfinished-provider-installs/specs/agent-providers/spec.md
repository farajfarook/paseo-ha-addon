## MODIFIED Requirements

### Requirement: Removing a vendor-installed provider
Deselecting a vendor-installed provider SHALL remove its whole directory from persistent storage, and SHALL NOT delete its login, credentials or configuration. This SHALL also hold for a directory left by an install that never finished (the add-on stopped before it recorded the provider as installed): on a start where that provider is not selected, its directory SHALL be removed.

#### Scenario: Uninstall keeps the login
- **WHEN** the user deselects `muse`, restarts, then selects it again and restarts
- **THEN** the provider directory is removed and recreated, and Muse Code is still logged in

#### Scenario: Unfinished install removed on deselection
- **WHEN** the add-on was stopped while installing `mistral-vibe`, and the user then removes `mistral-vibe` from `providers` and restarts the add-on
- **THEN** the partly written `/data/agents/bin/mistral-vibe` is removed, the log says so, and `/data/home/.vibe` is kept
