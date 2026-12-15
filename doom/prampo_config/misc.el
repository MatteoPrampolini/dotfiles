;;; ../dotfiles/doom/prampo_config/misc.el -*- lexical-binding: t; -*-

;;snippet annidati
(after! yasnippet
  (setq yas-triggers-in-field t))

;; a volte Codex aggiunge ^M come artefatto.
(defun prampo/remove-cr ()
  "Remove all carriage return characters from the current buffer."
  (interactive)
  (save-excursion
    (save-restriction
      (widen)
      (goto-char (point-min))
      (while (search-forward "\r" nil t)
        (replace-match "" t t))))
  (set-buffer-file-coding-system 'utf-8-unix)
  (message "Carriage returns removed."))
;; yasnippet ha prio su curfu per i tab
(setq +corfu-want-tab-prefer-expand-snippets t)
;; disable whitespace mode
(remove-hook 'after-change-major-mode-hook
             #'+whitespace-highlight-incorrect-indentation-h)
