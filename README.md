# CrashLens

**Why did this x86 program stop?** CrashLens opens a separate Windows test program and uses debugging events to distinguish normal execution, recovery and unhandled exceptions. The desktop dashboard shows register values and explains the evidence for each bundled case.

Built in 32-bit MASM with the Win32 API. No Irvine32, C++ source, Python runtime or administrator access required.

## Run on Windows

1. Extract the complete folder to a short local path such as `D:\CrashLens`. Use a trusted directory that contains only your own build.
2. Install the Visual Studio x86 MSVC toolset and Windows SDK if missing. Open the **x86 Native Tools Command Prompt** in the project folder.
3. Run `test.cmd`. This builds the application and exercises the six cases and the reset check.
4. Run `run.cmd` or open `bin\CrashLens.exe` after a successful build. Close the app before rebuilding. Keep all six examples beside the launcher.

The scripts also try to locate Visual Studio from a normal Command Prompt. The examples are designed to terminate or fault under the launcher. Do not open them independently. This tool runs only its supplied examples and provides no sandbox.

## Two-minute demo

| Select | What to check |
|---|---|
| Valid division | The child returns 7 as the quotient of 42 and 6. |
| Divide by zero | 0xC0000094. EDX:EAX holds 42, ECX holds zero. Save the report. |
| Normal exit | Exit code 0. No stale CPU snapshot should remain. |
| Invalid read | 0xC0000005. EAX holds the null address used by the read. |
| Signed overflow | ADD sets OF. The program explicitly raises 0xC0000095 afterwards. |
| Handled exception | The program handles its own test signal and exits successfully. |

The valid division case deliberately returns its answer as a process exit code. Other applications use different conventions. The instruction pointer for the overflow example is recorded during exception handling, so its flags cannot establish the earlier value of OF.

## How it works

- **Cases.asm** builds six small programs from one source with different CASE_ID values.
- **Engine.inc** starts one child under the Windows debugger. It allows first-chance exceptions to reach program handlers and captures integer and control context on an unhandled exception.
- **Results.inc** checks the observed result against the selected example and formats the report. Explanations are specific to the known source. There is no general instruction decoder.
- **Dashboard.rc** and **Display.inc** define the dialog and ten register rows. **CrashLens.asm** handles case selection, report saving and the automated test entry point. **Api.inc** declares the Windows functions.

## Verification

Test failure codes 1 through 6 correspond to NormalApp, DivideByZero, InvalidMemory, OverflowTest, ValidDivision and HandledSignal. Code 7 means the post-fault reset test failed. Code 10 means the path is too long. Use the Windows workflow or run the tests locally. The interactive checks are in [TESTING.md](TESTING.md).

## Limits

- The launcher uses ANSI paths and a synchronous five-second event budget per child. Reopen it after a timeout.
- Reports contain live addresses that vary by run. Keep reports private. No raw process memory is exported.
- An exception explains the immediate failure. Determining how the incorrect value originated still requires source review.
