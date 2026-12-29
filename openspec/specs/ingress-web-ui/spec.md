# ingress-web-ui Specification

## Purpose
Defines how the Paseo web UI is exposed inside Home Assistant: as a sidebar web application served through HA Ingress, authenticated by Home Assistant, plus an optional direct port.

## Requirements

### Requirement: Sidebar panel
The add-on SHALL register a Home Assistant sidebar panel titled "Paseo" that opens the Paseo web UI embedded in the Home Assistant frontend.

#### Scenario: Panel appears after start
- **WHEN** the add-on is started with "Show in sidebar" enabled
- **THEN** a "Paseo" entry with a Paseo-representative icon appears in the HA side menu

#### Scenario: Open Paseo from the side menu
- **WHEN** the user clicks the "Paseo" sidebar entry
- **THEN** the Paseo web UI loads inside Home Assistant without any extra login, host-pairing or "Add Host" step

### Requirement: Fully functional UI under ingress
All Paseo web UI features, including live agent streams over WebSocket, API calls, static assets and client-side navigation, SHALL work when the UI is served under the Home Assistant ingress path prefix.

#### Scenario: Live agent output
- **WHEN** the user starts an agent session from the sidebar UI
- **THEN** agent output and terminal streams update in real time without the UI freezing or disconnecting

#### Scenario: Reload on a deep link
- **WHEN** the user reloads the browser while on a nested Paseo page inside the panel
- **THEN** the same page loads again inside the panel

#### Scenario: Access through HA over HTTPS
- **WHEN** Home Assistant is reached over HTTPS (e.g. Nabu Casa remote UI or a TLS reverse proxy)
- **THEN** the Paseo UI connects over a secure WebSocket and the browser reports no mixed-content errors

#### Scenario: Large prompt upload
- **WHEN** the user sends a prompt or attaches a file up to 100 MB
- **THEN** the request reaches the daemon without being rejected by the add-on

### Requirement: Home Assistant authentication on ingress
Access via the sidebar SHALL be authenticated solely by Home Assistant; the add-on SHALL NOT prompt for a Paseo password on the ingress path. The add-on's `password` option SHALL be the only daemon password: a daemon password stored in Paseo's own configuration (set in the Paseo app or with `paseo daemon set-password`) SHALL be removed on every add-on start, with a warning in the add-on log that does not contain the password or its hash. Paseo's access control (Settings → Access in the app or `paseo access enable`, Paseo 0.23 and later), which requires an invite or the daemon password from every connection except the local CLI, SHALL be turned off on every add-on start, with a warning in the add-on log.

#### Scenario: Logged-in HA user
- **WHEN** a logged-in Home Assistant user with access to the panel opens Paseo
- **THEN** the UI is usable without entering a Paseo password

#### Scenario: Password configured for direct port
- **WHEN** a Paseo password is configured for direct port access
- **THEN** the ingress path still works without the user entering that password

#### Scenario: Password set in the Paseo app
- **WHEN** a daemon password was set in the Paseo app (for example Settings → Devices) or with `paseo daemon set-password`, and the add-on starts
- **THEN** the add-on removes that password from Paseo's configuration and logs a warning pointing to the add-on's `password` option
- **AND** the ingress path works without the user entering a password, including routes the daemon protects with its password

#### Scenario: Access control turned on in the Paseo app
- **WHEN** access control was turned on in the Paseo app (Settings → Access) or with `paseo access enable`, and the add-on starts
- **THEN** the add-on turns access control off and logs a warning pointing to the add-on's `password` option for direct access
- **AND** the ingress path works without an invite or a password, including routes the daemon protects

### Requirement: Ingress-only network exposure by default
With default options, the Paseo web UI and daemon SHALL be reachable only through Home Assistant ingress; no host port SHALL be published and requests not originating from the HA ingress proxy SHALL be rejected.

#### Scenario: Default install
- **WHEN** the add-on runs with default options
- **THEN** connecting directly to the HA host on the Paseo port fails and only the sidebar panel serves Paseo

#### Scenario: Request from another container
- **WHEN** another container on the internal Supervisor network sends a request to the add-on's ingress port from an address other than the ingress proxy
- **THEN** the request is rejected

### Requirement: Optional password-protected direct port
The add-on SHALL allow users to map a host port for direct access (for the Paseo mobile/desktop apps or CLI); direct access SHALL require a Paseo password. A `password` option that contains only whitespace SHALL count as no password. When a password is in use, the add-on SHALL authenticate the sidebar to the daemon without the password reaching the browser.

#### Scenario: Direct port with password
- **WHEN** the user sets a password and maps the direct port
- **THEN** Paseo clients connecting to `<ha-host>:<port>` must supply that password to use the API and WebSocket

#### Scenario: Sidebar with a direct-port password
- **WHEN** the user sets a password, maps the direct port and opens Paseo from the sidebar
- **THEN** the sidebar's WebSocket connects without the user entering the password, its handshake answer names no WebSocket subprotocol the browser did not ask for, and the answer does not contain the password

#### Scenario: Direct port without password
- **WHEN** the user maps the direct port but leaves the password empty
- **THEN** the direct port refuses connections and the add-on log explains that a password is required

#### Scenario: Password of only spaces
- **WHEN** the user maps the direct port and sets a password that contains only spaces
- **THEN** the add-on treats it as no password: the log says so, the direct port refuses connections from other hosts, and Paseo and the sidebar start normally

#### Scenario: Custom DNS name
- **WHEN** the user lists extra hostnames in the add-on options and connects to the direct port using one of them
- **THEN** the daemon accepts the request instead of returning "Host not allowed"

### Requirement: Panel recovers from a changed daemon identity
When the browser remembers the panel's daemon under a server ID that differs from the running daemon's, the sidebar panel SHALL drop that stale host before the UI starts and connect to the running daemon without any user action. It SHALL NOT remove hosts that point at other endpoints.

#### Scenario: Reinstall with a new server ID
- **WHEN** the browser has used the panel before, and the daemon now reports a different server ID (for example after a reinstall that wiped its data or a restore from an older backup)
- **THEN** opening the panel connects to the running daemon and shows its sessions, and the panel does not stay on "Reconnecting to host"

#### Scenario: Deep link into the stale host
- **WHEN** the panel opens on a page under the stale server ID, or the remembered last workspace belongs to it
- **THEN** the UI opens at its start page for the running daemon instead of the stale page

#### Scenario: Other hosts are kept
- **WHEN** the browser also remembers hosts reached through other endpoints (relay or another daemon)
- **THEN** those hosts are left unchanged

#### Scenario: Same daemon
- **WHEN** the remembered server ID matches the running daemon's
- **THEN** the browser's host list, routes and cached sessions are left untouched

### Requirement: Installable web app under ingress
The web app manifest (`manifest.json`) served through the Home Assistant ingress SHALL carry the ingress path prefix in its `start_url` and in the `src` of every icon it lists, including icons that a Paseo release adds with the same file name prefix, and every listed icon SHALL load through the ingress.

#### Scenario: Manifest start URL under the prefix
- **WHEN** a browser fetches `manifest.json` through the ingress
- **THEN** its `start_url` is the ingress path prefix followed by `/`

#### Scenario: Every manifest icon under the prefix
- **WHEN** a browser fetches `manifest.json` through the ingress, including Paseo 0.19.0's separate maskable icons
- **THEN** every icon `src` starts with the ingress path prefix and loading it through the ingress returns an image
