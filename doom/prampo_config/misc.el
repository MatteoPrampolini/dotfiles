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

(require 'face-remap)

(defvar-local my/square-font-cookie nil)


;; requires https://github.com/RandomMaerks/Trmnl-Cubic
(defun my/toggle-square-font ()
  (interactive)
  (if my/square-font-cookie
      (progn
        (face-remap-remove-relative my/square-font-cookie)
        (setq my/square-font-cookie nil))
    (setq my/square-font-cookie
          (face-remap-add-relative 'default
                                   :family "Trmnl Cubic"
                                   :height 120))))

(map! :leader
      :desc "Toggle square font"
      "t Q" #'my/toggle-square-font)

(defun my/open-github ()
  (interactive)
  (browse-url "https://github.com/MatteoPrampolini?tab=repositories"))

(map! :leader
      :desc "Open my GitHub" "o g" #'my/open-github)
