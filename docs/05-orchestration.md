# 05 - Orchestration

## Overview

The orchestration script (`windows/scripts/orchestrate.ps1`) automates the entire data collection workflow: start recording, run UI tests, stop recording, SCP results to devbox, and cleanup.

## Workflow Diagram

```
Start
  ↓
Parse Parameters (TestScript, Duration, DevboxIP)
  ↓
Generate Timestamp + Session ID
  ↓
Start Screen Recording (ffmpeg background job)
  ↓
Wait 2 seconds (recording warmup)
  ↓
Run pywinauto Test Script (generates telemetry JSON)
  ↓
Stop Screen Recording (kill ffmpeg job)
  ↓
SCP telemetry.json → devbox:$TELEMETRY_DIR
  ↓
SCP recording.mp4 → devbox:$RECORDINGS_DIR
  ↓
Cleanup local files (optional: -KeepLocal)
  ↓
End
```

## PowerShell Script: orchestrate.ps1

### Parameters

```powershell
param(
    [string]$TestScript = "run_tests.py",
    [int]$Duration = 300,
    [string]$DevboxIP = "192.168.2.100",
    [string]$DevboxUser = "kevbot",
    [string]$RemoteBase = "/home/kevbot/windows-ux-collection-vm",
    [switch]$KeepLocal
)
```

### Key Functions

**Start-Recording**
```powershell
$ffmpegPath = "C:\ProgramData\chocolatey\bin\ffmpeg.exe"
$recordingFile = "recording_$(Get-Date -Format 'yyyyMMdd_HHmmss').mp4"
$job = Start-Job -ScriptBlock {
    param($ffmpeg, $output, $duration)
    & $ffmpeg -f gdigrab -framerate 30 -i desktop -c:v libx264 -preset ultrafast -t $duration $output
} -ArgumentList $ffmpegPath, $recordingFile, $Duration
```

**Stop-Recording**
```powershell
Stop-Job $job
Remove-Job $job
```

**Invoke-PyAutoTest**
```powershell
$telemetryFile = "telemetry_$(Get-Date -Format 'yyyyMMdd_HHmmss').json"
python $TestScript -o $telemetryFile
```

**Send-ToDevbox**
```powershell
scp $telemetryFile "$DevboxUser@$DevboxIP:$RemoteBase/telemetry/"
scp $recordingFile "$DevboxUser@$DevboxIP:$RemoteBase/recordings/"
```

## Scheduling Tests

### Windows Task Scheduler

To run tests automatically:

1. Open Task Scheduler → Create Basic Task
2. Name: "UX Data Collection"
3. Trigger: Daily at 2:00 AM (or your preferred time)
4. Action: Start a program
   - Program: `powershell.exe`
   - Arguments: `-ExecutionPolicy Bypass -File C:\path\to\orchestrate.ps1 -Duration 600`
5. Finish

### On VM Boot

```powershell
# Add to startup folder
$startup = "$env:APPDATA\Microsoft\Windows\Start Menu\Programs\Startup"
$shortcut = "$startup\UX_Collection.lnk"
$WshShell = New-Object -comObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut($shortcut)
$Shortcut.TargetPath = "powershell.exe"
$Shortcut.Arguments = "-ExecutionPolicy Bypass -File C:\path\to\orchestrate.ps1"
$Shortcut.Save()
```

## Remote Triggering from Devbox

You can trigger test runs remotely via SSH:

```bash
# On devbox
ssh kevbot@<VM_IP> "powershell -File C:\\scripts\\orchestrate.ps1 -Duration 300"
```

Makefile target (see `Makefile`):
```makefile
run-tests:
	ssh kevbot@$(VM_HOST) "powershell -File C:\\scripts\\orchestrate.ps1 -DevboxIP $(DEVBOX_IP)"
```

## Error Handling

The orchestration script includes:
- Recording orphan cleanup (kills old ffmpeg processes)
- Retry logic for SCP (3 attempts)
- Telemetry validation (checks JSON is valid before SCP)
- Logging to `C:\ux_data\orchestration.log`

## Monitoring

Check test runs on devbox:
```bash
ls -lh ~/windows-ux-collection-vm/telemetry/
ls -lh ~/windows-ux-collection-vm/recordings/
```

View latest telemetry:
```bash
cat ~/windows-ux-collection-vm/telemetry/telemetry_*.json | jq .
```

## Next Step

Proceed to [06-verification.md](06-verification.md) for the end-to-end verification checklist.
