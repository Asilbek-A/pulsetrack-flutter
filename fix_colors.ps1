$files = Get-ChildItem -Recurse -Filter '*.dart' -Path 'lib\features'
foreach ($f in $files) {
    $c = [System.IO.File]::ReadAllText($f.FullName)
    $changed = $false
    if ($c.Contains('0xFF0D1117')) { $c = $c.Replace('0xFF0D1117', '0xFF000000'); $changed = $true }
    if ($c.Contains('0xFF050813')) { $c = $c.Replace('0xFF050813', '0xFF000000'); $changed = $true }
    if ($c.Contains('0xFF0B0F14')) { $c = $c.Replace('0xFF0B0F14', '0xFF000000'); $changed = $true }
    if ($c.Contains('0xFF0B1020')) { $c = $c.Replace('0xFF0B1020', '0xFF111111'); $changed = $true }
    if ($c.Contains('0xFF1C2128')) { $c = $c.Replace('0xFF1C2128', '0xFF111111'); $changed = $true }
    if ($c.Contains('0xFF10141A')) { $c = $c.Replace('0xFF10141A', '0xFF111111'); $changed = $true }
    if ($c.Contains('0xFF1C2129')) { $c = $c.Replace('0xFF1C2129', '0xFF1A1A1A'); $changed = $true }
    if ($changed) {
        [System.IO.File]::WriteAllText($f.FullName, $c)
        Write-Host "Updated: $($f.Name)"
    }
}
