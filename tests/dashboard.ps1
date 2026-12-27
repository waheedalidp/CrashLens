# Local desktop smoke test. Only interact with the instance started below.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes
$ui = [System.Windows.Automation.AutomationElement]
$invoke = [System.Windows.Automation.InvokePattern]::Pattern
$proc = Start-Process -FilePath (Join-Path $PSScriptRoot '..\bin\CrashLens.exe') -PassThru
try {
    if (!$proc.WaitForInputIdle(10000)) { throw 'Dashboard failed to initialize' }
    $proc.Refresh()
    $root = $ui::FromHandle($proc.MainWindowHandle)
    function Control([int]$id) {
        $query = [System.Windows.Automation.PropertyCondition]::new($ui::AutomationIdProperty, "$id")
        $item = $root.FindFirst([System.Windows.Automation.TreeScope]::Descendants,$query)
        if (!$item) { throw "Missing control $id" }
        return $item
    }
    function Expect([int]$id,[string]$value) {
        for ($i = 0; $i -lt 50; $i++) {
            $actual = (Control $id).Current.Name
            if ($actual -eq $value) { return }
            Start-Sleep -Milliseconds 150
        }
        throw "Control $id expected '$value', got '$actual'"
    }
    function Choose([int]$id,[string]$status) {
        (Control $id).GetCurrentPattern($invoke).Invoke()
        Expect 310 $status
        Write-Host "Button $id - $status"
    }
    Expect 310 'READY'
    if ((Control 211).Current.IsEnabled) { throw 'Save enabled too early' }
    Choose 205 'DIVISION COMPLETE'
    Choose 202 'UNHANDLED EXCEPTION'
    Expect 410 '0000002A'
    Expect 420 '42'
    Expect 432 'Divisor = zero'
    if (!(Control 211).Current.IsEnabled) { throw 'Save disabled after crash' }
    Choose 201 'NORMAL EXIT'
    foreach ($i in 410..429) { Expect $i '--' }
    Choose 203 'UNHANDLED EXCEPTION'
    Expect 430 'Null read address'
    Choose 204 'UNHANDLED EXCEPTION'
    Expect 438 'Exception location'
    Choose 206 'HANDLED EXCEPTION'
    foreach ($i in 410..429) { Expect $i '--' }
    Write-Host 'PASS - all six buttons and dashboard reset'
} finally {
    if (!$proc.HasExited) {
        [void]$proc.CloseMainWindow()
        if (!$proc.WaitForExit(3000)) { $proc.Kill() }
    }
    $proc.Dispose()
}
