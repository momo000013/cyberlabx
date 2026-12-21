<#
.SYNOPSIS
    Reports the size, item count and last logon of every mailbox.

.DESCRIPTION
    Read-only. Works in the Exchange Management Shell (on-premises) and with
    Exchange Online PowerShell. Sizes are converted to MB from the "(n bytes)" part
    of TotalItemSize, which works for both live and deserialized objects.
    On large organisations this takes time: run it outside business hours or
    limit it with -Database.

    Requirements:
    Exchange Management Shell, or the ExchangeOnlineManagement module (Connect-ExchangeOnline).
    View-Only Recipients role or higher.

.EXAMPLE
    .\Get-ClxMailboxSizes.ps1

.EXAMPLE
    .\Get-ClxMailboxSizes.ps1 -Database MBX-DB01 -OutFile C:\Reports\sizes.csv

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding()]
param(
    [string] $Database,                                    # optional, on-premises only
    [string] $OutFile = "$env:TEMP\clx-mailbox-sizes.csv"
)

function ConvertTo-MB([string] $size) {
    # "1.5 GB (1,610,612,736 bytes)" -> 1536
    if ($size -match '\(([\d,\.\s'']+) bytes\)') { return [math]::Round(([double]($matches[1] -replace '[^\d]', '')) / 1MB, 1) }
    return $null
}

$params = @{ ResultSize = 'Unlimited' }
if ($Database) { $params.Database = $Database }

$report = Get-Mailbox @params | ForEach-Object {
    $st = Get-MailboxStatistics -Identity $_.Identity -WarningAction SilentlyContinue
    [pscustomobject]@{
        DisplayName   = $_.DisplayName
        Address       = $_.PrimarySmtpAddress
        Type          = $_.RecipientTypeDetails
        Database      = $_.Database
        SizeMB        = ConvertTo-MB ([string]$st.TotalItemSize)
        DeletedMB     = ConvertTo-MB ([string]$st.TotalDeletedItemSize)
        Items         = $st.ItemCount
        LastLogonTime = $st.LastLogonTime
    }
}

$report | Sort-Object SizeMB -Descending | Select-Object -First 20 | Format-Table -AutoSize
$report | Export-Csv $OutFile -NoTypeInformation -Encoding UTF8
Write-Host "$($report.Count) mailbox(es). Report: $OutFile"
