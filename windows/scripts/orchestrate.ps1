# Orchestration Script for Windows UX Data Collection
# Runs screen recording + UI tests, then SCPs results to devbox

param(
    [string]$TestScript = "$PSScriptRoot\run_tests.py",
    [int]$Duration = 300,
    [string]$DevboxIP = "192.168.2.100",
    [string]$DevboxUser = "kevbot",
    [string]$RemoteBase = "/home/kevbot/windows-ux-collection-vm",
    [switch]$KeepLocal
)

$ErrorActionPreference = "Stop"
$StartTime = Get-Date
$SessionID = [System.Guid]::NewGuid().ToString("N").Substring(0,8)
$TelemetryFile = "telemetry_${SessionID}.json"
$RecordingFile = "recording_${SessionID}.mp4"
$LogPath = "C:\ux_data\orchestration_${SessionID}.log"

function Write-Log {
    param($Message)
    $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$timestamp - $Message" | Tee-Object -FilePath $LogPath -Append
}

function Start-Recording {
    param($Duration, $OutputFile)
    Write-Log "Starting ffmpeg recording for $Duration seconds..."
    $ffmpeg = "C:\ProgramData\chocolatey\bin\ffmpeg.exe"
    if (-not (Test-Path $ffmpeg)) { throw "ffmpeg not found at $ffmpeg" }
    
    $job = Start-Job -ScriptBlock {
        param($ffmpeg, $output, $duration)
        & $ffmpeg -f gdigrab -framerate 30 -i desktop -c:v libx264 -preset ultrafast -t $duration $output 2>&1
    } -ArgumentList $ffmpeg, "C:\ux_data\$OutputFile", $Duration
    Write-Log "Recording job started (ID: $($job.Id))"
    return $job
}

function Stop-Recording {
    param($Job)
    Write-Log "Stopping recording job..."
    Stop-Job $Job -ErrorAction SilentlyContinue
    Remove-Job $Job -ErrorAction SilentlyContinue
}

function Invoke-TestScript {
    param($ScriptPath, $OutputFile)
    Write-Log "Running test script: $ScriptPath"
    $TelemetryPath = "C:\ux_data\$OutputFile"
    $python = "C:\Python312\python.exe"
    if (-not (Test-Path $python)) { $python = "python" }
    & $python $ScriptPath -o $TelemetryPath
    if ($LASTEXITCODE -ne 0) { Write-Log "WARNING: Test script exited with code $LASTEXITCODE" }
    else { Write-Log "Test script completed successfully" }
}

function Send-ToDevbox {
    param($File, $RemoteDir)
    $retry = 3
    while ($retry -gt 0) {
        Write-Log "SCP attempt $($3 - $retry + 1): $File -> $DevboxUser@$DevboxIP:$RemoteDir"
        scp "C:\ux_data\$File" "${DevboxUser}@${DevboxIP}:${RemoteDir}/"
        if ($LASTEXITCODE -eq 0) {
            Write-Log "SCP successful: $File"
            return $true
        }
        $retry--
        Start-Sleep -Seconds 2
    }
    Write-Log "ERROR: Failed to SCP $File after 3 attempts"
    return $false
}

# ========== MAIN WORKFLOW ==========
Write-Log "=== Orchestration Started ==="
Write-Log "Session ID: $SessionID"
Write-Log "Test Script: $TestScript"
Write-Log "Duration: $Duration seconds"

# 1. Start recording
$recordingJob = Start-Recording -Duration $Duration -OutputFile $RecordingFile
Start-Sleep -Seconds 2  # Warmup

# 2. Run tests
Invoke-TestScript -ScriptPath $TestScript -OutputFile $TelemetryFile

# 3. Stop recording
Stop-Recording -Job $recordingJob

# 4. SCP to devbox
$telemetrySuccess = Send-ToDevbox -File $TelemetryFile -RemoteDir "$RemoteBase/telemetry"
$recordingSuccess = Send-ToDevbox -File $RecordingFile -RemoteDir "$RemoteBase/recordings"

# 5. Cleanup
if (-not $KeepLocal) {
    Write-Log "Cleaning up local files..."
    Remove-Item "C:\ux_data\$TelemetryFile" -ErrorAction SilentlyContinue
    Remove-Item "C:\ux_data\$RecordingFile" -ErrorAction SilentlyContinue
}

$EndTime = Get-Date
$DurationTotal = ($EndTime - $StartTime).TotalSeconds
Write-Log "=== Orchestration Complete ($([math]::Round($DurationTotal))s) ==="
if ($telemetrySuccess -and $recordingSuccess) {
    Write-Host "SUCCESS: Data sent to devbox at $DevboxIP" -ForegroundColor Green
} else {
    Write-Host "WARNING: Some files may not have transferred. Check log: $LogPath" -ForegroundColor Yellow
}
