# Contato — publicação na App Store (v1) e plano da v2

Estado: a branch `fix/app-store-v1` deixa o app compilando com Xcode 26 e com os requisitos técnicos da v1 resolvidos.
Abaixo está o que **só você** pode fazer e o que ficou pendente.

## 1. O que mudou no código (resumo)

- **Cena em código**: o `HorrorSceneTest.rcproject` (Reality Composer) **não compila no Xcode 26** (não há mais regra de build para `.rcproject`; o build falhava com `cannot find 'HorrorSceneTest' in scope`). A cena foi recriada em `Contato/Scene/HorrorScene.swift` (9 fantasmas, movimentos, órbitas, gatilhos de proximidade, sons espaciais). O `.rcproject` original ficou em `Legacy/` (fora do target) para referência. **Não pude comparar visualmente com a versão original** — valide num aparelho (ver seção 6).
- Ícone 1024×1024 (single-size), Info.plist/build settings, permissões, só retrato/iPhone, aviso legal ampliado, tela de "Não aceito", fluxo de permissões negadas, botão "Encerrar", tela final com "Reiniciar".
- Bundle id agora é `com.guilermebarciki.Contato` e `DEVELOPMENT_TEAM` está **vazio**.

## 2. Checklist do que você precisa fazer

**Conta e projeto**
- [ ] Ter conta no Apple Developer Program ativa (US$ 99/ano).
- [ ] No Xcode: Target Contato → Signing & Capabilities → escolher **o seu Team**. Confirmar/ajustar o bundle id (`com.guilermebarciki.Contato`) — precisa ser único e igual ao cadastrado no App Store Connect.
- [ ] Ajustar `MARKETING_VERSION`/`CURRENT_PROJECT_VERSION` se necessário (hoje 1.0 / 1).
- [ ] Verificar se o nome **"Contato"** está disponível no App Store Connect (nome é único na loja; se ocupado, use um subtítulo/nome alternativo — o nome na tela inicial, `CFBundleDisplayName`, pode continuar "Contato").
- [ ] Gerar Archive e enviar (Product → Archive → Distribute App → App Store Connect). Testar antes pelo TestFlight.

**App Store Connect**
- [ ] Criar o app (plataforma iOS, idioma principal Português (Brasil)).
- [ ] Em **Disponibilidade/Dispositivos**: v1 é só iPhone. Desmarcar iPad, Mac e **Apple Vision Pro** ("disponível em Apple Vision Pro" / iPhone apps on Vision Pro). O projeto já tem `TARGETED_DEVICE_FAMILY = 1` e `SUPPORTS_*_DESIGNED_FOR_IPHONE_IPAD = NO`, mas confira a opção no App Store Connect.
- [ ] **Screenshots**: iPhone 6,9" (obrigatório) e 6,5"/6,3" conforme exigido no momento do envio. A câmera AR não funciona no Simulador — tire os prints em aparelho real (tela do aviso, instrução com microfone, cena com fantasmas, tela final).
- [ ] **Descrição pt-BR**, texto promocional, **palavras-chave** (ex.: terror, realidade aumentada, fantasma, AR, assombração, suspense, áudio 3D, fones), **URL de suporte** (obrigatória) e, se quiser, URL de marketing.
- [ ] **Categoria**: sugestão Jogos → Aventura (ou Entretenimento). Escolha uma só principal.
- [ ] **Política de privacidade**: criar página pública e informar a **URL** (obrigatória). Texto sugerido: o app não coleta, armazena nem compartilha dados pessoais; câmera usada só para exibir AR em tempo real (sem gravação); microfone/fala usados só para reconhecer a frase de ativação (reconhecimento on-device quando o iOS tiver o modelo pt-BR, caso contrário o reconhecimento padrão da Apple, sujeito à política da Apple); movimento dos fones usado só localmente.
- [ ] **Questionário "Privacidade do app" (App Privacy)**: marcar **"Dados não coletados"** (o app não envia nada para servidores próprios nem usa SDKs de terceiros). Observação: se o iOS não tiver o modelo offline de pt-BR, o reconhecimento de fala pode ser feito pelos servidores da Apple — isso é processamento da Apple, não coleta pelo app, mas confira as orientações atuais da Apple e, em caso de dúvida, descreva na política.
- [ ] **Classificação etária** (questionário): marcar **terror/temas de medo — frequente/intenso** (Horror/Fear Themes). Não há violência gráfica, apostas, conteúdo sexual, nem acesso irrestrito à web. Isso deve resultar em 12+ ou 17+; confira o resultado e deixe consistente com o aviso do app.
- [ ] **Informações para a revisão (App Review)**: o app só avança com a **frase mágica falada** e **precisa de câmera AR e microfone reais**. Escreva nas notas e/ou anexe um **vídeo demo** (obrigatório na prática, já que o revisor pode ter dificuldade em disparar a cena):
  > Aceite o aviso, permita câmera/microfone/fala, toque em "Entendi" e leia em voz alta, em português: "Um aplicativo você irá baixar, e com assiduidade ele você vai usar. Ao aceite, cuidado você deve tomar. A melhor experiência de uso você terá, mas dentro de uma ilusão você viverá." (basta a frase conter "ilusão" e "viverá"). Aponte a câmera para uma superfície horizontal (chão/mesa) bem iluminada para que a cena apareça. Fones com Spatial Audio são recomendados, mas opcionais. O botão "Encerrar" (canto superior direito) termina a experiência a qualquer momento.
  Considere também oferecer uma forma de disparar a cena sem falar (ver pendências técnicas).
