# Neutral shells for the site's pictures: no history, no host or user name, made-up output.
HISTFILE=/dev/null
unsetopt PROMPT_SP
cd "${ZEMBIL_SITE_DIR:-$TMPDIR}" 2>/dev/null
PROMPT='%F{cyan}~/projects/catalog%f %F{magenta}main%f %F{green}❯%f '
RPROMPT=''
git() {
  case $1 in
    log)
      print -P '%F{yellow}c41aa02%f %F{cyan}(HEAD -> main)%f search: rank exact titles first'
      print -P '%F{yellow}77d0b5e%f price: round to whole cents'
      print -P '%F{yellow}19c4f83%f ui: empty results and "did you mean"'
      print -P '%F{yellow}e5a6620%f index: batch inserts, 40k books in 0.4 s'
      print -P '%F{yellow}3b9e1d7%f api: cache search keys'
      print -P '%F{yellow}8a20f4c%f tests: run in UTC on CI' ;;
    diff)
      print -P ' src/search/index.ts | 14 %F{green}++++++++%f%F{red}------%f'
      print -P ' src/search/rank.ts  |  9 %F{green}+++++++%f%F{red}--%f'
      print -P ' 2 files changed, 15 insertions(+), 8 deletions(-)' ;;
    *)
      print 'On branch main'
      print "Your branch is up to date with 'origin/main'."
      print ''
      print 'nothing to commit, working tree clean' ;;
  esac
}
pnpm() {
  case $1 in
    test)
      print ''
      print -P ' %F{green}✓%f src/search/rank.test.ts (18)'
      print -P ' %F{green}✓%f src/search/index.test.ts (31)'
      print -P ' %F{green}✓%f src/price.test.ts (14)'
      print ''
      print -P ' %F{245}Test Files%f  %F{green}3 passed%f (3)'
      print -P '      %F{245}Tests%f  %F{green}63 passed%f (63)'
      print -P '   %F{245}Duration%f  1.12s'
      print '' ;;
    dev)
      print ''
      print -P '  %F{green}VITE%f v7.1.2  ready in %F{white}312 ms%f'
      print ''
      print -P '  %F{green}➜%f  Local:   %F{cyan}http://localhost:5173/%f'
      print -P '  %F{245}➜  Network: use --host to expose%f'
      print ''
      print -P '%F{245}09:41:12%f %F{cyan}[vite]%f page reload %F{245}src/App.tsx%f'
      print -P '%F{245}09:41:31%f %F{cyan}[vite]%f hmr update %F{245}/src/search/rank.ts%f'
      sleep 100000 ;;
  esac
}
tsc() {
  print -P '%F{245}[09:41:02]%f Starting compilation in watch mode...'
  print ''
  print -P '%F{245}[09:41:04]%f Found 0 errors. Watching for file changes.'
  sleep 100000
}
clear
