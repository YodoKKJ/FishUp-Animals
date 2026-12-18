# Fish for Animals (Roblox): guia do projeto pro Claude

Responder sempre em **português do Brasil**. O dono (BrothConfia) supervisiona e testa. O Claude faz quase tudo pelo PC.
O jogo também é editado pelo amigo **Trixinho_Dr** (com o Claude dele) via **Team Create**. Antes de mexer num script, lembrar que ele pode ter mudado no Studio.

## O que é o jogo
- Simulador de pesca feito a partir do template "Snipe for Animals" (`Downloads\snipeforanimals12.rbxl`; backup intocado em `Downloads\snipeforanimals12_ORIGINAL.rbxl`).
- Loop: treinar força no **laguinho** → lançar mais longe no corredor de **mares** (20 zonas) → pescar **bichos terrestres com barbatanas** → dados de sorte → raridade.
- Publicado pelo dono (GameId 10789362396, PlaceId 131779320104770). O Studio é a fonte da verdade, pois o Team Create sincroniza com a nuvem.

## Pastas deste projeto
- `src/`: cópia local dos scripts, um arquivo por script: `<Serviço>/<caminho>.<Classe>.lua` (Script, LocalScript ou ModuleScript). **Pode estar desatualizada** se o amigo mexeu no Studio. Na dúvida, ler a versão do Studio por job antes de sobrescrever.
- `studio/`: ponte com o Studio + "jobs" (scripts Lua de edição rodados dentro do Studio).
- `blender/`: `rods_pilot.blend` (todas as varas, uma coleção `Rod_<Nome>` cada), `rods_meta.json` (medidas e cores por vara), `export*/` (FBX), `prints/` (renders).

## Como mexer no Studio (FishBridge)
1. Plugin local `%LOCALAPPDATA%\Roblox\Plugins\FishBridge.server.lua` (cópia em `studio/FishBridge.server.lua`). Ele consulta `http://localhost:8765` e só roda no modo edição.
2. Servidor: em `studio/`, `python -I bridge_server.py 8765` (deixar rodando em segundo plano).
3. Rodar um job: `python run.py jobs_x.lua [timeout]`. O arquivo do job retorna `function(log) ... end` e roda no DataModel de **edição**. Um Play aberto só vê as mudanças depois de reiniciado.
4. `pull.py` e `push.py` usam um job temporário com nome único por chamada (antes, com vários Claudes ao mesmo tempo, um pegava o script do outro).
5. Baixar scripts do Studio: `python pull.py ../src/<caminho>.lua [...]` (fazer **antes** de editar: o amigo pode ter mudado no Studio).
6. Enviar scripts: `python push.py ../src/<caminho>.lua [...]`. Seta o `.Source` da instância, que precisa já existir; pra criar uma nova, usar um job como `jobs_newls.lua`.
7. Checar sintaxe: `python run.py jobs_syntax.lua` (lista de scripts no topo do arquivo; incluir os novos).
8. Jobs rodam com permissão reduzida: não dá pra `LoadLocalAsset`, ler `Lighting.Technology` etc. Pra ler `.rbxm`, usar `studio/rbxm_read.py`.
9. Saída com emoji: usar `PYTHONIOENCODING=utf-8`.

## Segurança e combinados com o dono
- Nunca publicar nem enviar nada pra conta dele sem ok explícito. Importar malha (FBX) = upload: ele importa ou autoriza.
- Avisos de confirmação do Studio (colar código, permissões de plugin) são dele; não contornar.
- Não brigar pelo mouse: usar controle de tela só com ok e soltar depois. Ele costuma testar sozinho.
- Não sobrescrever o template original.

