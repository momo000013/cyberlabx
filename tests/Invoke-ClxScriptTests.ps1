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
Write-Host "Find-ClxAdObject.ps1"
& {
    function Import-Module { }
    function Get-ADObject { param($LDAPFilter, $Properties, $SearchBase) $global:clxFilter = $LDAPFilter }
    & "$ps/Find-ClxAdObject.ps1" -Text 'a*b(c)\d' -OutFile (New-TempCsv) *> $null
    Assert ($global:clxFilter -like '*(sAMAccountName=*a\2ab\28c\29\5cd*)*') "search text is LDAP-escaped (RFC 4515)"
    Assert ($global:clxFilter -notlike '*a*b(c)*') "raw special characters never reach the filter"
}

# ---------------------------------------------------------------------------
Write-Host "New-ClxPassword.ps1"
& {
    $pw = @(& "$ps/New-ClxPassword.ps1" -Length 24 -Count 50 6> $null)
    Assert ($pw.Count -eq 50) "50 passwords generated"
    Assert (-not ($pw | Where-Object { $_.Length -ne 24 })) "every password has the requested length"
    Assert (-not ($pw | Where-Object { $_ -cnotmatch '[a-z]' -or $_ -cnotmatch '[A-Z]' -or $_ -notmatch '\d' -or $_ -notmatch '[^A-Za-z0-9]' })) "each has lower, upper, digit and symbol"
    Assert (-not ($pw | Where-Object { $_ -cmatch '[0O1lI|]' })) "no ambiguous characters by default"
    Assert (@($pw | Select-Object -Unique).Count -eq 50) "no repeats"
}

# ---------------------------------------------------------------------------
Write-Host "Compare-ClxFolders.ps1"
& {
    $a = Join-Path ([IO.Path]::GetTempPath()) ("clx-a-" + [guid]::NewGuid()); $b = Join-Path ([IO.Path]::GetTempPath()) ("clx-b-" + [guid]::NewGuid())
    New-Item -ItemType Directory $a, $b, "$a/sub", "$b/sub" | Out-Null
    'same' | Set-Content "$a/same.txt"; 'same' | Set-Content "$b/same.txt"
    'v1'   | Set-Content "$a/sub/changed.txt"; 'v2' | Set-Content "$b/sub/changed.txt"
    'x'    | Set-Content "$a/only-ref.txt"; 'y' | Set-Content "$b/only-target.txt"
    $csv = New-TempCsv
    & "$ps/Compare-ClxFolders.ps1" -Reference $a -Target $b -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 3) "identical files are hidden"
    Assert (($r | Where-Object State -eq 'Different').File -match 'changed\.txt$') "changed file detected by hash"
    Assert (($r | Where-Object State -eq 'Missing').File -eq 'only-ref.txt') "missing file detected"
    Assert (($r | Where-Object State -eq 'Extra').File -eq 'only-target.txt') "extra file detected"
    Remove-Item $a, $b -Recurse -Force
}

# ---------------------------------------------------------------------------
Write-Host "Find-ClxDuplicateFiles.ps1"
& {
    $d = Join-Path ([IO.Path]::GetTempPath()) ("clx-dup-" + [guid]::NewGuid()); New-Item -ItemType Directory $d, "$d/x" | Out-Null
    $blob = 'A' * 2048
    $blob | Set-Content "$d/one.bin" -NoNewline; $blob | Set-Content "$d/x/two.bin" -NoNewline
    ('B' * 2048) | Set-Content "$d/same-size-other.bin" -NoNewline
    $csv = New-TempCsv
    & "$ps/Find-ClxDuplicateFiles.ps1" -Path $d -MinSizeKB 1 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 2 -and @($r.Group | Select-Object -Unique).Count -eq 1) "one set of two identical files"
    Assert (-not ($r.Path -match 'same-size-other')) "same size but different content is not a duplicate"
    Remove-Item $d -Recurse -Force
}

