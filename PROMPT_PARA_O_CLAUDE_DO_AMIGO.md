Oi Claude! A gente tá fazendo o jogo de Roblox "Fish for Animals" em dupla (eu e o BrothConfia, cada um com o seu Claude), editando o mesmo jogo pelo Team Create do Roblox Studio. Agora temos um repositório no GitHub pra os dois Claudes compartilharem o mesmo CLAUDE.md e os scripts:

REPO: <cole aqui o link do repositório>

Faz assim:
1. Clona o repositório numa pasta minha (ex.: Documentos\FishForAnimals) e lê o CLAUDE.md inteiro antes de qualquer coisa. Ele explica o jogo, as pastas, onde fica cada sistema, as regras e as pendências.
2. Regras de Git (importante): sempre trabalha direto na branch main. Nunca abre PR nem cria branch. Antes de começar qualquer tarefa roda `git pull --rebase origin main`. Depois de cada mudança que funcionou faz um commit pequeno com mensagem clara e `git push origin main`. Se o push for recusado, `git pull --rebase origin main`, resolve conflitos mantendo o trabalho dos dois e dá push de novo.
3. Se você já tem um CLAUDE.md seu (de sessões anteriores comigo), junta o que você sabe no CLAUDE.md do repositório. Adiciona uma seção "Claude do Trixinho" com o que você já fez no jogo, em quais scripts e sistemas mexeu, como você trabalha (ferramentas e plugins que usa pra mexer no Studio) e o que está pendente do seu lado. Também corrige as seções gerais se souber algo mais atualizado. Não apaga o que o outro Claude escreveu.
4. Os scripts ficam em `src/` (um arquivo por script, `<Serviço>/<caminho>.<Classe>.lua`). Sempre que você mexer num script no Studio, atualiza o arquivo correspondente em `src/` e commita, pra o repositório acompanhar o jogo. Se o arquivo em `src/` estiver diferente do Studio, o Studio é a fonte da verdade.
5. Divisão combinada: o Claude do BrothConfia cuida da pesca (ScopeClient, ThrowClient, ThrowService, módulos Fish*), do mapa e mar, das varas (RodConfig, RodModels, efeitos, aura) e do servidor da pesca. Você pega o resto. Antes de mexer num desses arquivos, avisa e combina, porque no Team Create quem salva por último sobrescreve.
6. Quando terminar a junção, faz o commit e o push na main e me mostra um resumo do que você adicionou ao CLAUDE.md.
