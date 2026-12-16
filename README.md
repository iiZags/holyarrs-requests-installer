# HolyArrs Requests — build & install for Jellyfin 12 (NAS-ready)

One-command builder/installer for the open-source
[HolyArrs Requests](https://github.com/strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin)
Jellyfin plugin: compiles it from source in a throwaway .NET SDK container and
drops the DLL straight into your Jellyfin plugins folder.

Lets Jellyfin users request movies and shows (with season, quality, folder and
profile choices) from Jellyfin's own web UI, sent straight into
[HolyArrs](https://holyarrs.com) — no Overseerr/Seerr needed.

## Why this script exists

HolyArrs' official Jellyfin plugin (v1.0.2) targets the Jellyfin 10.11 ABI and
**does not register in Jellyfin 12**. The community plugin above targets
Jellyfin 12 properly (`net10.0`, `Jellyfin.Controller/Model 12.4.0`,
`targetAbi 12.0.0.0`) — but until now you had to know how to build a .NET
plugin by hand. This script does the whole dance:

1. Clones the plugin source
2. Builds it inside `mcr.microsoft.com/dotnet/sdk:10.0` (no .NET needed on the host)
3. Copies `Jellyfin.Plugin.HolyArrsRequests.dll` into your Jellyfin plugins dir
4. Installs the required **File Transformation** dependency (Jellyfin 12 build) if missing

Tested on: Synology DSM with Container Manager (Jellyfin 12.4.0), Dec 2026.

## Install

```sh
sudo ./install-holyarrs-requests.sh [JELLYFIN_CONFIG_DIR]
```

`JELLYFIN_CONFIG_DIR` defaults to `/volume1/docker/jellyfin/config` (the common
Synology layout — adjust to wherever your Jellyfin `plugins/` folder lives).
Requirements: `docker`, `curl`, `unzip`, `git`, internet access.

## After installing

1. **Restart Jellyfin** (`docker restart jellyfin`, or rebuild the project in
   Synology Container Manager).
2. **Dashboard → Plugins → HolyArrs Requests → Settings**: enter your HolyArrs
   URL (e.g. `http://<nas-ip>:6262`) and a HolyArrs API key
   (HolyArrs → Settings → API keys).
3. Verify it registered: `GET http://<jellyfin>:8096/Plugins` should list
   *HolyArrs Requests*, and
   `GET /HolyArrsRequests/Search?query=anything` should return TMDB-backed results.

## Gotchas we hit (so you don't have to)

- **File Transformation is a hard dependency** for the web-UI injection — the
  script auto-installs the Jellyfin-12 build (3.0.3.0) when missing.
- **Jellyfin 12 names plugin config files by plugin *name***:
  `plugins/configurations/HolyArrsRequests.xml` — not
  `Jellyfin.Plugin.HolyArrsRequests.xml`. If you hand-write config XML into the
  assembly-named file it is silently ignored.
- If the plugin folder already contains HolyArrs' official `Jellyfin.Plugin.HolyArrs.dll`
  (10.11 ABI), disable it — the new assembly has a different name, so both can
  sit side by side but only one will ever register.
- Synology's `sshd` has **no sftp subsystem**, so `scp` fails; pipe files over
  `ssh` with `cat >` instead.
- After changing mounts, Docker projects need a **rebuild/recreate** in
  Container Manager — a Restart silently keeps old mounts.

## Credits

- Plugin: [strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin](https://github.com/strikerromanov/Holyarrs-Requests-Jelllyfin-Plugin) (MIT)
- Dependency: [IAmParadox27/jellyfin-plugin-file-transformation](https://github.com/IAmParadox27/jellyfin-plugin-file-transformation) (GPL-3.0)
- HolyArrs: [HolyArrs/HolyArrs](https://github.com/HolyArrs/HolyArrs) (AGPL-3.0)

This repo contains no plugin code — it only builds and installs upstream releases.