# ---------------------------------------------------------------------------
Write-Host "Export-ClxServerLists.ps1"
& {
    $d = Join-Path ([IO.Path]::GetTempPath()) ("clx-sl-" + [guid]::NewGuid()); New-Item -ItemType Directory $d | Out-Null
    @'
Name,Environment,Application,Retired
clx-ex01,PROD,Mail,no
CLX-EX02 ,PROD,Mail,no
clx-sql01,PROD,ERP,no
clx-test01,TEST,ERP,no
clx-old01,PROD,ERP,yes
'@ | Set-Content "$d/inv.csv"
    & "$ps/Export-ClxServerLists.ps1" -Csv "$d/inv.csv" -OutFolder "$d/servers" -Confirm:$false *> $null
    $all = Get-Content "$d/servers/all.txt"
    Assert ($all.Count -eq 4) "retired servers are skipped"
    Assert ('CLX-EX02' -in $all) "names are trimmed and upper-cased"
    Assert ((Get-Content "$d/servers/PROD/Mail/servers.txt").Count -eq 2) "one list per environment and application"
    Assert ((Get-Content "$d/servers/PROD/servers.txt").Count -eq 3) "one list per environment"
    Remove-Item $d -Recurse -Force
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxLogonEvents.ps1"
& {
    function New-Evt($id, $data) {
        $x = '<Event xmlns="http://schemas.microsoft.com/win/2004/08/events/event"><EventData>' +
             (($data.GetEnumerator() | ForEach-Object { "<Data Name=""$($_.Key)"">$($_.Value)</Data>" }) -join '') + '</EventData></Event>'
        $o = [pscustomobject]@{ Id = $id; TimeCreated = Get-Date }
        $o | Add-Member ScriptMethod ToXml ([scriptblock]::Create("'$x'")) -PassThru
    }
    function Get-WinEvent { param($ComputerName, $MaxEvents, $ErrorAction, $FilterHashtable)
        New-Evt 4625 @{ TargetUserName = 'j.doe'; TargetDomainName = 'CLX'; LogonType = 3; IpAddress = '10.10.5.9'; SubStatus = '0xc000006a'; Status = '0xc000006d' }
        New-Evt 4624 @{ TargetUserName = 'CLX-EX01$'; TargetDomainName = 'CLX'; LogonType = 3; IpAddress = '10.10.1.2' }
        New-Evt 4624 @{ TargetUserName = 'clx.admin'; TargetDomainName = 'CLX'; LogonType = 10; IpAddress = '10.10.5.20' } }
    $csv = New-TempCsv
    & "$ps/Get-ClxLogonEvents.ps1" -ComputerName CLX-DC01 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 2) "machine accounts are left out"
    Assert (($r | Where-Object Result -eq 'Failed').Reason -eq 'Wrong password (0xc000006a)') "4625 sub-status is translated"
    $csv2 = New-TempCsv
    & "$ps/Get-ClxLogonEvents.ps1" -ComputerName CLX-DC01 -LogonType 10 -OutFile $csv2 *> $null
    Assert (@(Import-Csv $csv2).Count -eq 1) "-LogonType 10 keeps only RDP logons"
}

