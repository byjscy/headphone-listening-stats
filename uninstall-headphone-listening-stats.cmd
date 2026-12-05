@echo off
setlocal DisableDelayedExpansion
(goto) 2>nul & set "PROJECT_UNINSTALLER=%~f0" & "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$t=[IO.File]::ReadAllText($env:PROJECT_UNINSTALLER); $i=$t.IndexOf('# POWERSHELL BODY'+[char]10); if($i -lt 0){$t=$t.Replace(([string][char]13+[char]10),[string][char]10);$i=$t.IndexOf('# POWERSHELL BODY'+[char]10)}; if($i -lt 0){exit 1}; & ([scriptblock]::Create($t.Substring($i)))"
# POWERSHELL BODY
$ErrorActionPreference = 'Stop'
$project = 'headphone-listening-stats'
$expectedSelf = '6219ec93edea65450212921b6e29c57ead400848a593d5b4d8d9d1841c67225b'
$manifest = @'
[
 {
  "path": "HeadphoneStats.html",
  "hashes": [
   "25095fe759cc8a47aec8e8d8dc4b6fedd457aa7c094903ed9fa25370861c2f2b",
   "3f92dcaf80b977cdac431ec4d15458993d11dea509d7bcb37a03957ae28c7f3c",
   "ba356f29ecdb3cdb23e50faaf4ea47dac5a59c5653efff7c2623ec96c9cfcbb4"
  ],
  "single": "HeadphoneStats.html"
 },
 {
  "path": "README.md",
  "hashes": [
   "0944d5ab80162dca81caa74ef94405e00d6525ed2bfedbd8ff9df2bd2e036246",
   "09f9adb8a2fc2f050952dfd05bd70ed65ebec2168334913de717d96b18a63350",
   "51a66cb5795161084e715857c1a33ec61e2e8d4473bf8f583f63cc10e587fab4",
   "f1a5808b67e025c0ec9cc08964e15f541b8a82ccd6fb27a4d99ccb42bf2233ed"
  ]
 }
]
'@ | ConvertFrom-Json
# Keep the opened file locked through verification and deletion. Deletion by
# handle avoids deleting a replacement at the same pathname after verification.
Add-Type -TypeDefinition @'
using System;
using System.ComponentModel;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using Microsoft.Win32.SafeHandles;
public static class ProjectFile {
    [StructLayout(LayoutKind.Sequential)]
    struct Info {
        public uint Attributes;
        public System.Runtime.InteropServices.ComTypes.FILETIME Created, Accessed, Written;
        public uint Volume, SizeHigh, SizeLow, Links, IndexHigh, IndexLow;
    }
    [DllImport("kernel32", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern SafeFileHandle CreateFile(string path, uint access, uint share,
        IntPtr security, uint creation, uint flags, IntPtr template);
    [DllImport("kernel32", SetLastError=true)]
    static extern bool GetFileInformationByHandle(SafeFileHandle h, out Info info);
    [DllImport("kernel32", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern uint GetFinalPathNameByHandle(SafeFileHandle h, StringBuilder path, uint len, uint flags);
    [DllImport("kernel32", SetLastError=true)]
    static extern bool SetFileInformationByHandle(SafeFileHandle h, int kind, ref byte delete, uint size);
    [DllImport("kernel32", SetLastError=true)]
    static extern bool GetFileInformationByHandleEx(SafeFileHandle h, int kind, IntPtr buf, uint size);
    static bool HasOnlyDownloadStreams(SafeFileHandle h) {
        const int size = 65536;
        IntPtr buf = Marshal.AllocHGlobal(size);
        try {
            if (!GetFileInformationByHandleEx(h, 7, buf, size)) return false;
            for (int i = 0; i <= size - 24;) {
                int next = Marshal.ReadInt32(buf, i), bytes = Marshal.ReadInt32(buf, i+4);
                if (bytes < 0 || bytes > size-i-24 || bytes%2 != 0) return false;
                string name = Marshal.PtrToStringUni(IntPtr.Add(buf, i+24), bytes/2);
                if (name != "::$DATA" && name != ":Zone.Identifier:$DATA") return false;
                if (next == 0) return true;
                if (next < 24 || next > size-i) return false;
                i += next;
            }
            return false;
        } finally { Marshal.FreeHGlobal(buf); }
    }
    public static bool Match(string path, string[] hashes, bool remove, bool self) {
        // OPEN_REPARSE_POINT; refuse link objects, aliases, and multiply linked files.
        using (var h = CreateFile(path, 0x80000000u | (remove ? 0x10000u : 0u),
                   1, IntPtr.Zero, 3, 0x00200000, IntPtr.Zero)) {
            if (h.IsInvalid) throw new Win32Exception();
            Info info;
            if (!GetFileInformationByHandle(h, out info)) throw new Win32Exception();
            if ((info.Attributes & (0x400 | 0x10)) != 0 || info.Links != 1) return false;
            if (!HasOnlyDownloadStreams(h)) return false;
            var final = new StringBuilder(32768);
            uint n = GetFinalPathNameByHandle(h, final, (uint)final.Capacity, 0);
            if (n == 0 || n >= final.Capacity ||
                !String.Equals(final.ToString(), @"\\?\" + path, StringComparison.Ordinal)) return false;
            using (var stream = new FileStream(h, FileAccess.Read))
            using (var sha = SHA256.Create()) {
                byte[] digest;
                if (self) {
                    string script = new StreamReader(stream, Encoding.UTF8).ReadToEnd().Replace("\r\n","\n");
                    string marker = "$expectedSelf = '" + hashes[0] + "'";
                    if (!script.Contains(marker)) return false;
                    digest = sha.ComputeHash(Encoding.UTF8.GetBytes(script.Replace(marker,
                        "$expectedSelf = '" + new String('0',64) + "'")));
                } else digest = sha.ComputeHash(stream);
                string hash = BitConverter.ToString(digest).Replace("-","").ToLowerInvariant();
                if (Array.IndexOf(hashes, hash) < 0) return false;
                byte yes = 1;
                if (remove && !SetFileInformationByHandle(h, 4, ref yes, 1)) throw new Win32Exception();
                return true;
            }
        }
    }
}
'@
$scriptPath = [IO.Path]::GetFullPath($env:PROJECT_UNINSTALLER)
$root = [IO.Path]::GetDirectoryName($scriptPath)
function Test-Location([string]$path) {
    if (!$path.StartsWith($root + '\', [StringComparison]::Ordinal) -or $path -notmatch '^[A-Za-z]:\\') { return $false }
    for ($dir = [IO.DirectoryInfo]::new([IO.Path]::GetDirectoryName($path)); $dir; $dir = $dir.Parent) {
        if ($dir.Attributes -band [IO.FileAttributes]::ReparsePoint) { return $false }
    }
    return $true
}
function Test-Entry($entry, [bool]$remove) {
    $path = [IO.Path]::GetFullPath([IO.Path]::Combine($root, $entry.path))
    if (!(Test-Location $path)) { return $false }
    return [ProjectFile]::Match($path, [string[]]$entry.hashes, $remove, [bool]$entry.self)
}
if ([IO.Path]::GetFileName($scriptPath) -cne "uninstall-$project.cmd" -or !(Test-Location $scriptPath)) {
    throw '卸载程序名称或所在路径不符合要求。'
}
$full = [IO.Path]::GetFileName($root) -in @($project, "$project-main", "$project-master")
$entries = @($manifest | Where-Object { $full -or $_.single })
if (!$entries.Count) { throw "请在 $project 或 $project-main 项目文件夹中运行。" }
$entries = @($entries | Where-Object { $full -or $_.single } | ForEach-Object {
    if (!$full) { $_.path = $_.single }
    $_
})
$self = [pscustomobject]@{path=[IO.Path]::GetFileName($scriptPath); hashes=@($expectedSelf); self=$true}
if (!(Test-Entry $self $false)) { throw '卸载程序校验失败。' }
if ($full) {
    $verified = $false
    foreach ($key in @($entries | Where-Object { $_.path -in @('README.md', 'HeadphoneStats.html') })) {
        try { if (Test-Entry $key $false) { $verified = $true; break } } catch {}
    }
    if (!$verified) {
        $full = $false
        $entries = @($manifest | Where-Object { $_.single })
        foreach ($item in $entries) { $item.path = $item.single }
    }
}
Write-Host "项目 $project   目录 $root"
$approved = @()
$retry = $false
foreach ($entry in $entries) {
    $file = Join-Path $root $entry.path
    if (![IO.File]::Exists($file)) { continue }
    try {
        if (Test-Entry $entry $false) { $approved += $entry; Write-Host "将删除  $file" }
        else { Write-Host "保留    $file（内容或路径不匹配）" }
    } catch { $retry = $true; Write-Host "无法核对，保留  $file" }
}
if (!$approved.Count) { Write-Host '没有匹配的项目文件。'; return }
Write-Host "完成后也将删除卸载程序 $scriptPath"
if ((Read-Host "输入 $project 确认删除，直接回车取消") -cne $project) { Write-Host '已取消。'; return }
$keyNames = @('README.md', 'HeadphoneStats.html')
$sequence = @($approved | Where-Object { $_.path -notin $keyNames }) + @($approved | Where-Object { $_.path -in $keyNames })
foreach ($entry in $sequence) {
    if ($retry -and $full -and $entry.path -in $keyNames) { Write-Host "保留以便重试  $($entry.path)"; continue }
    try {
        if (Test-Entry $entry $true) { Write-Host "已删除  $($entry.path)" }
        else { Write-Host "文件已变化，保留  $($entry.path)"; $retry = $true }
    } catch { $retry = $true; Write-Host "无法删除，保留  $($entry.path)" }
}
if (!$retry) {
    try { if (!(Test-Entry $self $true)) { Write-Host '卸载程序已保留。' } }
    catch { Write-Host '项目文件已处理，卸载程序可手动删除。' }
} else { Write-Host '卸载程序已保留，可关闭占用文件的程序后重试。' }
