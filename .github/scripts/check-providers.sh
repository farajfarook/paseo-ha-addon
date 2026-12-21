#!/usr/bin/env bash
# Checks that the `providers` option in paseo/config.yaml lists exactly the agent
# providers of the pinned Paseo release (design: configurable-agent-providers D1,
# extended by add-paseo-plugin-providers D4).
#
# "Exactly" means, for the pinned release, the union of
#   1. its built-in providers - the `id:` of every AGENT_PROVIDER_DEFINITIONS entry
#      in the web UI bundle, and
#   2. the providers its bundled plugins register - the `id:` of every
#      `*-provider` plugin under dist/server/builtin-plugins (Muse Code,
#      Antigravity, fx from Paseo 0.16.0, goose from Paseo 0.17.0, Hermes
#      from Paseo 0.17.4 and Mistral Vibe from Paseo 0.22.2 are shipped this way).
# Both are registered through the same agents.providers.<id>.enabled override, so
# the add-on offers both kinds in one option.
#
# Excluded providers (EXCLUDED_PROVIDERS below) are left out on purpose and must not
# be in the option. Each must be a plugin provider that Paseo only registers once
# it is configured (`requiresConfiguration: true`): the add-on never writes its
# agents.providers.<id> override or installs its CLI, so Paseo does not offer it.
# The check fails if an excluded provider loses that flag.
#
# Usage: check-providers.sh <paseo-version> [config.yaml] [server-package-dir]
#   With a server-package-dir (an extracted @getpaseo/server) nothing is downloaded.
set -euo pipefail

ver="${1:-}"
config="${2:-paseo/config.yaml}"
pkg="${3:-}"
[[ -n "${ver}" ]] || { echo "usage: $0 <paseo-version> [config.yaml] [server-package-dir]" >&2; exit 2; }

# Providers the add-on deliberately does not offer (owner decision, see the
# agent-providers spec): hoplite is a sponsored provider added in Paseo 0.11.3.
EXCLUDED_PROVIDERS=(hoplite)

if [[ -z "${pkg}" ]]; then
  work="$(mktemp -d)"; trap 'rm -rf "${work}"' EXIT
  ( cd "${work}" && npm pack --silent "@getpaseo/server@${ver}" >/dev/null )
  tar -xzf "${work}/getpaseo-server-${ver}.tgz" -C "${work}"
  pkg="${work}/package"
fi

# Provider IDs shipped by Paseo: the `id:` of every AGENT_PROVIDER_DEFINITIONS entry.
# The definitions live in the web UI bundle (shared with the server). The minifier
# renames the array variables between releases (0.17.1: `l` holds the providers and
# `d` the dev-only list; 0.17.3 swaps them), so read the variable name from the
# AGENT_PROVIDER_DEFINITIONS getter and take that array literal up to its closing
# bracket.
# The bundle is the entry script index.html loads. Other index-<hash>.js files can
# sit next to it (since 0.13.0 a lazy barcode-detector chunk does), so never glob.
web_ui="${pkg}/dist/server/web-ui"
entry="$(grep -o -E '/_expo/static/js/web/index-[0-9a-f]+\.js' "${web_ui}/index.html" 2>/dev/null | head -n1 || true)"
bundle="${web_ui}${entry}"
if [[ -z "${entry}" || ! -f "${bundle}" ]]; then
  echo "ERROR: no web UI entry bundle referenced by ${web_ui}/index.html" >&2
  echo "If upstream changed how index.html loads the bundle, update the bundle lookup in $0." >&2
  exit 1
