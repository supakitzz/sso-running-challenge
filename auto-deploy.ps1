# ═══════════════════════════════════════════════════════════
#  SSO Running Challenge — Auto Deploy Watcher
#  Watches this folder; whenever files change (or Claude has
#  committed something), it commits + pushes to GitHub by itself.
#
#  Run:  right-click auto-deploy.bat  →  Run
#  Stop: close the window (or Ctrl+C)
# ═══════════════════════════════════════════════════════════

$ErrorActionPreference = 'Continue'
Set-Location -Path $PSScriptRoot

$IntervalSeconds = 15   # how often to check
$QuietSeconds    = 5    # wait this long after last change before pushing

Write-Host "========================================" -ForegroundColor Cyan
Write-Host " SSO Auto-Deploy Watcher" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host " Folder : $PSScriptRoot"
Write-Host " Checks : every $IntervalSeconds seconds"
Write-Host " Stop   : close this window"
Write-Host ""

function Get-PendingWork {
    $dirty  = (git status --porcelain) -ne $null -and (git status --porcelain).Length -gt 0
    git fetch origin --quiet 2>$null
    $ahead  = 0
    try { $ahead = [int](git rev-list --count origin/main..HEAD 2>$null) } catch { $ahead = 0 }
    return @{ Dirty = $dirty; Ahead = $ahead }
}

$lastChangeAt = $null

while ($true) {
    try {
        $work = Get-PendingWork

        if ($work.Dirty) {
            if ($null -eq $lastChangeAt) {
                $lastChangeAt = Get-Date
                Write-Host "$(Get-Date -f 'HH:mm:ss')  changes detected, waiting for edits to settle..." -ForegroundColor Yellow
            }
            elseif (((Get-Date) - $lastChangeAt).TotalSeconds -ge $QuietSeconds) {
                Write-Host "$(Get-Date -f 'HH:mm:ss')  committing..." -ForegroundColor Green
                git add -A
                git commit -q -m "Auto-deploy: $(Get-Date -f 'yyyy-MM-dd HH:mm')"
                $lastChangeAt = $null
                $work = Get-PendingWork
            }
        }
        else { $lastChangeAt = $null }

        if (-not $work.Dirty -and $work.Ahead -gt 0) {
            Write-Host "$(Get-Date -f 'HH:mm:ss')  pushing $($work.Ahead) commit(s)..." -ForegroundColor Green
            git pull --rebase --quiet origin main
            if ($LASTEXITCODE -ne 0) {
                Write-Host "  ! sync conflict - resolve manually, watcher will retry" -ForegroundColor Red
            }
            else {
                git push --quiet origin main
                if ($LASTEXITCODE -eq 0) {
                    Write-Host "  OK deployed -> https://supakitzz.github.io/sso-running-challenge/" -ForegroundColor Cyan
                } else {
                    Write-Host "  ! push failed (check credentials/internet), will retry" -ForegroundColor Red
                }
            }
        }
    }
    catch {
        Write-Host "  ! $($_.Exception.Message)" -ForegroundColor Red
    }

    Start-Sleep -Seconds $IntervalSeconds
}
