; x86 MASM include module: Windows debug event loop. Assembled through CrashLens.asm.
; Win32 x86 ABI. DEBUG_EVENT union starts at byte 12.
DE_PID EQU 4
DE_TID EQU 8
DE_DATA EQU 12
DE_ADDR EQU 24
DE_FIRST EQU 92
; x86 CONTEXT offsets from winnt.h, integer and control groups.
X_EDI EQU 156
X_ESI EQU 160
X_EBX EQU 164
X_EDX EQU 168
X_ECX EQU 172
X_EAX EQU 176
X_EBP EQU 180
X_EIP EQU 184
X_FLAGS EQU 192
X_ESP EQU 196
.data?
startupInfo BYTE 68 DUP(?)
procInfo DWORD 4 DUP(?)
dbg DWORD 32 DUP(?)
ALIGN 16
cpuState DWORD 180 DUP(?)
threadRef DWORD ?
started DWORD ?
replyCode DWORD ?
faultCode DWORD ?
faultAddr DWORD ?
exitStatus DWORD ?
captured DWORD ?
sawBreak DWORD ?
sawSignal DWORD ?
lastErr DWORD ?
.data
caseA BYTE "NormalApp.exe",0
caseB BYTE "DivideByZero.exe",0
caseC BYTE "InvalidMemory.exe",0
caseD BYTE "OverflowTest.exe",0
caseE BYTE "ValidDivision.exe",0
caseF BYTE "HandledSignal.exe",0
caseList DWORD OFFSET caseA,OFFSET caseB,OFFSET caseC,OFFSET caseD,OFFSET caseE,OFFSET caseF
expectedCodes DWORD 0,0C0000094h,0C0000005h,0C0000095h,0,0
.code
; No attach or user-supplied command line. The caller supplies one fixed path.
Investigate PROC uses ebx esi edi, appPath:DWORD
    mov captured,0
    mov faultCode,0
    mov sawBreak,0
    mov sawSignal,0
    mov exitStatus,-1
    mov lastErr,0
    mov DWORD PTR startupInfo,68
    invoke CreateProcessA,appPath,0,0,0,0,2,0,0,ADDR startupInfo,ADDR procInfo
    test eax,eax
    jz launchFailure
    invoke GetTickCount
    mov started,eax
awaitEvent:
    invoke GetTickCount
    sub eax,started
    cmp eax,5000
    jae timedOut
    mov ecx,5000
    sub ecx,eax
    invoke WaitForDebugEvent,ADDR dbg,ecx
    test eax,eax
    jz debugFailure
    mov replyCode,10002h
    mov eax,dbg
    cmp eax,3
    je closeImage
    cmp eax,6
    je closeImage
    cmp eax,5
    je recordExit
    cmp eax,1
    jne resumeEvent
    ; Only consume the loader breakpoint. Pass first-chance faults to Windows.
    mov eax,dbg[DE_DATA]
    cmp eax,80000003h
    jne candidate
    cmp sawBreak,0
    jne candidate
    mov sawBreak,1
    jmp resumeEvent
candidate:
    mov replyCode,80010001h
    cmp dbg[DE_FIRST],0
    je unhandledEvent
    cmp eax,0E0420042h
    jne resumeEvent
    mov sawSignal,1
    jmp resumeEvent
unhandledEvent:
    mov faultCode,eax
    mov eax,dbg[DE_ADDR]
    mov faultAddr,eax
    mov cpuState,10003h
    invoke OpenThread,8,0,dbg[DE_TID]
    test eax,eax
    jz resumeEvent
    mov threadRef,eax
    invoke GetThreadContext,threadRef,ADDR cpuState
    mov captured,eax
    invoke CloseHandle,threadRef
    jmp resumeEvent
closeImage:
    cmp dbg[DE_DATA],0
    je resumeEvent
    invoke CloseHandle,dbg[DE_DATA]
    jmp resumeEvent
recordExit:
    mov eax,dbg[DE_DATA]
    mov exitStatus,eax
resumeEvent:
    invoke ContinueDebugEvent,dbg[DE_PID],dbg[DE_TID],replyCode
    test eax,eax
    jz debugFailure
    cmp dbg,5
    jne awaitEvent
    xor ebx,ebx
    jmp finishDebug
timedOut:
    mov lastErr,1460
    jmp stopCase
debugFailure:
    invoke GetLastError
    mov lastErr,eax
stopCase:
    invoke TerminateProcess,procInfo,99
    mov ebx,1
finishDebug:
    invoke CloseHandle,procInfo[4]
    invoke CloseHandle,procInfo
    mov eax,ebx
    ret
launchFailure:
    invoke GetLastError
    mov lastErr,eax
    mov eax,1
    ret
Investigate ENDP
