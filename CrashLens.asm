; 32-bit x86 Assembly | Microsoft Macro Assembler (ml.exe)
.686
.model flat,stdcall
option casemap:none
include src\Api.asm
include src\Engine.asm
.data
divText BYTE "DIV ECX tried to divide 42 by zero. ECX holds the divisor. Check that it is nonzero before division.",0
readText BYTE "Access violation. The example attempted a read through a null pointer. Check the address before using it.",0
overText BYTE "Signed overflow. ADD set OF, then the example called RaiseException. EIP points into exception handling, not the ADD.",0
unknownText BYTE "Unexpected exception for this case. A root cause has not been established.",0
noSnap BYTE "CPU state unavailable.",0
filterText BYTE "Text reports (*.txt)",0,"*.txt",0,0
extText BYTE "txt",0
titleText BYTE "CrashLens",0
savedText BYTE "Report saved.",0
failedText BYTE "Could not write the complete report.",0
pathText BYTE "Use a shorter installation path.",0
.data?
outputText BYTE 2048 DUP(?)
fullName BYTE 300 DUP(?)
namePtr DWORD ?
caseName DWORD ?
caseIdx DWORD ?
dialogHandle DWORD ?
saveInfo DWORD 19 DUP(?)
savePath BYTE 260 DUP(?)
fileHandle DWORD ?
written DWORD ?
reportSize DWORD ?
.code
include src\Results.asm
include src\Display.asm
; Resolve each example beside CrashLens even after using the Save dialog.
PreparePath PROC uses edi
    invoke GetModuleFileNameA,0,ADDR fullName,260
    test eax,eax
    jz pathFail
    cmp eax,238
    jae pathFail
    lea edi,fullName[eax]
scanBack:
    cmp edi,OFFSET fullName
    jbe pathFail
    dec edi
    cmp BYTE PTR [edi],92
    jne scanBack
    inc edi
    mov namePtr,edi
    xor eax,eax
    ret
pathFail:
    mov eax,1
    ret
PreparePath ENDP

; EAX = zero-based case selector. Return nonzero if the observed result differs.
RunCase PROC uses esi edi ebx
    mov caseIdx,eax
    mov esi,caseList[eax*4]
    mov caseName,esi
    mov edi,namePtr
    cld
copyName:
    lodsb
    stosb
    test al,al
    jnz copyName
    invoke Investigate,ADDR fullName
    call DescribeRun
    ret
RunCase ENDP

SaveReport PROC uses ebx
    mov saveInfo,76
    mov eax,dialogHandle
    mov saveInfo[4],eax
    mov saveInfo[12],OFFSET filterText
    mov saveInfo[24],1
    mov saveInfo[28],OFFSET savePath
    mov saveInfo[32],260
    mov saveInfo[52],080Ah
    mov saveInfo[60],OFFSET extText
    mov savePath,0
    invoke GetSaveFileNameA,ADDR saveInfo
    test eax,eax
    jz saveDone
    invoke CreateFileA,ADDR savePath,40000000h,0,0,2,80h,0
    cmp eax,-1
    je saveBad
    mov fileHandle,eax
    invoke lstrlenA,ADDR outputText
    mov reportSize,eax
    invoke WriteFile,fileHandle,ADDR outputText,reportSize,ADDR written,0
    mov ebx,eax
    invoke CloseHandle,fileHandle
    test ebx,ebx
    jz saveBad
    mov eax,written
    cmp eax,reportSize
    jne saveBad
    invoke MessageBoxA,dialogHandle,ADDR savedText,ADDR titleText,40h
    jmp saveDone
saveBad:
    invoke MessageBoxA,dialogHandle,ADDR failedText,ADDR titleText,10h
saveDone:
    ret
SaveReport ENDP

DialogProc PROC hwndArg:DWORD,msgArg:DWORD,wpArg:DWORD,lpArg:DWORD
    cmp msgArg,138h
    je dlgColour
    cmp msgArg,110h
    je dlgInit
    cmp msgArg,10h
    je dlgExit
    cmp msgArg,111h
    jne dlgSkip
    movzx eax,WORD PTR wpArg
    cmp eax,2
    je dlgExit
    cmp eax,211
    je dlgSave
    sub eax,201
    cmp eax,5
    ja dlgSkip
    call RunCase
    call ShowRun
    invoke InvalidateRect,hwndArg,0,1
    invoke GetDlgItem,hwndArg,211
    invoke EnableWindow,eax,1
    jmp dlgHandled
dlgInit:
    mov eax,hwndArg
    mov dialogHandle,eax
    mov statusInk,00814514h
    mov focusRow,-1
    invoke GetDlgItem,hwndArg,211
    invoke EnableWindow,eax,0
    jmp dlgHandled
dlgSave:
    call SaveReport
    jmp dlgHandled
dlgColour:
    invoke GetDlgCtrlID,lpArg
    cmp eax,310
    je dlgOutcome
    cmp eax,301
    je dlgBlue
    cmp eax,302
    je dlgBlue
    sub eax,400
    cmp eax,39
    ja dlgSkip
    xor edx,edx
    mov ecx,10
    div ecx
    cmp edx,focusRow
    jne dlgSkip
    mov eax,002B24AEh
    jmp dlgPaint
dlgBlue:
    mov eax,00814514h
    jmp dlgPaint
dlgOutcome:
    mov eax,statusInk
dlgPaint:
    invoke SetTextColor,wpArg,eax
    invoke SetBkMode,wpArg,1
    invoke GetSysColorBrush,15
    ret
dlgExit:
    invoke EndDialog,hwndArg,0
dlgHandled:
    mov eax,1
    ret
dlgSkip:
    xor eax,eax
    ret
DialogProc ENDP
start:
    call PreparePath
    test eax,eax
    jz readyPath
    invoke MessageBoxA,0,ADDR pathText,ADDR titleText,10h
    invoke ExitProcess,10
readyPath:
IFDEF CHECK_MODE
    xor ebx,ebx
testNext:
    mov eax,ebx
    call RunCase
    inc ebx
    test eax,eax
    jnz testFail
    cmp ebx,6
    jb testNext
    mov eax,1
    call RunCase
    mov ebx,7
    test eax,eax
    jnz testFail
    xor eax,eax
    call RunCase
    test eax,eax
    jnz testFail
    cmp captured,0
    jne testFail
    cmp focusRow,-1
    jne testFail
    invoke ExitProcess,0
testFail:
    invoke ExitProcess,ebx
ELSE
    invoke GetModuleHandleA,0
    invoke DialogBoxParamA,eax,101,0,ADDR DialogProc,0
    invoke ExitProcess,eax
ENDIF
END start
