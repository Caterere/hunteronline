# Hunter Online — Visão Geral do Jogo

Documento para quem precisa entender o que o jogo é, o que já existe e como as regras funcionam — sem precisar abrir o código.

---

## 1. O que é

**Hunter Online** é um RPG de ação 2D (visão de cima), feito em Godot, inspirado no universo de *Hunter × Hunter*.

Você cria o **seu próprio Hunter** (não joga como Gon/Killua). A fantasia central é: *eu construí minha identidade de Nen, meu Hatsu, minha reputação e minha rota pelas sagas*.

| | |
|---|---|
| **Gênero** | RPG/ação top-down com profundidade de MMO (missões, progressão, economia, modos especiais) |
| **Tom** | Sandbox narrativo HxH adaptado — mundo vivo, mentores diretos, combate com leitura |
| **Foco de produto** | Solo primeiro; co-op LAN existe como base |
| **Engine** | Godot 4.6 |

Não é um “anime interativo” que só reconstitui episódios. O elenco canônico aparece como NPCs/mentores/rivais; o protagonista é o Hunter do jogador.

---

## 2. O que você faz (loop principal)

1. Começa (ou volta) no **Lobby / Hub** — praça central com NPCs, lojas e porta de história.
2. Fala com mentores e pega missões (história, paralelas, contratos).
3. Viaja pelos mapas conectados da saga atual.
4. Combate: ataque básico + técnicas de Nen + (depois) até 4 Hatsus.
5. Ganha **XP**, sobe de nível, gasta pontos na **árvore de Nen**.
6. Evolui Hatsu, equipamento, reputação e desbloqueia a próxima saga.
7. Volta ao Hub; o progresso fica salvo em checkpoint de história.

Em uma frase: **explorar → missão → combate → progredir Nen/Hatsu → novo conteúdo**.

---

## 3. Personagem e criação

- Até **3 slots** de save.
- Aparência modular (cabelo, olhos, roupa, cores) no estilo pixel do projeto.
- Não há classes fixas (guerreiro/mago). A identidade vem de:
  - atributos que sobem com o nível;
  - árvore de Nen;
  - Hatsu(s) que você cria;
  - reputação com facções.
- No começo há um quiz de personalidade que **semeia** a afinidade de Nen em segredo; a revelação canônica acontece depois (teste da água com Wing), não na tela de criação.

---

## 4. Combate — como funciona

Dois pilares:

### 4.1 Ataque básico (sempre disponível)
- Mouse esquerdo ou Espaço.
- **Não gasta aura** — dá para lutar mesmo sem Nen.
- Combo de 3 golpes (rápido → transição → finalizador mais forte).
- Cadência ligada ao atributo de Velocidade.
- Dash/esquiva para cancelar e reposicionar; acertos pesados têm feedback (hit-stop, shake).

### 4.2 Hatsu (skills ativas 1–4)
- Teclas `1` `2` `3` `4`.
- Gastam **aura**, têm cooldown e alcance.
- Começam **travados** (cadeia obrigatória, SSOT = `HatsuProgressionManager`):
  - **Slot 1 (Hatsu Inicial):** Arena Celestial / batismo de Nen com **Mestre Wing** (Saga 3).
  - **Slot 2 + votos avançados:** Slot 1 **e** Greed Island + **Biscuit** (Saga 5).
  - **Slot 3 / 4:** slot anterior **e** nível **800** / **1000**.
- Hatsu nasce fraco e fica forte com **maestria pelo uso real** em combate (não farmando inimigo muito abaixo do seu nível).
- Há um arquivo com vários Hatsus guardados; só 4 entram nos slots de combate.

**Filosofia de dificuldade:** ritmo deliberado, dificuldade média com espaço para skill — não rush infinito nem “apertar tudo”. Soft-caps de XP por faixa de saga evitam grind longe demais do conteúdo atual. Há presets de dificuldade (Fácil → Hunter Supremo) que escalam vida/dano/XP.

---

## 5. Nen — regras do sistema

O Nen no jogo tem **duas camadas**:

### Passivas (árvore de skills — sempre “ligadas” depois de compradas)
| Técnica | Ideia no jogo |
|---|---|
| **Ten** | Mitigação / firmeza |
| **Ren** | Mais dano básico e capacidade de aura |
| **Shu** | Nen na arma / perfuração |
| **Ko** | Burst no finalizador do combo |
| **Ryu** | Equilíbrio ataque ↔ defesa |

Cada level-up dá **1 ponto** para a árvore. Níveis vão de **1 a 1000**.

### Ativas (toggles — teclas próprias, **nunca** ocupam slot de Hatsu)
| Técnica | Tecla | Efeito |
|---|---|---|
| **Zetsu** | `Z` | Stealth: inimigos te detectam bem menos; quebra se você atacar ou tomar hit |
| **En** | `X` | Cúpula de percepção / pressão na área |
| **Gyo** | `G` | Visão focada para pistas, segredos e inspeção |

**Conflitos canônicos:**
- Zetsu **não** combina com En.
- Zetsu **não** combina com Gyo.
- En + Gyo **podem** ficar juntos.

Inimigos têm estágios de consciência (parado → suspeito → alerta → perseguição → ataque → busca). Zetsu e emissão de aura alteram quando eles te “sentem”.

---

## 6. Hatsu — criação e afinidades

Você **cria** a habilidade ativa (não só escolhe de uma lista fechada), dentro das 6 naturezas:

1. Intensificação  
2. Transformação  
3. Emissão  
4. Materialização (Conjuração)  
5. Manipulação  
6. Especialização  

**Juramentos e votos** (restrições que você aceita) aumentam muito o poder — trade-off clássico HxH.

