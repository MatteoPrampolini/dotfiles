alias il = info locals
alias ia = info args
alias ib = info breakpoints

define rr
    set confirm off
    kill
    make
    set confirm on
    run
end
