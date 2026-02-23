:- module(automato, [
    criar_automato/2,
    imprimir_automato/1,
    teste_palavra/3,
    salvar_resultados/2,
    automato_para_json/2
]).

:- use_module(library(http/json)).

% Lê um arquivo JSON e devolve o dicionário.
% O formato esperado tem alfabeto, estado inicial, finais e transições.
% Transições epsilon usam "simbolo": null.

ler_json(Arquivo, Dict) :-
    open(Arquivo, read, Stream),
    json_read_dict(Stream, Dict),
    close(Stream).

% cria_automato(+Arquivo, -Automato)
% Lê JSON e monta o termo interno do autômato.
criar_automato(Arquivo, Automato) :-
    ler_json(Arquivo, Dict),
    Alfabeto   = Dict.get(alfabeto),
    Inicial    = Dict.get(estadoInicial),
    Finais     = Dict.get(estadosFinais),
    TransDicts = Dict.get(transicoes),
    maplist(dict_para_transicao, TransDicts, Transicoes),
    Automato   = automato(Alfabeto, Inicial, Finais, Transicoes).

dict_para_transicao(D, t(Origem, Simbolo, Destino)) :-
    Origem  = D.get(origem),
    Destino = D.get(destino),
    ( get_dict(simbolo, D, null)
    -> Simbolo = epsilon
    ;  Simbolo = D.get(simbolo)
    ).

% imprimir_automato(+Automato)
% escreve os componentes do autômato na saída padrão.
imprimir_automato(automato(Alfabeto, Inicial, Finais, Transicoes)) :-
    format("=== Informacoes do Automato ===~n"),
    format("Alfabeto: ~w~n",       [Alfabeto]),
    format("Estado Inicial: ~w~n", [Inicial]),
    format("Estados Finais: ~w~n", [Finais]),
    format("Transicoes:~n"),
    maplist(imprimir_transicao, Transicoes).

imprimir_transicao(t(O, epsilon, D)) :-
    format("  ~w --(epsilon)--> ~w~n", [O, D]).
imprimir_transicao(t(O, S, D)) :-
    S \= epsilon,
    format("  ~w --(~w)--> ~w~n", [O, S, D]).

% fecho_epsilon(+Transicoes, +EstadosIniciais, -Fecho)
% calcula estados alcançáveis via transições epsilon.
fecho_epsilon(Trans, Estados, Fecho) :-
    fecho_loop(Trans, Estados, Estados, Fecho).

fecho_loop(_, [], Visitados, Visitados).
fecho_loop(Trans, [E|Fila], Visitados, Fecho) :-
    findall(D,
        ( member(t(E, epsilon, D), Trans),
          \+ member(D, Visitados) ),
        Novos),
    append(Visitados, Novos, VisAtu),
    append(Fila, Novos, NovaFila),
    fecho_loop(Trans, NovaFila, VisAtu, Fecho).

% mover(+Transicoes, +Estados, +Simbolo, -Destinos)
% retorna destinos de uma lista de estados para um símbolo.
mover(Trans, Estados, Simbolo, Destinos) :-
    findall(D,
        ( member(E, Estados),
          member(t(E, Simbolo, D), Trans) ),
        Destinos).

% simular(+Trans, +Chars, +Atuais, +HistAcc, -Final, -HistFinal)
% percorre a palavra em um AFND acumulando histórico.
simular(_, [], Atuais, Hist, Atuais, Hist).
simular(Trans, [C|Resto], Atuais, Hist, Final, HistFinal) :-
    % C é um char-átomo (ex: '0'). Transições têm símbolo string (ex: "0").
    % Convertemos para string para unificar com o que vem do JSON.
    atom_string(C, Simb),
    mover(Trans, Atuais, Simb, Movidos),
    fecho_epsilon(Trans, Movidos, Prox),
    simular(Trans, Resto, Prox, [Prox|Hist], Final, HistFinal).

% teste_palavra(+Automato, +Palavra, -Resultado)
% verifica aceitação e gera relatório com estados visitados.
teste_palavra(automato(_Alfabeto, Inicial, Finais, Trans), Palavra, Resultado) :-
    ( string(Palavra) -> atom_string(PAtom, Palavra) ; PAtom = Palavra ),
    atom_chars(PAtom, Chars),
    fecho_epsilon(Trans, [Inicial], FechoIni),
    simular(Trans, Chars, FechoIni, [FechoIni], EstFinSim, HistRev),
    reverse(HistRev, Hist),
    ( intersection_simples(EstFinSim, Finais, Inter), Inter \= []
    -> Aceita = true
    ;  Aceita = false
    ),
    Resultado = resultado_teste{
        palavra:             Palavra,
        aceita:              Aceita,
        estados_percorridos: Hist
    }.

intersection_simples([], _, []).
intersection_simples([H|T], L2, [H|R]) :-
    member(H, L2), !,
    intersection_simples(T, L2, R).
intersection_simples([_|T], L2, R) :-
    intersection_simples(T, L2, R).

% salvar_resultados(+Arquivo, +Resultados)
% grava lista de resultados em arquivo JSON.
salvar_resultados(Arquivo, Resultados) :-
    NomePasta = 'pastaResultados/',
    ( exists_directory(NomePasta) -> true ; make_directory(NomePasta) ),
    atom_concat(NomePasta, Arquivo, Caminho),
    maplist(converter_para_json, Resultados, ResultadosJSON),
    open(Caminho, write, Stream),
    json_write_dict(Stream, json{resultados: ResultadosJSON}, [width(80)]),
    close(Stream),
    format("Resultados salvos em ~w~n", [Caminho]).

converter_para_json(
    resultado_teste{palavra: P, aceita: A, estados_percorridos: E},
    json{palavra: P, aceita: A, estados_percorridos: E}
).

% automato_para_json(+Automato, -Dict)
% converte termo do autômato em dict JSON para o servidor.
automato_para_json(automato(Alfabeto, Inicial, Finais, Trans), Dict) :-
    maplist(transicao_para_dict, Trans, TransDicts),
    Dict = json{
        alfabeto:      Alfabeto,
        estadoInicial: Inicial,
        estadosFinais: Finais,
        transicoes:    TransDicts
    }.

transicao_para_dict(t(O, epsilon, D), json{origem:O, simbolo:null,  destino:D}).
transicao_para_dict(t(O, S,       D), json{origem:O, simbolo:S,     destino:D}) :- S \= epsilon.