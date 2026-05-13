
#lang racket
; 
(define (read-f filename) (call-with-input-file filename
(lambda (input-port)
(let loop ((line (read-line input-port)))
(cond
 ((eof-object? line) '())
 (#t (begin (cons (string-split (clean-line line) ",") (loop (read-line input-port))))))))))

(define (format-resident lst)
  (list (car lst) (cadr lst) (caddr lst) (cdddr lst)))

(define (format-program lst)
  (list (car lst) (cadr lst) (string->number (caddr lst)) (map string->number(cdddr lst))))


(define (clean-line str)
  (list->string
   (filter (lambda (c) (not (or (char=? c #\") (char=? c #\[) (char=? c #\]) )))
           (string->list str))))

(define (read-residents filename)
(map (lambda(L) (format-resident (cons (string->number (car L)) (cdr L)))) (cdr (read-f filename))))

(define (read-programs filename)
(map format-program (cdr (read-f filename))))

; helpers

; debug
;(display (read-f "program4000.csv")) (newline)
;(define (res-rol program) (cadddr program))
(define (res-rol rinfo)
(if (and (list? rinfo) (>= (length rinfo) 4))
    (cadddr rinfo)
    '()))
(define (quota program) (caddr program))
(define (resident-id rinfo) (car rinfo))



(define PLIST (read-programs "programs4000.csv"))
(define RLIST (read-residents "residents4000.csv"))



; doit défénir


(define (get-resident-info rid rlist)
    (cond 
        ((null? rlist) #f)
        ;; si le car car est le rid, on retourne la liste
        ((=(car(car rlist)) rid) (car rlist))
        ;; else, continue
        (else (get-resident-info rid (cdr rlist)))
    )
)

(define (get-program-info pid plist)
    (cond
        ((null? plist) #f)
        ;; meme chose que res info
        ;; note: string=? pour comparer les strings
        ((equal? (car (car plist)) pid) (car plist))
        ;; else, continue
        (else (get-program-info pid (cdr plist)))
    )

)

; debug
;(display (get-program-info "NRS" PLIST)) (newline)
;(display (get-program-info 'NRS PLIST)) (newline)

(define (rank rid pinfo)
    ; jva mettre une fonction loop ici
    (let loop ((lst (res-rol pinfo)) (pos 0))
        (cond
            ; not found, empty list
            ((null? lst) -1)
            ; found
            ((= (car lst) rid) pos)
            ; not here, continue through list
            (else (loop (cdr lst) (+ pos 1)))  
        )
    )
)

(define (matched? rid matches)
    ;code
    (cond
        ((null? matches) #f)
        (else
            (let ((residents (cadr (car matches))))
                (if (member-residents? rid residents)
                    #t
                    (matched? rid (cdr matches))
                )
            )
        )
    )

)

; helper -----
(define (member-residents? rid residents)
    (cond
        ((null? residents) #f)
        ((= (car (car residents)) rid) #t)
        (else
            (member-residents? rid (cdr residents))
        )
    )

)
; -----------

(define (get-match pid matches)
    ;code
    (cond
        ((null? matches) #f)
        ((equal? (car (car matches)) pid)
            (car matches)
        )
        (else
            (get-match pid (cdr matches))
        )
    )

)

(define (add-resident-to-match pair match)
    ;code
    (let ((pid (car match))
        (residents (cadr match)))
        (list pid (insert-helper pair residents))
    )
)
; ---- helper -----
; insert pair to matches wrt its order
(define (insert-helper pair lst)
    (cond
        ((null? lst) (list pair))
        ;; pair can fit here, insert it (then will rebuild list)
        ;; when backtracking
        ((>= (cdr pair) (cdr (car lst)))
            (cons pair lst)
        )
        (else 
            (cons (car lst) (insert-helper pair(cdr lst)))
        )
    )
)

; self explanatory
(define (replace-match pid new-match matches)
    (cond
        ; end of list
        ((null? matches) (list new-match))

        ; found pid, add the new match there
        ((equal? (car (car matches)) pid)
            (cons new-match (cdr matches)))

        ; keep looking
        (else 
            (cons (car matches) (replace-match pid new-match (cdr matches)))
        )
    )
)

(define (remove-resident-from-match rid match)
    (let ((pid (car match))
        (residents (cadr match)))
        (list pid 
            (filter (lambda (p) 
                (not (= (car p) rid))) residents))
    )
)

(define (match-size match)
    (if (not match)
        0 ; not a match, we get false
        (length (cadr match))
    )
)

(define (get-worst match)
    (car (cadr match))
)

;--------------

;; algorithme mc-vitie wilson

(define (offer rinfo rlist plist matches)
    ;code
    (let (
        (rem-rol (res-rol rinfo))
    )
        (cond
            ;; res exhausted their rol, stay unmatched
            ((null? rem-rol) matches)
            (else
            
                (let* (
                    ; define vars
                    (pid (car rem-rol)) 
                    (pinfo (get-program-info pid plist)))

                    (if (not pinfo) ; no such program? (just in case)
                        ;; continue
                        (offer (list 
                            (car rinfo)
                            (cadr rinfo)
                            (caddr rinfo)
                            (cdr rem-rol)
                        )
                            rlist 
                            plist 
                            matches)
                        
                        ; else
                        (evaluate rinfo pinfo rlist plist matches)
                    )
                )      
            )        
        )      
    )
)


; ca chauffe
(define (evaluate rinfo pinfo rlist plist matches)
    
    (let*(
        ; for all cases of evaluate
        (rid (resident-id rinfo))
        (pid (car pinfo))
        (r-rank (rank rid pinfo))
        (cur-match (get-match pid matches))
        (cur-size (match-size cur-match))
    )

    (cond
        ; case 1: r not in rol programs p (offer)
        ((= r-rank -1) ;; r not in programs p!
            (let*
                ((next-rinfo (list
                    (car rinfo)
                    (cadr rinfo)
                    (caddr rinfo)
                    (cdr (res-rol rinfo))
                )))
                ;; offer
                (offer next-rinfo rlist plist matches)
            )
        )
        ; case 2: p not reached quota, accept
        ((< cur-size (quota pinfo))
            (let* ((new-pair (cons rid r-rank))
                (new-match (if cur-match
                    (add-resident-to-match new-pair cur-match)
                    (add-resident-to-match new-pair (list pid '()))))
                (new-matches (replace-match pid new-match matches)))
            new-matches)
        )
        (else 
            ; case 3: full program
            ; find worse, replace if needed
            (let* (
                (worst-pair (get-worst cur-match))
                (worst-rid (car worst-pair))
                (worst-rank (cdr worst-pair))
            )
            
                (cond
                    ; case 3.1: current res is preffered over worst
                    ((< r-rank worst-rank)
                        (let*
                            ;; trimmed version of match
                            ((tmp-match (remove-resident-from-match worst-rid cur-match))
                            (new-pair (cons rid r-rank))
                            (updated-match (add-resident-to-match new-pair tmp-match))
                            (new-matches (replace-match pid updated-match matches))

                            ; the resident we moved must try their next program
                            (worst-rinfo-full (get-resident-info worst-rid rlist))
                            ;; advance worst rol past pid
                            (worst-rinfo (advance-rol worst-rinfo-full pid)))
                        
                            ; re-offer worst
                             
                            (offer worst-rinfo rlist plist new-matches)
                        )      
                    )
                    ; 3.2 program prefers worst
                    (else 
                        (let ((next-rinfo (list
                            (car rinfo)
                            (cadr rinfo)
                            (caddr rinfo)
                            (cdr (res-rol rinfo))
                        )))
                        (offer next-rinfo rlist plist matches)
                    )
                    ))
                ))
            )
        )
    )

    
; gives new rinfo without programs in rol coming before pid
; so they dont reapply to rejected programs.
(define (advance-rol rinfo pid)
    (let loop ((rol (res-rol rinfo)))
        (cond
            ;; not found, dont change?
            ((null? rol) rinfo)
            ((equal? (car rol) pid)
            ;; output the rest
                (list
                    (car rinfo)
                    (cadr rinfo)
                    (caddr rinfo)
                    (cdr rol)
                )
            )
            (else
                ;; ignore front
                (loop (cdr rol))
            )
        )
    )
)

; get list of not matched res
(define (get-not-matched-list rlist matches)
    (filter (lambda (r)
        (not (matched? (resident-id r) matches))) rlist)
)

; total positions
(define (get-total-available-positions matches plist)
    (cond
        ((null? matches) 0)
        (else
            (let* ((m (car matches))
                (pid (car m))
                (pinfo (get-program-info pid plist))
                (used (length (cadr m))))
            (+ (- (quota pinfo) used)
                (get-total-available-positions (cdr matches) plist))
            )
        )
    )
)


; ---------------------------------------------------------------------------------------
; THIS SECTION IS AI GENERATED. ONLY FOR HELP PRINTING.
; CETTE SECTION A ÉTÉ GÉNÉRÉE PAR L'IA. SEULEMENT POUR 
; M'AIDER A IMPRIMER LES RÉSULTATS. 
; TOUT LE RESTE DU CODE A ÉTÉ ÉCRIT A LA MAIN"


;; (display-program-matches match rlist plist)
;; Prints one line per matched resident in the given program match entry.
;; Format: LastName,FirstName,ID,ProgramID,ProgramName
(define (display-program-matches match rlist plist)
(let* ((pid      (car match))
       (pinfo    (get-program-info pid plist))
       (pname    (cadr pinfo))
       (pairs    (cadr match)))
  ;; pairs are (rid . rank) sorted worst-first; print in sorted order by rank ascending
  (for-each
   (lambda (p)
     (let* ((rid   (car p))
            (rinfo (get-resident-info rid rlist)))
       (display (caddr rinfo))   ; last name
       (display ",")
       (display (cadr rinfo))    ; first name
       (display ",")
       (display rid)
       (display ",")
       (display pid)
       (display ",")
       (display pname)
       (newline)))
   (sort pairs (lambda (a b) (< (cdr a) (cdr b)))))))

;; (display-not-matched not-matched-list rlist)
;; Prints one line per unmatched resident.
;; Format: LastName,FirstName,ID,XXX,NOT_MATCHED
(define (display-not-matched not-matched-list rlist)
(for-each
 (lambda (rinfo)
   (display (caddr rinfo))
   (display ",")
   (display (cadr rinfo))
   (display ",")
   (display (resident-id rinfo))
   (display ",XXX,NOT_MATCHED")
   (newline))
 not-matched-list))


; FIN DE LA SECTION GÉNÉRÉE PAR L'IA

;--------------------------------------------------------------------------------------------





; print


(define (gale-shapley rlist plist)
(let loop ((free rlist) (matches '()))
    (cond
        ((null? free) matches)
        (else
            (let* ((rinfo (car free))
                (new-matches (offer rinfo rlist plist matches))
                ;; find those who got displaced (unmatched)
                (displaced (filter (lambda (r)
                    (and (matched? (resident-id r) matches)
                        (not (matched? (resident-id r) new-matches))))
                    rlist))
                ;; remaining free: rest of queue + displaced ppl
                (next-free (append (cdr free) displaced)))
                (loop next-free new-matches)
            )
        )
    )
)
)

; print
(define (gale-shapley-print rlist plist)
(let* ((matches (gale-shapley rlist plist))
        (not-matched-list (get-not-matched-list rlist matches)))
    (for-each (lambda (m)
        (display-program-matches m rlist plist)) matches)
    (display-not-matched not-matched-list rlist)
    (display "Number of unmatched residents: ")
        (display (length not-matched-list)) (newline)
    (display "Number of positions available: ")
    (display (get-total-available-positions matches plist))
    (newline)))


;; run 
(gale-shapley-print RLIST PLIST)