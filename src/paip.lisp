(defpackage #:paip/src/paip
  (:nicknames #:paip)
  (:use #:cl)
  (:export #:main #:fib #:pat-match #:no-bindings #:instantiate-pattern
           #:?is #:?or #:?and #:?not #:?* #:?+ #:?? #:?if))
(in-package #:paip)

(defun fib (n)
  "Return the Fibonacci value, keeping the original base case of 1 for N <= 2."
  (if (<= n 2)
      1
      (labels ((fib-pair (k)
                 ;; Fast doubling returns F(k) and F(k+1).
                 (if (zerop k)
                     (values 0 1)
                     (multiple-value-bind (a b) (fib-pair (ash k -1))
                       (let ((even (* a (- (* 2 b) a)))
                             (odd (+ (* a a) (* b b))))
                         (if (oddp k)
                             (values odd (+ even odd))
                             (values even odd)))))))
        (values (fib-pair (ceiling n))))))

(defconstant fail nil)

(defvar no-bindings '((t . t)))

(defun variable-p (x)
  (and (symbolp x)
       (let ((name (symbol-name x)))
         (and (plusp (length name)) (char= (char name 0) #\?)))))

(defun get-binding (var bindings)
  (assoc var bindings))

(defun binding-val (binding)
  (cdr binding))

(defun extend-bindings (var val bindings)
  (cons (cons var val)
        (if (eq bindings no-bindings)
            nil
            bindings)))

(defun match-variable (var input bindings)
  (let ((binding (get-binding var bindings)))
    (cond ((not binding) (extend-bindings var input bindings))
          ((equal input (binding-val binding)) bindings)
          (t fail))))

(setf (get '?is 'single-match) 'match-is)
(setf (get '?or 'single-match) 'match-or)
(setf (get '?and 'single-match) 'match-and)
(setf (get '?not 'single-match) 'match-not)

(setf (get '?* 'segment-match) 'segment-match)
(setf (get '?+ 'segment-match) 'segment-match+)
(setf (get '?? 'segment-match) 'segment-match?)
(setf (get '?if 'segment-match) 'match-if)

(defun segment-pattern-p (pattern)
  (and (consp pattern) (consp (first pattern))
       (symbolp (first (first pattern)))
       (segment-match-fn (first (first pattern)))))

(defun single-pattern-p (pattern)
  (and (consp pattern)
       (single-match-fn (first pattern))))

(defun segment-matcher (pattern input bindings)
  (funcall (segment-match-fn (first (first pattern)))
           pattern input bindings))

(defun single-matcher (pattern input bindings)
  (funcall (single-match-fn (first pattern))
           (rest pattern) input bindings))

(defun segment-match-fn (x)
  (when (symbolp x) (get x 'segment-match)))

(defun single-match-fn (x)
  (when (symbolp x) (get x 'single-match)))

(defun match-is (var-and-pred input bindings)
  (let* ((var (first var-and-pred))
         (pred (second var-and-pred))
         (new-bindings (pat-match var input bindings)))
    (if (or (eq new-bindings fail)
            (not (funcall pred input)))
        fail
        new-bindings)))

(defun match-and (patterns input bindings)
  (cond ((eq bindings fail) fail)
        ((null patterns) bindings)
        (t (match-and (rest patterns) input
                      (pat-match (first patterns) input bindings)))))

(defun match-or (patterns input bindings)
  (if (null patterns)
      fail
      (let ((new-bindings (pat-match (first patterns) input bindings)))
        (if (eq new-bindings fail)
            (match-or (rest patterns) input bindings)
            new-bindings))))

(defun match-not (patterns input bindings)
  (if (match-or patterns input bindings)
      fail
      bindings))

(defun segment-match (pattern input bindings &optional (minimum 0))
  (let* ((var (second (first pattern)))
         (tail (rest pattern))
         (input-length (handler-case (list-length input)
                         (type-error () nil))))
    (cond
      ;; A segment can only bind a slice of a proper, finite list.
      ((or (null input-length) (< input-length minimum)) fail)
      ((null tail) (match-variable var input bindings))
      (t
       (let* ((head (and (consp tail) (first tail)))
              (literal-head-p (and (consp tail) (atom head) (not (variable-p head)))))
         (loop for pos from minimum to input-length
               for suffix = (nthcdr minimum input) then (rest suffix)
               ;; Try the shortest prefix first and skip impossible literal anchors.
               when (or (not literal-head-p)
                        (and (consp suffix) (equal head (first suffix))))
                 do (let ((new-bindings
                            (match-variable var (subseq input 0 pos) bindings)))
                      (when new-bindings
                        (let ((result (pat-match tail suffix new-bindings)))
                          (when result (return result)))))))))))

(defun segment-match+ (pattern input bindings)
  (segment-match pattern input bindings 1))

(defun segment-match? (pattern input bindings)
  (let ((var (second (first pattern)))
        (pat (rest pattern)))
    (or (pat-match (cons var pat) input bindings)
        (pat-match pat input bindings))))

(defun match-if (pattern input bindings)
  ;; NO-BINDINGS is a success marker, not a set of dynamic bindings.
  (let ((variables (unless (eq bindings no-bindings) bindings)))
    (and (progv (mapcar #'car variables)
                (mapcar #'cdr variables)
           (eval (second (first pattern))))
         (pat-match (rest pattern) input bindings))))

(defun pat-match (pattern input &optional (bindings no-bindings))
  "Return an association list of bindings, NO-BINDINGS, or NIL on failure."
  ;; Iterate along the list so that its length does not consume control stack.
  (loop
    (cond ((eq bindings fail) (return fail))
          ((variable-p pattern)
           (return (match-variable pattern input bindings)))
          ((and (atom pattern) (equal pattern input)) (return bindings))
          ((segment-pattern-p pattern)
           (return (segment-matcher pattern input bindings)))
          ((single-pattern-p pattern)
           (return (single-matcher pattern input bindings)))
          ((and (consp pattern) (consp input))
           (setf bindings (pat-match (first pattern) (first input) bindings)
                 pattern (rest pattern)
                 input (rest input)))
          (t (return fail)))))

(defun instantiate-pattern (template bindings)
  "Substitute bound pattern variables in TEMPLATE without examining their values."
  (if (or (null bindings) (eq bindings no-bindings))
      template
      (labels ((walk-list (part)
                 ;; Iterate along the list so that its length does not consume
                 ;; control stack.
                 (let* ((head (list (walk (car part))))
                        (last head))
                   (loop for tail = (cdr part) then (cdr tail)
                         while (consp tail)
                         do (setf (cdr last) (list (walk (car tail)))
                                  last (cdr last))
                         finally (setf (cdr last) (walk tail)))
                   head))
               (walk (part)
                 (cond ((consp part) (walk-list part))
                       ((variable-p part)
                        (let ((binding (get-binding part bindings)))
                          (if binding (binding-val binding) part)))
                       (t part))))
        (walk template))))

(defun print-usage (stream)
  (format stream "Usage: paip INTEGER~%       paip --help~%"))

(defun run-cli (args)
  (let ((arg (first args)))
    (cond ((member arg '("--help" "-h") :test #'equal)
           (print-usage *standard-output*)
           0)
          (t
           (let ((n (and arg (handler-case (parse-integer arg)
                              (parse-error () nil)))))
             (if n
                 (progn
                   (format t "args: ~{~a~^ ~}~%fib(~a) = ~a~%" args n (fib n))
                   0)
                 (progn
                   (if arg
                       (format *error-output* "Expected an integer, got ~s.~%" arg)
                       (format *error-output* "Missing Fibonacci index.~%"))
                   (print-usage *error-output*)
                   2)))))))

(defun main ()
  (uiop:quit (run-cli uiop:*command-line-arguments*)))
