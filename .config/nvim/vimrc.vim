" Set space as leader.
nnoremap <SPACE> <Nop>
let mapleader="\<Space>"
let maplocalleader="\\"

syntax on                   " Turn on syntax highlighting.
filetype plugin indent on   " Load filetype plugins before our FileType defaults.

set mouse=a                 " Enable mouse usage (all modes).
set clipboard^=unnamedplus  " Share system clipboard.

set number                  " Precede each line with its line number.
set relativenumber          " Show line numbers relative to cursor.
set cursorline              " Highlight current line.

set nowrap                  " Do not wrap long lines (scroll instead).
set linebreak               " Wrap at word boundaries when wrapping is enabled.
set scrolloff=5             " Minimum number of rows to keep around cursor.
set sidescrolloff=5         " Minimum number of columns to keep around cursor.

set splitbelow              " Open new panes at the bottom (e.g., terminal).
set splitright              " Open new panes on the right.

set autowrite               " Auto-save files before commands like `:!` or `:make`.
set autoread                " Auto-reload files if changed on disk.
set undofile                " Persist undo history across sessions (`~/.local/state/nvim/undo/`).

set shortmess+=A            " Don't warn when an existing swap file is found.

" Remove trailing whitespace and multiple newlines.
augroup UserWhitespace
  autocmd!
  autocmd BufWritePre * :%s/\s\+$//e
  autocmd BufWritePre * %s/\n\+\%$//e
augroup END

set incsearch               " Show matches while typing.
set ignorecase              " Make search case insensitive.
set smartcase               " Override `ignorecase` if pattern contains uppercase letters.
set gdefault                " Global (`/g`) substitution by default.

set termguicolors           " Enable 24-bit RGB colors.

set colorcolumn=73,81       " Show ruler at columns.

set smartindent             " Do smart autoindenting when starting a new line.
set tabstop=4               " Use 4 spaces per tab.
set expandtab               " Convert tabs to spaces.
set shiftwidth=4            " Shift (`<<`, `>>`, `=`) by 4 spaces by default.
set softtabstop=-1          " Pressing `<Tab>` matches indentation width (`shiftwidth`).

augroup UserFileTypes
  autocmd!
  autocmd FileType json setlocal colorcolumn=81
  autocmd FileType markdown,text,gitcommit setlocal textwidth=72 colorcolumn=73 nosmartindent
  autocmd FileType python setlocal colorcolumn=73,89
  autocmd FileType rust setlocal colorcolumn=73,101
  autocmd FileType vim setlocal colorcolumn=73

  " Apply defaults once per filetype, before EditorConfig overrides them.
  autocmd FileType html,css,javascript,javascriptreact,typescript,typescriptreact,json,lua,markdown,yaml call s:TwoSpaceIndent()
augroup END

function! s:TwoSpaceIndent() abort
  setlocal tabstop=2 shiftwidth=2 softtabstop=-1
  let b:undo_ftplugin = get(b:, 'undo_ftplugin', '')
        \ . ' | setlocal tabstop< shiftwidth< softtabstop<'
endfunction

" Leader mappings.
nnoremap <Leader><Leader> <C-^>
nnoremap <Leader>w <Cmd>setlocal wrap!<CR>
nnoremap <Leader>q <Cmd>call <SID>CloseBuffer()<CR>
nnoremap <Leader>Q <Cmd>%bd!<Bar>e#<Bar>bd#<CR>
nnoremap <Leader>B <Cmd>windo set scrollbind! cursorbind!<CR>

function! s:CloseBuffer() abort
  if &modified
    echohl ErrorMsg
    echomsg 'Buffer has unsaved changes; save it before closing.'
    echohl None
    return
  endif

  let l:buffer = bufnr('%')
  bprevious
  if bufnr('%') == l:buffer
    enew
  endif
  execute 'bdelete ' . l:buffer
endfunction

" Quickfix mappings.
nnoremap <C-j> <Cmd>cnext<CR>
nnoremap <C-k> <Cmd>cprevious<CR>

" Convenience remappings.
nnoremap <C-d> <C-d>zz
nnoremap <C-u> <C-u>zz

" Open netrw unless a plugin has already mapped `-`.
augroup UserNetrw
  autocmd!
  autocmd VimEnter * if exists(':Explore') && empty(maparg('-', 'n')) | nnoremap - <Cmd>Explore<CR>| endif
augroup END

" Force the use of `hjkl`.
noremap <Left> <Nop>
noremap <Down> <Nop>
noremap <Up> <Nop>
noremap <Right> <Nop>
" noremap! <Left> <Nop>
" noremap! <Down> <Nop>
" noremap! <Up> <Nop>
" noremap! <Right> <Nop>

" Use `Ctrl` to move around in Insert or Command mode.
noremap! <C-h> <Left>
noremap! <C-j> <Down>
noremap! <C-k> <Up>
noremap! <C-l> <Right>

" Use left and right arrows to navigate and open buffers.
nnoremap <Left> <Cmd>bprevious<CR>
nnoremap <Right> <Cmd>bnext<CR>
nnoremap <Leader><Left> <Cmd>buffers<CR>
nnoremap <Leader><Right> <Cmd>Oil<CR>
" Use up and down arrows to navigate and create tabs.
nnoremap <Up> <Cmd>tabnext<CR>
nnoremap <Down> <Cmd>tabprevious<CR>
nnoremap <Leader><Up> <Cmd>tabnew<CR>
nnoremap <Leader><Down> <Cmd>tabs<CR>

" Restore folds.
augroup remember_folds
  autocmd!
  autocmd BufWinLeave * if &buftype ==# '' | silent! mkview! | endif
  autocmd BufWinEnter * if &buftype ==# '' | silent! loadview | endif
  autocmd VimEnter * if &buftype ==# '' | silent! loadview | endif
augroup END

" Custom commands.

" Join two same-length Markdown table columns. Columns must be separated
" by an empty line. Sometimes when you copy-paste tables, it pastes one
" column after the next. This commands puts them side-by-side.
" This command assumes the cursor to be top left of the first column.
command! JoinMdCols execute "normal! ))<C-v>)kI | <Esc>((<C-v>)k$d)hP"
