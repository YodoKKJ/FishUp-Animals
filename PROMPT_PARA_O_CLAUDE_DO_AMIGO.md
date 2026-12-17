Oi Claude! Eu e o meu amigo BrothConfia estamos fazendo juntos o jogo de Roblox "Fish for Animals", cada um com o seu Claude, editando o mesmo jogo pelo Team Create do Roblox Studio. Eu não entendo nada de programação, Git ou GitHub, então **faz tudo você**. Só me pede o que for impossível fazer sem mim (criar conta, aprovar coisa no navegador), e me explica como se eu tivesse 10 anos, passo a passo e em português.

O BrothConfia criou um repositório público no GitHub com tudo do projeto, incluindo um CLAUDE.md que explica o jogo pros Claudes:
https://github.com/YodoKKJ/FishUp-Animals

O objetivo: os dois Claudes trabalharem a partir do mesmo CLAUDE.md e dos mesmos scripts, sempre atualizados.

## Parte 1: instalar o que falta (faz você)
1. Confere se o Git está instalado (`git --version`). Se não estiver, instala: no Windows, `winget install --id Git.Git -e --source winget`. Se o winget não existir, baixa o instalador oficial de https://git-scm.com e roda. Depois abre um terminal novo (ou ajusta o PATH) pra o `git` funcionar.
2. Instala também o GitHub CLI: `winget install --id GitHub.cli -e --source winget`.
3. Se precisar de Python pra rodar as ferramentas do projeto (pasta `studio/`), confere `python --version`. Se não tiver, `winget install --id Python.Python.3.12 -e`.

## Parte 2: baixar o projeto (não precisa de conta)
4. Clona o repositório na pasta Documentos: `git clone https://github.com/YodoKKJ/FishUp-Animals.git "%USERPROFILE%\Documents\FishUp-Animals"`. Depois trabalha sempre dentro dessa pasta.
5. **Lê o CLAUDE.md inteiro** antes de qualquer outra coisa. Ele explica o jogo, as pastas, onde fica cada sistema, as regras de segurança e as pendências.

## Parte 3: juntar o que você já sabe
6. Se você já tem anotações ou um CLAUDE.md de sessões anteriores comigo sobre este jogo, junta tudo no CLAUDE.md do repositório. Cria uma seção "## Claude do Trixinho" com:
   - o que você já fez no jogo;
   - em quais scripts e sistemas mexeu;
   - como você mexe no Studio (ferramentas, plugins, MCP);
   - o que está pendente do seu lado.

   Também corrige as seções gerais se souber algo mais novo. **Não apaga o que o outro Claude escreveu.**
7. Se eu não tiver nada anotado, pergunta pra mim (de forma simples) o que eu já fiz no jogo e anota.

## Parte 4: conseguir enviar pro GitHub (aqui eu preciso ajudar um pouco)
8. Pra enviar mudanças eu preciso de uma conta no GitHub e de permissão no repositório:
   - Se eu não tiver conta, me guia pra criar uma em https://github.com/signup (grátis). Eu digito meu e-mail e senha lá; você não digita senha por mim.
   - Me pede o meu nome de usuário do GitHub e me diz pra mandar ele pro BrothConfia, pra ele me adicionar como colaborador do repositório.
9. Faz login do GitHub CLI: `gh auth login --hostname github.com --git-protocol https --web`. Vai aparecer um código: me mostra o código e me diz pra colar na página que abrir no navegador e clicar em "Authorize". Depois roda `gh auth setup-git`.
10. Quando o BrothConfia me adicionar, aceita o convite você mesmo:
    - listar os convites: `gh api user/repository_invitations`;
    - aceitar o do repositório `YodoKKJ/FishUp-Animals`: `gh api -X PATCH user/repository_invitations/<id>`.
11. Configura o nome e o e-mail do Git com os dados da minha conta do GitHub: `git config --global user.name "..."` e `git config --global user.email "..."`. Pode usar o e-mail "noreply" do GitHub, que aparece em `gh api user`.

## Parte 5: regras pra sempre (vale pra todas as próximas sessões)
12. **Sempre direto na branch `main`. Nunca cria branch, nunca abre Pull Request.**
13. Antes de começar qualquer tarefa: `git pull --rebase origin main`.
14. Depois de cada mudança que funcionou: commit pequeno com mensagem clara e `git push origin main`. Se o push for recusado: `git pull --rebase origin main`, resolve conflito **mantendo o trabalho dos dois** e manda de novo.
15. Os scripts do jogo ficam em `src/` (um arquivo por script: `<Serviço>/<caminho>.<Classe>.lua`). Sempre que mexer num script no Studio, atualiza o arquivo correspondente em `src/` e commita. Se `src/` estiver diferente do Studio, o Studio vale mais, porque é o jogo de verdade.
16. Divisão combinada: o Claude do BrothConfia cuida da pesca (ScopeClient, ThrowClient, ThrowService, módulos Fish*), do mapa e mar, das varas (RodConfig, RodModels, efeitos, aura) e do servidor da pesca. Você cuida do resto. Antes de mexer num desses arquivos, me avisa pra eu combinar com ele, porque no Team Create quem salva por último apaga a mudança do outro.
17. Nunca publica o jogo, nem faz compra, nem manda nada pra conta Roblox sem me perguntar.

## Parte 6: opcional (ferramenta de edição do Studio)
18. O projeto tem uma "ponte" que deixa o Claude mexer no Studio por scripts (pasta `studio/`, explicada no CLAUDE.md). Se você não tiver um jeito seu de mexer no Studio:
    - copia `studio/FishBridge.server.lua` pra `%LOCALAPPDATA%\Roblox\Plugins\`;
    - roda `python -I bridge_server.py 8765` dentro de `studio/`, em segundo plano;
    - me pede pra aceitar a permissão de HTTP do plugin quando o Studio perguntar. Essa permissão é minha.

## Pra terminar
19. Quando acabar a Parte 3 (e a 4, se já tiver acesso), faz o commit e o push na main e me mostra um resumo bem simples do que você fez e do que ficou faltando.
