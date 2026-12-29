# Spec Delta

## MODIFIED Requirements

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
