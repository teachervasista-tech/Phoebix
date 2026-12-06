# Turns the frames from tour.dart into an H.264 MP4 with the encoder built into Windows (Windows.Media.Editing),
# so nothing has to be installed.
#
#   powershell -ExecutionPolicy Bypass -File tool\video\encode.ps1 -Frames C:\some\folder -Out C:\some\tour.mp4
param(
    [Parameter(Mandatory = $true)][string]$Frames,
    [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Runtime.WindowsRuntime
[Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
[Windows.Storage.StorageFolder, Windows.Storage, ContentType = WindowsRuntime] | Out-Null
[Windows.Media.Editing.MediaComposition, Windows.Media.Editing, ContentType = WindowsRuntime] | Out-Null
[Windows.Media.Editing.MediaClip, Windows.Media.Editing, ContentType = WindowsRuntime] | Out-Null
[Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime] | Out-Null
[Windows.Media.Transcoding.TranscodeFailureReason, Windows.Media.Transcoding, ContentType = WindowsRuntime] | Out-Null

$extensions = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' }
$asTaskOperation = $extensions | Where-Object {
    $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' }
$asTaskProgress = $extensions | Where-Object {
    $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperationWithProgress`2' }

function Wait-Operation($operation, [Type]$resultType) {
    $task = $asTaskOperation.MakeGenericMethod($resultType).Invoke($null, @($operation))
    $task.Wait(-1) | Out-Null
    $task.Result
}

# frames.txt: the frame rate, then one line per picture: its file name and a '+' for every frame it is held.
$lines = Get-Content -LiteralPath (Join-Path $Frames 'frames.txt')
$fps = [int]$lines[0]
$composition = New-Object Windows.Media.Editing.MediaComposition
# The clip list is a WinRT vector: PowerShell reaches its Add only through the .NET interface.
$addClip = [System.Collections.Generic.ICollection[Windows.Media.Editing.MediaClip]].GetMethod('Add')
$count = 0
foreach ($line in $lines | Select-Object -Skip 1) {
    if (-not $line.Trim()) { continue }
    $name, $holds = $line.Split(' ', 2)
    $ticks = [long]($holds.Trim().Length * 10000000 / $fps)
    $file = Wait-Operation ([Windows.Storage.StorageFile]::GetFileFromPathAsync((Join-Path $Frames $name))) ([Windows.Storage.StorageFile])
    $clip = Wait-Operation ([Windows.Media.Editing.MediaClip]::CreateFromImageFileAsync($file, [TimeSpan]::FromTicks($ticks))) ([Windows.Media.Editing.MediaClip])
    $addClip.Invoke($composition.Clips, @($clip)) | Out-Null
    $count++
    if ($count % 500 -eq 0) { Write-Host "$count pictures read" }
}
Write-Host "$count pictures, $([math]::Round($composition.Duration.TotalSeconds, 1)) s; encoding..."

$outPath = [System.IO.Path]::GetFullPath($Out)
$folder = Wait-Operation ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync([System.IO.Path]::GetDirectoryName($outPath))) ([Windows.Storage.StorageFolder])
$target = Wait-Operation ($folder.CreateFileAsync([System.IO.Path]::GetFileName($outPath), [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])

$profile = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::HD1080p)
$profile.Video.Width = 1920
$profile.Video.Height = 1080
$profile.Video.FrameRate.Numerator = $fps
$profile.Video.FrameRate.Denominator = 1
$profile.Video.Bitrate = 12000000
$profile.Audio = $null

$render = $composition.RenderToFileAsync($target, [Windows.Media.Editing.MediaTrimmingPreference]::Precise, $profile)
$task = $asTaskProgress.MakeGenericMethod([Windows.Media.Transcoding.TranscodeFailureReason], [double]).Invoke($null, @($render))
$task.Wait(-1) | Out-Null
if ($task.Result -ne [Windows.Media.Transcoding.TranscodeFailureReason]::None) { throw "Encoding failed: $($task.Result)" }
Write-Host "Saved $outPath"
