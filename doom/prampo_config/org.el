;;; prampo_config/org.el -*- lexical-binding: t; -*-

;;; Lingua e date
(setq system-time-locale (if (eq system-type 'windows-nt)
                            "Italian_Italy.1252"
                          "it_IT.UTF-8")
      calendar-date-style 'european
      calendar-week-start-day 1)

;; Accetta anche i nomi italiani quando Emacs interpreta una data.
(with-eval-after-load 'parse-time
  (dolist (entry '(("dom" . 0) ("lun" . 1) ("mar" . 2)
                   ("mer" . 3) ("gio" . 4) ("ven" . 5) ("sab" . 6)
                   ("domenica" . 0) ("lunedì" . 1) ("martedì" . 2)
                   ("mercoledì" . 3) ("giovedì" . 4)
                   ("venerdì" . 5) ("sabato" . 6)))
    (add-to-list 'parse-time-weekdays entry))

  (dolist (entry '(("gen" . 1) ("feb" . 2) ("mar" . 3)
                   ("apr" . 4) ("mag" . 5) ("giu" . 6)
                   ("lug" . 7) ("ago" . 8) ("set" . 9)
                   ("ott" . 10) ("nov" . 11) ("dic" . 12)
                   ("gennaio" . 1) ("febbraio" . 2) ("marzo" . 3)
                   ("aprile" . 4) ("maggio" . 5) ("giugno" . 6)
                   ("luglio" . 7) ("agosto" . 8) ("settembre" . 9)
                   ("ottobre" . 10) ("novembre" . 11) ("dicembre" . 12)))
    (add-to-list 'parse-time-months entry)))


;;; Ticket

(defun my/org-update-ticket-cookie ()
  "Aggiorna e salva il contatore delle checkbox dopo un capture ticket."
  (when (and (not (bound-and-true-p org-note-abort))
             (boundp 'org-capture-last-stored-marker)
             (markerp org-capture-last-stored-marker)
             (marker-buffer org-capture-last-stored-marker))
    (with-current-buffer (marker-buffer org-capture-last-stored-marker)
      (save-excursion
        (save-restriction
          (widen)
          (goto-char org-capture-last-stored-marker)
          (org-back-to-heading t)

          ;; Il primo capture può creare "Tickets" senza contatore.
          (unless (string-match-p
                   "\\[[0-9]*/[0-9]*\\]\\|\\[[0-9]*%\\]"
                   (org-get-heading t t t t))
            (org-edit-headline
             (concat (org-get-heading t t t t) " [/]")))

          (org-update-statistics-cookies nil)))

      ;; after-finalize viene eseguito dopo il normale salvataggio.
      (save-buffer))))


;;; File e destinazioni capture

(defun prampo/org-select-agenda-file ()
  "Chiede in quale file di org-agenda-files salvare il capture."
  (let* ((files (org-agenda-files t))
         (choices
          (mapcar (lambda (file)
                    (cons (file-name-base file) file))
                  files))
         (selection
          (completing-read "File Org: " choices nil t)))
    (cdr (assoc selection choices))))


(require 'json)

(defun prampo/org-select-ticket-client ()
  "Completa il cliente anche da una parte del nome e restituisce il label esatto."
  (let* ((file (expand-file-name "portale_ore/clients.json" org-directory))
         (clients
          (with-temp-buffer
            (insert-file-contents file)
            (mapcar (lambda (client)
                      (gethash "label" client))
                    (json-parse-buffer :array-type 'list))))
         (completion-styles '(substring flex))
         (completion-ignore-case t))
    (completing-read "Cliente: " (delete-dups clients) nil t)))


;;; File, capture e impostazioni comuni a Org

(after! org
  (setq org-directory (expand-file-name "~/org/")
        org-default-notes-file
        (expand-file-name "personale.org" org-directory)

        org-agenda-files
        (list (expand-file-name "lavoro.org" org-directory)
              (expand-file-name "personale.org" org-directory)
              (expand-file-name "laboratorio.org" org-directory)
              (expand-file-name "uni.org" org-directory)
              (expand-file-name "palestra.org" org-directory)))

  (setq org-display-custom-times t
        org-timestamp-custom-formats
        '("%a %d %b %Y" . "%a %d %b %Y %H:%M")
        org-agenda-format-date "%A, %d %B %Y")

  ;; Todo, Schedule e Deadline chiedono il file di destinazione.
  (setq org-capture-templates
        '(("t" "Todo" entry
           (file+headline prampo/org-select-agenda-file "Tasks")
           "* TODO %?\n"
           :prepend t)

          ("s" "Schedule" entry
           (file+headline prampo/org-select-agenda-file "Tasks")
           "* TODO %^{Nome}\nSCHEDULED: %^{Data e ora}T\n:PROPERTIES:\n:LOCATION: %^{Luogo (opzionale)}\n:END:\n%^{Body (opzionale)}\n%?"
           :prepend t)

          ("d" "Deadline" entry
           (file+headline prampo/org-select-agenda-file "Tasks")
           "* TODO %?\nDEADLINE: %^t\n"
           :prepend t)
          ("a" "Assistenza / Ticket" item
           (file+headline "lavoro.org" "Tickets")
           "- [ ] %(prampo/org-select-ticket-client) {%^{Minuti}} %u: %^{Motivo}%(let ((p (string-trim (read-string \"Persona: \")))) (if (string-empty-p p) \"\" (format \" (%s)\" p)))\n"
           :prepend t
           :after-finalize my/org-update-ticket-cookie))))


;;; Keybindings

(map! :after org
      :map org-mode-map
      :localleader

      ;; SPC m X: cambia [ ] in [-].
      :desc "Set checkbox to [-]" "X"
      (lambda ()
        (interactive)
        (org-toggle-checkbox '(16)))

      ;; SPC m U: carica il ticket sul Portale Ore.
      :desc "Upload ticket" "U"
      #'prampo/portale-upload-ticket)


;;; Immagini

(use-package! org-download
  :after org
  :config
  (setq-default org-download-image-dir ".")

  ;; Mantiene il metodo xclip solo dove è disponibile.
  (when (and (eq system-type 'gnu/linux)
             (executable-find "xclip"))
    (setq org-download-screenshot-method
          "xclip -selection clipboard -t image/png -o > %s")))


;;; Org-table

;; Premendo TAB vengono saltati gli spazi a sinistra.
(after! org
  (defun my/org-table-skip-padding (&rest _)
    (when (and (org-at-table-p)
               (looking-at "[ \t]+[^ \t|]"))
      (skip-chars-forward " \t")))

  (advice-add 'org-table-next-field
              :after #'my/org-table-skip-padding)

  (advice-add 'org-table-previous-field
              :after #'my/org-table-skip-padding))


(defun prampo/org-table-copy-html ()
  "Copy the current Org table as formatted HTML. Email shit"
  (interactive)

  (unless (org-at-table-p)
    (user-error "Not inside an Org table"))

  (let* ((table (buffer-substring-no-properties
                 (org-table-begin) (org-table-end)))
         (html (org-export-string-as table 'html t))
         (html (replace-regexp-in-string
                "<table[^>]*>"
                "<table border=\"1\" cellpadding=\"6\" style=\"border-collapse:collapse;\">"
                html))
         (coding-system-for-write 'utf-8))

    (with-temp-buffer
      (insert html)
      (unless (zerop
               (call-process-region
                (point-min) (point-max)
                "powershell.exe" nil nil nil
                "-NoProfile" "-Command"
                "[Console]::InputEncoding=[Text.Encoding]::UTF8; Set-Clipboard -AsHtml -Value ([Console]::In.ReadToEnd())"))
        (user-error "Clipboard export failed")))

    (message "HTML table copied")))


;;; Org-modern

;; Disabilita lo stile moderno delle tabelle.
(after! org-modern
  (setq org-modern-table nil))

(custom-set-faces!
  '(org-table :foreground unspecified :inherit default))
