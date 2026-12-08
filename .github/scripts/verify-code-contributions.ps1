$ErrorActionPreference = 'Stop'
Write-Host "Runner image: $env:ImageOS $env:ImageVersion"
git rev-parse HEAD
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
} finally { Remove-Item -LiteralPath $root -Recurse -Force }
