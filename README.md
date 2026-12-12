# Tcha 📸

A tiny **Random Screenshot Test** for Windows games. Tcha captures your gameplay at random intervals, without asking you to pose or find a pretty camera angle.

## Features

- Captures **10 screenshots** by default at randomized intervals of **10 to 40 seconds**.
- Only counts time while the matching game window is **focused**.
- Captures the game's **client area** (no desktop, title bar or taskbar).
- Saves original-resolution **PNG** files.
- Creates and opens a local HTML gallery once finished.
- Uses Windows PowerShell and built-in .NET components. No Python or additional packages.
- Files stay on your computer. Nothing is uploaded.

## Run

Open **Windows PowerShell** inside this repository and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tcha.ps1 -WindowTitle "Hydnum"
```

Replace `Hydnum` with part of the game's **actual Windows title**. For Godot debug games, this may be the project title rather than its character's name.

### Custom settings

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Tcha.ps1 -WindowTitle "Godot" -Count 10 -MinSeconds 15 -MaxSeconds 60
```

Output: `screenshots/session-YYYYMMDD-HHMMSS/` with `tcha-01.png`, etc., and `gallery.html`.

## Notes

- Works best in **windowed** or **borderless fullscreen** mode. Exclusive fullscreen, HDR, and protected surfaces may not work with screen copying.
- The game must be **foreground** and **visible** for a capture; the script does not capture a background game.
- If a different app overlaps the game, bring the game back to the front.
- The randomized countdown pauses while the target game window is not focused.
- Tcha does not score or selectively discard screenshots. Reviewing all captures is the point.
- To quit early, return to the PowerShell window and press **Ctrl+C**.

## The test

If a program randomly records ten frames from an ordinary play session, would each be worthy of a wallpaper? Use the misses to improve composition, lighting, scene transitions, and quiet spaces.
