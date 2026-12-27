# CrashLens

[![Windows x86](https://github.com/waheedalidp/CrashLens/actions/workflows/windows.yml/badge.svg)](https://github.com/waheedalidp/CrashLens/actions/workflows/windows.yml)

CrashLens is a Windows desktop debugger for six controlled x86 programs. It captures CPU registers when an exception goes unhandled and explains how the values relate to the instruction that failed.

**Try the two division cases first.** One returns 7. The other stops at `DIV ECX`. The dashboard highlights the zero divisor so you can see why the same instruction produced a different outcome.

![CrashLens desktop with six test programs and the CPU register table](docs/dashboard.webp)

## Quick start

[Download the source ZIP](https://github.com/waheedalidp/CrashLens/archive/refs/heads/main.zip) or clone the repository. For a compiled copy, open a successful [Windows build](https://github.com/waheedalidp/CrashLens/actions/workflows/windows.yml) and download its artifact while available. Extract the entire artifact and open `CrashLens.exe`.

### Build from source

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

## Reading a crash report

![Division fault showing 42 in EAX and zero in ECX](docs/division.webp)

In this run, the exception address matches EIP. The dividend in EDX:EAX is 42 and the divisor in ECX is zero. **Save report** writes the case, explanation and available CPU state to a text file. The addresses can change on another run.

## x86 Assembly source

The application and all six example programs are written in **32-bit x86 Assembly (MASM)** for the Computer Organization and Assembly Language course. Start with [CrashLens.asm](CrashLens.asm) and [Cases.asm](Cases.asm). Both use the flat memory model and the stdcall convention. [build.cmd](build.cmd) assembles the programs with `ml.exe /coff` and links them with `/machine:x86`.

The four files in [src/](src/) are included by the launcher. Build the two entry points through the supplied script. The resource file defines the window layout. PowerShell is used for testing only.

To verify a local build, run `dumpbin /headers bin\CrashLens.exe` in the Visual Studio developer prompt. Look for `14C machine (x86)`. The Windows workflow also checks the machine type of each executable.

## How it works

- **Cases.asm** builds six small programs from one source with different CASE_ID values.
- [Engine.asm](src/Engine.asm) starts one child under the Windows debugger. It allows first-chance exceptions to reach program handlers and captures integer and control context on an unhandled exception.
- [Results.asm](src/Results.asm) checks the observed result against the selected example and formats the report. Explanations are specific to the known source. There is no general instruction decoder.
- **Dashboard.rc** and [Display.asm](src/Display.asm) define the dialog and ten register rows. **CrashLens.asm** handles case selection, report saving and the automated test entry point. [Api.asm](src/Api.asm) declares the Windows functions.

## Verification

Test failure codes 1 through 6 correspond to NormalApp, DivideByZero, InvalidMemory, OverflowTest, ValidDivision and HandledSignal. Code 7 means the post-fault reset test failed. Code 10 means the path is too long. Use the Windows workflow or run the tests locally. See [testing notes](TESTING.md) for the automated dashboard check, manual results and remaining checks.

## Limits

- The launcher uses ANSI paths and a synchronous five-second event budget per child. Reopen it after a timeout.
- Reports contain live addresses that vary by run. Keep reports private. No raw process memory is exported.
- An exception explains the immediate failure. Determining how the incorrect value originated still requires source review.
