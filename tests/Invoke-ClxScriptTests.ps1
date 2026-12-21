<#
.SYNOPSIS
    Logic tests for the CyberLabX PowerShell scripts, with simulated AD, Exchange, DHCP, CIM and vCenter answers.

.DESCRIPTION
    Each test defines mock functions with the same names as the real cmdlets (functions take
    precedence over cmdlets in PowerShell), runs the script with a temporary CSV report, and checks
    the rows. This validates parameters, filtering, calculations and the CSV output.
    It does not replace a run against real systems in a lab.

    Run: pwsh -NoProfile -File tests/Invoke-ClxScriptTests.ps1
#>
$ErrorActionPreference = 'Stop'
$root   = Split-Path $PSScriptRoot -Parent
$ps     = Join-Path $root 'scripts/powershell'
$failed = 0

function Assert($cond, $msg) {
    if ($cond) { Write-Host "  [PASS] $msg" -ForegroundColor Green }
    else       { Write-Host "  [FAIL] $msg" -ForegroundColor Red; $script:failed++ }
}
function New-TempCsv { Join-Path ([IO.Path]::GetTempPath()) ("clx-test-" + [guid]::NewGuid() + ".csv") }

# ---------------------------------------------------------------------------
Write-Host "Test-ClxTcpPorts.ps1"
& {
    function Test-NetConnection { param($ComputerName, $Port, $WarningAction)
        [pscustomobject]@{ TcpTestSucceeded = ($Port -in 53, 389); RemoteAddress = '10.10.1.10' } }
    $csv = New-TempCsv
    & "$ps/Test-ClxTcpPorts.ps1" -ComputerName CLX-DC01 -Port 53, 389, 445 -OutFile $csv *> $null
    $r = Import-Csv $csv
    Assert ($r.Count -eq 3) "one row per port"
    Assert (($r | Where-Object Port -eq 445).Open -eq 'False') "445 reported closed"
    Assert (($r | Where-Object Port -eq 53).Open -eq 'True') "53 reported open"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxInactiveAdUsers.ps1"
& {
    function Import-Module { }
    function Get-ADDomain { [pscustomobject]@{ DistinguishedName = 'DC=cyberlabx,DC=lab' } }
    function New-TimeSpan { param($Days) [timespan]::FromDays($Days) }
    function Search-ADAccount { param([switch]$AccountInactive, [switch]$UsersOnly, $TimeSpan, $SearchBase)
        [pscustomobject]@{ SamAccountName = 'old.user'; Enabled = $true }
        [pscustomobject]@{ SamAccountName = 'disabled.user'; Enabled = $false } }
    function Get-ADUser { param([Parameter(ValueFromPipeline)]$Identity, $Properties)
        process { [pscustomobject]@{ SamAccountName = $Identity.SamAccountName; Name = 'Old User'; LastLogonDate = (Get-Date).AddDays(-200)
                  PasswordLastSet = (Get-Date).AddDays(-400); WhenCreated = (Get-Date).AddYears(-3); Description = ''
                  DistinguishedName = "CN=Old User,OU=Users,DC=cyberlabx,DC=lab" } } }
    $csv = New-TempCsv
    & "$ps/Get-ClxInactiveAdUsers.ps1" -Days 90 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1) "disabled accounts are excluded"
    Assert ($r[0].OU -eq 'OU=Users,DC=cyberlabx,DC=lab') "OU is extracted from the DN"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxPrivilegedGroupMembers.ps1"
& {
    function Import-Module { }
    function Get-ADForest { [pscustomobject]@{ RootDomain = 'cyberlabx.lab' } }
    function Get-ADDomain { param($Identity) [pscustomobject]@{ DomainSID = 'S-1-5-21-1-2-3'; PDCEmulator = 'CLX-DC01' } }
    function Get-ADGroup { param($Identity, $Server, $ErrorAction)
        switch ($Identity) { 'S-1-5-21-1-2-3-512' { [pscustomobject]@{ Name = 'Domain Admins' } }
                             'S-1-5-32-544'       { [pscustomobject]@{ Name = 'Administrators' } } } }
    function Get-ADGroupMember { param($Identity, [switch]$Recursive)
        if ($Identity.Name -eq 'Domain Admins') { [pscustomobject]@{ SamAccountName = 'clx.admin'; objectClass = 'user' } }
        else { [pscustomobject]@{ SamAccountName = 'clx.admin'; objectClass = 'user' }; [pscustomobject]@{ SamAccountName = 'CLX-SVC$'; objectClass = 'computer' } } }
    function Get-ADUser { param($Identity, $Properties) [pscustomobject]@{ Enabled = $true; LastLogonDate = Get-Date; PasswordLastSet = Get-Date } }
    $csv = New-TempCsv
    & "$ps/Get-ClxPrivilegedGroupMembers.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 3) "members of the groups that exist are listed, missing groups are skipped"
    Assert (($r | Where-Object Type -eq 'computer').Enabled -eq '') "computer members have no user properties"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxAdAccountHygiene.ps1"
& {
    function Import-Module { }
    function Get-ADUser { param($Filter, $Properties)
        [pscustomobject]@{ SamAccountName = 'svc.sql'; PasswordNeverExpires = $true; PasswordNotRequired = $false; DoesNotRequirePreAuth = $false; ServicePrincipalName = @('MSSQLSvc/CLX-SQL01'); AdminCount = 0 }
        [pscustomobject]@{ SamAccountName = 'krbtgt'; PasswordNeverExpires = $false; PasswordNotRequired = $false; DoesNotRequirePreAuth = $false; ServicePrincipalName = @('kadmin/changepw'); AdminCount = 1 }
        [pscustomobject]@{ SamAccountName = 'clean.user'; PasswordNeverExpires = $false; PasswordNotRequired = $false; DoesNotRequirePreAuth = $false; ServicePrincipalName = @(); AdminCount = 0 }
        [pscustomobject]@{ SamAccountName = 'asrep.user'; PasswordNeverExpires = $false; PasswordNotRequired = $true; DoesNotRequirePreAuth = $true; ServicePrincipalName = @(); AdminCount = 0 } }
    $csv = New-TempCsv
    & "$ps/Get-ClxAdAccountHygiene.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (-not ($r | Where-Object SamAccountName -eq 'clean.user')) "clean accounts are not reported"
    Assert (($r | Where-Object SamAccountName -eq 'svc.sql').Flags -match 'HasSPN') "SPN on a user account is flagged"
    Assert (($r | Where-Object SamAccountName -eq 'krbtgt').Flags -notmatch 'HasSPN') "krbtgt SPN is not flagged as Kerberoastable"
    Assert (($r | Where-Object SamAccountName -eq 'asrep.user').Flags -match 'NoKerberosPreAuth') "missing pre-auth is flagged"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxExpiringCertificates.ps1"
& {
    function Get-ChildItem { param($Path)
        $now = Get-Date
        [pscustomobject]@{ Subject = 'CN=soon'; Issuer = 'CN=CA'; NotAfter = $now.AddDays(10); HasPrivateKey = $true; Thumbprint = 'A1' }
        [pscustomobject]@{ Subject = 'CN=later'; Issuer = 'CN=CA'; NotAfter = $now.AddDays(300); HasPrivateKey = $true; Thumbprint = 'B2' }
        [pscustomobject]@{ Subject = 'CN=expired'; Issuer = 'CN=CA'; NotAfter = $now.AddDays(-5); HasPrivateKey = $true; Thumbprint = 'C3' } }
    function Invoke-Command { param($ComputerName, $ScriptBlock, $ArgumentList)
        & $ScriptBlock @ArgumentList | ForEach-Object { $_ | Add-Member PSComputerName 'CLX-EX01' -PassThru } }
    $csv = New-TempCsv
    & "$ps/Get-ClxExpiringCertificates.ps1" -ComputerName CLX-EX01 -Days 30 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1 -and $r[0].Subject -eq 'CN=soon') "only certificates expiring within 30 days, not already expired"
    & "$ps/Get-ClxExpiringCertificates.ps1" -ComputerName CLX-EX01 -Days 30 -IncludeExpired -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 2) "-IncludeExpired adds expired certificates"
    Assert ([int]($r | Where-Object Subject -eq 'CN=expired').DaysLeft -lt 0) "expired certificate has negative DaysLeft"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxDiskSpace.ps1"
& {
    function Get-CimInstance { param($ClassName, $Filter, $ComputerName, $ErrorAction)
        if ($ComputerName -eq 'CLX-DOWN') { throw "RPC server unavailable" }
        [pscustomobject]@{ DeviceID = 'C:'; VolumeName = 'OS'; Size = 100GB; FreeSpace = 5GB }
        [pscustomobject]@{ DeviceID = 'D:'; VolumeName = 'Data'; Size = 200GB; FreeSpace = 100GB } }
    $csv = New-TempCsv
    & "$ps/Get-ClxDiskSpace.ps1" -ComputerName CLX-SRV01, CLX-DOWN -MinFreePercent 10 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (($r | Where-Object Drive -eq 'C:').Status -eq 'LOW') "5% free is flagged LOW"
    Assert (($r | Where-Object Drive -eq 'D:').FreePercent -eq '50') "free percent computed"
    Assert (($r | Where-Object Computer -eq 'CLX-DOWN').Status -like 'ERROR*') "unreachable computer is reported, not fatal"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxStoppedAutoServices.ps1"
& {
    function Get-CimInstance { param($ClassName, $Filter, $ComputerName, $ErrorAction)
        [pscustomobject]@{ Name = 'MSExchangeTransport'; DisplayName = 'Transport'; State = 'Stopped'; ExitCode = 1067; StartName = 'LocalSystem' }
        [pscustomobject]@{ Name = 'gupdate'; DisplayName = 'Google Update'; State = 'Stopped'; ExitCode = 0; StartName = 'LocalSystem' } }
    $csv = New-TempCsv
    & "$ps/Get-ClxStoppedAutoServices.ps1" -ComputerName CLX-EX01 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1 -and $r[0].Name -eq 'MSExchangeTransport') "excluded services are ignored"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxDhcpScopeUsage.ps1"
& {
    function Import-Module { }
    function Get-DhcpServerv4Scope { param($ComputerName)
        [pscustomobject]@{ ScopeId = '10.10.20.0'; Name = 'USERS'; State = 'Active' }
        [pscustomobject]@{ ScopeId = '10.10.30.0'; Name = 'VOIP'; State = 'Active' } }
    function Get-DhcpServerv4ScopeStatistics { param($ComputerName)
        [pscustomobject]@{ ScopeId = '10.10.20.0'; InUse = 240; Free = 10; PercentageInUse = 96.0 }
        [pscustomobject]@{ ScopeId = '10.10.30.0'; InUse = 20; Free = 230; PercentageInUse = 8.0 } }
    $csv = New-TempCsv
    & "$ps/Get-ClxDhcpScopeUsage.ps1" -DhcpServer CLX-DHCP01 -WarnPercent 85 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (($r | Where-Object Name -eq 'USERS').Status -eq 'NEARLY FULL') "96% scope flagged"
    Assert (($r | Where-Object Name -eq 'VOIP').Status -eq 'OK') "8% scope OK"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxMailboxSizes.ps1"
& {
    function Get-Mailbox { param($ResultSize, $Database)
        [pscustomobject]@{ Identity = 'u1'; DisplayName = 'User One'; PrimarySmtpAddress = 'u1@cyberlabx.lab'; RecipientTypeDetails = 'UserMailbox'; Database = 'DB01' } }
    function Get-MailboxStatistics { param($Identity, $WarningAction)
        [pscustomobject]@{ TotalItemSize = '1.5 GB (1,610,612,736 bytes)'; TotalDeletedItemSize = '512 MB (536,870,912 bytes)'; ItemCount = 1200; LastLogonTime = Get-Date } }
    $csv = New-TempCsv
    & "$ps/Get-ClxMailboxSizes.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r[0].SizeMB -eq '1536') "TotalItemSize text converted to MB"
    Assert ($r[0].DeletedMB -eq '512') "deleted items converted to MB"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxMailboxPermissionAudit.ps1"
& {
    function Get-Mailbox { param($ResultSize)
        [pscustomobject]@{ Identity = 'shared'; DisplayName = 'Shared'; PrimarySmtpAddress = 'shared@cyberlabx.lab' } }
    function Get-MailboxPermission { param($Identity)
        [pscustomobject]@{ User = 'NT AUTHORITY\SELF'; AccessRights = @('FullAccess'); IsInherited = $false; Deny = $false }
        [pscustomobject]@{ User = 'CLX\clx.user'; AccessRights = @('FullAccess'); IsInherited = $false; Deny = $false }
        [pscustomobject]@{ User = 'CLX\Exchange Servers'; AccessRights = @('FullAccess'); IsInherited = $true; Deny = $false }
        [pscustomobject]@{ User = 'CLX\blocked'; AccessRights = @('FullAccess'); IsInherited = $false; Deny = $true } }
    $csv = New-TempCsv
    & "$ps/Get-ClxMailboxPermissionAudit.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1 -and $r[0].GrantedTo -eq 'CLX\clx.user') "only explicit, non-SELF, non-deny Full Access"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxMailForwardingAudit.ps1"
& {
    function Get-Mailbox { param($ResultSize)
        [pscustomobject]@{ Identity = 'a'; PrimarySmtpAddress = 'a@cyberlabx.lab'; ForwardingAddress = $null; ForwardingSmtpAddress = 'smtp:x@evil.example'; DeliverToMailboxAndForward = $true }
        [pscustomobject]@{ Identity = 'b'; PrimarySmtpAddress = 'b@cyberlabx.lab'; ForwardingAddress = $null; ForwardingSmtpAddress = $null; DeliverToMailboxAndForward = $false } }
    function Get-InboxRule { param($Mailbox, $WarningAction, $ErrorAction)
        if ($Mailbox -eq 'b') { [pscustomobject]@{ Name = 'rss'; Enabled = $true; ForwardTo = @('y@evil.example'); ForwardAsAttachmentTo = $null; RedirectTo = $null; DeleteMessage = $true } } }
    $csv = New-TempCsv
    & "$ps/Get-ClxMailForwardingAudit.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1) "without -IncludeInboxRules only mailbox forwarding"
    & "$ps/Get-ClxMailForwardingAudit.ps1" -IncludeInboxRules -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 2) "-IncludeInboxRules adds forwarding inbox rules"
    Assert (($r | Where-Object Source -eq 'Inbox rule').KeepCopy -eq 'False') "rule that deletes the message: no copy kept"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxOldSnapshots.ps1 (PowerCLI)"
& {
    function Import-Module { }
    function Get-Credential { param($Message) 'cred' }
    function Connect-VIServer { param($Server, $Credential, $ErrorAction) 'conn' }
    function Disconnect-VIServer { param($Server, $Confirm) $global:clxDisconnected = $true }
    function Get-VM { [pscustomobject]@{ Name = 'CLX-SRV01' } }
    function Get-Snapshot { param([Parameter(ValueFromPipeline)]$VM)
        process {
            [pscustomobject]@{ VM = $VM; Name = 'before-update'; Description = ''; Created = (Get-Date).AddDays(-20); SizeGB = 12.34 }
            [pscustomobject]@{ VM = $VM; Name = 'today'; Description = ''; Created = Get-Date; SizeGB = 0.5 } } }
    $global:clxDisconnected = $false
    $csv = New-TempCsv
    & "$ps/../powercli/Get-ClxOldSnapshots.ps1" -VCenter CLX-VC01 -Days 3 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 1 -and $r[0].Snapshot -eq 'before-update') "only snapshots older than 3 days"
    Assert ($global:clxDisconnected) "always disconnects from vCenter"
}

# ---------------------------------------------------------------------------
Write-Host ""
if ($failed) { Write-Host "$failed test(s) failed" -ForegroundColor Red; exit 1 }
Write-Host "All tests passed" -ForegroundColor Green
