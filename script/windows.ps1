param([Parameter(Mandatory)][ValidateSet('deps','versions','test','integration','integration-client','build','install','uninstall','clean','doctor')]$Task)
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

function Find-Tool($Name) {
    Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
}

if ($Task -eq 'deps') {
    foreach ($item in @('vagrant','gh','git')) {
        if (Find-Tool $item) { continue }
        if (-not (Find-Tool choco)) { throw "Install Chocolatey or install $item and add it to PATH." }
        choco install $item -y
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
    }
    exit 0
}

if ($Task -eq 'doctor' -and $env:CINC_CALLER_PATH) { $env:Path = $env:CINC_CALLER_PATH }
$vagrant = Find-Tool vagrant.exe
$embedded = $env:VAGRANT_EMBEDDED
if (-not $embedded -and $vagrant) {
    $embedded = Join-Path (Split-Path (Split-Path $vagrant.Source)) 'embedded'
}
if ($embedded) {
    $ruby = Join-Path $embedded 'mingw64/bin/ruby.exe'
    $gem = Join-Path $embedded 'mingw64/bin/gem'
}

if ($Task -eq 'doctor') {
    # Windows PowerShell surfaces native stderr warnings as ErrorRecords.
    $ErrorActionPreference = 'Continue'
    $errorsFound = 0
    $checks = [ordered]@{
        'mise' = 'Install mise and add it to PATH.'
        'vagrant' = 'Run mise run deps or install Vagrant and add its bin directory to PATH.'
        'git' = 'Install Git for Windows and add git to PATH.'
        'gh' = 'For GitHub releases, install gh or enable your mise shims.'
    }
    if (-not $env:PROVIDER -or $env:PROVIDER -eq 'virtualbox') {
        $checks['VBoxManage'] = 'Install VirtualBox and add its installation directory to PATH.'
    }
    foreach ($name in $checks.Keys) {
        $cmd = Find-Tool $name
        if ($cmd) {
            & $cmd.Source --version *> $null
            if ($LASTEXITCODE -eq 0) { Write-Host "[OK] $name  $($cmd.Source)" -ForegroundColor Green; continue }
        }
        if ($name -eq 'gh') { Write-Host "[WARN] $name. $($checks[$name])" -ForegroundColor Yellow }
        else { Write-Host "[FAIL] $name. $($checks[$name])" -ForegroundColor Red; $errorsFound++ }
    }
    if ($ruby -and (Test-Path -LiteralPath $ruby) -and (Test-Path -LiteralPath $gem)) {
        Write-Host "[OK] Vagrant test runtime  $ruby" -ForegroundColor Green
    } else {
        Write-Host '[FAIL] Set VAGRANT_EMBEDDED to the embedded directory of the Vagrant installation on PATH.' -ForegroundColor Red
        $errorsFound++
    }
    if (Find-Tool mise) {
        $info = mise doctor --json 2>$null | Out-String | ConvertFrom-Json
        if ($info.shims_on_path) { Write-Host '[OK] mise shims on PATH' -ForegroundColor Green }
        else { Write-Host '[WARN] To enable mise shims, add this line to your PowerShell profile and reopen the shell: mise activate pwsh --shims | Out-String | Invoke-Expression' -ForegroundColor Yellow }
    }
    exit ([int]($errorsFound -gt 0))
}

switch ($Task) {
    { $_ -in 'test','integration','integration-client' } {
        if (-not $ruby -or -not (Test-Path $ruby)) { throw 'Run mise run doctor to locate the Vagrant test runtime.' }
        $env:GEM_HOME = Join-Path $PWD 'vendor/gems'
        $env:GEM_PATH = "$env:GEM_HOME;$embedded/gems"
        $rspec = Join-Path $env:GEM_HOME 'bin/rspec'
        if (-not (Test-Path $rspec)) {
            & $ruby $gem install --no-document rspec -v '~> 3.13'
            if ($LASTEXITCODE) { exit $LASTEXITCODE }
        }
        $suite = switch ($Task) {
            'test'               { 'spec/unit' }
            'integration'        { 'spec/integration' }
            'integration-client' { 'spec/integration/cinc_client_spec.rb' }
        }
        & $ruby -Ilib -Ispec $rspec $suite
    }
    { $_ -in 'build','install' } {
        $version = & $ruby -r ./lib/vagrant-cinc/version -e 'puts VagrantPlugins::Cinc::VERSION'
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        New-Item -ItemType Directory -Force pkg | Out-Null
        $artifact = "pkg/vagrant-cinc-$version.gem"
        & $ruby $gem build vagrant-cinc.gemspec --output $artifact
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        if ($Task -eq 'install') { vagrant plugin install $artifact }
    }
    'versions' {
        vagrant --version
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        & $ruby --version
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        $plugins = vagrant plugin list
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
        $installed = $plugins | Select-String '^vagrant-cinc \('
        if ($installed) { Write-Output "Installed: $installed" }
        else { Write-Output 'Installed: vagrant-cinc is not installed' }
        & $ruby -r ./lib/vagrant-cinc/version -e 'puts %q{Checkout: vagrant-cinc } + VagrantPlugins::Cinc::VERSION'
    }
    'uninstall' { vagrant plugin uninstall vagrant-cinc }
    'clean' {
        $pkg = Join-Path (Resolve-Path "$PSScriptRoot/..") 'pkg'
        if (Test-Path -LiteralPath $pkg) { Remove-Item -LiteralPath $pkg -Recurse -Force }
        exit 0
    }
}
exit $LASTEXITCODE
