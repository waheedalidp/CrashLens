; x86 MASM include module: Evidence formatting and result checks. Assembled through CrashLens.asm.
; One result feeds both the screen and the saved text.
.data
readyLabel BYTE "READY",0
normalLabel BYTE "NORMAL EXIT",0
validLabel BYTE "DIVISION COMPLETE",0
handledLabel BYTE "HANDLED EXCEPTION",0
crashLabel BYTE "UNHANDLED EXCEPTION",0
badLabel BYTE "UNEXPECTED RESULT",0
errLabel BYTE "SESSION ERROR",0
missingLabel BYTE "UNHANDLED EXCEPTION   /   CPU STATE UNAVAILABLE",0
normalWhy BYTE "The example calculated 40 + 2 - 42 and exited with zero. Windows reported no unhandled fault.",0
validWhy BYTE "42 / 6 = 7. This example returns its quotient as the exit code. Compare with Divide by zero, where ECX holds 0.",0
handledWhy BYTE "Windows reported the first-chance signal 0xE0420042. The program handled it and returned zero. No second-chance fault occurred.",0
failWhy BYTE "The result differs from this example's expected outcome. Rebuild all six examples together.",0
errWhy BYTE "Check that the examples are present. Close CrashLens and reopen it after a timeout.",0
faultInfo BYTE "%s    |    Code 0x%08X    |    Address 0x%08X",0
exitInfo BYTE "%s    |    Exit code %u",0
errorInfo BYTE "%s    |    Windows error %u",0
reportHdr BYTE "CrashLens  /  x86 investigation",13,10,"Outcome: %s",13,10,"%s",13,10,13,10,"Explanation",13,10,"%s",13,10,13,10,0
noCpu BYTE "CPU state: no unhandled exception snapshot.",13,10,0
cpuHdr BYTE "CPU state     Hex         Unsigned     Role",13,10,0
cpuRow BYTE "%-10s    %08X    %-10u   %s",13,10,0
asHex BYTE "%08X",0
asUnsigned BYTE "%u",0
dashText BYTE "--",0
regOffsets DWORD X_EAX,X_EBX,X_ECX,X_EDX,X_ESI,X_EDI,X_EBP,X_ESP,X_EIP,X_FLAGS
regLabels BYTE "EAX",0,0,0,0,0,"EBX",0,0,0,0,0,"ECX",0,0,0,0,0,"EDX",0,0,0,0,0
 BYTE "ESI",0,0,0,0,0,"EDI",0,0,0,0,0,"EBP",0,0,0,0,0,"ESP",0,0,0,0,0
 BYTE "EIP",0,0,0,0,0,"EFLAGS",0,0
role0 BYTE "Accumulator",0
role1 BYTE "Base register",0
role2 BYTE "Counter",0
role3 BYTE "Data register",0
role4 BYTE "Source index",0
role5 BYTE "Destination index",0
role6 BYTE "Base pointer",0
role7 BYTE "Stack pointer",0
role8 BYTE "Instruction pointer",0
role9 BYTE "Flags at capture",0
roles DWORD OFFSET role0,OFFSET role1,OFFSET role2,OFFSET role3,OFFSET role4
 DWORD OFFSET role5,OFFSET role6,OFFSET role7,OFFSET role8,OFFSET role9
divLow BYTE "Dividend (low)",0
divHigh BYTE "Dividend (high)",0
divZero BYTE "Divisor = zero",0
nullRead BYTE "Null read address",0
raiseAt BYTE "Exception location",0
.data?
statusPtr DWORD ?
whyPtr DWORD ?
detailText BYTE 192 DUP(?)
statusInk DWORD ?
focusRow DWORD ?
checkResult DWORD ?
hexCell BYTE 16 DUP(?)
decCell BYTE 16 DUP(?)
.code
; ESI is a register row index. Return its role in EAX.
RowRole PROC
    mov eax,roles[esi*4]
    cmp focusRow,2
    jne rrOther
    cmp esi,0
    jne rrDiv
    mov eax,OFFSET divLow