# ---------------------------------------------------------------------------
Write-Host "Test-ClxMailDnsRecords.ps1"
& {
    function Resolve-DnsName { param($Name, $Type, $Server, $ErrorAction)
        if ($Type -eq 'MX') { return [pscustomobject]@{ NameExchange = 'mail.cyberlabx.lab'; Preference = 10 } }
        switch ($Name) {
            'cyberlabx.lab' { [pscustomobject]@{ Strings = @('v=spf1 mx ', '-all') } }
            '_dmarc.cyberlabx.lab' { [pscustomobject]@{ Strings = @('v=DMARC1; p=none') } }
            's1._domainkey.cyberlabx.lab' { [pscustomobject]@{ Strings = @('v=DKIM1; k=rsa; p=MIIB') } }
        } }
    $csv = New-TempCsv
    & "$ps/Test-ClxMailDnsRecords.ps1" -Domain cyberlabx.lab -Selector s1, s2 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (($r | Where-Object Check -eq 'SPF').Level -eq 'OK') "a split SPF record ending in -all is OK"
    Assert (@($r | Where-Object { $_.Check -eq 'DMARC' -and $_.Level -eq 'WARN' }).Count -eq 2) "p=none without rua gives two warnings"
    Assert (($r | Where-Object Check -eq 'DKIM s1').Level -eq 'OK' -and ($r | Where-Object Check -eq 'DKIM s2').Level -eq 'FAIL') "DKIM selectors are checked one by one"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxEntraAudit.ps1"
& {
    function Get-MgContext { [pscustomobject]@{ Account = 'clx.admin@cyberlabx.lab' } }
    function Get-MgDirectoryRole { param([switch]$All)
        [pscustomobject]@{ Id = '1'; DisplayName = 'Global Administrator' }
        [pscustomobject]@{ Id = '2'; DisplayName = 'Directory Readers' } }
    function Get-MgDirectoryRoleMember { param($DirectoryRoleId, [switch]$All)
        [pscustomobject]@{ AdditionalProperties = @{ displayName = 'CLX Admin'; userPrincipalName = 'clx.admin@cyberlabx.lab'; '@odata.type' = '#microsoft.graph.user' } } }
    function Get-MgReportAuthenticationMethodUserRegistrationDetail { param([switch]$All)
        [pscustomobject]@{ UserPrincipalName = 'a@cyberlabx.lab'; IsMfaRegistered = $false; IsAdmin = $false }
        [pscustomobject]@{ UserPrincipalName = 'b@cyberlabx.lab'; IsMfaRegistered = $true; IsAdmin = $true } }
    function Get-MgIdentityConditionalAccessPolicy { param([switch]$All) [pscustomobject]@{ DisplayName = 'CA-MFA'; State = 'enabled' } }
    $d = Join-Path ([IO.Path]::GetTempPath()) ([guid]::NewGuid()); New-Item -ItemType Directory $d | Out-Null
    & "$ps/Get-ClxEntraAudit.ps1" -OutFolder $d *> $null
    $a = @(Import-Csv "$d/clx-entra-admins.csv"); $n = @(Import-Csv "$d/clx-entra-no-mfa.csv")
    Assert ($a.Count -eq 1 -and $a[0].Role -eq 'Global Administrator' -and $a[0].Type -eq 'user') "only administrator roles are listed"
    Assert ($n.Count -eq 1 -and $n[0].UserPrincipalName -eq 'a@cyberlabx.lab') "only users without MFA are listed"
    Remove-Item $d -Recurse -Force
}

# ---------------------------------------------------------------------------
Write-Host "Test-ClxTlsCertificate.ps1"
& {
    $csv = New-TempCsv
    $pwshExe = (Get-Process -Id $PID).Path
    & $pwshExe -NoProfile -File "$ps/Test-ClxTlsCertificate.ps1" -Target '127.0.0.1:1' -TimeoutMs 2000 -OutFile $csv *> $null
    Assert ($LASTEXITCODE -eq 2) "an unreachable target is a FAIL (exit code 2)"
    $global:LASTEXITCODE = 0
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxAdcsTemplateAudit.ps1"
& {
    function Import-Module { }
    function Get-ADRootDSE { [pscustomobject]@{ configurationNamingContext = 'CN=Configuration,DC=cyberlabx,DC=lab' } }
    function Get-ADDomain { [pscustomobject]@{ DomainSID = [pscustomobject]@{ Value = 'S-1-5-21-1-2-3' } } }
    function Get-ADObject { param($SearchBase, $LDAPFilter, $Properties)
        if ($SearchBase -like 'CN=Enrollment Services*') {
            [pscustomobject]@{ Name = 'CLX-CA01'; dNSHostName = 'clx-ca01.cyberlabx.lab'; certificateTemplates = @('CLX-Vuln', 'CLX-Writable', 'CLX-Safe') }
        } else {
            [pscustomobject]@{ Name = 'CLX-Vuln'; DistinguishedName = 'CN=CLX-Vuln'; displayName = 'Vuln'; 'msPKI-Certificate-Name-Flag' = 1; 'msPKI-Enrollment-Flag' = 0
                'msPKI-RA-Signature' = 0; 'msPKI-Template-Schema-Version' = 2; pKIExtendedKeyUsage = @('1.3.6.1.5.5.7.3.2'); 'msPKI-Certificate-Application-Policy' = $null }
            [pscustomobject]@{ Name = 'CLX-Writable'; DistinguishedName = 'CN=CLX-Writable'; displayName = 'Writable'; 'msPKI-Certificate-Name-Flag' = 0; 'msPKI-Enrollment-Flag' = 0
                'msPKI-RA-Signature' = 0; 'msPKI-Template-Schema-Version' = 2; pKIExtendedKeyUsage = @('1.3.6.1.5.5.7.3.2'); 'msPKI-Certificate-Application-Policy' = $null }
            [pscustomobject]@{ Name = 'CLX-Safe'; DistinguishedName = 'CN=CLX-Safe'; displayName = 'Safe'; 'msPKI-Certificate-Name-Flag' = 0; 'msPKI-Enrollment-Flag' = 0
                'msPKI-RA-Signature' = 0; 'msPKI-Template-Schema-Version' = 2; pKIExtendedKeyUsage = @('1.3.6.1.5.5.7.3.2'); 'msPKI-Certificate-Application-Policy' = $null }
        } }
    function Get-Acl { param($Path)
        # SecurityIdentifier is not available on Linux: a stand-in with the same Translate() call
        function New-Id($sid, $name) {
            $o = [pscustomobject]@{ Sid = $sid; Name = $name }
            $o | Add-Member ScriptMethod Translate { param($t) [pscustomobject]@{ Value = $this.Sid } }
            $o | Add-Member ScriptMethod ToString { $this.Name } -Force
            $o
        }
        $users = New-Id 'S-1-5-21-1-2-3-513' 'CLX\Domain Users'
        $admins = New-Id 'S-1-5-21-1-2-3-512' 'CLX\Domain Admins'
        $enroll = [guid]'0e10c968-78fb-11d2-90d4-00c04f79dc55'
        $rules = switch ($Path) {
            'AD:CN=CLX-Vuln'     { @([pscustomobject]@{ AccessControlType = 'Allow'; IdentityReference = $users; ActiveDirectoryRights = 256; ObjectType = $enroll }) }
            'AD:CN=CLX-Writable' { @([pscustomobject]@{ AccessControlType = 'Allow'; IdentityReference = $users; ActiveDirectoryRights = 983551; ObjectType = [guid]::Empty }) }
            default              { @([pscustomobject]@{ AccessControlType = 'Allow'; IdentityReference = $admins; ActiveDirectoryRights = 983551; ObjectType = [guid]::Empty }) }
        }
        [pscustomobject]@{ Access = $rules } }
    $csv = New-TempCsv
    & "$ps/Get-ClxAdcsTemplateAudit.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 3) "one row per template"
    Assert (($r | Where-Object Template -eq 'CLX-Vuln').Level -eq 'HIGH') "supply in request + logon EKU + Domain Users enroll is HIGH (ESC1 pattern)"
    Assert (($r | Where-Object Template -eq 'CLX-Writable').Level -eq 'HIGH') "Full control for Domain Users is HIGH (ESC4)"
    Assert (($r | Where-Object Template -eq 'CLX-Safe').Level -eq 'OK') "admin-only template is OK"
    Assert (($r | Where-Object Template -eq 'CLX-Vuln').PublishedOn -eq 'clx-ca01.cyberlabx.lab') "the publishing CA is listed"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxLapsReport.ps1"
& {
    function Import-Module { }
    function Get-ADRootDSE { [pscustomobject]@{ schemaNamingContext = 'CN=Schema,CN=Configuration,DC=cyberlabx,DC=lab' } }
    function Get-ADObject { param($SearchBase, $LDAPFilter, $ErrorAction) [pscustomobject]@{ Name = 'attr' } }
    function Get-ADComputer { param($Filter, $Properties, $SearchBase)
        $now = [datetime]::UtcNow
        function ConvertTo-FtUtc($days) { $now.AddDays($days).ToFileTimeUtc() }
        [pscustomobject]@{ Name = 'CLX-FS01'; DistinguishedName = 'CN=CLX-FS01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2025'; LastLogonDate = (Get-Date).AddDays(-1); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = (ConvertTo-FtUtc 10); 'ms-Mcs-AdmPwdExpirationTime' = $null }
        [pscustomobject]@{ Name = 'CLX-SQL01'; DistinguishedName = 'CN=CLX-SQL01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2022'; LastLogonDate = (Get-Date).AddDays(-1); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = $null; 'ms-Mcs-AdmPwdExpirationTime' = (ConvertTo-FtUtc 5) }
        [pscustomobject]@{ Name = 'CLX-RDS01'; DistinguishedName = 'CN=CLX-RDS01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2022'; LastLogonDate = (Get-Date).AddDays(-2); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = (ConvertTo-FtUtc -20); 'ms-Mcs-AdmPwdExpirationTime' = $null }
        [pscustomobject]@{ Name = 'CLX-EX01'; DistinguishedName = 'CN=CLX-EX01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2022'; LastLogonDate = (Get-Date).AddDays(-3); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = $null; 'ms-Mcs-AdmPwdExpirationTime' = $null }
        [pscustomobject]@{ Name = 'CLX-ESX01'; DistinguishedName = 'CN=CLX-ESX01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2019'; LastLogonDate = (Get-Date).AddDays(-4); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = (ConvertTo-FtUtc 3); 'ms-Mcs-AdmPwdExpirationTime' = (ConvertTo-FtUtc 3) }
        [pscustomobject]@{ Name = 'CLX-DC01'; DistinguishedName = 'CN=CLX-DC01,OU=Domain Controllers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2025'; LastLogonDate = (Get-Date).AddDays(-1); PrimaryGroupID = 516; 'msLAPS-PasswordExpirationTime' = $null; 'ms-Mcs-AdmPwdExpirationTime' = $null }
        [pscustomobject]@{ Name = 'CLX-OLD01'; DistinguishedName = 'CN=CLX-OLD01,OU=Servers,DC=cyberlabx,DC=lab'; OperatingSystem = 'Windows Server 2012 R2'; LastLogonDate = (Get-Date).AddDays(-300); PrimaryGroupID = 515; 'msLAPS-PasswordExpirationTime' = $null; 'ms-Mcs-AdmPwdExpirationTime' = $null } }
    $csv = New-TempCsv
    & "$ps/Get-ClxLapsReport.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 5) "domain controller and inactive computer are left out"
    Assert (($r | Where-Object Computer -eq 'CLX-FS01').LAPS -eq 'Windows LAPS') "Windows LAPS attribute is detected"
    Assert (($r | Where-Object Computer -eq 'CLX-SQL01').LAPS -eq 'Legacy LAPS') "legacy LAPS attribute is detected"
    Assert (($r | Where-Object Computer -eq 'CLX-EX01').LAPS -eq 'None') "no attribute is reported as None"
    Assert (($r | Where-Object Computer -eq 'CLX-ESX01').LAPS -eq 'Both') "both attributes are reported as Both"
    Assert (($r | Where-Object Computer -eq 'CLX-RDS01').Overdue -eq 'True') "expiration 20 days ago is overdue"
    Assert (($r | Where-Object Computer -eq 'CLX-FS01').Overdue -eq 'False') "future expiration is not overdue"
    $csv2 = New-TempCsv
    & "$ps/Get-ClxLapsReport.ps1" -IncludeDomainControllers -InactiveDays 0 -OutFile $csv2 *> $null
    Assert (@(Import-Csv $csv2).Count -eq 7) "switches include domain controllers and inactive computers"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxPathAudit.ps1"
& {
    function Get-ItemProperty { param($Path, $Name)
        [pscustomobject]@{ Path = 'C:\Early;C:\Windows\system32;C:\Windows;C:\Early2;C:\Windows\System32\WindowsPowerShell\v1.0\;C:\Late;C:\Gone;C:\Denied;C:\Children;' } }
    function Test-Path { param($LiteralPath) $LiteralPath -ne 'C:\Gone' }
    function Get-Acl { param($LiteralPath, $ErrorAction)
        if ($LiteralPath -eq 'C:\Denied') { throw 'Access denied' }
        function New-Id($sid, $name) {
            $o = [pscustomobject]@{ Sid = $sid; Name = $name }
            $o | Add-Member ScriptMethod Translate { param($t) [pscustomobject]@{ Value = $this.Sid } }
            $o | Add-Member ScriptMethod ToString { $this.Name } -Force
            $o
        }
        $users  = New-Id 'S-1-5-32-545' 'BUILTIN\Users'
        $domain = New-Id 'S-1-5-21-1-2-3-513' 'CLX\Domain Users'
        $admins = New-Id 'S-1-5-32-544' 'BUILTIN\Administrators'
        $rules = switch ($LiteralPath) {
            'C:\Early'    { [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'None'; FileSystemRights = 0x1301bf; IdentityReference = $users } }
            'C:\Early2'   { [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'None'; FileSystemRights = 0x1f01ff; IdentityReference = $domain } }
            'C:\Late'     { [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'None'; FileSystemRights = 0x1301bf; IdentityReference = $users } }
            'C:\Children' { [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'InheritOnly'; FileSystemRights = 0x1301bf; IdentityReference = $users } }
            default       { [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'None'; FileSystemRights = 0x1f01ff; IdentityReference = $admins }
                            [pscustomobject]@{ AccessControlType = 'Allow'; PropagationFlags = 'None'; FileSystemRights = 0x1200a9; IdentityReference = $users } }
        }
        [pscustomobject]@{ Access = @($rules) } }
    function Invoke-Command { param($ComputerName, $ScriptBlock, $ErrorAction)
        if ($ComputerName -eq 'CLX-DOWN') { throw 'WinRM unavailable' }
        & $ScriptBlock }
    $csv = New-TempCsv
    & "$ps/Get-ClxPathAudit.ps1" -ComputerName CLX-SRV01, CLX-DOWN -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 9) "one row per PATH folder, empty entries ignored, unreachable computer skipped"
    Assert (($r | Where-Object Folder -eq 'C:\Early').Level -eq 'HIGH') "writable folder before the Windows folders is HIGH"
    Assert (($r | Where-Object Folder -eq 'C:\Early2').Level -eq 'HIGH') "writable by Domain Users before the PowerShell folder is HIGH"
    Assert (($r | Where-Object Folder -eq 'C:\Late').Level -eq 'MEDIUM') "writable folder after the Windows folders is MEDIUM"
    Assert (($r | Where-Object Folder -eq 'C:\Gone').Level -eq 'CHECK') "missing folder is CHECK"
    Assert (($r | Where-Object Folder -eq 'C:\Denied').Level -eq 'CHECK') "unreadable permissions are CHECK, not OK"
    Assert (($r | Where-Object Folder -eq 'C:\Children').Level -eq 'OK') "inherit-only permission is not counted on the folder itself"
    Assert (($r | Where-Object Folder -eq 'C:\Windows').Level -eq 'OK') "read and execute for Users is OK"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxDfsrHealth.ps1"
& {
    function Import-Module { }
    function Get-DfsReplicationGroup { param($GroupName, [switch]$IncludeSysvol) [pscustomobject]@{ GroupName = 'Files'; State = 'Normal' } }
    function Get-DfsReplicatedFolder { param($GroupName) [pscustomobject]@{ FolderName = 'Finance'; State = 'Normal' } }
    function Get-DfsrMembership { param($GroupName)
        [pscustomobject]@{ ComputerName = 'CLX-FS01'; FolderName = 'Finance'; Enabled = $true; State = 'Normal'; ReadOnly = $false }
        [pscustomobject]@{ ComputerName = 'CLX-FS02'; FolderName = 'Finance'; Enabled = $true; State = 'Normal'; ReadOnly = $true }
        [pscustomobject]@{ ComputerName = 'CLX-FS03'; FolderName = 'Finance'; Enabled = $false; State = 'Normal'; ReadOnly = $false } }
    function Get-DfsrConnection { param($GroupName)
        [pscustomobject]@{ SourceComputerName = 'CLX-FS01'; DestinationComputerName = 'CLX-FS02'; Enabled = $true }
        [pscustomobject]@{ SourceComputerName = 'CLX-FS02'; DestinationComputerName = 'CLX-FS01'; Enabled = $true }
        [pscustomobject]@{ SourceComputerName = 'CLX-FS01'; DestinationComputerName = 'CLX-FS03'; Enabled = $false } }
    function Get-DfsrBacklog { param($GroupName, $FolderName, $SourceComputerName, $DestinationComputerName, $ErrorAction)
        if ($SourceComputerName -eq 'CLX-FS02') { throw 'RPC unavailable' }
        1..100 | ForEach-Object { [pscustomobject]@{ FileName = "f$_" } } }
    function Get-WinEvent { param($ComputerName, $FilterHashtable, $ErrorAction)
        if ($ComputerName -eq 'CLX-FS03') { throw 'The RPC server is unavailable' }
        if ($ComputerName -eq 'CLX-FS01') {
            [pscustomobject]@{ Id = 2213; TimeCreated = (Get-Date).AddDays(-1) }
            [pscustomobject]@{ Id = 2212; TimeCreated = (Get-Date).AddDays(-1) } } }
    $csv = New-TempCsv
    & "$ps/Get-ClxDfsrHealth.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (($r | Where-Object { $_.Check -eq 'Connection' -and $_.Status -eq 'FAIL' }).Count -eq 1) "disabled connection is FAIL"
    Assert (($r | Where-Object { $_.Check -eq 'Membership' -and $_.Computer -eq 'CLX-FS03' }).Status -eq 'WARN') "disabled membership is WARN"
    Assert ((($r | Where-Object { $_.Check -eq 'Membership' -and $_.Computer -eq 'CLX-FS02' }).Detail) -like '*read-only*') "read-only member is shown"
    $b = @($r | Where-Object Check -eq 'Backlog')
    Assert ($b.Count -eq 2) "backlog read for each enabled connection"
    Assert (($b | Where-Object Computer -eq 'CLX-FS02').Status -eq 'WARN') "backlog of 100 reaches the warning threshold"
    Assert ((($b | Where-Object Computer -eq 'CLX-FS02').Detail) -like '*or more*') "backlog of 100 is shown as 100 or more"
    Assert (($b | Where-Object Computer -eq 'CLX-FS01').Status -eq 'CHECK') "backlog error is CHECK, not OK"
    $e = @($r | Where-Object Check -eq 'Events')
    Assert (($e | Where-Object { $_.Computer -eq 'CLX-FS01' -and $_.Detail -like 'Event 2213*' }).Status -eq 'FAIL') "event 2213 is FAIL"
    Assert (($e | Where-Object { $_.Computer -eq 'CLX-FS01' -and $_.Detail -like 'Event 2212*' }).Status -eq 'WARN') "event 2212 is WARN"
    Assert (($e | Where-Object Computer -eq 'CLX-FS02').Status -eq 'OK') "member without events is OK"
    Assert (($e | Where-Object Computer -eq 'CLX-FS03').Status -eq 'CHECK') "unreachable member is CHECK"
    Assert ($r[0].Status -eq 'FAIL') "worst status first"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxHyperVReport.ps1"
& {
    function Import-Module { }
    function Get-VMHost { param($ComputerName, $ErrorAction)
        if ($ComputerName -eq 'CLX-HV02') { throw 'The WS-Management service cannot process the request' }
        [pscustomobject]@{ LogicalProcessorCount = 16; MemoryCapacity = 64GB } }
    function Get-VM { param($ComputerName, $ErrorAction)
        [pscustomobject]@{ Name = 'CLX-APP01'; State = 'Running'; Generation = 2; Version = '12.0'; ProcessorCount = 4; MemoryAssigned = 40GB; DynamicMemoryEnabled = $false; Uptime = [timespan]::FromDays(10) }
        [pscustomobject]@{ Name = 'CLX-APP02'; State = 'Running'; Generation = 2; Version = '12.0'; ProcessorCount = 8; MemoryAssigned = 20GB; DynamicMemoryEnabled = $true; Uptime = [timespan]::FromDays(2) }
        [pscustomobject]@{ Name = 'CLX-OLD01'; State = 'Off'; Generation = 1; Version = '9.0'; ProcessorCount = 2; MemoryAssigned = 0; DynamicMemoryEnabled = $false; Uptime = [timespan]::Zero } }
    function Get-VMSnapshot { param($VM, $ErrorAction)
        if ($VM.Name -eq 'CLX-APP01') {
            [pscustomobject]@{ Name = 'before-update'; CreationTime = (Get-Date).AddDays(-30) }
            [pscustomobject]@{ Name = 'second'; CreationTime = (Get-Date).AddDays(-2) } }
        if ($VM.Name -eq 'CLX-OLD01') { throw 'access denied' } }
    function Get-VMHardDiskDrive { param($VM, $ErrorAction)
        if ($VM.Name -eq 'CLX-APP01') { [pscustomobject]@{ Path = 'D:\\VMs\\CLX-APP01.vhdx' }; [pscustomobject]@{ Path = $null } }
        if ($VM.Name -eq 'CLX-APP02') { [pscustomobject]@{ Path = 'D:\\VMs\\CLX-APP02.vhdx' } } }
    function Get-VHD { param($Path, $ComputerName, $ErrorAction)
        if ($Path -like '*APP02*') { throw 'file not found' }
        [pscustomobject]@{ VhdType = 'Dynamic'; FileSize = 50GB; Size = 100GB } }
    function Get-VMReplication { param($VMName, $ComputerName, $ErrorAction)
        if ($VMName -eq 'CLX-APP01') { [pscustomobject]@{ ReplicationState = 'Replicating'; ReplicationHealth = 'Critical' } }
        elseif ($VMName -eq 'CLX-APP02') { [pscustomobject]@{ ReplicationState = 'NotApplicable'; ReplicationHealth = 'NotApplicable' } }
        else { throw 'not replicated' } }
    $csv = New-TempCsv
    & "$ps/Get-ClxHyperVReport.ps1" -ComputerName CLX-HV01, CLX-HV02 -CheckpointDays 7 -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert (($r | Where-Object { $_.Host -eq 'CLX-HV02' }).Status -eq 'CHECK') "unreachable host is CHECK"
    Assert (($r | Where-Object { $_.Check -eq 'Host' -and $_.Host -eq 'CLX-HV01' }).Status -eq 'WARN') "memory above 90 percent of the host is WARN"
    Assert ((($r | Where-Object { $_.Check -eq 'Host' -and $_.Host -eq 'CLX-HV01' }).Detail) -like '*12 virtual CPUs*') "virtual CPUs of running VMs are summed"
    Assert (($r | Where-Object { $_.Check -eq 'VM' }).Count -eq 3) "one VM row per VM"
    $c = @($r | Where-Object Check -eq 'Checkpoints')
    Assert ((($c | Where-Object VM -eq 'CLX-APP01').Status -eq 'WARN') -and (($c | Where-Object VM -eq 'CLX-APP01').Detail -like '2 checkpoint(s)*')) "old checkpoint is WARN with count"
    Assert (($c | Where-Object VM -eq 'CLX-APP02').Status -eq 'OK') "VM without checkpoint is OK"
    Assert (($c | Where-Object VM -eq 'CLX-OLD01').Status -eq 'CHECK') "checkpoint error is CHECK, not OK"
    $d = @($r | Where-Object Check -eq 'Disk')
    Assert (($d | Where-Object { $_.VM -eq 'CLX-APP01' -and $_.Detail -like '*Dynamic*file 50 GB, maximum 100 GB*' }).Count -eq 1) "disk type and sizes shown"
    Assert (($d | Where-Object { $_.VM -eq 'CLX-APP01' -and $_.Detail -like 'Physical disk*' }).Count -eq 1) "pass-through disk without path is handled"
    Assert (($d | Where-Object VM -eq 'CLX-APP02').Status -eq 'CHECK') "unreadable disk is CHECK"
    $p = @($r | Where-Object Check -eq 'Replica')
    Assert ($p.Count -eq 1 -and $p[0].Status -eq 'FAIL') "critical replica health is FAIL, disabled replication is not listed"
    Assert ($r[0].Status -eq 'FAIL') "worst status first"
}

# ---------------------------------------------------------------------------
Write-Host "Get-ClxM365MfaStatus.ps1"
& {
    function Get-MgContext { [pscustomobject]@{ Account = 'clx.admin@cyberlabx.lab' } }
    function Get-MgReportAuthenticationMethodUserRegistrationDetail { param([switch]$All)
        [pscustomobject]@{ UserPrincipalName = 'admin.nomfa@cyberlabx.lab'; UserDisplayName = 'A'; UserType = 'member'; IsAdmin = $true; IsMfaRegistered = $false; IsMfaCapable = $false; IsPasswordlessCapable = $false; MethodsRegistered = @(); UserPreferredMethodForSecondaryAuthentication = 'none'; LastUpdatedDateTime = [datetime]'2026-12-28' }
        [pscustomobject]@{ UserPrincipalName = 'user.nomfa@cyberlabx.lab'; UserDisplayName = 'B'; UserType = 'member'; IsAdmin = $false; IsMfaRegistered = $false; IsMfaCapable = $false; IsPasswordlessCapable = $false; MethodsRegistered = @('mobilePhone'); UserPreferredMethodForSecondaryAuthentication = 'none'; LastUpdatedDateTime = [datetime]'2026-12-28' }
        [pscustomobject]@{ UserPrincipalName = 'user.blocked@cyberlabx.lab'; UserDisplayName = 'C'; UserType = 'member'; IsAdmin = $false; IsMfaRegistered = $true; IsMfaCapable = $false; IsPasswordlessCapable = $false; MethodsRegistered = @('mobilePhone'); UserPreferredMethodForSecondaryAuthentication = 'sms'; LastUpdatedDateTime = [datetime]'2026-12-28' }
        [pscustomobject]@{ UserPrincipalName = 'user.ok@cyberlabx.lab'; UserDisplayName = 'D'; UserType = 'member'; IsAdmin = $false; IsMfaRegistered = $true; IsMfaCapable = $true; IsPasswordlessCapable = $true; MethodsRegistered = @('microsoftAuthenticatorPush', 'fido2'); UserPreferredMethodForSecondaryAuthentication = 'push'; LastUpdatedDateTime = [datetime]'2026-12-28' }
        [pscustomobject]@{ UserPrincipalName = 'guest_x#EXT#@cyberlabx.lab'; UserDisplayName = 'G'; UserType = 'guest'; IsAdmin = $false; IsMfaRegistered = $false; IsMfaCapable = $false; IsPasswordlessCapable = $false; MethodsRegistered = @(); UserPreferredMethodForSecondaryAuthentication = 'none'; LastUpdatedDateTime = [datetime]'2026-12-28' } }
    $csv = New-TempCsv
    & "$ps/Get-ClxM365MfaStatus.ps1" -OutFile $csv *> $null
    $r = @(Import-Csv $csv)
    Assert ($r.Count -eq 5) "one row per user"
    Assert ($r[0].Status -eq 'FAIL' -and $r[0].UserPrincipalName -eq 'admin.nomfa@cyberlabx.lab') "administrator without MFA is FAIL and first"
    Assert (($r | Where-Object UserPrincipalName -eq 'user.nomfa@cyberlabx.lab').Status -eq 'WARN') "user without MFA is WARN"
    Assert (($r | Where-Object UserPrincipalName -eq 'user.blocked@cyberlabx.lab').Status -eq 'WARN') "registered but not allowed by policy is WARN"
    $ok = $r | Where-Object UserPrincipalName -eq 'user.ok@cyberlabx.lab'
    Assert ($ok.Status -eq 'OK' -and $ok.Methods -eq 'microsoftAuthenticatorPush fido2' -and $ok.PasswordlessCapable -eq 'True') "registered and allowed is OK, methods listed"
    $csv2 = New-TempCsv
    & "$ps/Get-ClxM365MfaStatus.ps1" -MembersOnly -OutFile $csv2 *> $null
    $m = @(Import-Csv $csv2)
    Assert ($m.Count -eq 4 -and -not ($m | Where-Object UserType -eq 'guest')) "-MembersOnly leaves out guests"
}

# ---------------------------------------------------------------------------
Write-Host ""
if ($failed) { Write-Host "$failed test(s) failed" -ForegroundColor Red; exit 1 }
Write-Host "All tests passed" -ForegroundColor Green
