# 04 - Data Collection

## Overview

This document covers the data collection tools and scripts for UX testing: pywinauto for UI automation, ffmpeg/OBS for screen recording, and telemetry JSON output.

## Telemetry Schema

All telemetry is saved as JSON with this structure:

```json
{
  "session_id": "uuid-here",
  "timestamp_start": "2026-04-30T10:00:00Z",
  "timestamp_end": "2026-04-30T10:15:30Z",
  "app_name": "TargetApplication",
  "events": [
    {
      "timestamp": "2026-04-30T10:00:05Z",
      "event_type": "click",
      "element": "button_start",
      "coordinates": [120, 350],
      "window_title": "Main Window"
    },
    {
      "timestamp": "2026-04-30T10:00:10Z",
      "event_type": "keystroke",
      "element": "text_input_name",
      "value_length": 12,
      "window_title": "Main Window"
    }
  ],
  "screenshots": [],
  "recording_file": "recording_20260430_100000.mp4"
}
```

## pywinauto UI Testing

Python script located at `windows/scripts/run_tests.py`.

### Basic Usage

```python
import pywinauto
from pywinauto import Application, Desktop

# Start application
app = Application(backend="uia").start("C:\\Path\\To\\App.exe")

# Get main window
main_window = app.window(title_re=".*App Title.*")

# Click button
main_window.child_window(title="Start", control_type="Button").click()

# Type text
main_window.child_window(auto_id="textBox1").type_keys("Sample text")

# Capture telemetry
print(f"Window position: {main_window.rectangle()}")
```

### Generic Template

The `run_tests.py` script provides a generic template that can be customized for any application. Key functions:

- `launch_app(path)` - Starts the target application
- `record_click(element, coords)` - Logs click events to telemetry
- `record_keypress(element, length)` - Logs keyboard input
- `save_telemetry(path)` - Saves telemetry JSON
- `take_screenshot(path)` - Optional screenshot capture

## Screen Recording

### Option 1: ffmpeg (Lightweight)

```powershell
# Start recording (PowerShell)
ffmpeg -f gdigrab -framerate 30 -i desktop -c:v libx264 -preset ultrafast -t 300 output.mp4
```

Parameters:
- `-t 300` - Record for 300 seconds (5 minutes)
- `-framerate 30` - 30 FPS
- `-preset ultrafast` - Low CPU usage (important for Tiny11)

### Option 2: OBS Studio (Advanced)

OBS can be controlled via command line after setup:

```powershell
# Start OBS with recording (after configuring profile/scene)
& "C:\Program Files\obs-studio\bin\64bit\obs64.exe" --startrecording --minimize-to-tray
```

Stop recording:
```powershell
# Send Ctrl+F12 (default stop recording hotkey)
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.SendKeys]::SendWait("^{F12}")
```

## Orchestration Script

The `windows/scripts/orchestrate.ps1` PowerShell script ties everything together:

1. Starts screen recording (ffmpeg or OBS)
2. Runs pywinauto test script
3. Stops recording
4. SCPs telemetry JSON and recording to devbox
5. Cleans up local files

### Running Tests

```powershell
cd C:\path\to\windows\scripts
.\orchestrate.ps1 -TestScript "run_tests.py" -Duration 300 -DevboxIP "<DEVBOX_IP>"
```

## Customizing for Your App

To test Aurora Builder specifically:

1. Copy `windows/scripts/run_tests.py` to `private/aurora_tests.py`
2. Set the configuration:
   ```python
   APP_PATH = r"C:\Program Files\Aurora Builder\AuroraBuilder.exe"
   APP_NAME = "Aurora Builder"
   ```
3. Customize `aurora_test_sequence()` with actual UI automation steps
4. Run: `python private/aurora_tests.py`
5. Or update `orchestrate.ps1` to call your custom script

See `docs/07-private-addon.md` for private addon details.

## Data Storage

- **Local on VM**: `C:\ux_data\` (temporary, cleaned up after SCP)
- **On devbox**: `~/windows-ux-collection-vm/telemetry/` and `recordings/`

## Privacy Considerations

- Telemetry only records UI element names, not actual text values (except length)
- Screenshots/recordings may contain sensitive data - secure the devbox appropriately
- Consider blurring sensitive fields in post-processing if sharing externally

## Next Step

Proceed to [05-orchestration.md](05-orchestration.md) for the full automation workflow.