rrDiv:
    cmp esi,2
    jne rrHigh
    mov eax,OFFSET divZero
rrHigh:
    cmp esi,3
    jne rrDone
    mov eax,OFFSET divHigh
    ret
rrOther:
    cmp esi,focusRow
    jne rrDone
    cmp esi,0
    jne rrRaise
    mov eax,OFFSET nullRead
    ret
rrRaise:
    mov eax,OFFSET raiseAt
rrDone:
    ret
RowRole ENDP

ComposeReport PROC uses esi edi ebx
    invoke wsprintfA,ADDR outputText,ADDR reportHdr,statusPtr,ADDR detailText,whyPtr
    lea edi,outputText[eax]
    cmp captured,0
    jne crSnapshot
    cmp faultCode,0
    jne crMissing
    invoke wsprintfA,edi,ADDR noCpu
    ret
crMissing:
    invoke wsprintfA,edi,ADDR noSnap
    ret
crSnapshot:
    invoke wsprintfA,edi,ADDR cpuHdr
    add edi,eax
    xor esi,esi
crLoop:
    call RowRole
    mov ebx,eax
    mov ecx,regOffsets[esi*4]
    mov edx,cpuState[ecx]
    lea ecx,regLabels[esi*8]
    invoke wsprintfA,edi,ADDR cpuRow,ecx,edx,edx,ebx
    add edi,eax
    inc esi
    cmp esi,10
    jb crLoop
    ret
ComposeReport ENDP

; Set green for a verified exit, red for a fault and amber for missing data.
DescribeRun PROC
    mov checkResult,1
    mov focusRow,-1
    mov statusInk,0004679Ah
    mov statusPtr,OFFSET badLabel
    mov whyPtr,OFFSET failWhy
    test eax,eax
    jz drObserved
    mov captured,0
    mov statusPtr,OFFSET errLabel
    mov whyPtr,OFFSET errWhy
    invoke wsprintfA,ADDR detailText,ADDR errorInfo,caseName,lastErr
    jmp drDone
drObserved:
    cmp faultCode,0
    jne drFault
    invoke wsprintfA,ADDR detailText,ADDR exitInfo,caseName,exitStatus
    cmp caseIdx,4
    je drValid
    cmp exitStatus,0
    jne drDone
    cmp caseIdx,5
    je drHandled
    cmp caseIdx,0
    jne drDone
    mov statusPtr,OFFSET normalLabel
    mov whyPtr,OFFSET normalWhy
    jmp drGreen
drValid:
    cmp exitStatus,7
    jne drDone
    mov statusPtr,OFFSET validLabel
    mov whyPtr,OFFSET validWhy
    jmp drGreen
drHandled:
    cmp sawSignal,1
    jne drDone
    mov statusPtr,OFFSET handledLabel
    mov whyPtr,OFFSET handledWhy
drGreen:
    mov statusInk,00456A00h
    jmp drPass
drFault:
    invoke wsprintfA,ADDR detailText,ADDR faultInfo,caseName,faultCode,faultAddr
    mov statusPtr,OFFSET missingLabel
    mov whyPtr,OFFSET unknownText
    cmp captured,0
    je drDone
    mov statusPtr,OFFSET crashLabel
    mov statusInk,002B24AEh
    mov ecx,caseIdx
    mov eax,faultCode
    cmp eax,expectedCodes[ecx*4]
    jne drDone
    cmp ecx,1
    je drDivide
    cmp ecx,2
    je drRead
    mov focusRow,8
    mov whyPtr,OFFSET overText
    jmp drPass
drDivide:
    cmp cpuState[X_ECX],0
    jne drDone
    cmp cpuState[X_EDX],0
    jne drDone
    cmp cpuState[X_EAX],42
    jne drDone
    mov focusRow,2
    mov whyPtr,OFFSET divText
    jmp drPass
drRead:
    cmp cpuState[X_EAX],0
    jne drDone
    mov focusRow,0
    mov whyPtr,OFFSET readText
drPass:
    mov checkResult,0
drDone:
    call ComposeReport
    mov eax,checkResult
    ret
DescribeRun ENDP
