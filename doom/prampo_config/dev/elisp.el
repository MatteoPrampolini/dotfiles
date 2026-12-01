;;; ../dotfiles/doom/prampo_config/dev/elips.el -*- lexical-binding: t; -*-



;; eglot-format versione elisp
(defun prampo/elisp-format-buffer ()
  (interactive)
  (save-excursion
    (indent-region (point-min) (point-max))))
;; highlight external libraries like f (for files)
(use-package! highlight-defined
  :hook (emacs-lisp-mode . highlight-defined-mode))
