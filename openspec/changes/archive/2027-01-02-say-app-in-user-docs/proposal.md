## Why

Home Assistant renamed add-ons to apps in 2026.2, and its contributor glossary says not to use the old name in new text. The install steps already say **Settings → Apps**, but the rest of the user documentation still says "add-on", so it does not match what users see in Home Assistant.

## What Changes

- `paseo/DOCS.md`, `paseo/README.md` and `paseo/translations/en.yaml` say "app" instead of "add-on".
- `paseo/DOCS.md` says once that "the app" means this Home Assistant app, and calls Paseo's own phone and desktop clients "Paseo's mobile and desktop apps". Sentences where the two could be confused are reworded.
- The same wording change is made in files that need no OpenSpec change: the root `README.md` (its title keeps "formerly add-on" for search), `SECURITY.md`, `CONTRIBUTING.md` and the issue templates.

Not changed:

- The repository name and URL (the Supervisor derives the app id `b498db88_paseo` from the URL), the image names (`{arch}-addon-paseo`), `/addon_configs`, manifest keys and other identifiers.
- The `# Written by the Paseo add-on (git_snapshot)...` line quoted in `paseo/DOCS.md`: the git-snapshot script matches that exact text in existing `.gitignore` files.
- Changelog history and archived changes.
- Files shipped in the image (agent instructions, the Home Assistant skill, log messages). Changing them needs a release, so they are left for a later change.

The app's behaviour is unchanged, so there is no spec delta (`skip_specs`).

## Capabilities

### New Capabilities

None.

### Modified Capabilities

None (documentation only; `skip_specs`).

## Impact

- `paseo/DOCS.md`, `paseo/README.md`, `paseo/translations/en.yaml`. None is a shipped file under Rule 3, so there is no version bump.
