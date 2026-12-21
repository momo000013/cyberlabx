<#
.SYNOPSIS
    Generates strong random passwords or passphrases with a cryptographic random generator.

.DESCRIPTION
    Read-only (it creates nothing on any system). Get-Random is not meant for secrets; this
    script uses System.Security.Cryptography.RandomNumberGenerator, with rejection sampling so
    every character has the same chance (no modulo bias).
    - Password mode: at least one lower, upper, digit and symbol; ambiguous characters
      (0 O o 1 l I |) are left out unless -AllowAmbiguous.
    - Passphrase mode: -Words random words from a word list file you give with -WordList
      (one word per line, for example the EFF large word list), joined with '-'.
    The entropy in bits is shown so you can compare options.
    Hand the password over through a password manager or a one-time secret link, never by e-mail.

    Requirements:
    Windows PowerShell 5.1 or PowerShell 7 (any OS).

.EXAMPLE
    .\New-ClxPassword.ps1 -Length 24 -Count 5

.EXAMPLE
    .\New-ClxPassword.ps1 -Passphrase -Words 6 -WordList .\eff_large_wordlist.txt

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(DefaultParameterSetName = 'Password')]
param(
    [Parameter(ParameterSetName = 'Password')] [ValidateRange(12, 128)] [int] $Length = 20,
    [Parameter(ParameterSetName = 'Password')] [switch] $NoSymbols,
    [Parameter(ParameterSetName = 'Password')] [switch] $AllowAmbiguous,
    [Parameter(ParameterSetName = 'Passphrase', Mandatory)] [switch] $Passphrase,
    [Parameter(ParameterSetName = 'Passphrase')] [ValidateRange(4, 12)] [int] $Words = 5,
    [Parameter(ParameterSetName = 'Passphrase', Mandatory)] [string] $WordList,
    [ValidateRange(1, 100)] [int] $Count = 1
)

$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()

# Uniform integer in [0, max) without modulo bias
function Get-RandomIndex([int] $max) {
    $b = New-Object byte[] 4
    $range = [int64][uint32]::MaxValue + 1          # 2^32 possible values
    $limit = $range - ($range % $max)               # largest multiple of $max below 2^32
    do { $rng.GetBytes($b); $v = [int64][BitConverter]::ToUInt32($b, 0) } while ($v -ge $limit)
    [int]($v % $max)
}

if ($Passphrase) {
    $list = Get-Content -LiteralPath $WordList | ForEach-Object { ($_ -split '\s+')[-1] } | Where-Object { $_ -match '^[\p{L}-]{3,}$' } | Select-Object -Unique
    $list = @($list)
    if ($list.Count -lt 1000) { Write-Warning "Only $($list.Count) words in the list: use a list of several thousand words." }
    $bits = [math]::Round($Words * [math]::Log($list.Count, 2), 1)
    1..$Count | ForEach-Object { (1..$Words | ForEach-Object { $list[(Get-RandomIndex $list.Count)] }) -join '-' }
    Write-Host "Entropy: about $bits bits per passphrase." -ForegroundColor DarkGray
    return
}

$lower = 'abcdefghijkmnpqrstuvwxyz'; $upper = 'ABCDEFGHJKLMNPQRSTUVWXYZ'; $digit = '23456789'; $symbol = '!#$%&*+-=?@^_~'
if ($AllowAmbiguous) { $lower += 'lo'; $upper += 'IO'; $digit += '01'; $symbol += '|' }
$sets = @($lower, $upper, $digit); if (-not $NoSymbols) { $sets += $symbol }
$all  = -join $sets
$bits = [math]::Round($Length * [math]::Log($all.Length, 2), 1)

1..$Count | ForEach-Object {
    # One character from each set, the rest from the full alphabet, then a Fisher-Yates shuffle
    $chars = New-Object System.Collections.Generic.List[char]
    foreach ($s in $sets) { $chars.Add($s[(Get-RandomIndex $s.Length)]) }
    while ($chars.Count -lt $Length) { $chars.Add($all[(Get-RandomIndex $all.Length)]) }
    for ($i = $chars.Count - 1; $i -gt 0; $i--) { $j = Get-RandomIndex ($i + 1); $t = $chars[$i]; $chars[$i] = $chars[$j]; $chars[$j] = $t }
    -join $chars
}
Write-Host "Entropy: about $bits bits per password." -ForegroundColor DarkGray
