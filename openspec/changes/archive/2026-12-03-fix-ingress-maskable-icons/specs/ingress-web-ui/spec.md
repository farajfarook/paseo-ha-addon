# Spec Delta

## ADDED Requirements

### Requirement: Installable web app under ingress
The web app manifest (`manifest.json`) served through the Home Assistant ingress SHALL carry the ingress path prefix in its `start_url` and in the `src` of every icon it lists, including icons that a Paseo release adds with the same file name prefix, and every listed icon SHALL load through the ingress.

#### Scenario: Manifest start URL under the prefix
- **WHEN** a browser fetches `manifest.json` through the ingress
- **THEN** its `start_url` is the ingress path prefix followed by `/`

#### Scenario: Every manifest icon under the prefix
- **WHEN** a browser fetches `manifest.json` through the ingress, including Paseo 0.19.0's separate maskable icons
- **THEN** every icon `src` starts with the ingress path prefix and loading it through the ingress returns an image
