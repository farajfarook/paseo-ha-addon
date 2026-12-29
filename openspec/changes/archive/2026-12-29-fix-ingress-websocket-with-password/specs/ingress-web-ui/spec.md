# Spec Delta

## MODIFIED Requirements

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