## Sistemas principais (onde estão)
- **Pesca** (cliente): `StarterPlayerScripts/ScopeClient` (nome antigo, é o FishingController), `ThrowClient` (vara na mão, dobra, animações) e `ThrowClient/ShotScene` (revelação com dados). Módulos `ReplicatedStorage/Shared/FishRig`, `FishFx` (barra de força grande, nota do lançamento, alarme "!") e `FishMinigame` (um botão: clicar quando o anel fica dourado). Config em `ReplicatedStorage/FishingConfig`.
- **Servidor da pesca**: `ServerScriptService/ThrowService` (estados aim, fish, bite, fight, throw; remote `Remotes.Throw`).
- **Economia (rebalanceada em 17/12/2026 com `tools/economia`)**: alvo (17/12/2026, pedido do dono) = **jogador casual sem gastar Robux chega no mundo 20 em ~6–7 h** (simulador: jogador perfeito pegando metade das bolhas ~3h55, × 1,75 = casual); ~4–6 min por mundo no início e ~25–30 no fim. Laguinho em duas partes: nível 20 ≈ 15,7 mil, nível 30 ≈ 26 mil por ponto. `bestP_v1.json` = ajuste anterior; laguinho, varas, iscas e cercado se espalham pelo jogo todo. Pra mexer em preço/renda, rodar o simulador antes.
- **O que sai na pesca** (`ReplicatedStorage/CatchRolls`, chamado pelo `ThrowService`): **qual bicho** = só a sorte da isca (× passe de sorte): lendário 0,1% sem isca, ~0,8% com a melhor isca de moeda; iscas de moeda ×1,25 a ×10, Robux ×15 e ×25. **Tamanho e mutação** = sorte dos dados da vara (× passe × nota do lançamento). Mutações em `MutationConfig` da mais comum à mais rara, **Golden é a mais rara (×5)**; a sorte pesa mais nas raras. Primeiro peixe de um jogador novo (`prof.FirstCatchDone`) é sempre impressionante (raro/lendário, enorme/gigante, 60% com mutação) e com luta curta.
- **Dados de sorte**: `ReplicatedStorage/ShotLuck`. Sorte = **multiplicação** das faces. 6 tipos: White, Gold (amarelo), Rainbow (dourado), Crystal (diamante), Cosmic e Phoenix (só na Phoenix Rod). Escada `L.SETS` de 36 degraus; cada vara de moeda tem um degrau diferente (`L.rank`), até 7 dados; Diamond = Rainbow Leviathan. Varas pagas fortes: VIP = 7 Cosmic + sorte ×5, Phoenix = 8 dados Phoenix + sorte ×50 (`L.ROD_LUCK`, aparece como chip na revelação).
- **Secretos**: um por faixa de mundos (2–6, 7–11, 12–16, 17–20; Ranch não tem), em `CatchRolls.SECRET_BANDS`. Chance começa em 1/50000 no 1º mundo da faixa e ×2,5 por mundo, × sorte da isca; recomeça na faixa seguinte. Pagam 20× um lendário. Fora do índex (usam o sistema dos ovos especiais: `SpecialEggConfig.find/model`, modelos em `ReplicatedStorage.SpecialEggs.Secrets.Animals`). Criaturas da mitologia grega montadas em blocos com textura de stud, Neon e partículas (`studio/jobs_secret_models.lua`, que recria todas): **Golden Hind** (2–6), **Hydra** (7–11), **Cerberus** (12–16), **Cosmic Pegasus** (17–20).
- **Bônus do índex**: completar o índex de um mundo dá ×(1,1 + 0,1×mundo) em dinheiro e treino (Ranch ×1,2, Forest ×1,3...). Não acumula: vale o maior. Atributo `IndexBonus` (`PetIndexService`), aplicado em `NestService`, `PlayerListStats`, `OfflineEarningsService` e `PlotService`.
- **Nível = mundo**: `GameConfig.levelOf/levelProgress`. A força (XP) decide o mundo; o atributo `Level` é o mundo alcançado, e a barra do treino mostra a força até o próximo. No painel de dev, SET LEVEL N leva pro mundo N.
- **Cercado**: 12 vagas no nível 1, +3 por nível (45 no 12).
- **Zonas e mar**: `GameConfig.len/bounds` (zonas encurtadas, cortes em múltiplos de 12). Mar estilizado em quadradinhos: `Zones/*/StudSea` (job `jobs_water.lua`), cascatas `GameWorld/StudFalls`, decoração de pesca `GameWorld/FishDecor` (`jobs_fishdecor.lua`). A cópia do mapa antigo (`ServerStorage.GameWorld_Backup`, 77 mil peças) foi apagada em 18/12/2026 com ok do dono.
- **Paredes de força** por zona: `StarterPlayerScripts/ZoneWallsClient` (cliente; somem quando atinge `POWER_N`).
- **Rebirth: removido** (o dono achou que não faz sentido). `RebirthService`, `RebirthClient`, `RebirthPanel` e o botão `RebirthGroup` foram guardados em `ServerStorage.RemovedRebirth` (job `jobs_norebirth.lua`); `_G.RebirthMult` não existe mais, então o multiplicador vale 1. `RebirthConfig` e os comandos de admin continuam lá, sem efeito.
- **Painel de dev (admin)**: `AdminService` (servidor, valida tudo) + `Controllers/AdminController` (janela `AdminPanel`). Abre com **F2** ou pelo botão vermelho **DEV** no canto superior direito, que só aparece pra admin. Admin = criador do jogo (`Config.Admin.OwnerIsAdmin`), qualquer um no Studio (`StudioAlwaysAdmin`) e quem estiver em `Config.Admin.UserIds`. Dá dinheiro, nível, upgrades, bicho de qualquer zona/tamanho/mutação, isca, trilha, vara (`/admin rod <quem> <id|all>`, via `_G.GrantRod` no `RodService`), índice e boosts.
- **Ícone de força**: `GameConfig.STRENGTH_ICON` (= `rbxassetid://97097517771949`, a vara com raio de `assets/icons/strength_icon.png`; vazio = emoji 💪). Usado no contador do HUD (`MenuTilesClient`) e no "+N / cast" do laguinho (`TargetRangeClient`).
- **Placas de upgrade** (cercado e laguinho): madeira + moldura dourada (`Sign/SignDeco`) e fundo laranja com brilho na `UpgradeSign_PEN/MILL` (job `jobs_signs.lua`, pode rodar de novo). O brilho anima no `SignUpgradeClient`.
- **Revelação do bicho** (`ThrowClient/ShotScene`, fim do `run`): o bicho aparece pequeno (Small) e cresce um tamanho por vez até o final, com estalo, balanço, poeira, tremida de câmera crescente e o nome do tamanho; se tiver mutação, carrega brilhando branco e explode na cor da mutação girando (nome grande). Substituiu a roleta de silhueta.
- **Bolhas de bônus do treino** (`TrainingBonusService` + `TrainingBonusClient`): a cada 4–8 s treinando aparece uma bolha "x2/x3 TRAINING 5s" com TAP! e barra de tempo; tocar liga um turbo: treino x2/x3 por `BoostSeconds` (5 s), atributos `TrainBoost`/`TrainBoostEnds`, aplicado no `PlotService`; selo TURBO no alto da tela enquanto dura. A UI antiga `TrainingBonusUI` fica desligada.
- **Treino (laguinhos)**: os modelos ainda se chamam `TargetDummy` / `ReplicatedStorage.DummyLevels` (30 níveis). Níveis 1–10: peças montadas por script em `jobs_ponds10.lua`. Níveis 11–30: borda e decoração feitas no Blender (coleções `Pond_11`…`Pond_30` no `.blend`, um tema por nível; FBX `PondNN.fbx` com um `OriginMarker` no centro), montadas por `jobs_ponds30.lua` (gerado de `jobs_ponds30.tpl.lua` + `blender/ponds_meta.json`). Esse job cria a água, o peixe, o Bullseye e o InfoPoint, e guarda os importados em `ServerStorage.PondImports`. Animação em `TargetRangeClient` (peixe nada e pula). O boneco faz um ciclo próprio de 2,6 s (puxa a vara, lança, boia com linha na água, gira a carretilha); os pontos do servidor (a cada 0,5 s) só dão um tranco na vara e o número sai da boia. Upgrade por `LevelService`/`PlotUpgradeService` (kind `MILL`).
- **Varas**: `ReplicatedStorage/RodConfig` (ordem = progressão; `ToyRod` grátis primeiro; `VIPRod` vip=true; Diamond e Phoenix robux). Modelos em `ReplicatedStorage/RodModels`, construídos a partir de malhas do Blender (`jobs_meshrods.lua` e `jobs_meshrods2.lua`, este gerado de `jobs_meshrods2.tpl.lua` + `rods_data.lua` + `pack_vfx.lua`). Contrato: parte `Handle` invisível na origem, haste a 25° em XY, parte `Tip` na ponta, atributos `Gun/Rod/HoldScale=0.55`. Originais importados em `ServerStorage.RodImports`.
- **Efeitos das varas**: por raridade no template. VIP, Diamond e Phoenix usam os 38 emissores do pack "free staffs + vfx" (Gold, Blue e Gold recolorido em fogo). **Aura no jogador**: `StarterPlayerScripts/RodAuraClient` (lê o atributo `Aura` do modelo).
- **Compra direta pelos avisos**: `UnlockNoticeClient` (BUY! compra pelo mesmo remote da loja; SHOP teleporta).
- **Ofertas de Robux**: coluna da direita = x2 Money (sempre x2 Money), **TrainGroup** (x2→x3→x4→x5 Training, mostra o próximo passe; criado por `studio/jobs_traintile.lua`) e Pets; os que ainda dá pra comprar pulam a cada 5 s (`MenuTilesClient`). `OfferPopupClient` = faixa no topo a cada 10 min de jogo (1 min no Studio), x2 Money ou Training sorteado, some sozinha depois de 12 s (barra branca), nunca durante a pesca (`Throwing`) nem com janela aberta. Comprar pela faixa usa o passe gêmeo 5% mais barato (`offerPassId`/`offerPrice` no `MonetizationConfig`, ação `buyOffer` no `ShopService`); enquanto o passe gêmeo for 0, a faixa mostra o preço normal. Preços em `MonetizationConfig` (Money2 = 120; Training 19/49/99/199): o preço real é o da página do passe no Creator Hub.
- **Passes de sorte e Autofish** (`MonetizationConfig.GAME_PASSES`, listados no `ShopService`): Lucky ×1,5 (150), Super Lucky ×2,5 (350), multiplicam entre si (`passLuck` no `ThrowService`, vale pro bicho e pros dados). **AutoFish** (250): botão AUTO FISH no HUD da pesca (`ScopeClient`); carrega até PERFECT, fisga sozinho e vence a luta sem minigame. No Studio o Autofish é liberado pra testar.
- **Auto Sell** (pra todos): botão "Auto Sell" no menu da esquerda (`jobs_autoselltile.lua`) abre a janela do `AutoSellClient`. Regras por raridade: vender sim/não, e exceções pra manter (mutações, tamanhos). `AutoSellService` guarda em `prof.AutoSell` e o `ThrowService` vende na entrega (o índex conta igual). Secreto e primeiro peixe nunca são vendidos.
- **Anúncio no servidor** (`AnnounceClient`, remote `CatchAnnounce` disparado no `ThrowService`): secreto, qualquer Golden e lendário Gigante aparecem pra todos numa faixa no topo (y=128).
- **Badges** (`BadgeConfig` com ids 0 até o dono criar, `BadgeService` com `_G.Badges.award`): FirstCatch/Giant/Golden/Secret chamados no `ThrowService`; World5/10/15/20 e IndexComplete automáticos pelos atributos `Level`/`IndexBonusZone`.
- **Códigos promocionais** (`CodesConfig`, `CodesService` com RemoteFunction `RedeemCode`, `CodesClient` = pílula CODES na Topbar). Prêmio em segundos de renda + fração da força até o próximo mundo; usados ficam em `prof.RedeemedCodes`.
- **Chances visíveis**: loja de iscas mostra Legendary/Rare por isca; loja de varas mostra Giant/Mutation/Golden (Monte Carlo no cliente, com o multiplicador da vara) e selo LUCK xN; índex mostra o bônus atual e o próximo.
- **Pacote inicial** (`MonetizationConfig.STARTER_PACK`, `StarterPackService`, `StarterPackClient`): Fly Lure + Coral Rod + 20 min de renda (mín. $50K), oferecido por 48 h desde a 1ª visita (`prof.StarterPackUntil`), uma vez só. **productId ainda 0** (mostra SOON).
- **Evento de fim de semana** (`EventConfig`): sábado e domingo (UTC) x2, alternando por semana entre x2 Money e x2 Training; aplicado em `GlobalBoost.value`; selo no canto superior direito (`StarterPackClient`).
- **Varas do fim**: sorte extra das últimas varas de moeda de ×1,1 (Fairy) a ×3 (Leviathan); Diamond ×3, VIP ×8, Phoenix ×50 (`ShotLuck.ROD_LUCK`).
- **Anti-trapaça** (`ThrowService`): limite de 15 mensagens/s no remote da pesca, força do lançamento cortada se a barra não teve tempo de carregar, fisgada < 0,1 s após a mordida ignorada, luta com tempo mínimo por acerto.
- **Recompensas de tempo jogado**: o valor fixo é o mínimo; crescem com a renda e a força (`PlaytimeRewardsConfig.AmountFor`).
- **Salvamento**: o `StatsService` só grava campos listados no `snapshot()` e no load. Campo novo no perfil = acrescentar nos dois (AutoSell, RedeemedCodes, FirstCatchDone, StarterPack* já estão).
- **VIP**: `MonetizationConfig.VIP_PASS_ID` (**ainda 0**) e `RodService` (`grantVip`, `_G.GrantVip`).
- **Bichos com barbatana**: `ServerStorage/Zones/<zona>/Animals` (partes com atributo `FishFin`, job `jobs_fins.lua`). Os bichos do mar foram pulados.