- [ ] **Exportação/criptografia**: já está `ITSAppUsesNonExemptEncryption = NO` no Info.plist (o app não usa criptografia própria).

**Licenças (bloqueante para publicar com segurança)**
- [ ] **Modelo 3D** `Contato/Scene/Ghost_3d-inktober2019.usdz` — o nome sugere um modelo de terceiros (provavelmente Sketchfab). Verificar autor e licença (CC-BY exige atribuição; "não comercial" impede publicar). Se exigir atribuição, colocar créditos no app/descrição.
- [ ] **Áudios**: confirmar a origem/licença de cada um. Os arquivos com prefixo **`demo - …`** (`demo - eu conheço vc.mp3`, `demo - eu sei onde vc mora.mp3`, `demo -  vc é meu.mp3`) parecem demos/vozes gravadas — **são usados na cena** (fantasma g9); precisam de licença ou autorização de quem gravou. Os `Espirito artomentado …`, `semi consciente …`, `respiracao.mp3`, `ruido.wav` e `Audio 20_1.wav` também precisam de origem comprovada. Se algum não tiver licença, substitua por um com licença clara.
- [ ] Outros modelos que existiam no `.rcproject` legado (`fantasma.usdz`, `ghost transparente.usdz`, `kkk.usdz`) **não são usados pela cena** e não estão no app; continuam só em `Legacy/` e devem ser apagados ou ter licença verificada antes de qualquer reutilização.

## 3. Limpeza feita e áudios

Usados pelo app hoje (empacotados): `ruido.wav`, `respiracao.mp3`, `Espirito artomentado 1_1.wav`, `Espirito artomentado 2_1.wav`, `Espirito artomentado 4_1-MP3.mp3`, `Espirito artomentado 7_1-MP3.mp3`, `semi consciente 1_1-MP3.mp3`, `Audio 20_1.wav`, `demo - eu conheço vc.mp3`, `demo - eu sei onde vc mora.mp3`, `demo -  vc é meu.mp3`.

Removidos do target por **não serem usados** nem pelo código nem pela cena:
- Duplicados byte a byte de arquivos que também estão em `Legacy/HorrorSceneTest.rcproject/Library` (apagados do app, recuperáveis lá e no git): `cala boca eu te odeio.mp3`, `bebe chorando.mp3`, `zumbi.mp3`, `nooooo.mp3`, `semi consciente 2_1-MP3.mp3`, `Espirito artomentado 2_1-MP3.mp3`, `Espirito artomentado 1_1-MP3.mp3`.
- Sem cópia no legado (movidos para `Legacy/UnusedAudio/`): `bebe curto.mp3`, `semi consciente 5_1-MP3.mp3`, `Espirito artomentado 3_1-MP3.mp3`, `Espirito artomentado 5_1-MP3.mp3`, `som1.wav`.
- `Legacy/` ocupa bastante espaço (3 usdz grandes + duplicatas). Quando não precisar mais do `.rcproject`, apague a pasta.
- Protótipos `RealityKitTestViewController.swift` e `SpeechRecognizerViewController.swift` removidos (não eram usados). `.DS_Store` removido (já no `.gitignore`).

## 4. O que NÃO foi testado

