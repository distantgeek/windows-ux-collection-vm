# Screen Recording Wrapper for ffmpeg/OBS
# Part of windows-ux-collection-vm project

param(
    [int]$Duration = 300,
    [string]$OutputFile = "recording_$(Get-Date -Format 'yyyyMMdd_HHmmss').mp4",
    [int]$Framerate = 30,
    [ValidateSet("ffmpeg", "obs")]
    [string]$Method = "ffmpeg"
)

$OutputPath = "C:\ux_data\$OutputFile"
$ffmpegPath = "C:\ProgramData\chocolatey\bin\ffmpeg.exe"
$obsPath = "C:\Program Files\obs-studio\bin\64bit\obs64.exe"

Write-Host "Starting screen recording..." -ForegroundColor Cyan
Write-Host "  Duration: $Duration seconds" -ForegroundColor Gray
Write-Host "  Output: $OutputPath" -ForegroundColor Gray
Write-Host "  Method: $Method" -ForegroundColor Gray

if ($Method -eq "ffmpeg") {
    if (-not (Test-Path $ffmpegPath)) {
        Write-Error "ffmpeg not found at $ffmpegPath. Run install_tools.ps1 first."
        exit 1
    }
    
    # Start ffmpeg as background job
    $job = Start-Job -ScriptBlock {
        param($ffmpeg, $output, $duration, $fps)
        & $ffmpeg -f gdigrab -framerate $fps -i desktop -c:v libx264 -preset ultrafast -t $duration $output 2>&1
    } -ArgumentList $ffmpegPath, $OutputPath, $Duration, $Framerate
    
    Write-Host "Recording started (Job ID: $($job.Id))" -ForegroundColor Green
    Write-Host "To stop early: Stop-Job $($job.Id)" -ForegroundColor Yellow
    
    # Return job object for orchestration script
    return $job
    
} elseif ($Method -eq "obs") {
    if (-not (Test-Path $obsPath)) {
        Write-Error "OBS Studio not found at $obsPath"
        exit 1
    }
    
    # Start OBS minimized with recording
    Start-Process -FilePath $obsPath -ArgumentList "--startrecording --minimize-to-tray"
    Write-Host "OBS started with recording. Stop with Ctrl+F12 or close OBS." -ForegroundColor Green
}

Write-Host ""
Write-Host "Recording will save to: $OutputPath" -ForegroundColor Cyan
