# Volume Mixer

Standalone volume mixer for [dux-shell](https://github.com/duxlabs-dev/dux-shell). Control master volume, switch audio sinks, and adjust per-app playback levels from your bar.

![screenshot](assets/screenshot.png)

- Streams are grouped per application, with the app's real name and icon resolved from its desktop entry.
- Groups with more than one stream expand to per-stream volume and mute controls.
- Rows show what's playing when the app exposes an MPRIS session.
- Hover an app icon to reset that app back to 100%.
- Hover the master percentage to reset the output back to 100%.
- Sliders snap to round values (quarters by default, every 10 or off) and respond to the scroll wheel.
- Games launched through Steam, Proton or Wine are named and iconed from the game itself.

## Per-app output

Open **Output device** under an app and choose a device to move its current playback streams together. The active device is highlighted when all streams share it. Reopen the list to refresh after external routing changes. Devices hidden in DMS are omitted. The system default stays unchanged. New streams follow the audio server’s routing policy.

Requires PipeWire with PulseAudio compatibility, `pactl` with JSON support (libpulse on Arch), and plugin process permission. Run `node tests/routing.cjs` to check stream matching.

## Process reading

To identify games and wrapped apps, the mixer reads `/proc/<pid>/stat`, `cmdline` and `environ` for processes playing audio and their parent processes. Only Steam app ids are kept from the environment, nothing is logged, and nothing leaves your machine. Turn off **Identify Apps From Processes** in the plugin settings to skip it.

## Install

This fork adds per-app output routing to [cwelsys/dms-volume-mixer](https://github.com/cwelsys/dms-volume-mixer). Use DMS 2.2 or later with PipeWire, a session manager such as WirePlumber, and PipeWire's PulseAudio server. On Arch Linux with that audio stack already running, install the client tools and verify that the server responds:

```sh
sudo pacman -S --needed git libpulse
pactl -f json list sinks
```

### Fresh install or switch from the registry version

Run the following in Bash as your desktop user. It clones this fork first, then backs up any existing copy outside the plugins directory. Keep the folder name `volumeMixer` so DMS can reuse your widget settings.

```bash
(
  set -eu
  config="${XDG_CONFIG_HOME:-$HOME/.config}/dms"
  dest="$config/plugins/volumeMixer"
  mkdir -p "$config/plugins" "$config/backups"
  backup=$(mktemp -d "$config/backups/volumeMixer.XXXXXXXX")
  echo "Backup directory: $backup"
  git clone --branch main https://github.com/EnderCHX/dms-volume-mixer.git "$backup/new"
  if [ -e "$dest" ]; then mv "$dest" "$backup/volumeMixer"; fi
  mv "$backup/new" "$dest"
  dms ipc call plugin-scan rescan volumeMixer
  dms restart
  sleep 3
  dms ipc call plugins enable volumeMixer
  dms plugins lock
)
```

In DMS settings, approve the **process** permission if prompted and add **Volume Mixer** to your bar if it is missing. Start playback, open the mixer and select **Output device** beneath the app. If the widget does not appear, restart DMS and check `dms ipc call plugins status volumeMixer`.

### Update

Use Git to follow this fork. A registry reinstall may replace it with the upstream version. The lock command records the revisions of all managed plugins.

```sh
git -C "${XDG_CONFIG_HOME:-$HOME/.config}/dms/plugins/volumeMixer" pull --ff-only origin main &&
  dms restart &&
  dms plugins lock
```

### Restore the previous copy

If you switched from an existing installation, replace the example backup path below with the directory printed during installation.

```bash
(
  set -eu
  config="${XDG_CONFIG_HOME:-$HOME/.config}/dms"
  backup="$config/backups/volumeMixer.XXXXXXXX"
  test -d "$backup/volumeMixer"
  test ! -e "$backup/fork"
  mv "$config/plugins/volumeMixer" "$backup/fork"
  mv "$backup/volumeMixer" "$config/plugins/volumeMixer"
  dms restart
  dms plugins lock
)
```

## Contributing

PRs are open.
