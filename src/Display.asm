; x86 MASM include module: Dashboard register display. Assembled through CrashLens.asm.
.code
ShowRun PROC uses esi edi ebx
    invoke SetDlgItemTextA,dialogHandle,310,statusPtr
    invoke SetDlgItemTextA,dialogHandle,311,ADDR detailText
    invoke SetDlgItemTextA,dialogHandle,312,whyPtr
    xor esi,esi
showRow:
    lea edi,[esi+410]
    cmp captured,0
    je clearRow
    mov eax,regOffsets[esi*4]
    mov ebx,cpuState[eax]
    invoke wsprintfA,ADDR hexCell,ADDR asHex,ebx
    invoke wsprintfA,ADDR decCell,ADDR asUnsigned,ebx
    invoke SetDlgItemTextA,dialogHandle,edi,ADDR hexCell
    add edi,10
    invoke SetDlgItemTextA,dialogHandle,edi,ADDR decCell
    jmp setRole
clearRow:
    invoke SetDlgItemTextA,dialogHandle,edi,ADDR dashText
    add edi,10
    invoke SetDlgItemTextA,dialogHandle,edi,ADDR dashText
setRole:
    add edi,10
    call RowRole
    invoke SetDlgItemTextA,dialogHandle,edi,eax
    inc esi
    cmp esi,10
    jb showRow
    ret
ShowRun ENDP
