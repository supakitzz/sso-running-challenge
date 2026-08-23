# ═══════════════════════════════════════════════════════════
#  SSO Running Challenge — Auto Deploy Watcher
#  Watches this folder; whenever files change (or Claude has
#  committed something), it commits + pushes to GitHub by itself.
#
#  Install once:  double-click  install-autodeploy.bat
#  Log file:      auto-deploy.log  (in this folder)
# ═══════════════════════════════════════════════════════════

$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot

$IntervalSeconds = 15   # how often to check
$QuietSeconds    = 5    # wait this long after last change before committing
$LogFile         = Join-Path $PSScriptRoot 'auto-deploy.log'
$MaxLogKB        = 256

function Write-Log {
    param([string]$Msg, [string]$Level = 'INFO')
    $line = "{0}  [{1}] {2}" -f (Get-Date -f 'yyyy-MM-dd HH:mm:ss'), $Level, $Msg
    Write-Host $line
    try {
        if ((Test-Path $LogFile) -and ((Get-Item $LogFile).Length / 1KB -gt $MaxLogKB)) {
            Get-Content $LogFile -Tail 200 | Set-Content $LogFile
        }
        Add-Content -Path $LogFile -Value $line -Encoding UTF8
    } catch { }
}

function Get-PendingWork {
    $status = git status --porcelain 2>$null
    $dirty  = ($null -ne $status) -and ($status.Count -gt 0)
    git fetch origin --quiet 2>$null
    $ahead = 0
    try { $ahead = [int](git rev-list --count origin/main..HEAD 2>$null) } catch { $ahead = 0 }
    return @{ Dirty = $dirty; Ahead = $ahead }
}

Write-Log "watcher started (interval ${IntervalSeconds}s) - $PSScriptRoot"

$lastChangeAt  = $null
$lastErrorMsg  = ''

while ($true) {
    try {
        $work = Get-PendingWork

        # 1) commit local file edits (after they settle)
        if ($work.Dirty) {
            if ($null -eq $lastChangeAt) {
                $lastChangeAt = Get-Date
                Write-Log "changes detected, waiting ${QuietSeconds}s for edits to settle"
            }
            elseif (((Get-Date) - $lastChangeAt).TotalSeconds -ge $QuietSeconds) {
                git add -A 2>$null
                git commit -q -m "Auto-deploy: $(Get-Date -f 'yyyy-MM-dd HH:mm')" 2>$null
                Write-Log "committed local changes"
                $lastChangeAt = $null
                $work = Get-PendingWork
            }
        }
        else { $lastChangeAt = $null }

        # 2) push whatever is ahead of remote
        if (-not $work.Dirty -and $work.Ahead -gt 0) {
            Write-Log "pushing $($work.Ahead) commit(s)..."
            git pull --rebase --quiet origin main 2>$null
            if ($LASTEXITCODE -ne 0) {
                Write-Log "sync conflict - resolve manually; will retry" 'WARN'
            }
            else {
                $pushOut = git push origin main 2>&1
                if ($LASTEXITCODE -eq 0) {
                    Write-Log "DEPLOYED -> https://supakitzz.github.io/sso-running-challenge/" 'OK'
                    $lastErrorMsg = ''
                } else {
                    $msg = ($pushOut | Out-String).Trim()
                    if ($msg -ne $lastErrorMsg) { Write-Log "push failed: $msg" 'ERROR'; $lastErrorMsg = $msg }
                }
            }
        }
    }
    catch {
        Write-Log $_.Exception.Message 'ERROR'
    }

    Start-Sleep -Seconds $IntervalSeconds
}
