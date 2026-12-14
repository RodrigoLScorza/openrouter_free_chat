# OpenRouter Free Chat

App Flutter para testar os **modelos gratuitos da [OpenRouter](https://openrouter.ai)** em uma interface de chat.

Os modelos mudam a cada mensagem, então cada resposta mostra:

- **qual modelo respondeu** e qual provedor o serviu;
- **quanto tempo demorou** (tempo total da requisição);
- **quantos tokens foram usados** (entrada, saída e total) e a velocidade em tokens por segundo.

Por padrão o app sempre tenta o **modelo gratuito com menor tempo de resposta**.

---

## Como o app escolhe o modelo mais rápido

São duas camadas trabalhando juntas:

**1. Na OpenRouter (servidor).** Cada requisição vai com:

```json
{
  "models": ["modelo-mais-rapido:free", "segundo-mais-rapido:free", "modelo-nao-medido:free"],
  "provider": {
    "sort": { "by": "latency", "partition": "none" },
    "allow_fallbacks": true
  }
}
```

- `models` é a lista de fallback: se um modelo falhar (limite de uso, fora do ar), a OpenRouter tenta o próximo.
- `provider.sort.by = "latency"` ordena os provedores pela latência medida pela própria OpenRouter.
- `partition: "none"` faz essa ordenação valer **entre todos os modelos da lista juntos**, e não só dentro de cada modelo. Por isso ganha o endpoint mais rápido de todos os candidatos.

**2. No app (cliente).** O `LatencyRanker` guarda a média móvel do tempo de resposta de cada modelo, medida no seu aparelho. Ele decide quais candidatos entram na lista:

- os mais rápidos já medidos;
- uma vaga de **exploração** para um modelo ainda não medido, para o ranking continuar aprendendo.

O botão de **ranking** (ícone de pódio) mostra as medições e tem um **benchmark**: ele manda um prompt curto para até 8 modelos gratuitos, priorizando os que ainda não foram medidos.

Você também pode escolher (ícone de ajustes):

| Estratégia | O que faz |
|---|---|
| ⚡ Mais rápido (automático) | Padrão. Usa o ranking e o `sort` por latência descritos acima. |
| Roteador gratuito do provedor | A OpenRouter escolhe entre os gratuitos (`openrouter/free`), ainda priorizando latência. |
| Modelo fixo | Sempre o modelo escolhido. Bom para comparar respostas. |

O ranking fica só na memória e recomeça quando o app é reiniciado.

---

## Quais modelos entram e como são separados

O app busca `GET /models` e mantém só os **modelos gratuitos de chat**. O modelo precisa cumprir tudo isto:

- ter o sufixo **`:free`** no id, que é como a OpenRouter marca a variante gratuita;
- ter preço zero de entrada e de saída;
- aceitar e devolver **texto**;
- não ser um roteador (`openrouter/*`).

O preço zero sozinho não basta: geradores de imagem, vídeo e música (Flux, Veo, Seedance, Lyria) aparecem com preço zero por token, mas cobram por mídia gerada. Modelos que devolvem embeddings, rerank, transcrição ou "decisões" também ficam de fora, porque não conversam.

No seletor de modelo, os gratuitos aparecem em duas seções, pelo que aceitam de **entrada** (`architecture.input_modalities`):

| Seção | O que aceita | Exemplos (dez/2026) |
|---|---|---|
| **Texto** | só texto | Nemotron Ultra, Nemotron Lightning, LFM 3, Flint |
| **Multimodal** | texto e também imagem, vídeo, áudio ou arquivo, mostrados com ícones | Gemma 4, Nemotron VL, Nemotron Omni, Muse Ember |

Todos respondem em texto. Hoje o app só envia texto, então a estratégia "mais rápido" escolhe entre **todos** eles, inclusive os multimodais.

A estrutura para anexos já existe: o `SendChatMessage` aceita `requiredModalities`, e com `{text, image}` a estratégia automática passa a escolher só entre os modelos que aceitam imagem. Para enviar imagem de fato, ainda faltaria o seletor de arquivo e o envio da imagem na mensagem.

---

## Arquitetura

Clean Architecture por feature, com a regra de dependência apontando para dentro: `presentation → domain ← data`. O domínio não conhece Flutter, `http`, JSON nem a OpenRouter: nenhum id, sufixo ou parâmetro da OpenRouter aparece fora de `data/`.

```
lib/
├── main.dart                     # Lê a config e sobe o app (ou a tela de erro de config)
├── app/
│   ├── app.dart                  # MaterialApp e tema
│   └── dependencies.dart         # Composition root: único lugar que monta as implementações
├── core/
│   ├── config/env_config.dart    # Variáveis de compilação validadas; nunca loga a chave
│   ├── error/app_failure.dart    # Falhas de negócio (sealed)
│   └── result/result.dart        # Result<T> = Ok | Err, sem exceção cruzando camadas
└── features/chat/
    ├── domain/                   # Regras puras, 100% testáveis
    │   ├── entities/             # ChatMessage, ResponseMetrics, AiModel, ModelModality, RoutingStrategy…
    │   ├── repositories/         # Contratos (interfaces)
    │   ├── services/             # LatencyRanker: ranking e escolha de candidatos
    │   └── usecases/             # SendChatMessage, LoadFreeModels, BenchmarkFreeModels
    ├── data/                     # Tudo que é específico da OpenRouter
    │   ├── datasources/
    │   │   ├── chat_remote_data_source.dart       # Interface usada pelos repositórios
    │   │   └── openrouter_remote_data_source.dart # Implementação HTTP: timeouts e erros
    │   ├── models/               # DTOs com parsing defensivo de JSON
    │   ├── errors/               # Exceções técnicas → AppFailure
    │   ├── openrouter_ids.dart   # openrouter/free, sufixo :free e normalização de ids
    │   └── repositories/         # Traduzem o pedido do domínio e medem o tempo de resposta
    └── presentation/
        ├── controllers/          # ChatController (ValueNotifier privado) + ChatState imutável
        ├── pages/                # ChatPage, ConfigErrorPage
        └── widgets/              # Bolha, barra de métricas, seletor de modelo, ranking
```

### Desacoplamento do provedor

O domínio pede ao repositório um `ModelSelection`, sem citar nenhum provedor:

- `CandidateModels([...])`: estes modelos, em ordem de prioridade;
- `ProviderFreeRouting()`: deixe o provedor escolher entre os gratuitos.

O `ChatRepositoryImpl` traduz isso para a OpenRouter (`models`, `openrouter/free`, `provider.sort`). Ele também devolve o id de quem respondeu no mesmo formato da lista de modelos: a OpenRouter pode responder `vendor/model` quando foi pedido `vendor/model:free`, e o ranking precisa casar os dois.

Os repositórios dependem da interface `ChatRemoteDataSource`, não da classe HTTP. Para trocar de provedor (outro gateway ou um backend seu), escreva outro data source ou repositório e troque a montagem em `app/dependencies.dart`. O domínio e a UI não mudam.

### Estado

Sem bibliotecas de terceiros e sem `setState`:

- o `ChatController` guarda o estado num `ValueNotifier<ChatState>` **privado** e expõe só um `ValueListenable<ChatState>`, então a UI lê o estado mas não consegue alterá-lo;
- a UI reage com `ValueListenableBuilder`;
- toda mudança passa pelos métodos do controller, que criam um novo `ChatState` imutável com `copyWith`.

Os únicos `StatefulWidget` existem para o ciclo de vida: criar e descartar o controller, o `TextEditingController` e o `FocusNode`. Nenhum deles chama `setState`.

A única dependência externa é o `http`, pacote oficial do time do Dart (dart.dev), usado para as requisições e para simular a rede nos testes com `MockClient`.

---

## Configuração

### 1. Crie a chave

1. Crie uma chave em <https://openrouter.ai/settings/keys>.
2. **Defina um limite de crédito baixo nessa chave** (veja [Segurança](#segurança)).
3. Em <https://openrouter.ai/settings/privacy>, confira se a conta permite os endpoints gratuitos. Alguns provedores gratuitos exigem permitir o uso dos prompts. Sem isso, a API responde 404 "No endpoints found matching your data policy".

### 2. Crie o `.env`

```bash
cp .env.example .env
```

Edite o `.env`:

```dotenv
OPENROUTER_API_KEY=sk-or-v1-sua-chave
OPENROUTER_BASE_URL=https://openrouter.ai/api/v1
APP_TITLE=OpenRouter Free Chat
APP_REFERER=
```

| Variável | Obrigatória | Descrição |
|---|---|---|
| `OPENROUTER_API_KEY` | sim | Chave da OpenRouter. |
| `OPENROUTER_BASE_URL` | não | Padrão `https://openrouter.ai/api/v1`. Troque pela URL de um proxy seu. Exige `https`, exceto em `localhost`, `127.0.0.1` e `10.0.2.2`. |
| `APP_TITLE` | não | Nome do app no painel da OpenRouter (cabeçalho `X-Title`). |
| `APP_REFERER` | não | URL do app (cabeçalho `HTTP-Referer`). |

O `.env` está no `.gitignore`. Só o `.env.example` vai para o repositório.

---

## Rodar e compilar

A chave entra **na hora de compilar**, com `--dart-define-from-file`. Ela não fica em nenhum arquivo `.dart`.

```bash
flutter pub get
flutter run --dart-define-from-file=.env
```

No **VS Code**, o `.vscode/launch.json` já passa o `.env`: é só apertar F5.

No **Android Studio**, coloque `--dart-define-from-file=.env` em *Run → Edit Configurations → Additional run args*.

### Builds de release

Sempre com ofuscação, para dificultar a engenharia reversa:

```bash
# Android
flutter build apk --release --dart-define-from-file=.env --obfuscate --split-debug-info=debug-info
flutter build appbundle --release --dart-define-from-file=.env --obfuscate --split-debug-info=debug-info

# iOS (precisa de conta Apple configurada no Xcode)
flutter build ipa --release --dart-define-from-file=.env --obfuscate --split-debug-info=debug-info

# macOS
flutter build macos --release --dart-define-from-file=.env --obfuscate --split-debug-info=debug-info
```

Ou use o `Makefile`, que confere se o `.env` existe antes de compilar:

```bash
make run        # flutter run com o .env
make test       # testes
make apk        # APK release ofuscado
make appbundle  # AAB release ofuscado
make ios        # IPA release ofuscado
make macos      # app macOS release ofuscado
make apk ENV_FILE=.env.prod   # usando outro arquivo de env
```

Guarde a pasta `debug-info/` (fora do git) se quiser decodificar stack traces do build ofuscado.

Se o app abrir na tela **"Configuração ausente"**, ele foi compilado sem o `.env` ou com a chave de exemplo.

---

## Segurança

O que o projeto faz:

- **Chave fora do código e do git.** Ela entra só no build (`--dart-define-from-file`), e o `.env` está no `.gitignore`.
- **Validação no início.** O app não sobe sem chave, com a chave de exemplo ou com uma URL sem `https`.
- **Chave nunca em log.** Não há `print` nem log de requisições, `EnvConfig.toString()` mascara a chave e as mensagens de erro mostram só o texto da API.
- **Só HTTPS.** No Android, `usesCleartextTraffic="false"` e `allowBackup="false"`. No iOS, o ATS padrão já bloqueia HTTP. No macOS, o sandbox libera só conexões de saída (`network.client`).
- **Limites no cliente.** Timeout nas requisições, mensagem de até 4.000 caracteres, histórico enviado limitado às últimas 20 mensagens e benchmark com pausa entre chamadas.
- **Parsing defensivo.** JSON inesperado vira um erro tratado e não derruba o app.
- **Ofuscação** nos builds de release.

**Limitação importante:** qualquer valor compilado dentro de um app pode ser extraído do binário, mesmo ofuscado. `--dart-define` protege contra vazar a chave no git, mas não contra quem tem o APK ou IPA. Por isso:

1. **Use uma chave só para este app, com limite de crédito baixo.** Se ela vazar, o prejuízo é limitado.
2. **Revogue e gere outra** se o app for distribuído ou se a chave aparecer em algum lugar.
3. **Para produção, use um proxy no backend.** Um servidor seu guarda a chave e repassa as chamadas. Aponte `OPENROUTER_BASE_URL` para ele e mande no `OPENROUTER_API_KEY` um token do seu próprio backend. O app não precisa de nenhuma outra mudança.

Os builds para web foram deixados de fora de propósito: no navegador, a chave fica visível para qualquer pessoa.

---

## Limites dos modelos gratuitos

Segundo a documentação da OpenRouter:

- **20 requisições por minuto.**
- **50 requisições por dia** se a conta comprou menos de 10 créditos; **1.000 por dia** com 10 créditos ou mais.
- Saldo negativo bloqueia até os modelos gratuitos (erro 402).
- O provedor de origem pode devolver 429 por conta própria, além dos limites da OpenRouter.

O benchmark gasta uma requisição por modelo, então use com moderação se a sua cota é de 50 por dia.

---

## Problemas comuns

| Erro no app | Causa provável |
|---|---|
| Configuração ausente | Faltou `--dart-define-from-file=.env`, ou a chave ainda é a de exemplo. |
| Chave inválida ou revogada (401) | A chave está errada ou foi apagada. Gere outra e recompile. |
| Saldo negativo ou insuficiente (402) | Coloque o saldo em zero ou mais no painel da OpenRouter. |
| Nenhum provedor disponível (404) | Ajuste a política de dados em <https://openrouter.ai/settings/privacy>. |
| Limite dos modelos gratuitos (429) | Espere um minuto, troque de modelo ou aguarde a cota diária renovar. |
| Lista de modelos vazia | Falha de rede ao carregar `/models`. A estratégia automática passa a usar o roteador gratuito do provedor (`openrouter/free`). |

---

## Testes

```bash
flutter test
flutter analyze
```

Os testes cobrem:

- o ranking de latência e a escolha de candidatos;
- o caso de uso de envio (estratégias, histórico e system prompt);
- o data source HTTP com `MockClient`, sem rede: corpo e cabeçalhos enviados, erro HTTP, "200 com erro no corpo", corpo que não é JSON e falha de conexão;
- os repositórios com um falso de `ChatRemoteDataSource`: a tradução do pedido do domínio, a normalização do id de quem respondeu e a conversão de cada erro em falha de negócio;
- as regras de id da OpenRouter (`openrouter_ids.dart`);
- o filtro de modelos gratuitos (`:free`, saída em texto, sem geradores de mídia nem roteadores) e a leitura das modalidades;
- a restrição da estratégia automática por modalidade e a separação Texto/Multimodal no seletor;
- a validação do `.env`;
- a tela de chat exibindo modelo, tempo e tokens.

---

## Contribuindo

Issues e pull requests são bem-vindos. Antes de abrir um PR, rode `flutter analyze` e `flutter test`.

**Nunca inclua sua chave da OpenRouter em commits.** O `.env` está no `.gitignore`; use o `.env.example` como modelo.

## Licença

[MIT](LICENSE)
