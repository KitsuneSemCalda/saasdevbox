;;; init.el -*- lexical-binding: t; -*-
;; The box's Doom modules for its stacks, in a terminal (`emacs -nw`).
;; vibedevbox-emacs-setup copied this to ~/.config/doom; it is yours now.
;; After changing it, run `doom sync`. `SPC h d h` is Doom's help.

(doom! :completion
       (corfu +orderless)
       vertico

       :ui
       doom
       dashboard
       hl-todo
       modeline
       ophints
       (popup +defaults)
       (vc-gutter +pretty)
       workspaces

       :editor
       (evil +everywhere)
       file-templates
       fold
       format            ; SPC c f formats; nothing is reformatted on save
       snippets

       :emacs
       dired
       electric
       undo
       vc

       :term
       eshell

       :checkers
       syntax

       :tools
       editorconfig
       (eval +overlay)
       lookup
       (lsp +eglot)      ; Emacs's own LSP client
       magit

       :os
       tty               ; clipboard through the terminal (OSC 52), cursor shape

       :lang
       (dart +lsp +flutter)
       data
       (elixir +lsp)     ; the box has no Elixir language server; install one to use it
       emacs-lisp
       (go +lsp)
       (javascript +lsp)
       (json +lsp)
       markdown
       org
       (ruby +rails +lsp)
       sh
       (web +lsp)
       (yaml +lsp)

       :config
       (default +bindings +smartparens))
