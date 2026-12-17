" todo highlighting
augroup HiglightTODO
    autocmd!
    autocmd WinEnter,VimEnter * :silent! call matchadd('Todo', 'TODO', -1)
augroup END

" https://stackoverflow.com/questions/10964681/enabling-markdown-highlighting-in-vim
" markdown highlighter for vim
au BufNewFile,BufFilePre,BufRead *.md set filetype=markdown

"Add the following lines
syntax on
set smartindent
set pastetoggle=<F2>  " toggle paste mode to suppress auto-indent when pasting
set history=1000
set number                     " enable line numbers
set ruler
set tabstop=2 shiftwidth=2 expandtab softtabstop=2 "elminate tab headaches
set showmatch                  " show matching parenthesis
set nobackup
set noswapfile
set undolevels=1000      " use many muchos levels of undo
set title                " change the terminal's title

if exists('+colorcolumn')
  set colorcolumn=80
else
  au BufWinEnter * let w:m2=matchadd('ErrorMsg', '\%>80v.\+', -1)
endif

set encoding=utf-8  " The encoding displayed.
set fileencoding=utf-8  " The encoding written to file.
"set autoindent "  copy the indentation from the previous line
set showmode "show you the mode you are in
set showcmd "will show you information about the current command going on
set hidden "you can have unwritten changes to a file and open a new file
set visualbell
set cursorline "sets a cursor line where you are on
set ttyfast
set backspace=indent,eol,start " make backspace work like most other apps
set laststatus=2

"work together to highlight search results (as you type)
set incsearch
set hlsearch

"If you search for an all-lowercase string your search will be case-insensitive,
"but if one or more characters is uppercase the search will be case-sensitive
set ignorecase
set smartcase

"makes Vim handle long lines correctly lines manage my line wrapping settings
"and also show a colored column at 85 characters
set wrap
set textwidth=80
set formatoptions=qrn1

" system clipboard — Arch's vim has no +clipboard, so route "+ / "* through
" wl-clipboard (clipboard providers, vim 9.2+); unnamedplus: y/p use it
if !has('clipboard') && has('clipboard_provider')
  function! s:WlAvailable() abort
    return !empty($WAYLAND_DISPLAY) && executable('wl-copy') && executable('wl-paste')
  endfunction
  function! s:WlCopy(reg, type, lines) abort
    let l:lines = a:type ==# 'V' ? a:lines + [''] : a:lines
    silent call system('wl-copy' .. (a:reg ==# '*' ? ' --primary' : ''), join(l:lines, "\n"))
  endfunction
  function! s:WlPaste(reg) abort
    silent let l:raw = system('wl-paste -n' .. (a:reg ==# '*' ? ' --primary' : '') .. ' 2>/dev/null')
    if v:shell_error | return [] | endif
    let l:linewise = l:raw =~# '\n$'
    return [l:linewise ? 'V' : 'v', split(l:linewise ? l:raw[:-2] : l:raw, "\n", 1)]
  endfunction
  let v:clipproviders['wl'] = {
        \ 'available': function('s:WlAvailable'),
        \ 'copy': {'+': function('s:WlCopy'), '*': function('s:WlCopy')},
        \ 'paste': {'+': function('s:WlPaste'), '*': function('s:WlPaste')},
        \ }
  set clipmethod^=wl
  set clipboard=unnamedplus
endif