## Pipeline de vara nova (Blender → Roblox)
1. Blender (MCP): `exec(bpy.data.texts["rodkit.py"].as_string())` traz o kit (`cyl`, `box`, `ring`, `ball`, `octa`, `leaf`, `base_rod`). Estilo: low-poly cartunesco, cores fortes, grosso.
2. Exportar agrupando por trecho e material (`Handle/Seg1/Seg2/Seg3_<Material>`) e atualizar `rods_meta.json`.
3. O dono importa os FBX no Studio (Início → Importar).
4. Gerar e rodar `jobs_meshrods2.lua`.

## Pendências conhecidas (antes de lançar)
- Compras com Robux ainda apontam pro dono do template (**RG Labs**). Criar passes e produtos próprios e trocar os IDs em `MonetizationConfig`/`RodConfig`. Criar o **passe VIP**.
- Recompensa de grupo desligada (`Shared/Config.FreeReward.GroupId = 0`) até o dono criar o grupo dele.
- DataStores renomeados pra "FishAnimals…" em 18/12/2026 (saves zerados).
- Sem música (`Config.Sounds.Music.Tracks` vazio: precisa de IDs de faixas). Badges criados no código, mas os ids no Creator Hub são do dono.
- Testar no celular; medir FPS no jogo publicado.
- Laguinhos 11–30 e mais detalhes no mapa conforme referências do dono.

