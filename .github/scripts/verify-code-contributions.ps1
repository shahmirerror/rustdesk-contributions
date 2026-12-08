$ErrorActionPreference = 'Stop'
Write-Host "Runner image: $env:ImageOS $env:ImageVersion"
git rev-parse HEAD
git fetch origin c8fcee54fa301850cbe22190e0c2dc38ba4f67bf --depth=1
if ($LASTEXITCODE -ne 0) { throw 'Could not fetch the baseline source.' }
$root = Join-Path $env:RUNNER_TEMP ('RustDesk build & ' + [guid]::NewGuid())
$null = New-Item -ItemType Directory -Path $root
try {
    $payload = Join-Path $root 'payload & files'
    $null = New-Item -ItemType Directory -Path $payload
    $engine = Join-Path $payload 'RustDesk.exe'
    Add-Type -OutputAssembly $engine -OutputType ConsoleApplication -TypeDefinition @'
using System;
class Program {
    static int Main(string[] args) {
        if (args.Length > 0 && args[0] == "--version") Console.WriteLine("1.5.4");
        else if (args.Length > 0 && args[0] == "--build-date") Console.WriteLine("2026-12-08 12:00");
        else {
            var marker = Environment.GetEnvironmentVariable("RUSTDESK_TEST_MARKER");
            if (!String.IsNullOrEmpty(marker)) System.IO.File.WriteAllText(marker, "launched");
        }
        return 0;
    }
}
'@
    $data = Join-Path $payload 'data & notes'
    $null = New-Item -ItemType Directory -Path $data
    Set-Content -LiteralPath (Join-Path $data 'file & details.txt') -Value 'payload'
    $copy = Join-Path $root 'msi source'
    Copy-Item res/msi $copy -Recurse
    Copy-Item res/icon.ico (Join-Path $root 'icon.ico')
    $env:MSI_PROBE_ROOT = $root
    $env:MSI_PROBE_PAYLOAD = $payload
    $probe = @'
import argparse, importlib.util, os, pathlib, subprocess, xml.etree.ElementTree as ET
root=pathlib.Path(os.environ['MSI_PROBE_ROOT'])
payload=pathlib.Path(os.environ['MSI_PROBE_PAYLOAD'])
baseline=root/'baseline_preprocess.py'
baseline.write_bytes(subprocess.check_output(['git','show','c8fcee54fa301850cbe22190e0c2dc38ba4f67bf:res/msi/preprocess.py']))
spec=importlib.util.spec_from_file_location('baseline',baseline)
module=importlib.util.module_from_spec(spec);spec.loader.exec_module(module)
assert not module.init_global_vars(payload,'RustDesk',argparse.Namespace(version='',revision_version=0)), 'Expected the baseline metadata failure'
script=root/'msi source'/'preprocess.py'
subprocess.run(['python',str(script),'-d',str(payload),'--revision-version','0'],check=True)
for path in (root/'msi source'/'Package').rglob('*'):
    if path.suffix in ('.wxs','.wxi','.wxl'): ET.parse(path)
print('Native Windows PE metadata and generated WiX XML passed; baseline metadata failure reproduced.')
'@
    $probe | python -
    if ($LASTEXITCODE -ne 0) { throw 'Native Windows packaging probe failed.' }

    Set-Content -LiteralPath (Join-Path $payload 'locked.dll') -Value 'updated payload'
    $portable = Join-Path (Get-Location) 'libs/portable'
    $env:PORTABLE_PROBE_ROOT = $root
    $saveSources = @'
import os,pathlib,subprocess
root=pathlib.Path(os.environ['PORTABLE_PROBE_ROOT'])
for name in ('main.rs','bin_reader.rs'):
    source=pathlib.Path('libs/portable/src')/name
    (root/('fixed-'+name)).write_bytes(source.read_bytes())
    source.write_bytes(subprocess.check_output(['git','show','c8fcee54fa301850cbe22190e0c2dc38ba4f67bf:libs/portable/src/'+name]))
'@
    $saveSources | python -
    if ($LASTEXITCODE -ne 0) { throw 'Could not prepare baseline portable sources.' }
    try {
        python libs/portable/generate.py -f $payload -o $portable -e RustDesk.exe -l 0
        if ($LASTEXITCODE -ne 0) { throw 'Baseline portable build failed.' }
        Copy-Item target/release/rustdesk-portable-packer.exe (Join-Path $root 'before.exe')
    } finally {
        foreach ($name in @('main.rs','bin_reader.rs')) {
            Copy-Item (Join-Path $root "fixed-$name") (Join-Path $portable "src/$name") -Force
        }
    }
    cargo build --locked --release -p rustdesk-portable-packer
    if ($LASTEXITCODE -ne 0) { throw 'Fixed portable build failed.' }
    Copy-Item target/release/rustdesk-portable-packer.exe (Join-Path $root 'after.exe')
    cargo test --locked -p rustdesk-portable-packer
    if ($LASTEXITCODE -ne 0) { throw 'Native portable regressions failed.' }

    $cache = Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'rustdesk'
    if (Test-Path -LiteralPath $cache) { throw 'Refusing to replace an existing RustDesk cache.' }
    $env:RUSTDESK_TEST_MARKER = Join-Path $root 'launched.txt'
    try {
        foreach ($case in @(@{Name='before'; Lock=$true; Fails=$false; Launch=$true},
                            @{Name='after'; Lock=$true; Fails=$true; Launch=$false},
                            @{Name='after'; Lock=$false; Fails=$false; Launch=$true})) {
            if (Test-Path -LiteralPath $cache) { Remove-Item -LiteralPath $cache -Recurse -Force }
            $null = New-Item -ItemType Directory -Path $cache
            Copy-Item $engine (Join-Path $cache 'RustDesk.exe')
            Copy-Item (Join-Path $portable 'app_metadata.toml') (Join-Path $cache 'meta.toml')
            $lockedPath = Join-Path $cache 'locked.dll'
            Set-Content -LiteralPath $lockedPath -Value 'old payload'
            Remove-Item -LiteralPath $env:RUSTDESK_TEST_MARKER -ErrorAction SilentlyContinue
            $handle = $null
            try {
                if ($case.Lock) { $handle = [IO.File]::Open($lockedPath, 'Open', 'Read', 'Read') }
                $child = Start-Process -FilePath (Join-Path $root ($case.Name + '.exe')) -ArgumentList '--probe' -PassThru -Wait
                $deadline = [DateTime]::UtcNow.AddSeconds(5)
                while (-not (Test-Path -LiteralPath $env:RUSTDESK_TEST_MARKER) -and [DateTime]::UtcNow -lt $deadline) {
                    Start-Sleep -Milliseconds 100
                }
                if (($child.ExitCode -ne 0) -ne $case.Fails) { throw "Unexpected $($case.Name) exit code: $($child.ExitCode)" }
                if ((Test-Path -LiteralPath $env:RUSTDESK_TEST_MARKER) -ne $case.Launch) { throw 'Unexpected child launch after extraction.' }
            } finally { if ($handle) { $handle.Dispose() } }
        }
        Write-Host 'Windows locked-file baseline reproduced; fixed packer stops on failure and launches after successful extraction.'
    } finally { if (Test-Path -LiteralPath $cache) { Remove-Item -LiteralPath $cache -Recurse -Force } }
} finally { Remove-Item -LiteralPath $root -Recurse -Force }