O Simulador não tem câmera AR nem fones, então **não foi possível verificar**:
- A cena AR (fantasmas aparecendo no plano horizontal, órbitas, movimentos, proximidade, filtros de câmera, intensidade por direção do olhar). Foi reescrita em código a partir dos dados do `.rcproject`; posições e tempos foram copiados, mas o comportamento exato do Reality Composer (órbita, easing, acionamento de proximidade) foi aproximado.
- Áudio espacial/Spatial Audio e head tracking com AirPods.
- Reconhecimento de fala em aparelho real (pt-BR, on-device e fallback) e o disparo pela frase.
- Fluxo real de pedido de permissões (os diálogos do sistema) — só as telas de erro/negação foram vistas no Simulador.
- Pausa/retomada ao ir para background durante a experiência.
Verificado no Simulador (iPhone 17 Pro, iOS 26.2): build, tela de aviso (rolagem e texto), telas de permissão negada, erro e final, overlay com indicador de microfone e o erro de "microfone indisponível" quando não há entrada de áudio.

## 5. Pendências técnicas sugeridas (não bloqueiam a v1, mas valem uma olhada)

- **Fotossensibilidade**: os filtros `blink`, `negativeBlink`, `colorGlitch` e `colorInvert` (aleatório a cada quadro) piscam a tela em alta intensidade. Há aviso e botão "Encerrar", mas considere uma opção "Reduzir efeitos de flash" (ou limitar a frequência a < 3 piscadas/s) para reduzir risco e rejeição na revisão.
- **Fallback sem fala**: um botão "Não consigo falar / Iniciar" (ex.: após alguns segundos) evita que o revisor ou usuário com problema de reconhecimento fique preso.
- Filtros de `CameraFilterHandler` retornam `CIImage()` vazio se um filtro falhar (tela preta no quadro); trocar por devolver a imagem original.
- Reconhecimento de fala: se o aparelho não tiver o modelo offline de pt-BR, o app usa o reconhecimento padrão (precisa de internet).
- `StoryProgress.soulFound()` ainda não é chamado por ninguém; a v1 termina por tempo (180 s em `ViewController.horrorDuration`) ou pelo botão Encerrar.

## 6. Como testar em aparelho antes de enviar

1. Escolha seu Team, conecte um iPhone com ARKit (A12+) e rode em Release.
2. Fluxo feliz: aviso → aceitar → permissões → fones → texto → falar a frase → cena → Encerrar → Reiniciar.
3. Negue cada permissão e confira a tela "Permissões necessárias" e o botão "Abrir Ajustes"; reative e volte ao app (ele reavalia sozinho).
4. Mande o app para background com o microfone ouvindo e volte; faça o mesmo durante a cena.
5. Teste com e sem AirPods, com internet desligada (fallback de fala) e com o iPhone em modo silencioso.

## 7. Plano da v2 — nativo de visionOS

Objetivo: app **nativo** de visionOS (não "iPhone app compatível").

1. **Novo alvo visionOS** no mesmo projeto (ou projeto novo), SwiftUI + `RealityView`.
2. **Experiência imersiva**: `ImmersiveSpace` (estilo `.mixed`) com `ARKitSession` + `WorldTrackingProvider` (posição da cabeça) e `PlaneDetectionProvider` (ancorar a cena no chão). Substitui `ARView`/`AnchorEntity(plane:)`; precisa de `NSWorldSensingUsageDescription` e `NSHandsTrackingUsageDescription` se usar mãos.
3. **Pacote Swift compartilhado** (`ContatoCore`): extrair a história (textos, `StoryProgress`), os dados da cena (`HorrorScene` — posições, órbitas, gatilhos), os áudios e o `SpeechRecognizer`/`PermissionsManager`, para uso em iOS e visionOS. Hoje `HorrorScene` depende de `ARView`; separar a lógica (tempo, órbitas, proximidade) da camada de renderização.
4. **Filtros de câmera**: no visionOS o app **não tem acesso ao passthrough** sem o entitlement enterprise (`com.apple.developer.arkit.main-camera-access.allow`), então `CameraFilterHandler` (CIFilter por quadro) não funciona. Alternativas: efeitos feitos no próprio conteúdo (materiais/`ShaderGraph`, partículas, iluminação e escurecimento do ambiente, névoa, vinhetas via `ModelEntity` esférica ao redor da cabeça, `ImageBasedLight`), em vez de filtrar a imagem real.
5. **Áudio**: manter áudio espacial do RealityKit (`SpatialAudioComponent`); o head tracking via `CMHeadphoneMotionManager` **deixa de ser necessário** (o ouvinte já acompanha a cabeça).
6. **Fala**: `SFSpeechRecognizer` funciona no visionOS; pedir permissões do mesmo jeito. Revisar o fluxo do aviso/fotossensibilidade para a nova plataforma.
7. **Assets**: converter o usdz para o pipeline do Reality Composer Pro (substitui o `.rcproject`).
8. Reaproveitar ícone, textos e documentação; criar screenshots/vídeo de visionOS; preencher a seção visionOS no App Store Connect.
