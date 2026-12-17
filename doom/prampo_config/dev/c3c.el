;;; c3c.el -*- lexical-binding: t; -*-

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

(after! eglot
  (add-to-list
   'eglot-server-programs
   (cons '(c3-ts-mode :language-id "c3")
         (if IS-WINDOWS
             '("C:/tools/msys64/ucrt64/bin/c3ls.exe"
               "--stdio"
               "--compiler-path" "C:/tools/msys64/ucrt64/bin/c3c.exe"
               "--stdlib-path" "C:/tools/msys64/ucrt64/lib/c3/std")
           '("c3ls" "--stdio")))))

(add-hook 'c3-ts-mode-hook #'eglot-ensure)

(after! project
  (add-to-list 'project-vc-extra-root-markers "project.json"))

(after! projectile
  (add-to-list 'projectile-project-root-files-bottom-up
               "project.json"))

(set-file-template! "\\.c3\\'"
  :trigger
  (lambda ()
    (let* ((name (file-name-base buffer-file-name))
           (module (replace-regexp-in-string "-" "_" (downcase name))))
      (insert (format "module %s;\n\n" module)))))

(after! eglot
  (defun prampo/c3-find-buffer (server path)
    (cl-find-if
     (lambda (buf)
       (with-current-buffer buf
         (and (eq major-mode 'c3-ts-mode)
              buffer-file-name
              (file-equal-p path buffer-file-name))))
     (eglot--managed-buffers server)))

  (advice-add 'eglot--find-buffer-visiting
              :after-until #'prampo/c3-find-buffer))
