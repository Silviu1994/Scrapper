$D = 'OLDPC-TEMP\new'
$W = 'C:\OLD_D\Alone\.claude\worktrees\agent-aceb2b9f0e1649f61'
$user = Join-Path $env:APPDATA 'Godot\app_userdata\Scrap Town - The First Block'
function Get-Own { foreach ($n in 'custom_plot.json','sol_save.json') { $f = Join-Path $user $n; if (Test-Path $f) { "$n $((Get-FileHash $f).Hash.Substring(0,12)) $((Get-Item $f).LastWriteTime.ToString('s'))" } else { "$n none" } } }
"before: $(Get-Own)"
foreach ($i in 2..3) {
    $mark = "dustquit$PID$i"
    $watch = Start-Job -ArgumentList $mark -ScriptBlock {
        param($mark)
        foreach ($t in 1..4000) {
            foreach ($c in Get-CimInstance Win32_Process -Filter "Name like 'Godot%'" | Where-Object { $_.CommandLine -like "*$mark*" }) {
                $p = Get-Process -Id $c.ProcessId -ErrorAction SilentlyContinue
                if ($p -and $p.MainWindowHandle -ne 0 -and $p.MainWindowTitle -like 'Colony*') { Start-Sleep 10; $p.Refresh(); "closed '$($p.MainWindowTitle)': $($p.CloseMainWindow())"; return }
            }
            Start-Sleep -Milliseconds 500
        }
    }
    $out = powershell -NoProfile -ExecutionPolicy Bypass -File "C:\OLD_D\Alone\.claude\scripts\one_run.ps1" -Project $W -GodotArgs "--path . -- --test-yard=clean $mark" -TimeoutSec 240
    "run $i : $(($out | Select-String '^EXIT|crashed with|BUSY') -join ' ') | $(if ($watch.State -eq 'Completed') { Receive-Job $watch } else { 'window never found' })"
    Remove-Job $watch -Force
}
"after: $(Get-Own)"
