$ErrorActionPreference = "Stop"

$repoRoot = Split-Path -Parent $PSScriptRoot
$installer = Join-Path $repoRoot "install.ps1"
$targetRoot = Join-Path $env:TEMP ("Personal-AI-Library-Test-" + [guid]::NewGuid().ToString("N"))
$outsideFile = Join-Path (Split-Path -Parent $targetRoot) "Personal-AI-Library-outside-test.txt"
$manifestPath = Join-Path $targetRoot ".personal-ai-library-manifest.json"
$invalidSkillName = "incomplete-skill-" + [guid]::NewGuid().ToString("N")
$invalidSourceDir = Join-Path $repoRoot ("skills\" + $invalidSkillName)
$linkedParent = Join-Path $env:TEMP ("Personal-AI-Library-Junction-" + [guid]::NewGuid().ToString("N"))
$realParent = Join-Path $env:TEMP ("Personal-AI-Library-Real-" + [guid]::NewGuid().ToString("N"))
$rollbackRoot = Join-Path $env:TEMP ("Personal-AI-Library-Rollback-" + [guid]::NewGuid().ToString("N"))
$versionA = Join-Path $rollbackRoot "version-a"
$versionB = Join-Path $rollbackRoot "version-b"
$rollbackTarget = Join-Path $rollbackRoot "installed"
$sourceLinkTarget = Join-Path $env:TEMP ("Personal-AI-Library-Source-Link-Target-" + [guid]::NewGuid().ToString("N"))
$sourceLinkedDir = Join-Path $repoRoot "skills\code-audit\_linked-source-test"
$lockLinkTargetRoot = Join-Path $env:TEMP ("Personal-AI-Library-Lock-Link-" + [guid]::NewGuid().ToString("N"))
$lockLinkTargetFile = Join-Path $env:TEMP ("Personal-AI-Library-Lock-Target-" + [guid]::NewGuid().ToString("N") + ".txt")

function Add-ManifestEntry {
    param([string]$RelativePath, [string]$FilePath)

    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $files = @{}
    foreach ($property in $manifest.files.PSObject.Properties) {
        $files[$property.Name] = [string]$property.Value
    }

    $files[$RelativePath] = (Get-FileHash -LiteralPath $FilePath -Algorithm SHA256).Hash.ToLowerInvariant()
    $updated = [ordered]@{ version = 1; files = $files } | ConvertTo-Json -Depth 5
    Set-Content -LiteralPath $manifestPath -Value $updated -Encoding UTF8
}

try {
    # A pre-existing linked lock file must not cause the installer to open
    # or lock a file outside the selected installation directory.
    New-Item -ItemType Directory -Path $lockLinkTargetRoot | Out-Null
    Set-Content -LiteralPath $lockLinkTargetFile -Value "external lock target" -Encoding UTF8
    $linkedLockPath = Join-Path $lockLinkTargetRoot ".personal-ai-library-install.lock"
    New-Item -ItemType SymbolicLink -Path $linkedLockPath -Target $lockLinkTargetFile | Out-Null
    $linkedLockRejected = $false
    try {
        & $installer -TargetRoot $lockLinkTargetRoot
    }
    catch {
        if ($_.Exception.Message -match "Refusing to open a linked installer lock file") {
            $linkedLockRejected = $true
        }
        else {
            throw
        }
    }
    if (-not $linkedLockRejected) {
        throw "Installer accepted a linked lock file."
    }
    if ((Get-Content -LiteralPath $lockLinkTargetFile -Raw).Trim() -ne "external lock target") {
        throw "Installer changed the external file targeted by a linked lock file."
    }

    # A second process must not enter the installer while the target is locked.
    New-Item -ItemType Directory -Force -Path $targetRoot | Out-Null
    $lockPath = Join-Path $targetRoot ".personal-ai-library-install.lock"
    $heldLock = [System.IO.File]::Open(
        $lockPath,
        [System.IO.FileMode]::OpenOrCreate,
        [System.IO.FileAccess]::ReadWrite,
        [System.IO.FileShare]::None
    )
    $concurrentRunRejected = $false
    try {
        & $installer -TargetRoot $targetRoot
    }
    catch {
        if ($_.Exception.Message -match "Another Personal AI Library installer is already running") {
            $concurrentRunRejected = $true
        }
        else {
            throw
        }
    }
    finally {
        $heldLock.Dispose()
    }
    if (-not $concurrentRunRejected) {
        throw "Installer did not reject a concurrent run for the same target."
    }

    & $installer -TargetRoot $targetRoot

    $skillFile = Join-Path $targetRoot "code-audit\SKILL.md"
    $referenceFile = Join-Path $targetRoot "code-audit\references\python-ast-audit.md"
    $scriptFile = Join-Path $targetRoot "code-audit\scripts\python_ast_audit.py"

    foreach ($path in @($skillFile, $referenceFile, $scriptFile)) {
        if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
            throw "Expected installed file is missing: $path"
        }
    }

    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Installer manifest was not created."
    }

    # Verify a manifest-less reinstall adopts complete files and restores
    # a missing file. This does not simulate a process crash.
    Remove-Item -LiteralPath $manifestPath -Force
    Remove-Item -LiteralPath $referenceFile -Force
    & $installer -TargetRoot $targetRoot
    if (-not (Test-Path -LiteralPath $referenceFile -PathType Leaf)) {
        throw "A manifest-less interrupted install did not restore a missing file."
    }
    if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
        throw "Recovery did not recreate the installer manifest."
    }

    $localFile = Join-Path $targetRoot "code-audit\user-local-note.txt"
    Set-Content -LiteralPath $localFile -Value "keep me" -Encoding UTF8
    Set-Content -LiteralPath $skillFile -Value "local modified copy" -Encoding UTF8

    & $installer -TargetRoot $targetRoot
    if ((Get-Content -LiteralPath $skillFile -Raw) -notmatch "local modified copy") {
        throw "Without -Force, existing skill files should remain unchanged."
    }

    # Verify a later reinstall restores a missing managed file while leaving
    # an existing user-modified file untouched.
    Remove-Item -LiteralPath $referenceFile -Force
    & $installer -TargetRoot $targetRoot
    if (-not (Test-Path -LiteralPath $referenceFile -PathType Leaf)) {
        throw "A subsequent install did not restore a missing managed file."
    }
    if ((Get-Content -LiteralPath $skillFile -Raw) -notmatch "local modified copy") {
        throw "Recovery overwrote a user-modified managed file."
    }

    & $installer -Force -TargetRoot $targetRoot
    if (-not (Test-Path -LiteralPath $localFile -PathType Leaf)) {
        throw "Force update removed a user-created file."
    }

    $sourceSkill = Join-Path $repoRoot "skills\code-audit\SKILL.md"
    if ((Get-Content -LiteralPath $skillFile -Raw) -ne (Get-Content -LiteralPath $sourceSkill -Raw)) {
        throw "Force update did not replace the skill with the repository version."
    }

    # Simulate files removed from a newer library version.
    $obsoleteFile = Join-Path $targetRoot "code-audit\references\obsolete-library-file.md"
    $modifiedObsoleteFile = Join-Path $targetRoot "code-audit\references\obsolete-user-edited-file.md"
    $retiredSkillFile = Join-Path $targetRoot "retired-skill\SKILL.md"
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $obsoleteFile) | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $retiredSkillFile) | Out-Null
    Set-Content -LiteralPath $obsoleteFile -Value "old library content" -Encoding UTF8
    Set-Content -LiteralPath $modifiedObsoleteFile -Value "old library content" -Encoding UTF8
    Set-Content -LiteralPath $retiredSkillFile -Value "retired skill content" -Encoding UTF8
    Add-ManifestEntry -RelativePath "code-audit\references\obsolete-library-file.md" -FilePath $obsoleteFile
    Add-ManifestEntry -RelativePath "code-audit\references\obsolete-user-edited-file.md" -FilePath $modifiedObsoleteFile
    Add-ManifestEntry -RelativePath "retired-skill\SKILL.md" -FilePath $retiredSkillFile
    Set-Content -LiteralPath $modifiedObsoleteFile -Value "user changed this file" -Encoding UTF8

    & $installer -Force -TargetRoot $targetRoot

    if (Test-Path -LiteralPath $obsoleteFile) {
        throw "Unchanged obsolete library file was not removed."
    }
    if (-not (Test-Path -LiteralPath $modifiedObsoleteFile -PathType Leaf)) {
        throw "User-modified obsolete file was removed."
    }
    if (Test-Path -LiteralPath $retiredSkillFile -PathType Leaf) {
        throw "Obsolete file from a removed Skill was not cleaned up."
    }
    if (-not (Test-Path -LiteralPath $localFile -PathType Leaf)) {
        throw "Force update removed a user-created file."
    }

    # A source folder without SKILL.md is invalid, but is not a deleted Skill.
    $invalidTargetFile = Join-Path $targetRoot ($invalidSkillName + "\legacy.md")
    New-Item -ItemType Directory -Force -Path $invalidSourceDir | Out-Null
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $invalidTargetFile) | Out-Null
    Set-Content -LiteralPath (Join-Path $invalidSourceDir "README.txt") -Value "incomplete source" -Encoding UTF8
    Set-Content -LiteralPath $invalidTargetFile -Value "preserve existing installation" -Encoding UTF8
    Add-ManifestEntry -RelativePath ($invalidSkillName + "\legacy.md") -FilePath $invalidTargetFile
    & $installer -Force -TargetRoot $targetRoot
    if (-not (Test-Path -LiteralPath $invalidTargetFile -PathType Leaf)) {
        throw "Installer removed files for a source folder that only lacks SKILL.md."
    }

    # Verify a user can roll back by running an older extracted release with -Force.
    foreach ($versionDir in @($versionA, $versionB)) {
        New-Item -ItemType Directory -Force -Path (Join-Path $versionDir "skills\sample-skill") | Out-Null
        Copy-Item -LiteralPath $installer -Destination (Join-Path $versionDir "install.ps1")
    }
    Set-Content -LiteralPath (Join-Path $versionA "skills\sample-skill\SKILL.md") -Value "version A" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $versionA "skills\sample-skill\legacy.md") -Value "only in A" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $versionB "skills\sample-skill\SKILL.md") -Value "version B" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $versionB "skills\sample-skill\new.md") -Value "only in B" -Encoding UTF8

    & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    & (Join-Path $versionB "install.ps1") -Force -TargetRoot $rollbackTarget
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Raw).Trim() -ne "version B") {
        throw "The newer test release was not installed before rollback."
    }

    & (Join-Path $versionA "install.ps1") -Force -TargetRoot $rollbackTarget
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Raw).Trim() -ne "version A") {
        throw "Rollback did not restore the previous Skill content."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\legacy.md") -PathType Leaf)) {
        throw "Rollback did not restore a file removed by the newer version."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\new.md")) {
        throw "Rollback did not remove a file introduced by the newer version."
    }

    # Simulate a process interruption after the newer version has changed at
    # least one destination. The next invocation must restore the exact prior
    # release before continuing.
    $interrupted = $false
    try {
        & (Join-Path $versionB "install.ps1") -Force -TestFailAfterChanges 3 -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "Injected installer failure") {
            $interrupted = $true
        }
        else {
            throw
        }
    }
    if (-not $interrupted) {
        throw "The installer failure-injection point was not reached."
    }

    & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Raw).Trim() -ne "version A") {
        throw "Interrupted update recovery did not restore the previous Skill version."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\legacy.md") -PathType Leaf)) {
        throw "Interrupted update recovery did not restore the previous release's removed file."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\new.md")) {
        throw "Interrupted update recovery left a file introduced by the failed update."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json")) {
        throw "Interrupted update recovery left its transaction journal behind."
    }

    # A linked parent directory must be rejected before the installer creates
    # the target directory through that link.
    New-Item -ItemType Directory -Path $realParent | Out-Null
    New-Item -ItemType Junction -Path $linkedParent -Target $realParent | Out-Null
    $linkedTarget = Join-Path $linkedParent "skills"
    $linkedParentRejected = $false
    try {
        & $installer -TargetRoot $linkedTarget
    }
    catch {
        $linkedParentRejected = $true
    }
    if (-not $linkedParentRejected) {
        throw "Installer accepted a target path with a linked parent directory."
    }
    if (Test-Path -LiteralPath $linkedTarget) {
        throw "Installer created the target directory through a linked parent before rejecting it."
    }

    # A linked source directory must be rejected before external files can be copied.
    New-Item -ItemType Directory -Path $sourceLinkTarget | Out-Null
    Set-Content -LiteralPath (Join-Path $sourceLinkTarget "outside-secret.txt") -Value "must not be installed" -Encoding UTF8
    New-Item -ItemType Junction -Path $sourceLinkedDir -Target $sourceLinkTarget | Out-Null
    $sourceLinkRejected = $false
    try {
        & $installer -TargetRoot $targetRoot
    }
    catch {
        if ($_.Exception.Message -match "Refusing to install a linked source entry") {
            $sourceLinkRejected = $true
        }
        else {
            throw
        }
    }
    if (-not $sourceLinkRejected) {
        throw "Installer accepted a linked source directory."
    }
    if (Test-Path -LiteralPath (Join-Path $targetRoot "code-audit\_linked-source-test\outside-secret.txt")) {
        throw "Installer copied a file from outside the Skills source tree."
    }
    [System.IO.Directory]::Delete($sourceLinkedDir)
    Remove-Item -LiteralPath $sourceLinkTarget -Recurse -Force

    # A linked rollback backup must not be followed during transaction recovery.
    $linkedBackupDirectoryName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $linkedBackupRoot = Join-Path $targetRoot $linkedBackupDirectoryName
    New-Item -ItemType Directory -Path $linkedBackupRoot | Out-Null
    Set-Content -LiteralPath $outsideFile -Value "external backup target" -Encoding UTF8
    Set-Content -LiteralPath $skillFile -Value "preserve installed file" -Encoding UTF8
    New-Item -ItemType SymbolicLink -Path (Join-Path $linkedBackupRoot "000001.bak") -Target $outsideFile | Out-Null
    $linkedBackupJournal = [ordered]@{
        version = 1
        backup_directory = $linkedBackupDirectoryName
        manifest_existed = $false
        entries = @(@{ path = "code-audit\SKILL.md"; existed = $true; backup = "000001.bak" })
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $targetRoot ".personal-ai-library-transaction.json") -Value $linkedBackupJournal -Encoding UTF8
    $linkedBackupRejected = $false
    try {
        & $installer -TargetRoot $targetRoot
    }
    catch {
        if ($_.Exception.Message -match "Refusing to restore from a linked transaction file backup") {
            $linkedBackupRejected = $true
        }
        else {
            throw
        }
    }
    if (-not $linkedBackupRejected) {
        throw "Installer followed a linked transaction backup file."
    }
    if ((Get-Content -LiteralPath $skillFile -Raw) -notmatch "preserve installed file") {
        throw "Installer changed the destination while rejecting a linked backup."
    }
    Remove-Item -LiteralPath (Join-Path $targetRoot ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $linkedBackupRoot -Recurse -Force

    # Exercise a real process termination after the journal is published and
    # at least one destination has changed. This is stronger than throwing an
    # exception inside the installer process.
    $crashMarker = Join-Path $rollbackRoot "installer-paused.marker"
    $powerShellPath = (Get-Process -Id $PID).Path
    $childArguments = @(
        "-NoProfile",
        "-ExecutionPolicy", "Bypass",
        "-File", (Join-Path $versionB "install.ps1"),
        "-Force",
        "-TestPauseAfterChanges", "1",
        "-TestPauseMarkerPath", $crashMarker,
        "-TargetRoot", $rollbackTarget
    )
    $crashChild = Start-Process -FilePath $powerShellPath -ArgumentList $childArguments -PassThru -WindowStyle Hidden
    $markerObserved = $false
    try {
        for ($waitIndex = 0; $waitIndex -lt 300; $waitIndex++) {
            if (Test-Path -LiteralPath $crashMarker -PathType Leaf) {
                $markerObserved = $true
                break
            }
            if ($crashChild.HasExited) { break }
            Start-Sleep -Milliseconds 100
        }
        if (-not $markerObserved) {
            $crashChild.Refresh()
            throw "Installer child did not reach the forced-termination checkpoint (exit code: $($crashChild.ExitCode))."
        }
        Stop-Process -Id $crashChild.Id -Force
        $crashChild.WaitForExit()
    }
    finally {
        $crashChild.Refresh()
        if (-not $crashChild.HasExited) {
            Stop-Process -Id $crashChild.Id -Force
            $crashChild.WaitForExit()
        }
    }

    & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Raw).Trim() -ne "version A") {
        throw "Forced-process-termination recovery did not restore the previous Skill version."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\legacy.md") -PathType Leaf)) {
        throw "Forced-process-termination recovery did not restore the previous release's removed file."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\new.md")) {
        throw "Forced-process-termination recovery left a file introduced by the killed update."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json")) {
        throw "Forced-process-termination recovery left its transaction journal behind."
    }
    if (Test-Path -LiteralPath $crashMarker) { Remove-Item -LiteralPath $crashMarker -Force }

    # A legacy v1 transaction journal (without SHA256 fields) remains
    # recoverable, including its previous manifest and files removed by the
    # interrupted update.
    $legacyBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $legacyBackupRoot = Join-Path $rollbackTarget $legacyBackupName
    New-Item -ItemType Directory -Path $legacyBackupRoot | Out-Null
    $legacySkillBackup = Join-Path $legacyBackupRoot "000001.bak"
    $legacyManifestBackup = Join-Path $legacyBackupRoot "manifest.bak"
    Set-Content -LiteralPath $legacySkillBackup -Value "version A" -Encoding UTF8
    $legacySkillHash = (Get-FileHash -LiteralPath $legacySkillBackup -Algorithm SHA256).Hash.ToLowerInvariant()
    $legacyManifest = [ordered]@{
        version = 1
        files = [ordered]@{ "sample-skill\SKILL.md" = $legacySkillHash }
    } | ConvertTo-Json -Depth 5
    Set-Content -LiteralPath $legacyManifestBackup -Value $legacyManifest -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Value "partially updated content" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\new.md") -Value "introduced by interrupted update" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-manifest.json") -Value "damaged current manifest" -Encoding UTF8
    $legacyJournal = [ordered]@{
        version = 1
        backup_directory = $legacyBackupName
        manifest_existed = $true
        entries = @(
            [ordered]@{ path = "sample-skill\SKILL.md"; existed = $true; backup = "000001.bak" },
            [ordered]@{ path = "sample-skill\new.md"; existed = $false; backup = $null }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $legacyJournal -Encoding UTF8
    $legacyRecoveryOutput = (& (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget *>&1 | Out-String)
    if ($legacyRecoveryOutput -notmatch "Recovered an interrupted installation") {
        throw "Installer did not report recovery of a legacy v1 transaction journal."
    }
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget "sample-skill\SKILL.md") -Raw).Trim() -ne "version A") {
        throw "Legacy v1 recovery did not restore the previous Skill content."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget "sample-skill\new.md")) {
        throw "Legacy v1 recovery did not remove a file introduced by the interrupted update."
    }
    if (Test-Path -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json")) {
        throw "Legacy v1 recovery left its transaction journal behind."
    }
    if (-not (Test-Path -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-manifest.json") -PathType Leaf)) {
        throw "Legacy v1 recovery did not restore and retain the previous manifest."
    }

    # Recovery must preflight every v2 backup before restoring the first file.
    $recoveryFirst = Join-Path $rollbackTarget "sample-skill\SKILL.md"
    $recoverySecond = Join-Path $rollbackTarget "sample-skill\legacy.md"
    Set-Content -LiteralPath $recoveryFirst -Value "current first" -Encoding UTF8
    Set-Content -LiteralPath $recoverySecond -Value "current second" -Encoding UTF8
    $preflightBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $preflightBackupRoot = Join-Path $rollbackTarget $preflightBackupName
    New-Item -ItemType Directory -Path $preflightBackupRoot | Out-Null
    $firstBackup = Join-Path $preflightBackupRoot "000001.bak"
    Set-Content -LiteralPath $firstBackup -Value "old first" -Encoding UTF8
    $firstBackupHash = (Get-FileHash -LiteralPath $firstBackup -Algorithm SHA256).Hash.ToLowerInvariant()
    $missingBackupJournal = [ordered]@{
        version = 2
        backup_directory = $preflightBackupName
        manifest_existed = $false
        manifest_backup_sha256 = $null
        entries = @(
            [ordered]@{ path = "sample-skill\SKILL.md"; existed = $true; backup = "000001.bak"; backup_sha256 = $firstBackupHash },
            [ordered]@{ path = "sample-skill\legacy.md"; existed = $true; backup = "000002.bak"; backup_sha256 = ("0" * 64) }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $missingBackupJournal -Encoding UTF8
    $missingBackupRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "Transaction file backup is missing") { $missingBackupRejected = $true }
        else { throw }
    }
    if (-not $missingBackupRejected) { throw "Recovery accepted a journal with a missing later backup." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current first") {
        throw "Recovery changed an earlier destination before detecting a missing later backup."
    }
    if ((Get-Content -LiteralPath $recoverySecond -Raw).Trim() -ne "current second") {
        throw "Recovery changed a destination while preflighting a missing backup."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $preflightBackupRoot -Recurse -Force

    # Case-insensitive Windows aliases must not let two entries restore
    # the same destination under different spellings.
    $aliasBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $aliasBackupRoot = Join-Path $rollbackTarget $aliasBackupName
    $aliasBackupOne = Join-Path $aliasBackupRoot "000001.bak"
    $aliasBackupTwo = Join-Path $aliasBackupRoot "000002.bak"
    New-Item -ItemType Directory -Path $aliasBackupRoot | Out-Null
    Set-Content -LiteralPath $aliasBackupOne -Value "alias backup one" -Encoding UTF8
    Set-Content -LiteralPath $aliasBackupTwo -Value "alias backup two" -Encoding UTF8
    $aliasJournal = [ordered]@{
        version = 2
        backup_directory = $aliasBackupName
        manifest_existed = $false
        manifest_backup_sha256 = $null
        entries = @(
            [ordered]@{
                path = "sample-skill\SKILL.md"
                existed = $true
                backup = "000001.bak"
                backup_sha256 = (Get-FileHash -LiteralPath $aliasBackupOne -Algorithm SHA256).Hash.ToLowerInvariant()
            },
            [ordered]@{
                path = "SAMPLE-SKILL/skill.md"
                existed = $true
                backup = "000002.bak"
                backup_sha256 = (Get-FileHash -LiteralPath $aliasBackupTwo -Algorithm SHA256).Hash.ToLowerInvariant()
            }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $aliasJournal -Encoding UTF8
    $aliasRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "Duplicate destination path") { $aliasRejected = $true }
        else { throw }
    }
    if (-not $aliasRejected) { throw "Recovery accepted two differently spelled entries for the same Windows destination." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current first") {
        throw "Recovery changed a destination before rejecting aliased journal paths."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $aliasBackupRoot -Recurse -Force

    # Empty path components are ambiguous on Windows and are rejected.
    $emptyComponentBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $emptyComponentBackupRoot = Join-Path $rollbackTarget $emptyComponentBackupName
    New-Item -ItemType Directory -Path $emptyComponentBackupRoot | Out-Null
    $emptyComponentJournal = [ordered]@{
        version = 2
        backup_directory = $emptyComponentBackupName
        manifest_existed = $false
        manifest_backup_sha256 = $null
        entries = @(
            [ordered]@{
                path = "sample-skill//SKILL.md"
                existed = $false
                backup = $null
                backup_sha256 = $null
            }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $emptyComponentJournal -Encoding UTF8
    $emptyComponentRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "Invalid managed path") { $emptyComponentRejected = $true }
        else { throw }
    }
    if (-not $emptyComponentRejected) { throw "Recovery accepted a path with an empty component." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current first") {
        throw "Recovery changed a destination before rejecting an ambiguous path."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $emptyComponentBackupRoot -Recurse -Force

    # A v2 backup whose bytes no longer match the journal hash is rejected
    # before any destination is modified.
    $tamperBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $tamperBackupRoot = Join-Path $rollbackTarget $tamperBackupName
    New-Item -ItemType Directory -Path $tamperBackupRoot | Out-Null
    $tamperBackup = Join-Path $tamperBackupRoot "000001.bak"
    Set-Content -LiteralPath $tamperBackup -Value "tampered backup bytes" -Encoding UTF8
    $tamperedJournal = [ordered]@{
        version = 2
        backup_directory = $tamperBackupName
        manifest_existed = $false
        manifest_backup_sha256 = $null
        entries = @(
            [ordered]@{ path = "sample-skill\SKILL.md"; existed = $true; backup = "000001.bak"; backup_sha256 = ("0" * 64) }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $tamperedJournal -Encoding UTF8
    $tamperedBackupRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "failed SHA256 verification") { $tamperedBackupRejected = $true }
        else { throw }
    }
    if (-not $tamperedBackupRejected) { throw "Recovery accepted a modified transaction backup." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current first") {
        throw "Recovery changed a destination before detecting a backup hash mismatch."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $tamperBackupRoot -Recurse -Force

    # A v2 manifest backup with bytes that do not match its journal hash
    # must be rejected before restoring any file or replacing the current manifest.
    $manifestIntegrityBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $manifestIntegrityBackupRoot = Join-Path $rollbackTarget $manifestIntegrityBackupName
    New-Item -ItemType Directory -Path $manifestIntegrityBackupRoot | Out-Null
    $manifestIntegrityFileBackup = Join-Path $manifestIntegrityBackupRoot "000001.bak"
    $manifestIntegrityBackup = Join-Path $manifestIntegrityBackupRoot "manifest.bak"
    Set-Content -LiteralPath $manifestIntegrityFileBackup -Value "old destination" -Encoding UTF8
    Set-Content -LiteralPath $manifestIntegrityBackup -Value "tampered old manifest" -Encoding UTF8
    Set-Content -LiteralPath $recoveryFirst -Value "current destination must remain" -Encoding UTF8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-manifest.json") -Value "current manifest must remain" -Encoding UTF8
    $manifestIntegrityJournal = [ordered]@{
        version = 2
        backup_directory = $manifestIntegrityBackupName
        manifest_existed = $true
        manifest_backup_sha256 = ("0" * 64)
        entries = @(
            [ordered]@{
                path = "sample-skill\SKILL.md"
                existed = $true
                backup = "000001.bak"
                backup_sha256 = (Get-FileHash -LiteralPath $manifestIntegrityFileBackup -Algorithm SHA256).Hash.ToLowerInvariant()
            }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $manifestIntegrityJournal -Encoding UTF8
    $manifestIntegrityRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "manifest backup failed SHA256 verification") { $manifestIntegrityRejected = $true }
        else { throw }
    }
    if (-not $manifestIntegrityRejected) { throw "Recovery accepted a modified transaction manifest backup." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current destination must remain") {
        throw "Recovery changed a destination before detecting a manifest backup hash mismatch."
    }
    if ((Get-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-manifest.json") -Raw).Trim() -ne "current manifest must remain") {
        throw "Recovery replaced the current manifest before detecting a manifest backup hash mismatch."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $manifestIntegrityBackupRoot -Recurse -Force

    # A missing v2 manifest backup must also fail before any destination changes.
    $missingManifestBackupName = ".personal-ai-library-rollback-" + [guid]::NewGuid().ToString("N")
    $missingManifestBackupRoot = Join-Path $rollbackTarget $missingManifestBackupName
    New-Item -ItemType Directory -Path $missingManifestBackupRoot | Out-Null
    $missingManifestFileBackup = Join-Path $missingManifestBackupRoot "000001.bak"
    Set-Content -LiteralPath $missingManifestFileBackup -Value "old destination" -Encoding UTF8
    Set-Content -LiteralPath $recoveryFirst -Value "current destination must remain after missing manifest backup" -Encoding UTF8
    $missingManifestJournal = [ordered]@{
        version = 2
        backup_directory = $missingManifestBackupName
        manifest_existed = $true
        manifest_backup_sha256 = ("0" * 64)
        entries = @(
            [ordered]@{
                path = "sample-skill\SKILL.md"
                existed = $true
                backup = "000001.bak"
                backup_sha256 = (Get-FileHash -LiteralPath $missingManifestFileBackup -Algorithm SHA256).Hash.ToLowerInvariant()
            }
        )
    } | ConvertTo-Json -Depth 8
    Set-Content -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Value $missingManifestJournal -Encoding UTF8
    $missingManifestBackupRejected = $false
    try {
        & (Join-Path $versionA "install.ps1") -TargetRoot $rollbackTarget
    }
    catch {
        if ($_.Exception.Message -match "Transaction manifest backup is missing") { $missingManifestBackupRejected = $true }
        else { throw }
    }
    if (-not $missingManifestBackupRejected) { throw "Recovery accepted a transaction with a missing manifest backup." }
    if ((Get-Content -LiteralPath $recoveryFirst -Raw).Trim() -ne "current destination must remain after missing manifest backup") {
        throw "Recovery changed a destination before detecting a missing manifest backup."
    }
    Remove-Item -LiteralPath (Join-Path $rollbackTarget ".personal-ai-library-transaction.json") -Force
    Remove-Item -LiteralPath $missingManifestBackupRoot -Recurse -Force

    # A malicious manifest path must stop the installer before touching outside files.
    Set-Content -LiteralPath $outsideFile -Value "must remain" -Encoding UTF8
    $maliciousManifest = [ordered]@{
        version = 1
        files = @{ "..\Personal-AI-Library-outside-test.txt" = ("0" * 64) }
    } | ConvertTo-Json -Depth 5
    Set-Content -LiteralPath $manifestPath -Value $maliciousManifest -Encoding UTF8

    $rejected = $false
    try {
        & $installer -Force -TargetRoot $targetRoot
    }
    catch {
        $rejected = $true
    }

    if (-not $rejected) {
        throw "Installer accepted a path-traversal entry in its manifest."
    }
    if ((Get-Content -LiteralPath $outsideFile -Raw) -notmatch "must remain") {
        throw "Installer modified a file outside the installation folder."
    }

    # Windows alternate data streams and reserved device names are not
    # valid managed Skill paths, even when they remain under TargetRoot.
    $superscriptOne = [char]0x00B9
    $superscriptTwo = [char]0x00B2
    $superscriptThree = [char]0x00B3
    foreach ($invalidPath in @(
        "code-audit\SKILL.md:payload",
        "code-audit\NUL.txt",
        "code-audit\COM$superscriptOne.txt",
        "code-audit\COM$superscriptTwo.txt",
        "code-audit\COM$superscriptThree.txt",
        "code-audit\LPT$superscriptOne.txt",
        "code-audit\LPT$superscriptTwo.txt",
        "code-audit\LPT$superscriptThree.txt"
    )) {
        $specialPathManifest = [ordered]@{
            version = 1
            files = @{ $invalidPath = ("0" * 64) }
        } | ConvertTo-Json -Depth 5
        Set-Content -LiteralPath $manifestPath -Value $specialPathManifest -Encoding UTF8

        $specialPathRejected = $false
        try {
            & $installer -Force -TargetRoot $targetRoot
        }
        catch {
            if ($_.Exception.Message -match "Invalid Windows path component|Reserved Windows device name") {
                $specialPathRejected = $true
            }
            else {
                throw
            }
        }
        if (-not $specialPathRejected) {
            throw "Installer accepted an invalid Windows path component: $invalidPath"
        }
    }

    Write-Host "Installer tests passed: copy, reinstall, user-file preservation, force-update, stale-file cleanup, exception recovery, forced-process-termination recovery, legacy v1 recovery, file and manifest backup preflight and integrity checks, concurrent-run locking and manifest path validation."
}
finally {
    if (Test-Path -LiteralPath $sourceLinkedDir) {
        Remove-Item -LiteralPath $sourceLinkedDir -Force
    }
    if (Test-Path -LiteralPath $sourceLinkTarget) {
        Remove-Item -LiteralPath $sourceLinkTarget -Recurse -Force
    }
    if (Test-Path -LiteralPath $invalidSourceDir) {
        Remove-Item -LiteralPath $invalidSourceDir -Recurse -Force
    }
    if (Test-Path -LiteralPath $targetRoot) {
        Remove-Item -LiteralPath $targetRoot -Recurse -Force
    }
    if (Test-Path -LiteralPath $lockLinkTargetRoot) {
        Remove-Item -LiteralPath $lockLinkTargetRoot -Recurse -Force
    }
    if (Test-Path -LiteralPath $lockLinkTargetFile) {
        Remove-Item -LiteralPath $lockLinkTargetFile -Force
    }
    if (Test-Path -LiteralPath $outsideFile) {
        Remove-Item -LiteralPath $outsideFile -Force
    }
    if (Test-Path -LiteralPath $linkedParent) {
        Remove-Item -LiteralPath $linkedParent -Force
    }
    if (Test-Path -LiteralPath $realParent) {
        Remove-Item -LiteralPath $realParent -Recurse -Force
    }
    if (Test-Path -LiteralPath $rollbackRoot) {
        Remove-Item -LiteralPath $rollbackRoot -Recurse -Force
    }
}
