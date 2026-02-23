# Automato Playground — Prolog

Porta do simulador interativo de Autômatos Finitos (AFD/AFND) originalmente desenvolvido em Haskell com Raylib. Esta versão reimplementa o sistema em **SWI-Prolog** com interface web servida via servidor HTTP nativo, mantendo o estilo visual NieR da versão original.

[Versão original em Haskell](https://github.com/vimi-tt/Automata-Playground/tree/main/Haskell/Automato-Plauground)

## 🚀 Funcionalidades

* **Visualização de Grafos**: Layout automático por simulação de forças (D3.js) com nós arrastáveis, zoom e suporte a self-loops e arestas paralelas.
* **Simulação AFND**: Teste de aceitação de palavras com fecho-ε e não-determinismo completos, com navegação passo a passo pelo histórico de estados.
* **Log de Execução**: Painel lateral exibindo o conjunto de estados ativos em cada passo do processamento.
* **Teste em Lote**: Carregamento de arquivo `.txt` com múltiplas palavras; resultados exibidos em tabela expansível com grafo do caminho percorrido para cada palavra.
* **Suporte a JSON**: Carregamento dinâmico de autômatos via arquivos externos na pasta `exemplos/`.
* **Interface Web**: Servida localmente pelo próprio SWI-Prolog, sem dependências externas de servidor.

## 📂 Estrutura do Projeto

```
afnd-prolog/
├── main.pl              # Ponto de entrada — inicializa o servidor HTTP
├── src/
│   ├── automato.pl      # Núcleo lógico: leitura de JSON, fecho-ε, simulação
│   ├── servidor.pl      # Servidor HTTP e rotas da API REST
│   └── index.html       # Interface web (HTML + CSS + D3.js)
└── exemplos/            # Autômatos em .json e palavras de teste em .txt
```

## 🛠️ Como Executar

### Pré-requisitos

* [SWI-Prolog](https://www.swi-prolog.org/) 8.x ou superior
* Pacotes SWI-Prolog (normalmente já incluídos na instalação padrão):
  * `library(http/thread_httpd)`
  * `library(http/http_dispatch)`
  * `library(http/http_json)`
  * `library(json)`

### Comandos

No diretório raiz do projeto:

```bash
swipl main.pl
```

Acesse a interface em **http://localhost:8080**.

Para encerrar, pressione `Ctrl+C` no terminal.

## 🌐 API REST

O servidor expõe os seguintes endpoints:

| Método | Rota | Descrição |
|--------|------|-----------|
| `GET` | `/` | Serve a interface web |
| `GET` | `/api/automatos` | Lista arquivos `.json` e `.txt` em `exemplos/` |
| `POST` | `/api/carregar` | Carrega um autômato pelo nome do arquivo |
| `POST` | `/api/testar` | Testa uma palavra e retorna histórico de estados |
| `POST` | `/api/lote` | Testa todas as palavras de um arquivo `.txt` |
| `GET` | `/api/info` | Retorna informações do autômato carregado |

## 📄 Formato de Dados (JSON)

Os autômatos devem ser definidos em arquivos `.json` seguindo este padrão. Transições epsilon usam `null` no campo `simbolo`:

```json
{
  "alfabeto": ["0", "1"],
  "estadoInicial": "q0",
  "estadosFinais": ["q2"],
  "transicoes": [
    { "origem": "q0", "simbolo": "0",  "destino": "q1" },
    { "origem": "q0", "simbolo": "1",  "destino": "q0" },
    { "origem": "q0", "simbolo": null, "destino": "q2" },
    { "origem": "q1", "simbolo": "1",  "destino": "q2" }
  ]
}
```

Arquivos de teste em lote devem ser `.txt` com uma palavra por linha:

```
00
11
1001
0011
```

## ⚖️ Licença

Este projeto é licenciado sob a **MIT**. Consulte o arquivo `LICENSE` para mais informações.

---