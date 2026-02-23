:- module(servidor, [iniciar_servidor/1]).

:- use_module(library(http/thread_httpd)).
:- use_module(library(http/http_dispatch)).
:- use_module(library(http/http_json)).
:- use_module(library(http/json)).
:- use_module(library(lists)).
:- use_module(automato).

% Estado global (variável dinâmica para o automato carregado)
:- dynamic automato_carregado/1.

% Definição das rotas HTTP
:- http_handler(root(.),             http_reply_file('src/index.html', []), []).
:- http_handler(root(api/automatos), handler_listar,   []).
:- http_handler(root(api/carregar),  handler_carregar, [method(post)]).
:- http_handler(root(api/testar),    handler_testar,   [method(post)]).
:- http_handler(root(api/lote),      handler_lote,     [method(post)]).
:- http_handler(root(api/info),      handler_info,     []).

% iniciar servidor em porta
iniciar_servidor(Porta) :-
    http_server(http_dispatch, [port(Porta)]),
    format("[AFND] Servidor em http://localhost:~w~n", [Porta]),
    thread_get_message(stop).
    
% GET /api/automatos
handler_listar(_Request) :-
    ( catch(directory_files('exemplos', Files), _, Files = []) -> true ; Files = [] ),
    include(eh_json, Files, JsonFiles),
    include(eh_txt,  Files, TxtFiles),
    reply_json_dict(json{arquivos: JsonFiles, palavras: TxtFiles}).

eh_json(F) :- atom_concat(_, '.json', F).
eh_txt(F)  :- atom_concat(_, '.txt',  F).
% POST /api/carregar  { "arquivo": "automatoAFND.json" }
handler_carregar(Request) :-
    http_read_json_dict(Request, Body),
    Arquivo = Body.get(arquivo),
    atomic_list_concat(['exemplos/', Arquivo], Caminho),
    ( catch(criar_automato(Caminho, Auto), Err,
            ( term_to_atom(Err, ErrAtom),
              reply_json_dict(json{erro: ErrAtom}),
              fail ))
    ->  retractall(automato_carregado(_)),
        assertz(automato_carregado(Auto)),
        automato_para_json(Auto, AutoJson),
        reply_json_dict(json{ok: true, automato: AutoJson})
    ;   true
    ).

% POST /api/testar  { "palavra": "00" }
handler_testar(Request) :-
    http_read_json_dict(Request, Body),
    Palavra = Body.get(palavra),
    ( automato_carregado(Auto)
    ->  ( string(Palavra) -> atom_string(PAtom, Palavra) ; PAtom = Palavra ),
        teste_palavra(Auto, PAtom, Resultado),
        Aceita = Resultado.get(aceita),
        HistProlog = Resultado.get(estados_percorridos),
        % Garante que cada passo do histórico é serializado como array JSON
        maplist([Sub, SubJson]>>(is_list(Sub) -> SubJson = Sub ; SubJson = [Sub]), HistProlog, HistJson),
        reply_json_dict(json{
            palavra:   Palavra,
            aceita:    Aceita,
            historico: HistJson
        })
    ;   reply_json_dict(json{erro: "Nenhum automato carregado"})
    ).

% POST /api/lote  { "arquivo": "palavras.txt" }
handler_lote(Request) :-
    http_read_json_dict(Request, Body),
    ArquivoStr = Body.get(arquivo),
    % Garante átomo para atom_concat funcionar corretamente
    ( atom(ArquivoStr) -> Arquivo = ArquivoStr ; atom_string(Arquivo, ArquivoStr) ),
    atomic_list_concat(['exemplos/', Arquivo], Caminho),
    ( automato_carregado(Auto)
    ->  ( catch(read_file_to_string(Caminho, Conteudo, []), _, Conteudo = "") -> true ; Conteudo = "" ),
        split_string(Conteudo, "\n", "\r", Linhas),
        include([L]>>(L \= ""), Linhas, Palavras),
        testar_lista(Auto, Palavras, Resultados),
        reply_json_dict(json{resultados: Resultados})
    ;   reply_json_dict(json{erro: "Nenhum automato carregado"})
    ).

% Predicado auxiliar para testar lista de palavras
% evita problema de captura de variável em lambdas
testar_lista(_, [], []).
testar_lista(Auto, [P|Resto], [json{palavra:P, aceita:A, historico:HistJson}|Resultados]) :-
    atom_string(PAtom, P),
    teste_palavra(Auto, PAtom, Res),
    A        = Res.get(aceita),
    HistProlog = Res.get(estados_percorridos),
    maplist([Sub, SubJson]>>(is_list(Sub) -> SubJson = Sub ; SubJson = [Sub]), HistProlog, HistJson),
    testar_lista(Auto, Resto, Resultados).
handler_info(_Request) :-
    ( automato_carregado(Auto)
    ->  with_output_to(string(Info), imprimir_automato(Auto)),
        reply_json_dict(json{ok: true, info: Info})
    ;   reply_json_dict(json{ok: false, info: "Nenhum automato carregado"})
    ).