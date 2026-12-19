#!/bin/bash
# Ukončí Nový soubor ve Finderu, odregistruje všechny kopie a smaže zkratku služby.
# Launcher tento skript spustí před přesunem aplikace do Koše.
set +e

APP="${1:-}"
HOST_ID="cz.samekt.newfilemenu"
EXT_ID="cz.samekt.newfilemenu.findersync"
APP_NAME="Nový soubor ve Finderu"
STATUS_KEY="cz.samekt.newfilemenu - Nový soubor - createNewFile"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

# Zkratku sundat jako první, aby ji systém znovu nespustil z jiné kopie.
/usr/bin/python3 - "$STATUS_KEY" <<'PY'
import plistlib
import subprocess
import sys

key = sys.argv[1]
try:
    raw = subprocess.check_output(["defaults", "export", "pbs", "-"])
    data = plistlib.loads(raw)
except Exception:
    data = {}

status = data.get("NSServicesStatus")
if isinstance(status, dict):
    drop = [
        name for name in list(status)
        if name == key or str(name).startswith("cz.samekt.newfilemenu ")
    ]
    for name in drop:
        status.pop(name, None)
    data["NSServicesStatus"] = status
    subprocess.run(["defaults", "import", "pbs", "-"], input=plistlib.dumps(data), check=False)
PY

osascript -e "tell application id \"$HOST_ID\" to quit" >/dev/null 2>&1
killall NewFileMenuHost >/dev/null 2>&1
killall NewFileMenuFinderSync >/dev/null 2>&1

unregister_app() {
  local bundle="$1"
  [[ -d "$bundle" ]] || return 0
  local appex="$bundle/Contents/PlugIns/NewFileMenuFinderSync.appex"
  if [[ -e "$appex" ]]; then
    pluginkit -r "$appex" >/dev/null 2>&1
  fi
  "$LSREGISTER" -u "$bundle" >/dev/null 2>&1
}

if [[ -n "$APP" ]]; then
  unregister_app "$APP"
fi

while IFS= read -r line; do
  path="${line##* }"
  path="${path#"${path%%[![:space:]]*}"}"
  case "$path" in
    *NewFileMenuFinderSync.appex)
      pluginkit -r "$path" >/dev/null 2>&1
      unregister_app "${path%/Contents/PlugIns/NewFileMenuFinderSync.appex}"
      ;;
  esac
done < <(pluginkit -mAvvv -i "$EXT_ID" 2>/dev/null)

while IFS= read -r bundle; do
  [[ -n "$bundle" ]] && unregister_app "$bundle"
done < <(mdfind "kMDItemCFBundleIdentifier == '$HOST_ID'" 2>/dev/null)

for bundle in \
  "/Applications/$APP_NAME.app" \
  "$HOME/Applications/$APP_NAME.app" \
  "$HOME/.Trash/$APP_NAME.app" \
  "/tmp/FinderNovySoubor-dist/$APP_NAME.app"
do
  unregister_app "$bundle"
done

for volume in /Volumes/*; do
  unregister_app "$volume/$APP_NAME.app"
  if [[ -d "$volume/$APP_NAME.app" ]]; then
    hdiutil detach "$volume" -quiet >/dev/null 2>&1
  fi
done

# Procesy mohly naběhnout znovu, dokud kopie ještě žily v LaunchServices.
killall NewFileMenuHost >/dev/null 2>&1
killall NewFileMenuFinderSync >/dev/null 2>&1

/usr/bin/python3 - "$STATUS_KEY" <<'PY'
import plistlib
import subprocess
import sys

key = sys.argv[1]
try:
    raw = subprocess.check_output(["defaults", "export", "pbs", "-"])
    data = plistlib.loads(raw)
except Exception:
    raise SystemExit(0)

status = data.get("NSServicesStatus")
if isinstance(status, dict):
    drop = [
        name for name in list(status)
        if name == key or str(name).startswith("cz.samekt.newfilemenu ")
    ]
    for name in drop:
        status.pop(name, None)
    data["NSServicesStatus"] = status
    subprocess.run(["defaults", "import", "pbs", "-"], input=plistlib.dumps(data), check=False)
PY

rm -f "$HOME/Library/Caches/com.apple.nsservicescache.plist"

/usr/bin/python3 - <<'PY'
import plistlib
import subprocess

domain = "com.apple.finder"
key = "FXSyncExtensionToolbarItemsAutomaticallyAdded"
try:
    raw = subprocess.check_output(["defaults", "export", domain, "-"])
    data = plistlib.loads(raw)
except Exception:
    raise SystemExit(0)

value = data.get(key)
changed = False
if isinstance(value, list):
    kept = [item for item in value if "newfilemenu" not in str(item).lower()]
    if kept != value:
        data[key] = kept
        changed = True
elif isinstance(value, dict):
    kept = {
        name: item
        for name, item in value.items()
        if "newfilemenu" not in str(name).lower() and "newfilemenu" not in str(item).lower()
    }
    if kept != value:
        data[key] = kept
        changed = True

if changed:
    subprocess.run(["defaults", "import", domain, "-"], input=plistlib.dumps(data), check=False)
PY

killall pbs >/dev/null 2>&1
killall NewFileMenuHost >/dev/null 2>&1
killall NewFileMenuFinderSync >/dev/null 2>&1
killall Finder >/dev/null 2>&1

exit 0
