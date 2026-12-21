<#
.SYNOPSIS
    Builds an .iso image from folders and files with the Windows built-in IMAPI2 engine, without third-party tools.

.DESCRIPTION
    Creates one new file (the .iso). Handy to hand scripts, drivers or tools to a VM that has
    no network yet: mount the ISO in the hypervisor and the guest sees a CD/DVD drive.
    - Each -Source folder is added at the root of the image with its own name,
      unless -ContentOnly, which adds what is inside the folder.
    - -BootFile makes the image bootable (for example efisys.bin or etfsboot.com from the
      Windows ADK). Media type stays DVD+R dual layer by default, which allows up to ~8.5 GB.
    - The image stream is copied to disk by a small C# helper compiled on the fly with
      Add-Type. It uses Marshal instead of 'unsafe' pointers, so no /unsafe compiler switch.
    ISO 9660, Joliet and UDF are all written, so long file names work on Windows and Linux.

    Requirements:
    Windows (IMAPI2FS COM objects ship with Windows). Windows PowerShell 5.1 or PowerShell 7 on Windows.

.EXAMPLE
    .\New-ClxIsoFile.ps1 -Source C:\Tools, C:\Drivers -Path C:\Temp\clx-tools.iso -Title CLX_TOOLS

.EXAMPLE
    .\New-ClxIsoFile.ps1 -Source C:\WinPE\media -ContentOnly -BootFile C:\WinPE\fwfiles\efisys.bin -Path C:\Temp\winpe.iso

.NOTES
    CyberLabX · https://cyberlabx.ch · Provided as is: test it before using it in production.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)] [string[]] $Source,
    [Parameter(Mandatory)] [string]   $Path,
    [string] $Title = ('CLX_' + (Get-Date -Format 'yyyyMMdd')),
    [string] $BootFile,
    [switch] $ContentOnly,
    [switch] $Force
)

if ((Test-Path -LiteralPath $Path) -and -not $Force) { throw "$Path exists. Use -Force to overwrite." }

# IMAPI_MEDIA_PHYSICAL_TYPE 13 = DVD+R dual layer. File systems: 1 ISO9660 + 2 Joliet + 4 UDF
$img = New-Object -ComObject IMAPI2FS.MsftFileSystemImage
$img.VolumeName = $Title.Substring(0, [math]::Min(32, $Title.Length))
$img.ChooseImageDefaultsForMediaType(13)
$img.FileSystemsToCreate = 7

if ($BootFile) {
    $stream = New-Object -ComObject ADODB.Stream
    $stream.Type = 1; $stream.Open(); $stream.LoadFromFile((Resolve-Path -LiteralPath $BootFile).ProviderPath)
    $boot = New-Object -ComObject IMAPI2FS.BootOptions
    $boot.AssignBootImage($stream)
    $img.BootImageOptions = $boot
}

foreach ($s in $Source) {
    $item = Get-Item -LiteralPath $s -ErrorAction Stop
    if ($item.PSIsContainer -and $ContentOnly) {
        $img.Root.AddTree($item.FullName, $false)          # $false = add the content, not the folder itself
    } elseif ($item.PSIsContainer) {
        $img.Root.AddTree($item.FullName, $true)
    } else {
        $fs = New-Object -ComObject ADODB.Stream
        $fs.Type = 1; $fs.Open(); $fs.LoadFromFile($item.FullName)
        $img.Root.AddFile($item.Name, $fs)
    }
    Write-Verbose "Added $($item.FullName)"
}

if (-not $PSCmdlet.ShouldProcess($Path, 'Write ISO image')) { return }
$result = $img.CreateResultImage()

if (-not ('ClxIsoWriter' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Runtime.InteropServices.ComTypes;
public static class ClxIsoWriter {
    // Copies the IMAPI image stream to a file, block by block
    public static void Save(object image, string path, int blockSize, int totalBlocks) {
        IStream src = (IStream)image;
        byte[] buf = new byte[blockSize];
        IntPtr read = Marshal.AllocHGlobal(sizeof(int));
        try {
            using (FileStream dst = File.Create(path)) {
                for (int i = 0; i < totalBlocks; i++) {
                    src.Read(buf, blockSize, read);
                    dst.Write(buf, 0, Marshal.ReadInt32(read));
                }
            }
        } finally { Marshal.FreeHGlobal(read); }
    }
}
'@
}
[ClxIsoWriter]::Save($result.ImageStream, $Path, $result.BlockSize, $result.TotalBlocks)
$size = [math]::Round((Get-Item -LiteralPath $Path).Length / 1MB, 1)
Write-Host "Created $Path ($size MB)" -ForegroundColor Green
