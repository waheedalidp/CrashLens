# Testing CrashLens

## Recorded Windows walkthrough

| Case | Evidence from the six-case application |
|---|---|
| Valid division | User confirmed successful division and quotient 7. |
| Divide by zero | Dashboard showed 0xC0000094, EAX = 42 and highlighted ECX = 0. |
| Normal exit | User confirmed the previous fault was cleared. |
| Invalid read | Dashboard showed 0xC0000005 and highlighted the null address in EAX. |
| Signed overflow | Dashboard showed 0xC0000095 and identified EIP as the exception location. |
| Handled exception | Exported report showed exit code 0, recovery and no unhandled snapshot. |

## Automated checks

After building, run `powershell.exe -NoProfile -File .\tests\dashboard.ps1` from the repository root on an unlocked Windows desktop. The script launches a fresh instance, exercises all six buttons, checks values and labels, verifies the Save button state and checks that old values clear. The Windows workflow runs the engine and dashboard checks. Colours, keyboard navigation, layout and the native Save dialog still need manual review.

Run test.cmd from an extracted copy. CheckLens.exe uses the same engine as the GUI. A PASS covers observed outcomes, register availability on unhandled examples, selected operand checks and a second normal run after a fault. It does not certify the GUI.

## Desktop checks

1. Start CrashLens. Save report should be disabled until the first result.
2. Choose Valid division. Confirm quotient 7 and blank CPU values.
3. Select Divide by zero. Check for red status text, highlighted ECX, EAX 0000002A and decimal 42. Compare EIP to the exception location.
4. Save as a new text file. Check the case, status, address and all ten rows in Notepad. Cancel a second save. The original should be unchanged.
5. Choose Normal exit. No old values should remain. Save to a different file and confirm the previous snapshot is absent.
6. Choose Invalid read. The highlight should move to EAX. The failing instruction address and the zero data address serve different purposes.
7. Choose Signed overflow. EIP marks the reported exception location. Do not expect to see the earlier arithmetic flags.
8. Choose Handled exception. The application should exit successfully without a crash snapshot.
9. Check keyboard navigation with Tab and Enter, close the dialog and repeat at your usual display scaling.

Record Windows version, test.cmd output and any unexpected results. Display addresses may change each time.
