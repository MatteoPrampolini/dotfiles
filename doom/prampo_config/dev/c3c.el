;;; ../dotfiles/doom/prampo_config/dev/c3c.el -*- lexical-binding: t; -*-

(require 'treesit)

(add-to-list 'treesit-language-source-alist
             '(c3 "https://github.com/c3lang/tree-sitter-c3"))

(unless (treesit-language-available-p 'c3)
  (treesit-install-language-grammar 'c3))

(use-package! c3-ts-mode
  :mode ("\\.c3\\'" . c3-ts-mode)
  :config
  (setq c3-ts-mode-indent-offset 4
        treesit-font-lock-level 4))
