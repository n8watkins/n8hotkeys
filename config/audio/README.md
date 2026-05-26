# N8 Hotkeys Audio

Version: 1.3.0
Last updated: 2026-05-25 13:09:41 -07:00

Put marker confirmation sounds in this folder.

## Filenames

- `normal_marker.wav` or `normal_marker.mp3` plays after `Ctrl+Alt+M`
- `big_marker.wav` or `big_marker.mp3` plays after `Ctrl+Alt+,`
- `marker.wav` or `marker.mp3` is the shared fallback for both marker types
- If none exist, N8 Hotkeys uses Windows Notify System Generic

## Rules

- Use `.wav` or `.mp3` files.
- Use the exact filenames above.
- Set marker volume in `C:\Users\natha\scripts\n8hotkeys\config\settings.json` with `markerSoundVolumePercent` from `0` to `100`.
- Current marker volume: `15`.
- Keep sounds short so they do not distract during gameplay.
- You can replace files while N8 Hotkeys is running; the next marker press uses the current file.
- If the selected file is missing, N8 Hotkeys uses Windows Notify System Generic.
- If Windows Notify System Generic cannot be resolved, N8 Hotkeys uses the plain Windows beep as a last resort.
