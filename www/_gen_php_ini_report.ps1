param(
    [string]$LocalActive = 'C:\php-8.3.36\php.ini',
    [string]$DefaultTemplate = 'C:\php-8.3.36\php.ini-production',
    [string]$ProductionActive = 'C:\xampp\WORKS\duis-dev\docs\php.ini.production-server',
    [string]$LegacyPhp73 = 'C:\xampp\php\php.ini',
    [string]$OutFile = 'C:\xampp\WORKS\duis-dev\docs\php-ini-non-default-settings.txt'
)

function Parse-IniFile([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $directives = @{}
    $extensions = @{}
    $section = ''
    foreach ($raw in Get-Content -LiteralPath $path -Encoding UTF8) {
        $t = $raw.Trim()
        if ($t -eq '' -or $t.StartsWith(';')) { continue }
        if ($t -match '^\[(.+)\]$') { $section = $matches[1]; continue }
        if ($t -match '^extension\s*=\s*(.+)$') {
            $ext = ($matches[1] -split '\s+;', 2)[0].Trim().ToLower()
            $extensions[$ext] = $t
            continue
        }
        if ($t -match '^([^=;#]+?)=(.*)$') {
            $key = $matches[1].Trim()
            $val = ($matches[2] -split '\s+;', 2)[0].Trim()
            $full = if ($section) { "$section::$key" } else { $key }
            $directives[$full] = @{ Value = $val; Raw = "$key = $val" }
        }
    }
    return @{ Directives = $directives; Extensions = $extensions; Path = $path }
}

function Get-TplExt([string]$path) {
    $enabled = @{}
    foreach ($raw in Get-Content -LiteralPath $path -Encoding UTF8) {
        $t = $raw.Trim()
        if ($t -match '^extension\s*=\s*(.+)$') {
            $ext = ($matches[1] -split '\s+;', 2)[0].Trim().ToLower()
            $enabled[$ext] = $true
        }
    }
    return $enabled
}

function Find-Tpl([hashtable]$template, [string]$key) {
    foreach ($tk in $template.Directives.Keys) {
        $tkName = if ($tk -match '::') { ($tk -split '::', 2)[1] } else { $tk }
        if ($tkName -eq $key) { return $template.Directives[$tk] }
    }
    return $null
}

function Diff-Ini($active, $template, [string]$label) {
    $lines = New-Object System.Collections.Generic.List[string]
    [void]$lines.Add("=== $label ===")
    [void]$lines.Add("Active file: $($active.Path)")
    [void]$lines.Add("Reference: $($template.Path)")
    [void]$lines.Add('')

    $tplExt = Get-TplExt $template.Path
    $count = 0

    foreach ($name in ($active.Directives.Keys | Sort-Object)) {
        $a = $active.Directives[$name]
        $key = if ($name -match '::') { ($name -split '::', 2)[1] } else { $name }
        $tpl = Find-Tpl $template $key
        if (-not $tpl) {
            [void]$lines.Add("[ONLY IN ACTIVE] $($a.Raw)")
            $count++
        }
        elseif ($tpl.Value -ne $a.Value) {
            [void]$lines.Add("[DIFF] $($a.Raw)")
            [void]$lines.Add("       Template default: $($tpl.Raw)")
            $count++
        }
    }

    foreach ($ext in ($active.Extensions.Keys | Sort-Object)) {
        if (-not $tplExt.ContainsKey($ext)) {
            [void]$lines.Add("[EXTENSION ENABLED] $($active.Extensions[$ext])")
            $count++
        }
    }

    [void]$lines.Add('')
    [void]$lines.Add("Total differences: $count")
    [void]$lines.Add('')
    return $lines
}

$null = New-Item -ItemType Directory -Force -Path (Split-Path $OutFile)

$template = Parse-IniFile $DefaultTemplate
$local = Parse-IniFile $LocalActive
$prod = Parse-IniFile $ProductionActive
$legacy = Parse-IniFile $LegacyPhp73

$out = New-Object System.Collections.Generic.List[string]
[void]$out.Add('DUIS - php.ini parametri, kas ATSKIRAS no PHP 8.3 php.ini-production')
[void]$out.Add("Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm')")
[void]$out.Add('')
[void]$out.Add('SKAIDROJUMS / PIEZIMES:')
[void]$out.Add('- Salidzinajums ar failu php.ini-production (PHP 8.3 oficialais production sagatave).')
[void]$out.Add('- Aktivas rindas sablona = default sim salidzinajumam; komentetas = PHP iekseja vertiba.')
[void]$out.Add('- DUIS: short_open_tag=On obligati; session.save_path obligati Windows vide.')
[void]$out.Add('')

foreach ($line in (Diff-Ini $local $template '1) LOKALA DEV vide (PHP 8.3.36, Windows)')) { [void]$out.Add($line) }

[void]$out.Add('--------------------------------------------------------------------')
[void]$out.Add('2) PRODUKCIJAS SERVERA php.ini')
[void]$out.Add('--------------------------------------------------------------------')

if ($prod) {
    foreach ($line in (Diff-Ini $prod $template '2a) Servera kopija (docs/php.ini.production-server)')) { [void]$out.Add($line) }
}
else {
    [void]$out.Add("Servera fails nav: $ProductionActive")
    [void]$out.Add('Nokopējiet production php.ini uz docs/php.ini.production-server un palaidiet:')
    [void]$out.Add('  powershell -ExecutionPolicy Bypass -File www\_gen_php_ini_report.ps1')
    [void]$out.Add('')
    [void]$out.Add('2b) Pagaidu reference: XAMPP PHP 7.3 (C:\xampp\php\php.ini)')
    [void]$out.Add('     Var neatbilst istajam Linux prod - tikai orientierim!')
    [void]$out.Add('')
    if ($legacy) {
        foreach ($line in (Diff-Ini $legacy $template 'XAMPP PHP 7.3 vs PHP 8.3 production template')) { [void]$out.Add($line) }
    }
}

[void]$out.Add('--------------------------------------------------------------------')
[void]$out.Add('3) MANUALI MAINITI LOKALI MIGRACIJAS LAIKA (DUIS-604, papildus sablona)')
[void]$out.Add('--------------------------------------------------------------------')
[void]$out.Add('session.save_path = "C:/php-8.3.36/tmp"     ; Windows, mape jaizveido')
[void]$out.Add('short_open_tag = On                         ; DUIS izmanto <?')
[void]$out.Add('extension_dir = "C:/php-8.3.36/ext"')
[void]$out.Add('extension=gd                                  ; PHP 8 (ne gd2)')
[void]$out.Add('extension=openssl, extension=ftp              ; PHP 8 DLL')
[void]$out.Add('Iestatijumi parnesti no PHP 7.3 / XAMPP:')
[void]$out.Add('  max_execution_time=30, memory_limit=512M')
[void]$out.Add('  error_reporting=E_ALL & ~E_DEPRECATED & ~E_STRICT')
[void]$out.Add('  display_errors=On, log_errors=On            ; DEV - serveri Off')
[void]$out.Add('  error_log=C:\xampp\php\logs\php_error_log')
[void]$out.Add('  post_max_size=8M, upload_max_filesize=2M, default_charset=UTF-8')
[void]$out.Add('  date.timezone=Europe/Berlin')
[void]$out.Add('')
[void]$out.Add('TEST/PROD serverim (Linux): session.save_path piem. /var/lib/php/session')
[void]$out.Add('  display_errors=Off, log_errors=On, error_log=/var/log/php_errors.log')

$out | Set-Content -LiteralPath $OutFile -Encoding UTF8
Write-Output "Written: $OutFile"
