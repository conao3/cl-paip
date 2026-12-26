(defpackage #:paip/test/paip
  (:use #:cl #:fiveam #:paip))
(in-package #:paip/test/paip)

(def-suite :paip)
(in-suite :paip)

(test fib-test
  (is (= (fib 10) 55)))

(test pat-match1
  (is (equal (pat-match '(?x = 1) '(1 = 1))
             '((?x . 1))))

  (is (equal (pat-match '(?x (?or < = >) ?y) '(3 < 4))
             '((?y . 4) (?x . 3)))))

(test pat-match-segment
  (is (equal (pat-match '((?* ?p) need (?* ?x))
                        '(mr hulot and i need a vacation))
             '((?x a vacation) (?p mr hulot and i))))

  (is (null (pat-match '(?x is ?x) '(2 is 3)))))

(test fib-compatibility-and-large-index
  (is (= 1 (fib -3) (fib 0) (fib 1) (fib 2)))
  (is (= 3 (fib 7/2)))
  (is (equal '(5) (multiple-value-list (fib 4.1d0))))
  (is (= 354224848179261915075 (fib 100))))

(test literal-and-variable-matching
  (is (eq no-bindings (pat-match '|| '||)))
  (is (eq no-bindings (pat-match (copy-seq "word") (copy-seq "word"))))
  (is (eq no-bindings (pat-match #*001 #*001)))
  (is (null (pat-match "word" "different")))
  (let ((pattern (list '?x)))
    (is (equal '((?x . ?x)) (pat-match pattern pattern))))
  (is (equal '((?x . 7)) (pat-match '(a . ?x) '(a . 7))))
  (is (equal '((?x)) (pat-match '(?x ?x) '(nil nil))))
  (is (null (pat-match '(?x ?x) '(nil a)))))

(test segment-cardinality-and-failure
  (is (equal '((?x)) (pat-match '((?* ?x)) nil)))
  (is (null (pat-match '((?+ ?x)) nil)))
  (is (equal '((?x a)) (pat-match '((?+ ?x)) '(a))))
  (is (null (pat-match '((?+ ?x) end) '(end))))
  (is (equal '((?x a)) (pat-match '((?+ ?x) end) '(a end))))
  (is (eq no-bindings (pat-match '((?? ?x) end) '(end))))
  (is (equal '((?x . a)) (pat-match '((?? ?x) end) '(a end))))
  (is (null (pat-match '((?? ?x) end) '(a b end))))
  (is (null (pat-match '((?* ?x) end) 'word)))
  (is (null (pat-match '((?* ?x)) '(a . word))))
  (let ((cycle (list 'a)))
    (setf (cdr cycle) cycle)
    (is (null (pat-match '((?* ?x) end) cycle)))))

(test segment-shortest-match-and-backtracking
  (is (equal '((?suffix b marker c) (?prefix a))
             (pat-match '((?* ?prefix) marker (?* ?suffix))
                        '(a marker b marker c))))
  (is (equal '((?x a marker a))
             (pat-match '((?* ?x) marker (?* ?x))
                        '(a marker a marker a marker a))))
  (is (equal '((?x a))
             (pat-match (list '(?* ?x) (copy-seq "marker"))
                        (list 'a (copy-seq "marker")))))
  (is (equal '((?x a)) (pat-match '((?* ?x) nil) '(a nil))))
  (is (equal '((?tail a b) (?head))
             (pat-match '((?* ?head) . ?tail) '(a b)))))

(test pattern-combinators-and-guards
  (is (equal '((?x . 7)) (pat-match '(?and (?is ?x numberp) (?not 0)) 7)))
  (is (null (pat-match '(?and (?is ?x numberp) (?not 0)) 0)))
  (is (equal '((?y . a))
             (pat-match '(?or (?and ?x (?is ?x numberp)) ?y) 'a)))
  (is (eq no-bindings (pat-match '((?if t) end) '(end))))
  (is (null (pat-match '((?if nil) end) '(end))))
  (is (equal '((?x . 2))
             (pat-match '(?x (?if (evenp (symbol-value '?x))) end)
                        '(2 end))))
  (is (null (pat-match '(?x (?if (evenp (symbol-value '?x))) end)
                       '(3 end)))))

(test instantiate-pattern-templates
  (let* ((bindings (pat-match '(?person wants (?* ?items))
                              '(alice wants a red book)))
         (template '(request (?person . ?items) ?unspecified)))
    (is (equal '(request (alice a red book) ?unspecified)
               (instantiate-pattern template bindings)))
    (is (equal '(request (?person . ?items) ?unspecified) template)))
  (let ((bindings (pat-match '(?x ?y) '(nil (?x . ?x)))))
    (is (null (instantiate-pattern '?x bindings)))
    (is (equal '((?x . ?x)) (instantiate-pattern '(?y) bindings)))
    (is (equal '(value . ?missing)
               (instantiate-pattern '(value . ?missing) bindings))))
  (is (equal '(?x datum) (instantiate-pattern '(?x datum) no-bindings)))
  (is (equal '(?x datum) (instantiate-pattern '(?x datum) nil))))

(test long-lists
  (let* ((size 200000)
         (data (make-list size :initial-element 'a)))
    (is (eq no-bindings (pat-match (copy-list data) data)))
    (let ((bindings (pat-match (append data '(?x)) (append data '(z)))))
      (is (equal '((?x . z)) bindings))
      (let ((result (instantiate-pattern (append data '(?x . ?x)) bindings)))
        (is (eq 'z (car (last result))))
        (is (eq 'z (cdr (last result))))
        (is (= (1+ size) (loop for tail = result then (cdr tail)
                               while (consp tail) count t)))))
    (is (null (pat-match (append data '(b)) (append data '(c)))))))

(defun invoke-cli (args)
  (let ((*standard-output* (make-string-output-stream))
        (*error-output* (make-string-output-stream)))
    (let ((status (paip::run-cli args)))
      (values status (get-output-stream-string *standard-output*)
              (get-output-stream-string *error-output*)))))

(test fibonacci-cli
  (multiple-value-bind (status output errors) (invoke-cli '("10"))
    (is (= 0 status))
    (is (string= (format nil "args: 10~%fib(10) = 55~%") output))
    (is (string= "" errors)))
  (multiple-value-bind (status output errors) (invoke-cli '("0" "extra"))
    (is (= 0 status))
    (is (string= (format nil "args: 0 extra~%fib(0) = 1~%") output))
    (is (string= "" errors)))
  (dolist (flag '("--help" "-h"))
    (multiple-value-bind (status output errors) (invoke-cli (list flag))
      (is (= 0 status))
      (is (search "Usage: paip INTEGER" output))
      (is (string= "" errors))))
  (dolist (args '(nil ("3oops") ("")))
    (multiple-value-bind (status output errors) (invoke-cli args)
      (is (= 2 status))
      (is (string= "" output))
      (is (search "Usage: paip INTEGER" errors))
      (is (search (if args "Expected an integer" "Missing Fibonacci index") errors)))))
