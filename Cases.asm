; 32-bit x86 Assembly | Microsoft Macro Assembler (ml.exe)
.686
.model flat,stdcall
option casemap:none
ExitProcess PROTO :DWORD
RaiseException PROTO :DWORD,:DWORD,:DWORD,:DWORD
AddVectoredExceptionHandler PROTO :DWORD,:DWORD
.data
recovered DWORD 0
.code
IF CASE_ID EQ 6
; Only resume the private continuable teaching signal.
RecoverSignal PROC infoPtr:DWORD
    mov eax,infoPtr
    mov eax,[eax]
    cmp DWORD PTR [eax],0E0420042h
    jne keepLooking
    mov recovered,1
    mov eax,-1
    ret
keepLooking:
    xor eax,eax
    ret
RecoverSignal ENDP
ENDIF
start:
IF CASE_ID EQ 1
    mov eax,40
    add eax,2
    sub eax,42
    invoke ExitProcess,eax
ELSEIF CASE_ID EQ 2
    mov eax,42
    xor edx,edx
    xor ecx,ecx
    div ecx
ELSEIF CASE_ID EQ 3
    xor eax,eax
    mov edx,[eax]
ELSEIF CASE_ID EQ 4
    mov eax,7FFFFFFFh
    add eax,1
    jno unexpected
    ; ADD only sets OF. Explicitly raise the diagnostic event.
    invoke RaiseException,0C0000095h,0,0,0
ELSEIF CASE_ID EQ 5
    mov eax,42
    xor edx,edx
    mov ecx,6
    div ecx
    ; Return the actual quotient to the observer.
    invoke ExitProcess,eax
ELSEIF CASE_ID EQ 6
    invoke AddVectoredExceptionHandler,1,ADDR RecoverSignal
    test eax,eax
    jz unexpected
    invoke RaiseException,0E0420042h,0,0,0
    cmp recovered,1
    jne unexpected
    invoke ExitProcess,0
ELSE
    .ERR
ENDIF
unexpected:
    invoke ExitProcess,99
END start
