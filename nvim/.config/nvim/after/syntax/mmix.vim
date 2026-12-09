" Additions to the built-in MMIX syntax.

" MMIXAL treats everything after the operand field as a comment (Knuth style),
" not only text after % or //. A look-behind lets the match start on the
" whitespace after the operands, so labels and opcode keywords don't win.
syn match mmixFieldComment /\v%(^\S*\s+\S+\s+%("[^"]*"|'.'|[^ \t"'])+)@<=\s+\S.*/ contains=@Spell
hi def link mmixFieldComment Comment

" Names used with TRAP, and the pseudo-ops the built-in file misses.
syn keyword mmixTrapName Halt Fopen Fclose Fread Fgets Fgetws Fwrite Fputs Fputws Fseek Ftell StdIn StdOut StdErr
hi def link mmixTrapName Constant
syn keyword mmixPseudo LOCAL PREFIX BSPEC ESPEC