fi
builtin_ids="$(node -e '
  const s = require("fs").readFileSync(process.argv[1], "utf8");
  const fail = (why) => { console.error("provider definitions not found (" + why + ")"); process.exit(1); };
  // The leading quote keeps DEV_AGENT_PROVIDER_DEFINITIONS from matching.
  const getter = /"AGENT_PROVIDER_DEFINITIONS",\{enumerable:!0,get:function\(\)\{return ([A-Za-z_$][\w$]*)\}\}/.exec(s);
  if (!getter) fail("no AGENT_PROVIDER_DEFINITIONS getter");
  const name = getter[1].replace(/\$/g, "\\$");
  const decl = new RegExp("(?<![\\w$])" + name + "=\\[\\{id:", "g");
  decl.lastIndex = getter.index;
  const found = decl.exec(s);
  if (!found) fail("no " + getter[1] + "=[{id: array after the getter");
  // Walk to the bracket that closes the array, skipping string literals.
  const open = found.index + getter[1].length + 1;
  let depth = 0, end = -1, quote = null;
  for (let i = open; i < s.length; i++) {
    const c = s[i];
    if (quote) { if (c === "\\") i++; else if (c === quote) quote = null; continue; }
    if (c === "\"" || c === "\x27" || c === "`") quote = c;
    else if (c === "[" || c === "{" || c === "(") depth++;
    else if (c === "]" || c === "}" || c === ")") { if (--depth === 0) { end = i; break; } }
  }
  if (end < 0) fail("unterminated " + getter[1] + " array");
  // Provider entries carry defaultModeId; mode entries (id/label/description/icon) do
  // not. Simple string or boolean fields may sit between description and
  // defaultModeId (enabledByDefault since 0.11, docsUrl since 0.17.2).
  const re = /\{id:"([a-z0-9-]+)",label:"[^"]*",description:"(?:[^"\\]|\\.)*",(?:[A-Za-z]+:(?:"(?:[^"\\]|\\.)*"|![01]),)*defaultModeId:/g;
  const ids = [...s.slice(open, end + 1).matchAll(re)].map(m => m[1]);
  if (ids.length === 0) fail("no provider entries in " + getter[1]);
  console.log(ids.sort().join("\n"));
' "${bundle}")"

# Provider IDs registered by the bundled plugins. Each `*-provider` plugin returns one
# `ProviderRegistration` from its server/provider.ts; its `id:` is the provider ID the
# agent sees, and its `command:` is the CLI. Read the last `id:` line before the first
# `command:` line, i.e. the id of the registration that declares the CLI. Other objects
# in the file carry an `id:` too (mode definitions such as the "full-access" auto-accept
# mode; since Paseo 0.20.0 Antigravity declares it above its registration), so the
# first `id:` in the file is not necessarily the provider's.
plugin_dir="${pkg}/dist/server/builtin-plugins"
plugin_ids=""
if [[ -d "${plugin_dir}" ]]; then
  for provider_pkg in "${plugin_dir}"/*-provider; do
    [[ -d "${provider_pkg}" ]] || continue
    registration="${provider_pkg}/server/provider.ts"
    [[ -f "${registration}" ]] || continue
    id="$(awk '
      /^ *id: "[a-z0-9-]+",$/ { last = $0; sub(/^ *id: "/, "", last); sub(/",$/, "", last) }
      /^ *command: \[/ { if (last != "") print last; exit }
    ' "${registration}")"
    if [[ -z "${id}" ]]; then
      echo "ERROR: no provider id before a command: line in ${registration#"${pkg}/"}" >&2
      echo "If upstream changed how provider plugins register, update the plugin-provider extraction in $0." >&2
      exit 1
    fi
    plugin_ids+="${id}"$'\n'
  done
fi
plugin_ids="$(printf '%s' "${plugin_ids}" | grep -v '^$' | sort -u || true)"

# A layout change upstream must fail loudly: silently comparing against the built-ins
# alone would accept a schema that is missing a provider.
plugin_count="$(grep -c . <<<"${plugin_ids}" || true)"
if [[ "${plugin_count}" -eq 0 ]]; then
  echo "ERROR: no plugin providers found under ${plugin_dir}" >&2
  echo "The pinned Paseo ${ver} is expected to register providers from bundled plugins" >&2
  echo "(at least muse and antigravity). If upstream changed the plugin layout, update the" >&2
  echo "plugin-provider extraction in $0." >&2
  exit 1
fi

# An excluded provider is only safe while Paseo leaves it unregistered without an
# override, i.e. it is a plugin provider that requires configuration.
excluded_ids="$(printf '%s\n' "${EXCLUDED_PROVIDERS[@]}" | sort -u)"
excluded_found=""
for id in ${excluded_ids}; do
  if grep -qx "${id}" <<<"${builtin_ids}"; then
    echo "ERROR: excluded provider '${id}' is a built-in provider of Paseo ${ver}; Paseo would offer it" >&2
    exit 1
  fi
  grep -qx "${id}" <<<"${plugin_ids}" || continue
  registration="$(grep -l "^ *id: \"${id}\",\$" "${plugin_dir}"/*-provider/server/provider.ts | head -n1)"
  if ! grep -q 'requiresConfiguration: true' "${registration}"; then
    echo "ERROR: excluded provider '${id}' no longer requires configuration in Paseo ${ver}" >&2
    echo "(${registration#"${pkg}/"}); Paseo would offer it without an override." >&2
    exit 1
  fi
  excluded_found+="${id} "
done

paseo_ids="$(printf '%s\n%s\n' "${builtin_ids}" "${plugin_ids}" | grep -v '^$' | grep -vxF -f <(printf '%s\n' "${EXCLUDED_PROVIDERS[@]}") | sort -u || true)"

# Provider IDs in the add-on schema: list(a|b|c) under schema.providers.
schema_ids="$(awk '/^schema:/{s=1;next} s&&/^[^ \t]/{s=0} s&&/^  providers:/{p=1;next} p&&/^    - list\(/{sub(/^    - list\(/,"");sub(/\)$/,"");gsub(/\|/,"\n");print;exit}' "${config}" | sort)"

echo "Paseo ${ver} built-in providers:    $(paste -sd' ' <<<"${builtin_ids}")"
echo "Paseo ${ver} plugin providers:      $(paste -sd' ' <<<"${plugin_ids}")"
echo "add-on schema providers:            $(paste -sd' ' <<<"${schema_ids}")"
excluded_found="${excluded_found% }"
echo "excluded on purpose:                ${excluded_found:-none}"
for id in ${excluded_ids}; do
  if grep -qx "${id}" <<<"${schema_ids}"; then
    echo "ERROR: excluded provider '${id}' is listed in the providers option of ${config}" >&2
    exit 1
  fi
done
if [[ -z "${paseo_ids}" || "${paseo_ids}" != "${schema_ids}" ]]; then
  echo "ERROR: the providers option in ${config} does not match Paseo ${ver}'s providers" >&2
  exit 1
fi
echo "providers option matches Paseo ${ver}"
