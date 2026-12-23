<#
.SYNOPSIS
    Audits the certificate templates of an Active Directory Certificate Services (AD CS) environment for the risky settings behind ESC1, ESC2 and ESC4.

.DESCRIPTION
    Read-only. Reads every certificate template from the Configuration partition of Active Directory
    and checks, for each one:
    - Supply in the request: the requester chooses the subject (msPKI-Certificate-Name-Flag 0x1)
      or the subject alternative name (0x10000).
    - Logon EKUs: Client Authentication (1.3.6.1.5.5.7.3.2) or Smart Card Logon (1.3.6.1.4.1.311.20.2.2).
      A template without any EKU is flagged for review.
    - Approval: manager approval (msPKI-Enrollment-Flag 0x2) and authorized signatures (msPKI-RA-Signature).
    - The flag 0x80000 (CT_FLAG_NO_SECURITY_EXTENSION), which leaves the SID security extension out.
    - Who can enroll: the Enroll right (0e10c968-78fb-11d2-90d4-00c04f79dc55) for broad groups
      (Everyone, Authenticated Users, BUILTIN\Users, Domain Users, Domain Computers).
    - Who can write: broad groups with Write property, Write DACL, Write owner or Full control (ESC4).
    - On which CAs the template is published (pKIEnrollmentService, attribute certificateTemplates).
    The Level column is a hint for review, not a verdict: HIGH is the ESC1 pattern (supply in request,
    logon EKU, broad enrollment, no approval, published) or a template that broad groups can write.
    The script does not check Any Purpose or Certificate Request Agent templates (ESC2, ESC3), CA flags
    (ESC6), CA rights (ESC7) or web enrollment (ESC8). Review those by hand.

    Requirements:
    ActiveDirectory module (RSAT). Read access to the Configuration partition (any domain user has it).

.EXAMPLE
    .\Get-ClxAdcsTemplateAudit.ps1

.EXAMPLE
    .\Get-ClxAdcsTemplateAudit.ps1 -OutFile C:\Temp\templates.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $OutFile = "$env:TEMP\clx-adcs-template-audit.csv"
)

Import-Module ActiveDirectory -ErrorAction Stop

$authEkus   = @('1.3.6.1.5.5.7.3.2', '1.3.6.1.4.1.311.20.2.2')   # Client Authentication, Smart Card Logon
$enrollGuid = [guid]'0e10c968-78fb-11d2-90d4-00c04f79dc55'        # Certificate-Enrollment extended right
$writeMask  = 32 + 262144 + 524288                                # WriteProperty, WriteDacl, WriteOwner (Full control includes them)

$configNc = (Get-ADRootDSE).configurationNamingContext
$pki      = "CN=Public Key Services,CN=Services,$configNc"
$domSid   = (Get-ADDomain).DomainSID.Value
$broad    = @('S-1-1-0', 'S-1-5-11', 'S-1-5-32-545', "$domSid-513", "$domSid-515")

# Which CA publishes which template
$published = @{}
Get-ADObject -SearchBase "CN=Enrollment Services,$pki" -LDAPFilter '(objectClass=pKIEnrollmentService)' -Properties certificateTemplates, dNSHostName | ForEach-Object {
    $ca = if ($_.dNSHostName) { $_.dNSHostName } else { $_.Name }
    foreach ($t in $_.certificateTemplates) {
        if (-not $published.ContainsKey($t)) { $published[$t] = @() }
        $published[$t] += $ca
    }
}

function Get-SidString($identity) {
    try { $identity.Translate([System.Security.Principal.SecurityIdentifier]).Value } catch { $null }
}

$props = 'displayName', 'msPKI-Certificate-Name-Flag', 'msPKI-Enrollment-Flag', 'msPKI-RA-Signature',
         'msPKI-Template-Schema-Version', 'pKIExtendedKeyUsage', 'msPKI-Certificate-Application-Policy'

