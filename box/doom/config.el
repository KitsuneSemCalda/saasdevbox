;;; config.el -*- lexical-binding: t; -*-
;; The box's Doom settings. vibedevbox-emacs-setup copied this to ~/.config/doom
;; and never overwrites it.

(setq doom-theme 'doom-one
      display-line-numbers-type t
      org-directory "~/org/"
      ;; Ask before quitting only when something is unsaved.
      confirm-kill-emacs nil)

;; Language servers in the box: gopls, ruby-lsp, Dart's (from Flutter), and the
;; HTML, CSS, JSON, YAML, TypeScript and TOML servers from the Arch snapshot.
;; Eglot knows most of them; these are the ones it would pick differently.
(after! eglot
  (add-to-list 'eglot-server-programs '((ruby-mode ruby-ts-mode) "ruby-lsp"))
  (add-to-list 'eglot-server-programs '((conf-toml-mode toml-ts-mode) "taplo" "lsp" "stdio"))
  (add-to-list 'eglot-server-programs '((web-mode :language-id "html") "vscode-html-language-server" "--stdio"))
  ;; Last, so that it comes before web-mode's entry, of which templ-mode is a kind.
  (add-to-list 'eglot-server-programs '(templ-mode "go" "tool" "templ" "lsp")))
(add-hook 'conf-toml-mode-hook #'lsp!)
(add-hook 'web-mode-hook #'lsp!)

;; Templ files of the web client: HTML highlighting from web-mode, and templ's
;; own language server (`go tool templ lsp`, the version web/go.mod pins) for
;; diagnostics, completion and formatting.
(define-derived-mode templ-mode web-mode "Templ")
(add-to-list 'auto-mode-alist '("\\.templ\\'" . templ-mode))
(add-hook 'templ-mode-hook #'lsp!)

;; Your own settings: add them below, or in a file you load from here.
