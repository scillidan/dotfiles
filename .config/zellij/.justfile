set shell := ["sh", "-eu", "-c"]
set windows-shell := ["sh", "-eu", "-c"]

sync:
    sh user.sh install --all

install *args:
    sh user.sh install {{args}}

uninstall *args:
    sh user.sh uninstall {{args}}