$report = Get-ADObject -SearchBase "CN=Certificate Templates,$pki" -LDAPFilter '(objectClass=pKICertificateTemplate)' -Properties $props | ForEach-Object {
    $t        = $_
    $nameFlag = [int64]$t.'msPKI-Certificate-Name-Flag'
    $enrFlag  = [int64]$t.'msPKI-Enrollment-Flag'
    $raSig    = [int]$t.'msPKI-RA-Signature'
    $ekus     = @(@($t.pKIExtendedKeyUsage) + @($t.'msPKI-Certificate-Application-Policy') | Where-Object { $_ } | Select-Object -Unique)

    $suppliesSubject = ($nameFlag -band 0x1) -ne 0
    $suppliesSan     = ($nameFlag -band 0x10000) -ne 0
    $hasAuthEku      = @($ekus | Where-Object { $authEkus -contains $_ }).Count -gt 0
    $noEku           = $ekus.Count -eq 0
    $approval        = (($enrFlag -band 0x2) -ne 0) -or ($raSig -gt 0)
    $noSidExt        = ($enrFlag -band 0x80000) -ne 0

    # Who can enroll or write: only broad groups matter here
    $enrollBy = @(); $writeBy = @()
    $acl = Get-Acl -Path "AD:$($t.DistinguishedName)"
    foreach ($r in $acl.Access) {
        if ("$($r.AccessControlType)" -ne 'Allow') { continue }
        $sid = Get-SidString $r.IdentityReference
        if (-not $sid -or $broad -notcontains $sid) { continue }
        $rights = [int]$r.ActiveDirectoryRights
        $name   = "$($r.IdentityReference)"
        $isExt  = ($rights -band 256) -ne 0
        if ($isExt -and ([guid]$r.ObjectType -eq $enrollGuid -or [guid]$r.ObjectType -eq [guid]::Empty)) { $enrollBy += $name }
        if ($rights -band $writeMask) { $writeBy += $name }
    }
    $enrollBy = @($enrollBy | Select-Object -Unique); $writeBy = @($writeBy | Select-Object -Unique)

    $cas = @($published[$t.Name])
    $find = @()
    if ($suppliesSubject) { $find += 'Supply in request (subject)' }
    if ($suppliesSan)     { $find += 'Supply in request (SAN)' }
    if ($hasAuthEku)      { $find += 'Logon EKU' }
    if ($noEku)           { $find += 'No EKU (review)' }
    if ($noSidExt)        { $find += 'No SID security extension' }
    if ($enrollBy)        { $find += 'Broad enrollment' }
    if ($writeBy)         { $find += 'Broad write access (ESC4)' }
    if (-not $approval)   { $find += 'No approval' }
    if (-not $cas)        { $find += 'Not published' }

    $esc1 = ($suppliesSubject -or $suppliesSan) -and $hasAuthEku -and $enrollBy -and (-not $approval) -and $cas
    $level = 'OK'
    if ($esc1 -or $writeBy) { $level = 'HIGH' }
    elseif ((($suppliesSubject -or $suppliesSan) -and $hasAuthEku) -or ($noEku -and $enrollBy -and $cas) -or ($noSidExt -and $hasAuthEku)) { $level = 'REVIEW' }

    [pscustomobject]@{
        Level         = $level
        Template      = $t.Name
        DisplayName   = $t.displayName
        SchemaVersion = $t.'msPKI-Template-Schema-Version'
        PublishedOn   = ($cas -join ' ')
        EnrollBroad   = ($enrollBy -join '; ')
        WriteBroad    = ($writeBy -join '; ')
        Findings      = ($find -join '; ')
        EKUs          = ($ekus -join ' ')
    }
}

if (-not $report) { Write-Host "No certificate templates found." -ForegroundColor Yellow; return }
$order = @{ HIGH = 0; REVIEW = 1; OK = 2 }
$report = $report | Sort-Object @{ Expression = { $order[$_.Level] } }, Template
$report | Format-Table Level, Template, PublishedOn, EnrollBroad, Findings -AutoSize -Wrap
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
$high = @($report | Where-Object Level -eq 'HIGH').Count
Write-Host "$($report.Count) templates, $high HIGH. Report: $OutFile" -ForegroundColor $(if ($high) { 'Yellow' } else { 'Green' })
