
;(setq doom-font (font-spec :family "Cousine" :size 17))
;https://github.com/why-trv/LythMono
(setq doom-font (font-spec :family "LythMonoSquare Nerd Font" :size 13.0))
(setq doom-theme 'catppuccin)
(setq catppuccin-flavor 'mocha) ;; or 'latte, 'macchiato, or 'frappe
;; (catppuccin-reload)
(setq display-line-numbers-type t)

;; banner
(setq fancy-splash-image nil
      +dashboard-anchor '(center . center)
      +dashboard-ascii-banner-fn
      (lambda ()
        (with-temp-buffer
          (insert-file-contents
           (expand-file-name "assets/banner.txt" doom-user-dir))
          (let* ((lines (split-string (string-trim-right (buffer-string)) "\n"))
                 (width (apply #'max (mapcar #'string-width lines))))
            (mapconcat
             (lambda (line)
               (concat line (make-string (- width (string-width line)) ?\s)))
             lines "\n")))))

;; custom shortcuts
(remove-hook '+dashboard-functions #'+dashboard-widget-footer)

(setq +dashboard-menu-sections
      (cl-loop for entry in +dashboard-menu-sections
               append
               (pcase (downcase (car entry))
                 ((or "reload last session" "open my github") nil)
                 ("open org-agenda"
                  '(("Open org-agenda"
                     :icon (nerd-icons-octicon "nf-oct-calendar" :face '+dashboard-menu-title)
                     :action my/org-superagenda-open
                     :key "SPC o s")))
                 ("open private configuration"
                  (list entry
                        '("Open my GitHub"
                          :icon (nerd-icons-codicon "nf-cod-octoface" :face '+dashboard-menu-title)
                          :action my/open-github
                          :key "SPC o g")))
                 (_ (list entry)))))

;; daily cookie
(defface my/dashboard-quote-face
  '((t (:inherit +dashboard-menu-desc))) ;;alt: font-lock-type-face
  "Daily quote face."
  :group '+dashboard)

(defun my/daily-pick (items salt)
  (when items
    (let* ((hash (secure-hash 'sha1 (concat (format-time-string "%F") salt)))
           (index (mod (string-to-number (substring hash 0 8) 16)
                       (length items))))
      (nth index items))))

(defun my/daily-cookie ()
  (let* ((dir (expand-file-name "assets/cookies/" doom-user-dir))
         (files (when (file-directory-p dir)
                  (seq-filter #'file-regular-p
                              (directory-files dir t "^[^.]"))))
         (file (my/daily-pick files "file")))
    (when file
      (with-temp-buffer
        (insert-file-contents file)
        (my/daily-pick
         (split-string (buffer-string) "^%+$" t "[ \t\n\r]+")
         "quote")))))

(defun my/dashboard-cookie ()
  (when-let* ((quote (my/daily-cookie)))
    (let ((icon (nerd-icons-mdicon "nf-md-cookie"
                                   :face 'my/dashboard-quote-face))
          (lines (with-temp-buffer
                   (insert quote)
                   (let ((fill-column 52))
                     (fill-region (point-min) (point-max)))
                   (split-string (buffer-string) "\n"))))
      (insert "\n\n")
      (apply #'+dashboard-insert
             (cl-loop for line in lines
                      for i from 0
                      collect (concat
                               (if (zerop i) (concat icon "  ") "   ")
                               (propertize line 'face
                                           '(:inherit my/dashboard-quote-face
                                             :slant italic)))))
      (insert "\n"))))

;; footer
(advice-remove '+dashboard-widget-loaded #'my/dashboard-footer-spacing)

(remove-hook '+dashboard-functions #'my/dashboard-cookie)
(remove-hook '+dashboard-functions #'+dashboard-widget-loaded)

(add-hook '+dashboard-functions #'my/dashboard-cookie t)
(add-hook '+dashboard-functions #'+dashboard-widget-loaded t)
