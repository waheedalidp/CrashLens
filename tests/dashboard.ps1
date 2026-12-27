# Local desktop smoke test. Only interact with the instance started below.
$ErrorActionPreference = 'Stop'
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class LensDialog {
    [DllImport("user32.dll")] public static extern IntPtr GetDlgItem(IntPtr window, int id);
    [DllImport("user32.dll")] public static extern bool IsWindowEnabled(IntPtr control);
    [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern IntPtr SendMessageTimeout(
        IntPtr control, uint msg, UIntPtr length, StringBuilder data, uint flags, uint wait, out UIntPtr result);
    public static string Read(IntPtr control) {
        var text = new StringBuilder(512);
        UIntPtr result;
        if (SendMessageTimeout(control, 13, (UIntPtr)512, text, 2, 10000, out result) == IntPtr.Zero)
            throw new Exception("Control did not answer WM_GETTEXT");
        return text.ToString();
    }
    public static void Click(IntPtr control) {
        UIntPtr result;
        if (SendMessageTimeout(control, 0xF5, UIntPtr.Zero, null, 2, 10000, out result) == IntPtr.Zero)
            throw new Exception("Button did not answer BM_CLICK");
    }
}
'@
$proc = Start-Process -FilePath (Join-Path $PSScriptRoot '..\bin\CrashLens.exe') -PassThru
try {
    if (!$proc.WaitForInputIdle(10000)) { throw 'Dashboard failed to initialize' }
    $proc.Refresh()
    $root = $proc.MainWindowHandle
    function Control([int]$id) {
        $item = [LensDialog]::GetDlgItem($root, $id)
        if ($item -eq [IntPtr]::Zero) { throw "Missing control $id" }
        return $item
    }
    function Expect([int]$id,[string]$value) {
        for ($i = 0; $i -lt 50; $i++) {
            $actual = [LensDialog]::Read((Control $id))
            if ($actual -eq $value) { return }
            Start-Sleep -Milliseconds 150
        }
        throw "Control $id expected '$value', got '$actual'"
    }
    function Choose([int]$id,[string]$status) {
        [LensDialog]::Click((Control $id))
        Expect 310 $status
        Write-Host "Button $id - $status"
    }
    Expect 310 'READY'
    if ([LensDialog]::IsWindowEnabled((Control 211))) { throw 'Save enabled too early' }
    Choose 205 'DIVISION COMPLETE'
    Choose 202 'UNHANDLED EXCEPTION'
    Expect 410 '0000002A'
    Expect 420 '42'
    Expect 432 'Divisor = zero'
    if (![LensDialog]::IsWindowEnabled((Control 211))) { throw 'Save disabled after crash' }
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
