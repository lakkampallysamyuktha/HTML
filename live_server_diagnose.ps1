$outFile = "$PSScriptRoot\diagnose_output.txt"
if (Test-Path $outFile) { Remove-Item $outFile }
function WriteLn($s){ Add-Content -Path $outFile -Value $s }
WriteLn "Live Server Diagnostic - $(Get-Date -Format o)"
WriteLn "--- Netstat (listening on port 5500) ---"
$net = netstat -aon | findstr 5500
if ($net) { $net | ForEach-Object { WriteLn $_ } } else { WriteLn "(no listeners found on port 5500)" }
WriteLn ""
WriteLn "--- Process info for listening PIDs (if any) ---"
$lines = netstat -aon | findstr 5500
$pidSet = @()
foreach ($l in $lines) {
    $parts = $l -split '\s+' | Where-Object { $_ -ne '' }
    $pid = $parts[-1]
    if ($pid -and ($pid -match '^\d+$') -and -not ($pidSet -contains $pid)) { $pidSet += $pid }
}
if ($pidSet.Count -eq 0) {
    WriteLn "(no PID found)"
} else {
    foreach ($pid in $pidSet) {
        WriteLn "PID: $pid"
        try { $tl = tasklist /FI "PID eq $pid" 2>&1; $tl | ForEach-Object { WriteLn "  $_" } } catch { WriteLn "  (failed to get tasklist for PID $pid)" }
    }
}
WriteLn ""
WriteLn "--- Invoke-WebRequest to http://127.0.0.1:5500 ---"
try {
    $resp = Invoke-WebRequest -Uri http://127.0.0.1:5500 -UseBasicParsing -TimeoutSec 5 -ErrorAction Stop
    WriteLn "StatusCode: $($resp.StatusCode)"
    $content = $resp.Content
    $snippet = if ($content.Length -gt 1000) { $content.Substring(0,1000) + "... [truncated]" } else { $content }
    WriteLn "Content length: $($content.Length)"
    WriteLn "--- Content snippet ---"
    WriteLn $snippet
} catch {
    WriteLn "Request failed: $($_.Exception.Message)"
}
WriteLn ""
WriteLn "--- Environment ---"
WriteLn "User: $env:USERNAME"
WriteLn "OS: $([Environment]::OSVersion.VersionString)"
WriteLn "PowerShell version: $($PSVersionTable.PSVersion.ToString())"
WriteLn ""
WriteLn "Diagnostic complete. Please paste the contents of this file here: $outFile"

# open the output file in notepad
Start-Process notepad.exe $outFile
