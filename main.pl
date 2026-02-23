:- use_module(src/automato).
:- use_module(src/servidor).

:- initialization(main, main).

main :-
    format("~n[AFND] Iniciando servidor...~n"),
    iniciar_servidor(8080).
