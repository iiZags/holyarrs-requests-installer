# HolyArrs plugin not working in Jellyfin 12? Build & install the working community plugin

**Problem:** the official HolyArrs Jellyfin plugin (v1.0.2) is built against the
Jellyfin 10.11 ABI and **silently fails to register in Jellyfin 12** — it never
appears in the plugin list, and request buttons never show up in the web UI.

**Fix:** use the open-source community
[HolyArrs Requests plugin](https://github.com/strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin),
which properly targets Jellyfin 12 (`net10.0`, `Jellyfin.Controller/Model 12.4.0`,
`targetAbi 12.0.0.0`). This repo gives you a one-command script that builds it
from source in a throwaway .NET SDK container (no .NET needed on the host) and
installs it into your Jellyfin plugins folder.

The plugin lets Jellyfin users request movies and shows (with season, quality,
folder and profile choices) straight from Jellyfin's web UI into
[HolyArrs](https://holyarrs.com) — no Overseerr/Seerr needed.

Works on any host with Docker: Synology DSM, Unraid, plain Linux, etc.

## What the script does

1. Clones the plugin source
2. Builds it inside `mcr.microsoft.com/dotnet/sdk:10.0`
3. Copies `Jellyfin.Plugin.HolyArrsRequests.dll` into your Jellyfin plugins dir
4. Installs the required **File Transformation** dependency (Jellyfin 12 build) if missing

Tested on: Synology DSM with Container Manager, Jellyfin 12.4.0.

## Install

```sh
sudo ./install-holyarrs-requests.sh [JELLYFIN_CONFIG_DIR]
```

`JELLYFIN_CONFIG_DIR` defaults to `/volume1/docker/jellyfin/config` — pass the
path that contains your Jellyfin `plugins/` folder (inside the container it's
usually `/config`). Requirements: `docker`, `curl`, `unzip`, `git`, internet.

## After installing

1. **Restart Jellyfin** (`docker restart jellyfin` — plugin installs do not
   need a full container recreate).
2. **Dashboard → Plugins → HolyArrs Requests → Settings**: enter your HolyArrs
   URL (e.g. `http://<nas-ip>:6262`) and a HolyArrs API key
   (HolyArrs → Settings → API keys).
3. Verify it registered:
   - `GET http://<jellyfin>:8096/Plugins` should list **HolyArrs Requests**
   - `GET /HolyArrsRequests/Search?query=anything` (with a Jellyfin API key)
     should return TMDB-backed results

## Troubleshooting

**"HolyArrs Requests is not set up yet"** — the plugin is registered but has no
HolyArrs URL/API key. Fill them in Dashboard → Plugins → HolyArrs Requests →
Settings.

**Plugin doesn't appear in the plugin list at all**
- Check that the `.dll` actually sits under `<config>/plugins/<any-folder>/`.
- Check Jellyfin's startup log for the assembly version vs your server ABI —
  plugins are strictly version-compatible. This repo's build targets
  Jellyfin 12 (targetAbi 12.0.0.0).
- If the folder also contains the official `Jellyfin.Plugin.HolyArrs.dll`
  (10.11 ABI), disable/rename it — it will never register on Jellyfin 12.

**Plugin registered but the web-UI buttons don't show**
- The **File Transformation** plugin is a hard dependency for the web-UI
  injection. It must be a Jellyfin-12 build (File Transformation 3.0.3.0+;
  the 2.x line does not work on Jellyfin 12). The script installs it for you.

**Config changes silently ignored**
- Jellyfin 12 stores plugin configuration files **by plugin name**, not by
  assembly name: `plugins/configurations/HolyArrsRequests.xml`. Writing
  `Jellyfin.Plugin.HolyArrsRequests.xml` does nothing and produces no error.

**"Can't find downloaded file" after requesting**
- That's a HolyArrs/qBittorrent path-mapping issue, not the plugin: make sure
  qBittorrent's completed folder is mounted inside the HolyArrs container and
  the path pair is set in HolyArrs → Settings → Downloaders → qBittorrent →
  More options → Paths.

**Synology note:** DSM's `sshd` has no sftp subsystem, so `scp` fails — pipe
files over `ssh` with `cat >` instead. And after changing Docker mounts, a
project **rebuild/recreate** is required; a plain Restart silently keeps old
mounts.

## Credits

- Plugin: [strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin](https://github.com/strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin) (MIT)
- Dependency: [IAmParadox27/jellyfin-plugin-file-transformation](https://github.com/IAmParadox27/jellyfin-plugin-file-transformation) (GPL-3.0)
- HolyArrs: [HolyArrs/HolyArrs](https://github.com/HolyArrs/HolyArrs) (AGPL-3.0)

This repo contains no plugin code — it only builds and installs the upstream source.
