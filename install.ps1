# Usage: .\install.ps1 [claude-code|codex|cursor|opencode|pi|antigravity|all]... [--uninstall|-Uninstall]
# Run with no harness arguments in an interactive console for a picker.
# Links AGENTS.md, skills, and verified harness adapter files into each harness's config
# directory. Never overwrites foreign files (prints SKIP and exits 1).
# Compatible with Windows PowerShell 5.1 and PowerShell 7+.

param(
    [switch]$Uninstall,
    [switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$CliArgs
)

& {
    param(
        [switch]$Uninstall,
        [switch]$Help,
        [string[]]$CliArgs,
        [string]$ScriptRoot
    )

    $ErrorActionPreference = 'Stop'

    $isLocalCheckout = (-not [string]::IsNullOrEmpty($ScriptRoot)) -and
        (Test-Path -LiteralPath (Join-Path $ScriptRoot 'AGENTS.md') -PathType Leaf) -and
        (Test-Path -LiteralPath (Join-Path $ScriptRoot 'skills') -PathType Container)

    $state = @{
        IsLocalCheckout    = $isLocalCheckout
        Repo               = if ($isLocalCheckout) { (Resolve-Path -LiteralPath $ScriptRoot).Path } else { '' }
        AllHarnesses       = @('claude-code', 'codex', 'cursor', 'opencode', 'pi', 'antigravity')
        ExitCode           = 0
        Uninstall          = [bool]$Uninstall
        Targets            = New-Object System.Collections.Generic.List[string]
        MergeCount         = 0
        SkipCount          = 0
        UsedCopyFallback   = $false
        Utf8NoBom          = New-Object System.Text.UTF8Encoding($false)
        ManagedCopies      = New-Object System.Collections.Hashtable ([System.StringComparer]::OrdinalIgnoreCase)
        ManagedCopiesDirty = $false
    }

    function Finish-Installer {
        param([int]$Code)
        if ($ScriptRoot) {
            exit $Code
        }
        if ($Code -ne 0) {
            $global:LASTEXITCODE = $Code
        }
    }

    function Join-Paths {
        param([string[]]$Parts)
        $result = $Parts[0]
        for ($i = 1; $i -lt $Parts.Length; $i++) {
            $result = [System.IO.Path]::Combine($result, $Parts[$i])
        }
        return $result
    }

    function Format-ShortPath {
        param([string]$Path)
        if ($HOME -and $Path.StartsWith($HOME, [System.StringComparison]::OrdinalIgnoreCase)) {
            $rest = $Path.Substring($HOME.Length).TrimStart('\', '/')
            if ($rest) { return "~\" + $rest }
            return "~"
        }
        return $Path
    }

    function Show-Usage {
        [Console]::Error.WriteLine("Usage: .\install.ps1 [claude-code|codex|cursor|opencode|pi|antigravity|all]... [--uninstall]")
    }

    function Invoke-Bootstrap {
        $installDir = if ($env:VOKSTACK_DIR) { $env:VOKSTACK_DIR } else { Join-Paths @($HOME, '.vokstack') }
        $repoUrl = if ($env:VOKSTACK_REPO) { $env:VOKSTACK_REPO } else { 'https://github.com/voklab/vokstack.git' }

        if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
            [Console]::Error.WriteLine("Error: git is required to install vokstack.")
            $state.ExitCode = 1
            return
        }

        $gitMeta = Join-Paths @($installDir, '.git')
        $prevEap = $ErrorActionPreference
        try {
            # Git writes normal progress to stderr, which throws in Windows PowerShell 5.1 under Stop.
            $ErrorActionPreference = 'Continue'
            if (Test-Path -LiteralPath $gitMeta) {
                Write-Host ("Updating " + (Format-ShortPath $installDir) + "...") -ForegroundColor White
                & git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 -C $installDir pull --ff-only
                if ($LASTEXITCODE -ne 0) { $state.ExitCode = $LASTEXITCODE; return }
            } elseif (Test-Path -LiteralPath $installDir) {
                [Console]::Error.WriteLine("Error: " + (Format-ShortPath $installDir) + " exists and is not a git repository.")
                $state.ExitCode = 1
                return
            } else {
                Write-Host ("Cloning vokstack into " + (Format-ShortPath $installDir) + "...") -ForegroundColor White
                & git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=30 clone $repoUrl $installDir
                if ($LASTEXITCODE -ne 0) { $state.ExitCode = $LASTEXITCODE; return }
            }
        } finally {
            $ErrorActionPreference = $prevEap
        }

        $shell = if ($PSVersionTable.PSEdition -eq 'Core') { 'pwsh' } else { 'powershell' }
        $localScript = Join-Paths @($installDir, 'install.ps1')
        $forwardArgs = @()
        if ($state.Uninstall) { $forwardArgs += '-Uninstall' }
        if ($state.Targets.Count -gt 0) { $forwardArgs += $state.Targets.ToArray() }
        & $shell -ExecutionPolicy Bypass -File $localScript @forwardArgs
        $state.ExitCode = $LASTEXITCODE
    }

    function Add-Target {
        param([string[]]$Items)
        foreach ($item in $Items) {
            if (-not $state.Targets.Contains($item)) {
                $state.Targets.Add($item)
            }
        }
    }

    function Resolve-Token {
        param([string]$Token)
        switch ($Token.ToLowerInvariant()) {
            '1'           { Add-Target @('claude-code'); return $true }
            'claude-code' { Add-Target @('claude-code'); return $true }
            '2'           { Add-Target @('codex'); return $true }
            'codex'       { Add-Target @('codex'); return $true }
            '3'           { Add-Target @('cursor'); return $true }
            'cursor'      { Add-Target @('cursor'); return $true }
            '4'           { Add-Target @('opencode'); return $true }
            'opencode'    { Add-Target @('opencode'); return $true }
            '5'           { Add-Target @('pi'); return $true }
            'pi'          { Add-Target @('pi'); return $true }
            '6'           { Add-Target @('antigravity'); return $true }
            'antigravity' { Add-Target @('antigravity'); return $true }
            'agy'         { Add-Target @('antigravity'); return $true }
            'a'           { Add-Target $state.AllHarnesses; return $true }
            'all'         { Add-Target $state.AllHarnesses; return $true }
            default       { return $false }
        }
    }

    function Get-HarnessDir {
        param([string]$EnvName, [string[]]$DefaultParts)
        $val = [Environment]::GetEnvironmentVariable($EnvName)
        if ($val) { return $val }
        return (Join-Paths (@($HOME) + $DefaultParts))
    }

    function Get-FileSha256 {
        param([string]$Path)
        return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
    }

    function Test-FilesEqual {
        param([string]$PathA, [string]$PathB)
        if (-not (Test-Path -LiteralPath $PathA -PathType Leaf)) { return $false }
        if (-not (Test-Path -LiteralPath $PathB -PathType Leaf)) { return $false }
        return ((Get-FileSha256 $PathA) -eq (Get-FileSha256 $PathB))
    }

    function Get-ManagedCopiesPath {
        return (Join-Paths @($state.Repo, '.managed-copies'))
    }

    function Read-ManagedCopies {
        $manifest = Get-ManagedCopiesPath
        if (-not (Test-Path -LiteralPath $manifest -PathType Leaf)) { return }
        foreach ($line in [System.IO.File]::ReadAllLines($manifest)) {
            $sep = $line.IndexOf('|')
            if ($sep -le 0) { continue }
            $hash = $line.Substring(0, $sep)
            $dest = $line.Substring($sep + 1)
            if ($hash -and $dest) {
                $state.ManagedCopies[$dest] = $hash
            }
        }
    }

    function Save-ManagedCopies {
        if (-not $state.ManagedCopiesDirty) { return }
        $manifest = Get-ManagedCopiesPath
        if ($state.ManagedCopies.Count -eq 0) {
            if (Test-Path -LiteralPath $manifest -PathType Leaf) {
                Remove-Item -LiteralPath $manifest -Force
            }
        } else {
            $lines = @($state.ManagedCopies.Keys | Sort-Object | ForEach-Object {
                $state.ManagedCopies[$_] + '|' + $_
            })
            [System.IO.File]::WriteAllText($manifest, ($lines -join "`n") + "`n", $state.Utf8NoBom)
        }
        $state.ManagedCopiesDirty = $false
    }

    function Test-ManagedCopy {
        param([string]$Path)
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        if (-not $item -or $item.PSIsContainer -or $item.LinkType) { return $false }
        $fullPath = [System.IO.Path]::GetFullPath($Path)
        if (-not $state.ManagedCopies.ContainsKey($fullPath)) { return $false }
        return ((Get-FileSha256 $Path) -eq $state.ManagedCopies[$fullPath])
    }

    function Set-ManagedCopy {
        param([string]$Path, [string]$Hash)
        $fullPath = [System.IO.Path]::GetFullPath($Path)
        $state.ManagedCopies[$fullPath] = $Hash
        $state.ManagedCopiesDirty = $true
    }

    function Remove-ManagedCopyEntry {
        param([string]$Path)
        $fullPath = [System.IO.Path]::GetFullPath($Path)
        if ($state.ManagedCopies.ContainsKey($fullPath)) {
            $state.ManagedCopies.Remove($fullPath)
            $state.ManagedCopiesDirty = $true
        }
    }

    function Test-Ours {
        param([string]$Path)
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        if (-not $item) { return $false }
        if ($item.LinkType -ne 'SymbolicLink' -and $item.LinkType -ne 'Junction') {
            return $false
        }
        $rawTarget = @($item.Target)[0]
        if (-not $rawTarget) { return $false }
        $target = $rawTarget
        if (-not [System.IO.Path]::IsPathRooted($target)) {
            $parent = Split-Path -Parent $Path
            $target = [System.IO.Path]::GetFullPath((Join-Paths @($parent, $target)))
        }
        $repoPrefix = $state.Repo.TrimEnd('\', '/') + '\'
        return $target.StartsWith($repoPrefix, [System.StringComparison]::OrdinalIgnoreCase)
    }

    function Test-OursCopy {
        param([string]$Path)
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        if (-not $item -or -not $item.PSIsContainer -or $item.LinkType) { return $false }
        return (Test-Path -LiteralPath (Join-Paths @($Path, '.vokstack')) -PathType Leaf)
    }

    function Remove-ReparseOrFile {
        param([string]$Path)
        $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        if (-not $item) { return }
        if ($item.PSIsContainer) {
            [System.IO.Directory]::Delete($Path, $false)
        } else {
            [System.IO.File]::Delete($Path)
        }
    }

    function Get-PythonCommand {
        if (Get-Command py -ErrorAction SilentlyContinue) {
            return 'py -3'
        }
        $py = Get-Command python -ErrorAction SilentlyContinue
        if ($py -and $py.Source -notlike '*\WindowsApps\*') {
            return 'python'
        }
        $py3 = Get-Command python3 -ErrorAction SilentlyContinue
        if ($py3 -and $py3.Source -notlike '*\WindowsApps\*') {
            return 'python3'
        }
        return 'python'
    }

    function Get-ClaudeSettingsContent {
        param([string]$SrcPath, [string]$DestDir)
        $raw = [System.IO.File]::ReadAllText($SrcPath)
        $pyCmd = Get-PythonCommand
        $quote = '\"'
        $receipt = (Join-Paths @($DestDir, 'hooks', 'receipt-check.py')).Replace('\', '\\')
        $pin = (Join-Paths @($DestDir, 'hooks', 'pin-context.py')).Replace('\', '\\')
        $raw = $raw.Replace(
            'python3 \"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/hooks/receipt-check.py\"',
            ($pyCmd + ' ' + $quote + $receipt + $quote)
        )
        $raw = $raw.Replace(
            'python3 \"${CLAUDE_CONFIG_DIR:-$HOME/.claude}/hooks/pin-context.py\"',
            ($pyCmd + ' ' + $quote + $pin + $quote)
        )
        return $raw
    }

    function Test-DirHasHarnessData {
        param([string]$Dir, [string]$CfgName = '', [string]$CfgSrc = '', [string]$ExpectedText = '')
        if (-not (Test-Path -LiteralPath $Dir -PathType Container)) { return $false }
        $entries = Get-ChildItem -LiteralPath $Dir -Force -ErrorAction SilentlyContinue
        foreach ($entry in $entries) {
            if ($entry.Name -in @('AGENTS.md', 'CLAUDE.md', 'skills', 'hooks', 'rules')) {
                continue
            }
            if ($CfgName -and $entry.Name -ieq $CfgName) {
                if ($ExpectedText) {
                    $cur = [System.IO.File]::ReadAllText($entry.FullName)
                    if ($cur -eq $ExpectedText) { continue }
                } elseif ($CfgSrc -and (Test-FilesEqual $CfgSrc $entry.FullName)) {
                    continue
                }
            }
            return $true
        }
        return $false
    }

    function Test-Linked {
        param([string]$Harness)
        switch ($Harness) {
            'claude-code' {
                $p = Join-Paths @((Get-HarnessDir 'CLAUDE_CONFIG_DIR' @('.claude')), 'CLAUDE.md')
                return (Test-Ours $p) -or (Test-ManagedCopy $p)
            }
            'codex' {
                $p = Join-Paths @((Get-HarnessDir 'CODEX_HOME' @('.codex')), 'AGENTS.md')
                return (Test-Ours $p) -or (Test-ManagedCopy $p)
            }
            'cursor' {
                $p = Join-Paths @((Get-HarnessDir 'CURSOR_CONFIG_DIR' @('.cursor')), 'skills', 'code-change')
                return (Test-Ours $p)
            }
            'opencode' {
                $p = Join-Paths @((Get-HarnessDir 'OPENCODE_CONFIG_DIR' @('.config', 'opencode')), 'AGENTS.md')
                return (Test-Ours $p) -or (Test-ManagedCopy $p)
            }
            'pi' {
                $p = Join-Paths @((Get-HarnessDir 'PI_CODING_AGENT_DIR' @('.pi', 'agent')), 'AGENTS.md')
                return (Test-Ours $p) -or (Test-ManagedCopy $p)
            }
            'antigravity' {
                $p = Join-Paths @((Get-HarnessDir 'ANTIGRAVITY_CONFIG_DIR' @('.gemini', 'config')), 'AGENTS.md')
                return (Test-Ours $p) -or (Test-ManagedCopy $p)
            }
        }
        return $false
    }

    function Test-HarnessDetected {
        param([string]$Harness)
        switch ($Harness) {
            'claude-code' {
                if (Get-Command claude -ErrorAction SilentlyContinue) { return $true }
                $d = Get-HarnessDir 'CLAUDE_CONFIG_DIR' @('.claude')
                $s = Join-Paths @($state.Repo, 'adapters', 'claude-code', 'settings.json')
                $exp = Get-ClaudeSettingsContent $s $d
                return (Test-DirHasHarnessData $d 'settings.json' $s $exp)
            }
            'codex' {
                if (Get-Command codex -ErrorAction SilentlyContinue) { return $true }
                return (Test-DirHasHarnessData (Get-HarnessDir 'CODEX_HOME' @('.codex')))
            }
            'cursor' {
                if (Get-Command cursor -ErrorAction SilentlyContinue) { return $true }
                $d = Get-HarnessDir 'CURSOR_CONFIG_DIR' @('.cursor')
                $s = Join-Paths @($state.Repo, 'adapters', 'cursor', 'cli-config.json')
                return (Test-DirHasHarnessData $d 'cli-config.json' $s)
            }
            'opencode' {
                if (Get-Command opencode -ErrorAction SilentlyContinue) { return $true }
                $d = Get-HarnessDir 'OPENCODE_CONFIG_DIR' @('.config', 'opencode')
                $s = Join-Paths @($state.Repo, 'adapters', 'opencode', 'opencode.json')
                return (Test-DirHasHarnessData $d 'opencode.json' $s)
            }
            'pi' {
                if (Get-Command pi -ErrorAction SilentlyContinue) { return $true }
                return (Test-DirHasHarnessData (Get-HarnessDir 'PI_CODING_AGENT_DIR' @('.pi', 'agent')))
            }
            'antigravity' {
                if (Get-Command agy -ErrorAction SilentlyContinue) { return $true }
                $cfgDir = Get-HarnessDir 'ANTIGRAVITY_CONFIG_DIR' @('.gemini', 'config')
                $cliDir = Get-HarnessDir 'ANTIGRAVITY_CLI_DIR' @('.gemini', 'antigravity-cli')
                $s = Join-Paths @($state.Repo, 'adapters', 'antigravity', 'settings.json')
                $t3Providers = Join-Paths @((Get-HarnessDir 'T3_DATA_DIR' @('.t3', 'userdata')), 'providers', 'antigravity')
                $hasT3 = (Test-Path -LiteralPath $t3Providers -PathType Container) -and (@(Get-ChildItem -LiteralPath $t3Providers -Directory -ErrorAction SilentlyContinue | Where-Object { Test-Path -LiteralPath (Join-Paths @($_.FullName, 'config')) -PathType Container }).Count -gt 0)
                return (Test-DirHasHarnessData $cfgDir) -or (Test-DirHasHarnessData $cliDir 'settings.json' $s) -or $hasT3
            }
        }
        return $false
    }

    function Show-Banner {
        Write-Host ""
        Write-Host "vokstack" -ForegroundColor Cyan -NoNewline
        Write-Host "  global rules, 6 skills, shared permission policy" -ForegroundColor DarkGray
        Write-Host ""
    }

    function Read-InteractiveTargets {
        $verb = 'install'
        if ($state.Uninstall) { $verb = 'uninstall' }

        Write-Host ("Select harnesses to " + $verb + ":") -ForegroundColor White
        for ($i = 0; $i -lt $state.AllHarnesses.Length; $i++) {
            $h = $state.AllHarnesses[$i]
            $det = Test-HarnessDetected $h
            $lnk = Test-Linked $h
            $numColor = 'DarkGray'
            if ($det -or $lnk) { $numColor = 'Cyan' }
            Write-Host ("  " + ($i + 1) + ") ") -ForegroundColor $numColor -NoNewline
            Write-Host ($h.PadRight(12)) -NoNewline
            if ($det) { Write-Host " [detected]" -ForegroundColor Green -NoNewline }
            if ($lnk) { Write-Host " [linked]" -ForegroundColor Cyan -NoNewline }
            Write-Host ""
        }
        Write-Host "  a) " -ForegroundColor Cyan -NoNewline
        Write-Host "all"
        Write-Host ""
        Write-Host "Enter numbers or names " -NoNewline
        Write-Host "(e.g. 1, 1,3, or all)" -ForegroundColor DarkGray -NoNewline
        Write-Host ": " -NoNewline

        $reply = Read-Host
        if (-not $reply) { return }
        $tokens = $reply.Replace(',', ' ').Split(' ', [System.StringSplitOptions]::RemoveEmptyEntries)
        foreach ($token in $tokens) {
            if (-not (Resolve-Token $token)) {
                [Console]::Error.WriteLine("Unknown selection: " + $token)
                exit 2
            }
        }
    }

    function Install-LinkItem {
        param([string]$Src, [string]$Dst, [bool]$Quiet = $false)
        $isDir = Test-Path -LiteralPath $Src -PathType Container
        $existing = Get-Item -LiteralPath $Dst -Force -ErrorAction SilentlyContinue

        if ($existing) {
            if ((Test-Ours $Dst) -or ((-not $isDir) -and (Test-ManagedCopy $Dst))) {
                Remove-ReparseOrFile $Dst
            } else {
                [Console]::Error.WriteLine("  SKIP " + (Format-ShortPath $Dst) + " (exists and is not managed by vokstack)")
                $state.SkipCount++
                $state.ExitCode = 1
                return $false
            }
        }

        $parent = Split-Path -Parent $Dst
        if (-not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }

        $note = ''
        try {
            New-Item -ItemType SymbolicLink -Path $Dst -Target $Src -Force | Out-Null
            Remove-ManagedCopyEntry $Dst
        } catch {
            if ($isDir) {
                try {
                    New-Item -ItemType Junction -Path $Dst -Target $Src -Force | Out-Null
                } catch {
                    [Console]::Error.WriteLine("  ERR  " + (Format-ShortPath $Dst) + " (" + $_.Exception.Message + ")")
                    $state.ExitCode = 1
                    return $false
                }
            } else {
                try {
                    Copy-Item -LiteralPath $Src -Destination $Dst -Force
                    Set-ManagedCopy $Dst (Get-FileSha256 $Dst)
                    $state.UsedCopyFallback = $true
                    $note = ' (copied)'
                } catch {
                    [Console]::Error.WriteLine("  ERR  " + (Format-ShortPath $Dst) + " (" + $_.Exception.Message + ")")
                    $state.ExitCode = 1
                    return $false
                }
            }
        }

        if (-not $Quiet) {
            Write-Host "  OK " -ForegroundColor Green -NoNewline
            Write-Host (Format-ShortPath $Dst) -NoNewline
            if ($note) { Write-Host $note -ForegroundColor DarkGray } else { Write-Host "" }
        }
        return $true
    }

    function Remove-LinkItem {
        param([string]$Src, [string]$Dst, [bool]$Quiet = $false)
        $existing = Get-Item -LiteralPath $Dst -Force -ErrorAction SilentlyContinue
        if (-not $existing) {
            Remove-ManagedCopyEntry $Dst
            return $false
        }

        $removable = (Test-Ours $Dst) -or (Test-ManagedCopy $Dst)
        if (-not $removable) { return $false }

        try {
            Remove-ReparseOrFile $Dst
            Remove-ManagedCopyEntry $Dst
        } catch {
            [Console]::Error.WriteLine("  ERR  " + (Format-ShortPath $Dst) + " (" + $_.Exception.Message + ")")
            $state.ExitCode = 1
            return $false
        }

        if (-not $Quiet) {
            Write-Host "  -  " -ForegroundColor DarkGray -NoNewline
            Write-Host ((Format-ShortPath $Dst) + " (removed)") -ForegroundColor DarkGray
        }
        return $true
    }

    function Invoke-LinkAction {
        param([string]$Src, [string]$Dst, [bool]$Quiet = $false)
        if ($state.Uninstall) {
            return (Remove-LinkItem $Src $Dst $Quiet)
        }
        return (Install-LinkItem $Src $Dst $Quiet)
    }

    function Invoke-LinkGroup {
        param([string]$Label, [string]$DstDir, [string[]]$SrcItems)
        $count = 0
        foreach ($src in $SrcItems) {
            if (-not (Test-Path -LiteralPath $src)) { continue }
            $name = Split-Path -Leaf $src
            if (Invoke-LinkAction $src (Join-Paths @($DstDir, $name)) $true) {
                $count++
            }
        }
        if ($count -gt 0) {
            if ($state.Uninstall) {
                Write-Host "  -  " -ForegroundColor DarkGray -NoNewline
                Write-Host ((Format-ShortPath $DstDir) + "\ (" + $count + " " + $Label + " removed)") -ForegroundColor DarkGray
            } else {
                Write-Host "  OK " -ForegroundColor Green -NoNewline
                Write-Host ((Format-ShortPath $DstDir) + "\ ") -NoNewline
                Write-Host ("(" + $count + " " + $Label + ")") -ForegroundColor DarkGray
            }
        }
    }

    function Install-CopyDir {
        param([string]$Src, [string]$Dst, [bool]$Quiet = $false)
        $existing = Get-Item -LiteralPath $Dst -Force -ErrorAction SilentlyContinue
        if ($existing) {
            if (Test-Ours $Dst) {
                Remove-ReparseOrFile $Dst
            } elseif (Test-OursCopy $Dst) {
                Remove-Item -LiteralPath $Dst -Recurse -Force
            } else {
                [Console]::Error.WriteLine("  SKIP " + (Format-ShortPath $Dst) + " (exists and is not managed by vokstack)")
                $state.SkipCount++
                $state.ExitCode = 1
                return $false
            }
        }

        $parent = Split-Path -Parent $Dst
        if (-not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        try {
            Copy-Item -LiteralPath $Src -Destination $Dst -Recurse -Force
            [System.IO.File]::WriteAllText((Join-Paths @($Dst, '.vokstack')), '', $state.Utf8NoBom)
        } catch {
            [Console]::Error.WriteLine("  ERR  " + (Format-ShortPath $Dst) + " (" + $_.Exception.Message + ")")
            $state.ExitCode = 1
            return $false
        }

        if (-not $Quiet) {
            Write-Host "  OK " -ForegroundColor Green -NoNewline
            Write-Host ((Format-ShortPath $Dst) + " ") -NoNewline
            Write-Host "(copied)" -ForegroundColor DarkGray
        }
        return $true
    }

    function Remove-CopyDir {
        param([string]$Src, [string]$Dst, [bool]$Quiet = $false)
        $existing = Get-Item -LiteralPath $Dst -Force -ErrorAction SilentlyContinue
        if (-not $existing) { return $false }

        try {
            if (Test-Ours $Dst) {
                Remove-ReparseOrFile $Dst
            } elseif (Test-OursCopy $Dst) {
                Remove-Item -LiteralPath $Dst -Recurse -Force
            } else {
                return $false
            }
        } catch {
            [Console]::Error.WriteLine("  ERR  " + (Format-ShortPath $Dst) + " (" + $_.Exception.Message + ")")
            $state.ExitCode = 1
            return $false
        }

        if (-not $Quiet) {
            Write-Host "  -  " -ForegroundColor DarkGray -NoNewline
            Write-Host ((Format-ShortPath $Dst) + " (removed)") -ForegroundColor DarkGray
        }
        return $true
    }

    function Invoke-CopyGroup {
        param([string]$Label, [string]$DstDir, [string[]]$SrcItems)
        $count = 0
        foreach ($src in $SrcItems) {
            if (-not (Test-Path -LiteralPath $src)) { continue }
            $name = Split-Path -Leaf $src
            $dst = Join-Paths @($DstDir, $name)
            $ok = if ($state.Uninstall) { Remove-CopyDir $src $dst $true } else { Install-CopyDir $src $dst $true }
            if ($ok) { $count++ }
        }
        if ($count -gt 0) {
            if ($state.Uninstall) {
                Write-Host "  -  " -ForegroundColor DarkGray -NoNewline
                Write-Host ((Format-ShortPath $DstDir) + "\ (" + $count + " " + $Label + " removed)") -ForegroundColor DarkGray
            } else {
                Write-Host "  OK " -ForegroundColor Green -NoNewline
                Write-Host ((Format-ShortPath $DstDir) + "\ ") -NoNewline
                Write-Host ("(" + $count + " " + $Label + " copied)") -ForegroundColor DarkGray
            }
        }
    }

    function Install-ConfigFile {
        param([string]$Src, [string]$Dst, [string]$CustomText = '')
        if ($state.Uninstall) {
            Write-Host "  .  " -ForegroundColor DarkGray -NoNewline
            Write-Host ((Format-ShortPath $Dst) + " (kept; remove vokstack settings by hand)") -ForegroundColor DarkGray
            return
        }

        $exists = Test-Path -LiteralPath $Dst
        if ($exists) {
            $same = $false
            if ($CustomText) {
                $cur = [System.IO.File]::ReadAllText($Dst)
                $same = ($cur -eq $CustomText)
            } else {
                $same = Test-FilesEqual $Src $Dst
            }
            if ($same) {
                Write-Host "  OK " -ForegroundColor Green -NoNewline
                Write-Host (Format-ShortPath $Dst)
            } else {
                Write-Host "  ! MERGE " -ForegroundColor Yellow -NoNewline
                Write-Host ((Format-ShortPath $Dst) + " ") -NoNewline
                Write-Host ("from " + (Format-ShortPath $Src)) -ForegroundColor DarkGray
                $state.MergeCount++
            }
            return
        }

        $parent = Split-Path -Parent $Dst
        if (-not (Test-Path -LiteralPath $parent)) {
            New-Item -ItemType Directory -Path $parent -Force | Out-Null
        }
        if ($CustomText) {
            [System.IO.File]::WriteAllText($Dst, $CustomText, $state.Utf8NoBom)
        } else {
            Copy-Item -LiteralPath $Src -Destination $Dst -Force
        }
        Write-Host "  OK " -ForegroundColor Green -NoNewline
        Write-Host ((Format-ShortPath $Dst) + " ") -NoNewline
        Write-Host "(copied)" -ForegroundColor DarkGray
    }

    function Invoke-Harness {
        param([string]$Harness)
        $agentsSrc = Join-Paths @($state.Repo, 'AGENTS.md')
        $skillDirs = @(Get-ChildItem -LiteralPath (Join-Paths @($state.Repo, 'skills')) -Directory | ForEach-Object { $_.FullName })

        Write-Host $Harness -ForegroundColor White
        switch ($Harness) {
            'claude-code' {
                $dest = Get-HarnessDir 'CLAUDE_CONFIG_DIR' @('.claude')
                $null = Invoke-LinkAction $agentsSrc (Join-Paths @($dest, 'CLAUDE.md'))
                Invoke-LinkGroup 'skills' (Join-Paths @($dest, 'skills')) $skillDirs
                $hookFiles = @(Get-ChildItem -LiteralPath (Join-Paths @($state.Repo, 'adapters', 'claude-code', 'hooks')) -Filter '*.py' -File | ForEach-Object { $_.FullName })
                Invoke-LinkGroup 'hooks' (Join-Paths @($dest, 'hooks')) $hookFiles
                $cfgSrc = Join-Paths @($state.Repo, 'adapters', 'claude-code', 'settings.json')
                $cfgText = Get-ClaudeSettingsContent $cfgSrc $dest
                Install-ConfigFile $cfgSrc (Join-Paths @($dest, 'settings.json')) $cfgText
            }
            'codex' {
                $dest = Get-HarnessDir 'CODEX_HOME' @('.codex')
                $skillsDest = Get-HarnessDir 'AGENTS_SKILLS_DIR' @('.agents', 'skills')
                $null = Invoke-LinkAction $agentsSrc (Join-Paths @($dest, 'AGENTS.md'))
                Invoke-LinkGroup 'skills' $skillsDest $skillDirs
                $null = Invoke-LinkAction (Join-Paths @($state.Repo, 'adapters', 'codex', 'vokstack.rules')) (Join-Paths @($dest, 'rules', 'vokstack.rules'))
            }
            'cursor' {
                $dest = Get-HarnessDir 'CURSOR_CONFIG_DIR' @('.cursor')
                Invoke-LinkGroup 'skills' (Join-Paths @($dest, 'skills')) $skillDirs
                Install-ConfigFile (Join-Paths @($state.Repo, 'adapters', 'cursor', 'cli-config.json')) (Join-Paths @($dest, 'cli-config.json'))
                if (-not $state.Uninstall) {
                    Write-Host "  . NOTE " -ForegroundColor Yellow -NoNewline
                    Write-Host ("copy " + (Format-ShortPath $agentsSrc) + " into Cursor Settings -> Rules for global rules")
                }
            }
            'opencode' {
                $dest = Get-HarnessDir 'OPENCODE_CONFIG_DIR' @('.config', 'opencode')
                $null = Invoke-LinkAction $agentsSrc (Join-Paths @($dest, 'AGENTS.md'))
                Invoke-LinkGroup 'skills' (Join-Paths @($dest, 'skills')) $skillDirs
                Install-ConfigFile (Join-Paths @($state.Repo, 'adapters', 'opencode', 'opencode.json')) (Join-Paths @($dest, 'opencode.json'))
            }
            'pi' {
                $dest = Get-HarnessDir 'PI_CODING_AGENT_DIR' @('.pi', 'agent')
                $null = Invoke-LinkAction $agentsSrc (Join-Paths @($dest, 'AGENTS.md'))
                Invoke-LinkGroup 'skills' (Join-Paths @($dest, 'skills')) $skillDirs
            }
            'antigravity' {
                $dest = Get-HarnessDir 'ANTIGRAVITY_CONFIG_DIR' @('.gemini', 'config')
                $cliDest = Get-HarnessDir 'ANTIGRAVITY_CLI_DIR' @('.gemini', 'antigravity-cli')
                $null = Invoke-LinkAction $agentsSrc (Join-Paths @($dest, 'AGENTS.md'))
                # Antigravity read_file resolves symlinks and blocks targets outside its config dir.
                Invoke-CopyGroup 'skills' (Join-Paths @($dest, 'skills')) $skillDirs
                Install-ConfigFile (Join-Paths @($state.Repo, 'adapters', 'antigravity', 'settings.json')) (Join-Paths @($cliDest, 'settings.json'))
                # T3 Code isolates Antigravity's config dir and symlinks skills/mcp_config.json, not AGENTS.md.
                $t3Providers = Join-Paths @((Get-HarnessDir 'T3_DATA_DIR' @('.t3', 'userdata')), 'providers', 'antigravity')
                if (Test-Path -LiteralPath $t3Providers -PathType Container) {
                    foreach ($prov in @(Get-ChildItem -LiteralPath $t3Providers -Directory -ErrorAction SilentlyContinue)) {
                        $t3Cfg = Join-Paths @($prov.FullName, 'config')
                        if (Test-Path -LiteralPath $t3Cfg -PathType Container) {
                            $null = Invoke-LinkAction $agentsSrc (Join-Paths @($t3Cfg, 'AGENTS.md'))
                        }
                    }
                }
            }
        }
        Write-Host ""
    }

    function Show-Summary {
        $verb = 'installed'
        if ($state.Uninstall) { $verb = 'uninstalled' }
        $noun = 'harnesses'
        if ($state.Targets.Count -eq 1) { $noun = 'harness' }

        if ($state.ExitCode -eq 0) {
            Write-Host "Done: " -ForegroundColor Green -NoNewline
            Write-Host ($state.Targets.Count.ToString() + " " + $noun + " " + $verb) -NoNewline
        } else {
            Write-Host "Done with conflicts: " -ForegroundColor Yellow -NoNewline
            Write-Host ($state.SkipCount.ToString() + " file(s) skipped") -NoNewline
        }
        if ($state.MergeCount -gt 0) {
            Write-Host (" (" + $state.MergeCount + " config to merge by hand)") -ForegroundColor Yellow
        } else {
            Write-Host ""
        }

        if ($state.UsedCopyFallback) {
            Write-Host "Note: " -ForegroundColor Yellow -NoNewline
            Write-Host "file symlinks required Developer Mode, so files were copied. Re-run install.ps1 after git pull (or enable Windows Developer Mode for live symlinks)."
        }

        if (-not $state.Uninstall) {
            $repoExpr = $state.Repo
            if ($HOME) {
                $homePrefix = $HOME.TrimEnd('\', '/') + '\'
                if ($state.Repo.StartsWith($homePrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $repoExpr = '$HOME\' + $state.Repo.Substring($homePrefix.Length)
                }
            }
            $updateCmd = 'git -C "' + $repoExpr + '" pull; powershell -ExecutionPolicy Bypass -File "' + $repoExpr + '\install.ps1"'
            Write-Host "Next: " -ForegroundColor DarkGray -NoNewline
            Write-Host ('start a new session to load rules & skills | update with ' + $updateCmd)
        }
        Write-Host ""
    }

    if ($Help) {
        Show-Usage
        Finish-Installer 0
        return
    }

    foreach ($arg in $CliArgs) {
        switch ($arg.ToLowerInvariant()) {
            '--uninstall' { $state.Uninstall = $true }
            '-uninstall'  { $state.Uninstall = $true }
            '-h'          { Show-Usage; Finish-Installer 0; return }
            '--help'      { Show-Usage; Finish-Installer 0; return }
            '-help'       { Show-Usage; Finish-Installer 0; return }
            default {
                if (-not (Resolve-Token $arg)) {
                    Show-Usage
                    Finish-Installer 2
                    return
                }
            }
        }
    }

    if (-not $state.IsLocalCheckout) {
        Invoke-Bootstrap
        Finish-Installer $state.ExitCode
        return
    }

    Read-ManagedCopies

    if ($state.Targets.Count -eq 0) {
        if (-not [Console]::IsInputRedirected) {
            Show-Banner
            Read-InteractiveTargets
            if ($state.Targets.Count -eq 0) {
                Write-Host "Nothing selected." -ForegroundColor DarkGray
                Write-Host ""
                Finish-Installer 0
                return
            }
            Write-Host ""
        } else {
            Show-Usage
            Finish-Installer 2
            return
        }
    } else {
        Show-Banner
    }

    foreach ($harness in $state.Targets) {
        Invoke-Harness $harness
    }

    Save-ManagedCopies
    Show-Summary
    Finish-Installer $state.ExitCode
} -Uninstall:$Uninstall -Help:$Help -CliArgs $CliArgs -ScriptRoot $PSScriptRoot
