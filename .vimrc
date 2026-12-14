" ==============================================================================
" ~/.vimrc - Lightweight Minimal IDE (Native Vim, No External Plugins Needed)
" Mirrored from Neovim setup (Keymaps, Netrw Tree, Options)
" ==============================================================================

" --- Leader Key ---
let mapleader = " "
let maplocalleader = " "

" --- General Settings ---
set nocompatible
filetype plugin indent on
syntax on
set encoding=utf-8
set fileencoding=utf-8
set noswapfile
set nobackup
set undofile
if !isdirectory(expand('~/.vim/undo'))
    silent !mkdir -p ~/.vim/undo > /dev/null 2>&1
endif
set undodir=~/.vim/undo

" --- Clipboard (termasuk dukungan Vim 9.2 +clipboard_provider tanpa gvim) ---
if !has('clipboard') && has('clipboard_provider')
    function! s:ExtClipCopy(cmd_clip, cmd_prim, reg, type, lines) abort
        let l:cmd = (a:reg ==# '+') ? a:cmd_clip : a:cmd_prim
        let l:text = join(a:lines, "\n") . (a:type ==# 'V' ? "\n" : '')
        silent call system(l:cmd . ' >/dev/null 2>&1', l:text)
    endfunction

    function! s:ExtClipPaste(cmd_clip, cmd_prim, reg) abort
        let l:cmd = (a:reg ==# '+') ? a:cmd_clip : a:cmd_prim
        silent let l:raw = system(l:cmd . ' 2>/dev/null')
        if v:shell_error
            return ['', []]
        endif
        let l:type = (l:raw =~# "\n$") ? 'V' : 'v'
        let l:lines = split(l:raw, "\n", 1)
        if l:type ==# 'V' && !empty(l:lines) && l:lines[-1] ==# ''
            call remove(l:lines, -1)
        endif
        return [l:type, l:lines]
    endfunction

    let v:clipproviders['xsel'] = {
        \ 'available': {-> !empty($DISPLAY) && executable('xsel')},
        \ 'copy':  {'+': {r, t, l -> s:ExtClipCopy('xsel -ib', 'xsel -ip', r, t, l)},
        \           '*': {r, t, l -> s:ExtClipCopy('xsel -ib', 'xsel -ip', r, t, l)}},
        \ 'paste': {'+': {r -> s:ExtClipPaste('xsel -ob', 'xsel -op', r)},
        \           '*': {r -> s:ExtClipPaste('xsel -ob', 'xsel -op', r)}},
        \ }
    let v:clipproviders['xclip'] = {
        \ 'available': {-> !empty($DISPLAY) && executable('xclip')},
        \ 'copy':  {'+': {r, t, l -> s:ExtClipCopy('xclip -in -selection clipboard', 'xclip -in -selection primary', r, t, l)},
        \           '*': {r, t, l -> s:ExtClipCopy('xclip -in -selection clipboard', 'xclip -in -selection primary', r, t, l)}},
        \ 'paste': {'+': {r -> s:ExtClipPaste('xclip -out -selection clipboard', 'xclip -out -selection primary', r)},
        \           '*': {r -> s:ExtClipPaste('xclip -out -selection clipboard', 'xclip -out -selection primary', r)}},
        \ }
    let v:clipproviders['wl'] = {
        \ 'available': {-> !empty($WAYLAND_DISPLAY) && executable('wl-copy') && executable('wl-paste')},
        \ 'copy':  {'+': {r, t, l -> s:ExtClipCopy('wl-copy', 'wl-copy --primary', r, t, l)},
        \           '*': {r, t, l -> s:ExtClipCopy('wl-copy', 'wl-copy --primary', r, t, l)}},
        \ 'paste': {'+': {r -> s:ExtClipPaste('wl-paste --no-newline', 'wl-paste --primary --no-newline', r)},
        \           '*': {r -> s:ExtClipPaste('wl-paste --no-newline', 'wl-paste --primary --no-newline', r)}},
        \ }
    let v:clipproviders['mac'] = {
        \ 'available': {-> has('macunix') && executable('pbcopy') && executable('pbpaste')},
        \ 'copy':  {'+': {r, t, l -> s:ExtClipCopy('pbcopy', 'pbcopy', r, t, l)},
        \           '*': {r, t, l -> s:ExtClipCopy('pbcopy', 'pbcopy', r, t, l)}},
        \ 'paste': {'+': {r -> s:ExtClipPaste('pbpaste', 'pbpaste', r)},
        \           '*': {r -> s:ExtClipPaste('pbpaste', 'pbpaste', r)}},
        \ }
    set clipmethod=wl,xsel,xclip,mac
endif
set clipboard=unnamedplus

" --- Indentation (2 spaces like Neovim) ---
set expandtab
set shiftwidth=2
set softtabstop=2
set tabstop=2
set shiftround
set autoindent
set smartindent

" --- UI Settings ---
set number
set relativenumber
set cursorline
set nowrap
set scrolloff=10
set laststatus=2
set showcmd
set ruler
set wildmenu
set wildmode=longest:full,full
set mouse=a
set termguicolors
set background=dark
silent! colorscheme desert

" --- Search Settings ---
set incsearch
set ignorecase
set smartcase
set showmatch
set hlsearch

" --- Backspace & History ---
set backspace=indent,eol,start
set history=1000
set autowrite

" ==============================================================================
" Native File Explorer (Netrw as Neo-Tree Clone)
" ==============================================================================
let g:netrw_banner = 0             " Sembunyikan banner help netrw
let g:netrw_liststyle = 3          " Tree view style
let g:netrw_browse_split = 4       " Buka file di window sebelumnya
let g:netrw_altv = 1               " Buka split ke kanan
let g:netrw_winsize = 25           " Lebar panel tree (25%)
let g:netrw_list_hide = '^\./\$,^\.\./\$'
let g:netrw_hide = 0               " Tampilkan hidden files

" Smart create file/folder (mirip Neo-tree: ketik nama file langsung, atau tambah '/' untuk folder)
function! s:NetrwCreate()
    let l:name = input("Add new file/folder (end with / for directory): ")
    if empty(l:name)
        return
    endif
    if l:name =~# '/$'
        " Buat folder
        execute 'silent !mkdir -p ' . fnameescape(l:name)
    else
        " Buat parent directory jika ada, lalu touch file
        let l:dir = fnamemodify(l:name, ':h')
        if l:dir !=# '.' && !isdirectory(l:dir)
            execute 'silent !mkdir -p ' . fnameescape(l:dir)
        endif
        execute 'silent !touch ' . fnameescape(l:name)
    endif
    redraw!
    " Refresh view
    normal! <C-L>
endfunction

" Map shortcut di dalam Netrw sama persis seperti Neo-tree
augroup NetrwNeoTreeKeymaps
    autocmd!
    autocmd FileType netrw nmap <buffer> a :call <SID>NetrwCreate()<CR>
    autocmd FileType netrw nmap <buffer> d D
    autocmd FileType netrw nmap <buffer> r R
    autocmd FileType netrw nmap <buffer> l <CR>
    autocmd FileType netrw nmap <buffer> h -
    autocmd FileType netrw nmap <buffer> q :call ToggleNetrw()<CR>
augroup END

" Toggle Native File Tree with <leader>e / <C-e>
function! ToggleNetrw()
    let l:found = 0
    for w in range(1, winnr('$'))
        if getbufvar(winbufnr(w), '&filetype') ==# 'netrw'
            let l:found = 1
            execute w . 'wincmd c'
            break
        endif
    endfor
    if !l:found
        execute 'Vexplore'
    endif
endfunction

" ==============================================================================
" Keymaps (Disamakan 100% dengan Neovim Kamu)
" ==============================================================================

" Escape mode
inoremap jj <Esc>
vnoremap jk <Esc>

" Save & Quit
nnoremap <C-s> :w<CR>
inoremap <C-s> <Esc>:w<CR>a
nnoremap <leader>q :q<CR>

" File Tree Toggle (mirip Neo-tree <leader>e)
nnoremap <silent> <leader>e :call ToggleNetrw()<CR>
nnoremap <silent> <C-e> :call ToggleNetrw()<CR>

" Buffer Navigation & Management (Next, Prev, Close)
nnoremap <S-l> :bnext<CR>
nnoremap <S-h> :bprev<CR>
nnoremap <leader>x :bdelete<CR>
nnoremap <leader>b :ls<CR>:b<Space>

" Clear Search Highlight
nnoremap <silent> <Esc> :nohlsearch<CR>

" Window Navigation (Ctrl + h/j/k/l)
nnoremap <C-h> <C-w>h
nnoremap <C-j> <C-w>j
nnoremap <C-k> <C-w>k
nnoremap <C-l> <C-w>l

" Window Splits (<leader>sv, <leader>sh, <leader>se, <leader>sx)
nnoremap <leader>sv <C-w>v
nnoremap <leader>sh <C-w>s
nnoremap <leader>se <C-w>=
nnoremap <leader>sx :close<CR>

" File / Find Helper (Native fuzzy-ish file finder via :find)
set path+=**
nnoremap <leader>ff :find<Space>
nnoremap <leader>fg :vimgrep // **/*<Left><Left><Left><Left><Left><Left>

" Terminal Split
if has('terminal')
    nnoremap <leader>t :terminal<CR>
endif