Criar/forjar tem custo em Jenny e cooldown de criação, para evitar trocar de Hatsu o tempo todo sem apego.

---

## 7. História — as 9 sagas

A campanha é modular, em ordem inspirada nos arcos:

| # | Saga | Subtítulo |
|---|---|---|
| 1 | **287º Exame Hunter** | A Prova dos Prodígios |
| 2 | **Montanha Kukuroo** | O Domínio dos Zoldyck |
| 3 | **Arena Celestial** | O Batismo de Nen |
| 4 | **Yorknew City & Trupe Fantasma** | A Sinfonia das Sombras |
| 5 | **Greed Island** | O Jogo Forjado em Nen |
| 6 | **Formigas Chimera** | O Apocalipse da Seleção Natural |
| 7 | **Eleição Hunter & Alluka** | A Vontade do Presidente |
| 8 | **Continente Negro** | Além das Fronteiras Conhecidas |
| 9 | **Guerra de Sucessão Kakin** | O Navio Baleia Negra |

Há capítulos, portões de história, GPS/bússola de objetivo e mistura de:
- missões principais;
- paralelas / segredas;
- contratos rotativos da Associação.

Ritmo de design: **até a Arena**, mais compacto; **Yorknew em diante**, mais longo, denso e caminhável.

### Elenco (exemplos no mundo)
Wing, Biscuit, Netero, Gon, Killua, Kurapika, Leorio, Hisoka, Illumi, Chrollo, Satotz, Elena, Tonpa, Ging, Zushi, Hanzo, vendors, ferreiro, gourmet, etc. — como NPCs do mundo, não como avatar do jogador.

---

## 8. Mundo e mapas

- **Lobby** permanente: ponto de retorno de todo save.
- Mapas por saga (exame, estradas/vales, floresta, ruínas, Kukuroo, Arena, Yorknew, Greed Island, NGL, Associação, Continente Negro, Black Whale, casa do jogador…).
- Zonas de farm early com respawn e loot simples.
- Mundo “vivo”: NPCs andando, marcadores de quest, densidade de props e falas curtas/diretas.

---

## 9. Economia e inventário

- Moeda: **Jenny**.
- Lojas, baús, drops, recompensas de missão.
- Equipamento funciona mais como **catalisador de Nen** do que como “power creep de loot MMO”.
- Gastos típicos: consumíveis, gourmet, forja de Hatsu, taxas de arena/leilão.
- **Reputação** com facções pode mudar preços e acesso.

---

## 10. Modos e sistemas especiais (já modelados no projeto)

| Modo / sistema | Ideia |
|---|---|
| **Arena Celestial** | Torneio / ranked |
| **Leilão de Yorknew** | Economia social / máfia |
| **Raid Ruínas de Zaban** | Conteúdo de grupo (até 8) com polish também jogável solo |
| **Duelo de cartas (Greed Island)** | Mini-sistema de cartas |
| **Contratos / Star Hunter** | Missões da Associação |
| **Guildas + contratos Nen** | Camada social/meta |
| **Gourmet / ferreiro** | Craft e sinks de Jenny |

---

## 11. Multiplayer

- Produto pensado **solo-first**.
- Base de **co-op LAN** / servidor dedicado: party, revive, raid, duelos consensuais, loot instanciado.
- Matchmaking público / frota online completa = camada futura de ops, não o pilar atual de “o que o jogo é”.

---

## 12. Interface (o que o jogador vê)

- HUD de combate: vida, aura, toggles de Nen, slots de Hatsu, GPS de missão.
- Menu do Hunter (abas): inventário, árvore de Nen, Hatsu, aparência, etc.
- UIs de loja, arena, leilão, guilda, contratos, criador de Hatsu.
- Tutoriais/mentores (Wing, Biscuit) explicam o próximo passo em linguagem direta.

---

## 13. Controles essenciais (referência)

| Ação | Input típico |
|---|---|
| Mover | WASD / setas |
| Ataque básico | Clique esquerdo / Espaço |
| Dash | (ação de esquiva mapeada) |
| Hatsu 1–4 | `1` `2` `3` `4` |
| Zetsu / En / Gyo | `Z` / `X` / `G` |
| Interagir / menu | conforme UI (falar com NPC, abrir Hunter Menu) |

*(Bindings podem ser conferidos in-game; a regra de design acima é o que importa.)*

---

## 14. O que o jogo **não** é

- Não é um beat’em up só de spam de skill.
- Não é um MMO live obrigatório para “valer a pena”.
- Não trava o jogador em classe pré-pronta.
- Não substitui o anime: é um playground HxH onde **sua build** é a história.

---

## 15. Estado do projeto (honestidade para quem recebe o doc)

- Há **muito conteúdo de sistemas e sagas** já implementado (combate, Nen, Hatsu, hub, mapas, missões, modos especiais, base LAN).
- O foco recente de produto tem sido **mecânicas, balanceamento, menus e feel** — não polish infinito de arte.
- Densidade e “acabamento Steam” variam por arco: early mais compacto; mid/late mais ambicioso e ainda sujeito a polish humano.
- Este resumo descreve a **visão e as regras canônicas do design**; números finos (dano, XP, preços) podem mudar com balanceamento.

---

## 16. Uma frase para enviar junto

> *Hunter Online é um RPG 2D top-down inspirado em Hunter × Hunter em que você cria seu próprio Hunter, progride numa árvore de Nen, forja Hatsus com votos, atravessa 9 sagas num hub vivo, e combate em tempo real com ataque básico confiável + skills de aura — solo primeiro, com co-op LAN como base.*

---

*Gerado a partir das bibles e catálogos do projeto (`docs/bibles/`, `SagaModuleCatalog`). Em conflito design × código, o código manda.*
