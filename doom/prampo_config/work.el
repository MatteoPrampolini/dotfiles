;;; ../dotfiles/doom/prampo_config/work.el -*- lexical-binding: t; -*-

(require 'json)
(require 'org-id)
(require 'rx)
(require 'subr-x)
(require 'seq)
(require 'url)
(require 'url-cookie)
(require 'url-http)
(require 'auth-source)

(defconst prampo/portale-url
  "https://ops.mutinanet.it")

(defconst prampo/portale-username
  "matteo.prampolini@mutinanet.it")
;;; ../dotfiles/doom/prampo_config/work.el -*- lexical-binding: t; -*-

(require 'json)
(require 'org)
(require 'org-id)
(require 'rx)
(require 'subr-x)
(require 'seq)
(require 'url)
(require 'url-cookie)
(require 'url-http)
(require 'auth-source)


;; CONFIGURATION

(defconst prampo/portale-url
  "https://ops.mutinanet.it")

(defconst prampo/portale-username
  "matteo.prampolini@mutinanet.it")

(defconst prampo/portale-clients-path
  "~/org/portale_ore/clients.json")


;; AUTHENTICATION

(defun prampo/portale-cookie (name)
  "Recupera il valore di un cookie del Portale Ore."

  (let ((cookie
         (seq-find
          (lambda (item)
            (string= name (url-cookie-name item)))
          (url-cookie-retrieve "ops.mutinanet.it" "/" t))))

    (when cookie
      (url-cookie-value cookie))))


(defun prampo/portale-password ()
  "Recupera la password tramite auth-source."

  (or (auth-source-pick-first-password
       :host "ops.mutinanet.it"
       :user prampo/portale-username)
      (read-passwd "Password Portale Ore: ")))


(defun prampo/portale-login ()
  "Effettua il login al Portale Ore."
  (interactive)

  (let* ((csrf
          (or (prampo/portale-cookie "csrftoken")
              (user-error "Token CSRF mancante")))

         (password (prampo/portale-password))

         (url-request-method "POST")

         (url-request-extra-headers
          `(("Content-Type" . "application/json")
            ("X-CSRFToken" . ,csrf)
            ("Origin" . ,prampo/portale-url)
            ("Referer" . ,(concat prampo/portale-url "/"))))

         (url-request-data
          (encode-coding-string
           (json-serialize
            `((username . ,prampo/portale-username)
              (password . ,password)
              (remember_me . :false)))
           'utf-8))

         (url-max-redirections 0)

         (response
          (url-retrieve-synchronously
           (concat prampo/portale-url "/api/auth/login/")
           t nil 10)))

    (unless response
      (user-error "Server non raggiungibile"))

    (with-current-buffer response
      (unwind-protect
          (if (and url-http-response-status
                   (<= 200 url-http-response-status 299))
              (message "Login riuscito")
            (user-error "Login fallito: HTTP %s"
                        url-http-response-status))
        (kill-buffer response)))))


(defun prampo/portale-init ()
  "Verifica lo stato di autenticazione ed effettua il login se necessario."
  (interactive)

  (let* ((url-request-method "GET")
         (url-request-data nil)
         (url-request-extra-headers nil)

         (response
          (url-retrieve-synchronously
           (concat prampo/portale-url "/api/auth/session/")
           t nil 10)))

    (unless response
      (user-error "Server non raggiungibile"))

    (let ((authenticated
           (with-current-buffer response
             (unwind-protect
                 (progn
                   (unless (eq url-http-response-status 200)
                     (user-error "Errore HTTP %s"
                                 url-http-response-status))

                   (goto-char url-http-end-of-headers)

                   (eq (alist-get
                        'authenticated
                        (json-parse-buffer :object-type 'alist))
                       t))
               (kill-buffer response)))))

      (if authenticated
          (message "Già autenticato")
        (prampo/portale-login)))))


(defun prampo/portale-logout ()
  "Effettua il logout dal Portale Ore."
  (interactive)

  (let* ((csrf
          (or (prampo/portale-cookie "csrftoken")
              (user-error "Token CSRF mancante")))

         (url-request-method "POST")

         (url-request-extra-headers
          `(("Content-Type" . "application/json")
            ("X-CSRFToken" . ,csrf)
            ("Origin" . ,prampo/portale-url)
            ("Referer" . ,(concat prampo/portale-url "/"))))

         (url-request-data "")

         (url-max-redirections 0)

         (response
          (url-retrieve-synchronously
           (concat prampo/portale-url "/api/auth/logout/")
           t nil 10)))

    (unless response
      (user-error "Server non raggiungibile"))

    (with-current-buffer response
      (unwind-protect
          (progn
            (unless (and url-http-response-status
                         (<= 200 url-http-response-status 299))
              (user-error "Logout fallito: HTTP %s"
                          url-http-response-status))

            (goto-char url-http-end-of-headers)

            (let ((data (json-parse-buffer :object-type 'alist)))
              (if (eq (alist-get 'ok data) t)
                  (message "Logout riuscito")
                (user-error "Logout fallito"))))

        (kill-buffer response)))))


;; TICKET PARSING

(defun prampo/ticket-to-post (ticket clients-path)
  "Converte un ticket Org non spuntato in JSON."

  (setq ticket (string-trim ticket))

  ;; Impedisce il caricamento di ticket già spuntati.
  (when (string-match-p
         (rx string-start (* blank) "- [" (any "Xx") "]")
         ticket)
    (user-error "Ticket già caricato"))

  ;; Parsing del ticket.
  (unless
      (string-match
       (rx string-start
           (* blank) "- [ ] "
           (group (+? nonl)) " {"
           (group (+ digit)) "} ["
           (group (= 4 digit) "-" (= 2 digit) "-" (= 2 digit))
           (* (not (any "]"))) "]: "
           (group (+ nonl))
           string-end)
       ticket)
    (user-error "Formato ticket non valido"))

  (let* ((client (string-trim (match-string 1 ticket)))
         (minutes (string-to-number (match-string 2 ticket)))
         (date (match-string 3 ticket))
         (description (string-trim (match-string 4 ticket)))

         (clients
          (with-temp-buffer
            (insert-file-contents clients-path)
            (json-parse-buffer :object-type 'alist
                               :array-type 'list)))

         (party
          (seq-find
           (lambda (item)
             (string= client (alist-get 'label item)))
           clients)))

    (unless party
      (user-error "Cliente non trovato: %s" client))

    (json-serialize
     `((party . ,(alist-get 'id party))
       (work_date . ,date)
       (description . ,description)
       (kind . "remote")
       (mode . "remote")
       (site . :null)
       (final_customer . "")
       (idempotency_key . ,(org-id-uuid))
       (participations .
        [((technician . 23)
          (minutes . ,minutes)
          (started_at . :null)
          (ended_at . :null))])))))


;; TICKET UPLOAD

(defun prampo/portale-post-ticket (payload)
  "Carica il JSON di un ticket sul Portale Ore."

  (prampo/portale-init)

  (let* ((csrf
          (or (prampo/portale-cookie "csrftoken")
              (user-error "Token CSRF mancante")))

         (url-request-method "POST")

         (url-request-extra-headers
          `(("Content-Type" . "application/json")
            ("X-CSRFToken" . ,csrf)
            ("Origin" . ,prampo/portale-url)
            ("Referer" . ,(concat prampo/portale-url "/"))))

         (url-request-data
          (encode-coding-string payload 'utf-8))

         (url-max-redirections 0)

         (response
          (url-retrieve-synchronously
           (concat prampo/portale-url "/api/time/")
           t nil 15)))

    (unless response
      (user-error "Nessuna risposta dal server: esito incerto"))

    (with-current-buffer response
      (unwind-protect
          (progn
            (unless (and url-http-response-status
                         (<= 200 url-http-response-status 299))
              (user-error "Upload fallito: HTTP %s"
                          url-http-response-status))
            t)
        (kill-buffer response)))))


(defun prampo/portale-upload-ticket (beg end)
  "Mostra, conferma e carica un ticket Org."
  (interactive
   (if (use-region-p)
       (list (region-beginning) (region-end))
     (list (line-beginning-position) (line-end-position))))

  (barf-if-buffer-read-only)

  (let* ((ticket
          (string-trim
           (buffer-substring-no-properties beg end)))

         (payload
          (prampo/ticket-to-post
           ticket prampo/portale-clients-path))

         (source-marker
          (copy-marker
           (save-excursion
             (goto-char beg)
             (line-beginning-position))))

         (preview
          (get-buffer-create "*Portale Ore*")))

    (unwind-protect
        (progn

          ;; Verifica che sia stata selezionata una riga completa.
          (save-excursion
            (goto-char source-marker)
            (unless
                (string= ticket
                         (string-trim
                          (buffer-substring-no-properties
                           (line-beginning-position)
                           (line-end-position))))
              (user-error "Seleziona un ticket completo")))

          ;; Anteprima e conferma.
          (save-window-excursion
            (with-current-buffer preview
              (let ((inhibit-read-only t))
                (erase-buffer)
                (insert payload)
                (json-pretty-print-buffer)
                (goto-char (point-min))
                (insert ticket "\n\n")
                (goto-char (point-min))
                (special-mode)))

            (display-buffer preview)

            (unless (yes-or-no-p "Confermi upload del ticket? ")
              (user-error "Upload annullato")))

          ;; Caricamento.
          (prampo/portale-post-ticket payload)

          ;; Spunta il ticket soltanto dopo il successo.
          (unless (marker-buffer source-marker)
            (user-error "Ticket caricato, ma il buffer è stato chiuso"))

          (with-current-buffer (marker-buffer source-marker)
            (save-excursion
              (goto-char source-marker)

              (unless
                  (string= ticket
                           (string-trim
                            (buffer-substring-no-properties
                             (line-beginning-position)
                             (line-end-position))))
                (user-error
                 "Ticket caricato, ma la riga originale è cambiata"))

              (when (looking-at
                     (rx (* blank) "- [" (group " ") "]"))
                (replace-match "X" t t nil 1)
                (org-update-statistics-cookies nil))))

          (message "Ticket caricato correttamente"))

      (set-marker source-marker nil))))