## Git (repositório compartilhado com o amigo)
- **Sempre direto na `main`. Nunca abrir PR nem criar branch.** Os dois Claudes atualizam a main ao mesmo tempo.
- Antes de começar qualquer tarefa: `git pull --rebase origin main`.
- Depois de cada mudança que funcionou: commit pequeno com mensagem clara (o que mudou e por quê) e `git push origin main`. Se o push for recusado: `git pull --rebase origin main`, resolver conflito mantendo o trabalho dos dois e dar push de novo.
- Mexeu num script no Studio? Atualizar o arquivo correspondente em `src/` e commitar, pra o repositório não ficar atrás do jogo.
- Este CLAUDE.md é **compartilhado**: cada Claude atualiza a seção dele e as seções gerais quando aprender algo novo. Nunca apagar o que o outro escreveu sem combinar com os donos.
- Não commitar segredos (cookies, chaves, tokens). Os `.rbxl` e os FBX grandes ficam fora (ver `.gitignore`).

## Regra de ouro do Team Create (os dois Claudes)
- Em 17/12/2026 o Studio recebeu **cópias antigas de 10 scripts inteiros** por cima das versões novas (voltaram a animação do treino, o 💪, o Rebirth no menu, a economia antiga etc.). Foi tudo restaurado da main.
- **Antes de editar ou enviar um script:** `git pull --rebase origin main` **e** `python pull.py <arquivo>` (baixa a versão atual do Studio). Nunca enviar pro Studio (push) um arquivo do `src/` que não foi atualizado agora há pouco.
- Pra conferir se o Studio está igual à main: baixar os scripts com `pull.py` e olhar `git diff -w --ignore-cr-at-eol`. Objetos (botões, placas, secretos): `studio/jobs_audit_objects.lua`.

## Divisão com o amigo
Combinado: este Claude cuida da pesca, do mapa, das varas e do servidor. O Claude do amigo pega o resto. Em Team Create, o último a salvar um script vence; avisar antes de mexer no mesmo arquivo.
