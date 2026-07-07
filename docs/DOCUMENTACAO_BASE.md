# Documentação da Base — Domani Core

Referência completa dos scripts próprios: o que cada resource faz, como acessar e qual cargo pode usar cada função.

**Hierarquia staff:** `CEO` > `COO` > `MASTER` > `SENIOR` > `PLENO` > `JUNIOR`  
Cargo superior **herda** todas as permissões dos inferiores.

**Regra geral:** quase todo comando staff exige **`/modostaff` ativo** antes de usar.  
**Proteção:** não é possível agir em staff de cargo **igual ou superior**.

**Fontes no código:**
- `domani_admin/config/permissions.lua` — comandos
- `domani_staffpanel/config.lua` — painel F1
- `permissions.cfg` — ACE FiveM (CEOs, streamer, whitelist)

---

## Índice

1. [Visão geral dos resources](#1-visão-geral-dos-resources)
2. [domani_admin](#2-domani_admin)
3. [domani_staffpanel](#3-domani_staffpanel)
4. [domani_sidejobs](#4-domani_sidejobs)
5. [domani_loading](#5-domani_loading)
6. [domani_pausemenu](#6-domani_pausemenu)
7. [domani_resetcharacter](#7-domani_resetcharacter)
8. [domani_setgender](#8-domani_setgender)
9. [domani_domination](#9-domani_domination-opcional)
10. [Cargo Streamer](#10-cargo-streamer-extra)
11. [Whitelist](#11-whitelist)
12. [Sistema de logs](#12-sistema-de-logs)
13. [Matriz rápida por cargo](#13-matriz-rápida-por-cargo)
14. [Jogador comum — o que pode usar](#14-jogador-comum--o-que-pode-usar)

---

## 1. Visão geral dos resources

| Resource | Função | Quem acessa |
|---|---|---|
| **domani_admin** | Comandos staff, ADV/ban, WL, streamer, logs Discord, wall, TP, veículos | Staff (Junior+) |
| **domani_staffpanel** | Painel F1 — chamados, grupos, itens, carros, economia, spec | Staff (Junior+) |
| **domani_sidejobs** | NPCs de bicos (taxi, caminhoneiro, guincho, lixeiro, ônibus) | Qualquer jogador |
| **domani_loading** | Tela de carregamento PT-BR | Automático ao entrar |
| **domani_pausemenu** | Menu pause custom (ESC / P) | Qualquer jogador |
| **domani_resetcharacter** | Liberar creator/appearance para jogador | Master+ |
| **domani_setgender** | Trocar sexo do personagem | Master+ |
| **domani_domination** | Dominação de território por gangues | Gangues + admin (`domadmin`) |

**Dependências obrigatórias:** `qbx_core`, `ox_lib`, `oxmysql`, `ox_inventory`, `ox_target`

---

## 2. domani_admin

Sistema administrativo central. Substitui `qbx_adminmenu` no servidor Domani.

### Como acessar

1. Ter cargo staff configurado em `permissions.cfg` (`group.junior` … `group.ceo`)
2. Entrar no servidor e usar **`/modostaff`** (liga/desliga modo staff)
3. Usar comandos abaixo ou o painel **`/dashboard`** / **F1**

### Comandos por cargo

#### Junior+

| Comando | O que faz |
|---|---|
| `/modostaff` | Liga/desliga modo staff (obrigatório antes dos outros) |
| `/ugroups [id ou citizenid]` | Lista cargos staff, jobs, gangs e VIP do jogador |
| `/listalogin [id ou citizenid]` | Histórico de logins do personagem |
| `/wllista` | Lista jogadores na whitelist |
| `/id` | Mostra ID no servidor + CitizenID (**qualquer jogador**, sem modostaff) |

#### Pleno+

| Comando | O que faz |
|---|---|
| `/tpto [id]` | Teleporta até o jogador |
| `/tptome [id]` | — *(Senior+; ver abaixo)* |
| `/tpway` | Teleporta no waypoint do mapa |
| `/tp [id]` ou `/tp [x] [y] [z]` | TP até jogador ou coordenadas |
| `/nc` / `/noclip` | Modo noclip |
| `/wall` | Wall — informações dos jogadores próximos |
| `/names` | Nomes acima dos players |
| `/uncuff [id?]` | Remove algemas |
| `/fix` | Repara veículo atual |
| `/adv` / `/warn` | Abre painel de advertência (ADV) |
| `/ban` | Abre painel de banimento |
| `/dv` | Deleta 1 veículo (dentro ou o mais próximo em ~10 m) |
| `/wl [id ou identificador]` | Adiciona jogador à whitelist |
| `/unwl [id ou identificador]` | Remove da whitelist |
| `/vec2` `/vec3` `/vec4` `/heading` | Copia coordenadas no F8 |

#### Senior+

| Comando | O que faz |
|---|---|
| `/tptome [id]` | Traz jogador até você |
| `/blips` | Blips dos jogadores no mapa |
| `/revive [id?]` | Revive jogador |
| `/god [id?]` | Vida e colete cheios |
| `/freeze [id]` | Congela/descongela jogador |
| `/kill [id]` | — *(Master+)* |
| `/spec` | Spectate — **preferir painel F1** |
| `/dvarea [raio]` | Deleta veículos no raio (máx. 100 m) |
| `/car [modelo]` | Spawna veículo temporário (staff entra dentro) |
| `/tuning` | Menu de tuning no veículo |
| `/kick [id] [motivo]` | Expulsa jogador |
| `/unadv` | Remove ADV/pena ativa |
| `/unban` | Remove banimento |
| `/addjob [id] [job] [grade]` | Adiciona job secundário |
| `/setstaff` | Atribui cargo staff a jogador |
| `/remstaff` | Remove cargo staff |
| `/setstreamer` | Atribui cargo Streamer extra |
| `/remstreamer` | Remove cargo Streamer |

#### Master+

| Comando | O que faz |
|---|---|
| `/kill [id]` | Mata jogador |
| `/viewinv [id]` | Abre inventário do jogador para inspeção |
| `/setjob [id] [job] [grade]` | Define emprego principal |
| `/setgang [id] [gang] [grade]` | Define gangue |
| `/rename` | Renomeia personagem |
| `/aspetto` | Abre menu de aparência no alvo |
| `/setsexo` / `/setfeminino` / `/setmasculino` | Troca sexo (também via `domani_setgender`) |
| `/resetchar` / `/resetaparencia` / `/liberarcreator` | Libera creator completo (via `domani_resetcharacter`) |

#### COO+

| Comando | O que faz |
|---|---|
| `/giveitem [id] [item] [qtd]` | Dá item (máx. **500** por spawn) |
| `/clearinv [id]` | Limpa inventário |
| `/givemoney [id] [cash/bank] [valor]` | Adiciona dinheiro |
| `/addcar` / `/remcar` / `/admincar` | Gestão de veículos na garagem *(configurados; verificar ativo)* |
| `/trocarid` | Troca CitizenID entre personagens |
| `/restartserver` | Reinicia servidor *(configurado)* |

#### CEO

| Comando | O que faz |
|---|---|
| `/setmoney [id] [cash/bank] [valor]` | Define valor **exato** de dinheiro |
| ACE `group.ceo` | Acesso total + compatibilidade Qbox legado |

### Extras do domani_admin

| Módulo | Descrição |
|---|---|
| **Wall** | Nome, ID, vida, arma, job, gang, distância; streamer em live aparece em **roxo** |
| **ADV / Ban** | Painéis NUI com motivo, tempo, log automático |
| **Mochila staff** | CEO/COO/Master — peso ampliado (`mochilastaff` ACE) |
| **Segurança** | Rate limit, anti-exploit em eventos, suspeitos automáticos |
| **CitizenID** | Alocação customizada via `domani_admin:AllocateCitizenId` |

### Arquivos de config

| Arquivo | Conteúdo |
|---|---|
| `config/permissions.lua` | Cargo mínimo por comando |
| `config/webhooks.lua` | Categorias de log (URLs vazios no repo) |
| `config/webhooks.local.lua` | URLs reais — **gitignored**, só produção |
| `config/streamer.lua` | Label e cor do wall para live |
| `config/whitelist.lua` | Mensagens de WL |
| `config/adv.lua` / `ban.lua` | Tipos de punição |

---

## 3. domani_staffpanel

Painel web integrado ao staff. Substitui fluxos manuais para chamados, economia e spawn.

### Como acessar

| Ação | Requisito |
|---|---|
| **`/dashboard`** ou **`/painelstaff`** ou tecla **`F1`** | Junior+ com `/modostaff` ativo |
| **`/chamado`** ou **`/staff`** | **Qualquer jogador** — abre chamado para staff |

### Abas e permissões

| Aba / função | Cargo mínimo | O que faz |
|---|---|---|
| **Dashboard** | Junior | Resumo: online, chamados, snapshot econômico |
| **Chamados** | Junior | Ver, aceitar e responder chamados de jogadores |
| **Aceitar chamado** | Junior | Assume um chamado |
| **TP até jogador** (no chamado) | Junior | Teleporta até quem abriu chamado |
| **Grupos** | Junior | Lista jobs/gangs online por categoria |
| **Retenção** | Pleno | Jogadores com +X horas na cidade (retenção) |
| **Itens** | COO | Spawn de itens do `ox_inventory` (máx. 500; CEO ilimitado) |
| **Carros** | Senior | Catálogo por categoria — clique para spawnar (usa `/car` internamente) |
| **Radar econômico** | Senior | Top jogadores/orgs por dinheiro (limite 100) |
| **Gestão staff** | Senior | Ver/editar cargos staff online |
| **Spectate** | Senior | Câmera 3ª pessoa no alvo; cancelar com **F6** ou `/stopspec` |
| **Finalizar qualquer chamado** | Master | Encerra chamado mesmo sem ser o responsável |

### Categoria Blindados VIP (painel Carros)

Veículos da categoria `blindados` no `qbx_core/shared/vehicles.lua` aparecem **apenas no painel staff** (Senior+), não na concessionária PDM.

Requer `uz_AutoShot` opcional para fotos no catálogo.

### Arquivos de config

| Arquivo | Conteúdo |
|---|---|
| `config.lua` | Permissões, ranks, grupos, limites de itens/economia |
| `Permissions.openDashboard` … | Mapa cargo → função |

---

## 4. domani_sidejobs

Centraliza **bicos** (empregos civis rápidos) em NPCs no mapa.

### Como acessar

Qualquer jogador — vá até o **blip no mapa** ou coordenada do NPC e interaja (`ox_target`).

| Bico | Local (aprox.) | Resource de rota |
|---|---|---|
| **Taxista** | 909, -177, 74 | `qbx_taxijob` |
| **Caminhoneiro** | 153, -3211, 5 | `qbx_truckerjob` |
| **Guincho** | 471, -1311, 29 | `qbx_towjob` |
| **Lixeiro** | -313, -1522, 27 | `qbx_garbagejob` |
| **Ônibus** | 462, -641, 28 | `qbx_busjob` |

### O que faz

- NPC com clipboard — menu para **iniciar** ou **encerrar** bico
- Ao iniciar, define o job no Qbox e orienta o jogador (ex.: caminhoneiro → estacionamento do Pounder)
- Blips amarelos/verdes no mapa por bico

### Config

`config.lua` → `DomaniSideJobs.Jobs` — coords, modelo NPC, blip

---

## 5. domani_loading

Tela de carregamento ao conectar.

### Como acessar

Automático — exibida enquanto o cliente carrega assets.

### O que faz

- Nome do servidor, tagline, capítulos narrativos
- Links sociais (Discord, Instagram, TikTok)
- Música de fundo opcional (`music.mp3`)
- Vídeo de fundo opcional (`assets/background.mp4`)

### Config

`config.js` → `window.DomaniLoadscreenConfig`

---

## 6. domani_pausemenu

Substitui o menu ESC nativo do GTA.

### Como acessar

| Tecla | Ação |
|---|---|
| **ESC** ou **P** | Abre/fecha menu pause Domani |

### O que faz

- Perfil do personagem (nome, job, dinheiro, dinheiro sujo)
- Links: Discord, regras, loja
- Carrossel de notícias/eventos do servidor
- Redes sociais no rodapé
- Blur de tela ao abrir

### Config

`config.lua` → `Config.Links`, `Config.News`, `Config.Social`, `Config.Theme`

---

## 7. domani_resetcharacter

Libera **refação completa** do personagem (creator / illenium-appearance).

### Como acessar

| Comando | Cargo | Requisito |
|---|---|---|
| `/resetchar [id]` | Master+ | `/modostaff` ativo |
| `/resetaparencia [id]` | Master+ | idem |
| `/liberarcreator [id]` | Master+ | idem |

### O que faz

1. Marca jogador como autorizado a abrir creator (10 min por padrão)
2. Abre `illenium-appearance` (creator completo: rosto, roupas, tatuagens)
3. Ao salvar, persiste aparência no banco
4. **Não** reseta job, gang, dinheiro ou inventário

### Config

`config.lua` → `MinStaffRank = 'master'`, `CreatorFlagDuration`, seções do creator

---

## 8. domani_setgender

Troca o **sexo** do modelo do personagem (M/F).

### Como acessar

Via `domani_admin` (Master+):

| Comando | Efeito |
|---|---|
| `/setsexo [id] [m/f]` | Define sexo |
| `/setfeminino [id]` | Feminino |
| `/setmasculino [id]` | Masculino |

Requer **`/modostaff`** ativo.

### O que faz

- Troca modelo para `mp_m_freemode_01` ou `mp_f_freemode_01`
- Aplica roupa base padrão (evita ped invisível)
- Log opcional via webhook (vazio no repo)

### Config

`config.lua` → `MinStaffRank = 'master'`, `DefaultClothes`

---

## 9. domani_domination (opcional)

Sistema de **dominação de território** por gangues. Desligado por padrão no `resources_domani_core.cfg`.

### Como acessar

| Quem | Como |
|---|---|
| **Gangues** | Entrar na zona configurada com membros vivos (automático) |
| **Admin** | `/domstatus`, `/domreset [zona]`, `/dombonus [gang]` — ACE `command.domadmin` |

### O que faz

- Conta jogadores vivos por gangue dentro do raio
- Gangue com maioria domina; timer de vitória configurável
- Recompensa: dinheiro sujo + bônus de farm temporário
- Export: `exports['domani_domination']:GetFarmBonus(gang)`

### Config

`config.lua` → zonas (`id`, `coords`, `radius`, `dominationTime`, recompensas)

---

## 10. Cargo Streamer (extra)

Cargo **paralelo** ao staff — pode coexistir com qualquer rank staff.

### Como obter o cargo

Senior+ usa `/setstreamer [id]` — concede ACE `group.streamer`.

### Como usar (jogador streamer)

| Comando | O que faz |
|---|---|
| `/streamer` | Liga/desliga modo **"Streamer em Live"** |

### Efeitos quando live está ativo

- Texto **roxo** no wall: `Streamer em Live`
- **Imune** a: `/tptome`, `/tpto`, spec, ADV, kick, kill
- **Ban ainda permitido**
- Desliga automaticamente ao deslogar
- Gera log + notificação ao ativar/desativar

### Config

`domani_admin/config/streamer.lua`

---

## 11. Whitelist

Sistema integrado ao `domani_admin` + `qbx_core`.

### Comandos

| Comando | Cargo | Função |
|---|---|---|
| `/wl [identificador]` | Pleno+ | Libera jogador |
| `/unwl [identificador]` | Pleno+ | Remove liberação |
| `/wllista` | Junior+ | Lista liberados |

### Config no qbx_core

`whitelist = true/false` em `qbx_core/config/server.lua`  
Permissão ACE: `group.whitelisted` → `domani.wl`

---

## 12. Sistema de logs

### Discord (opcional)

Cada ação staff pode ir para um canal próprio.

1. Categorias definidas em `domani_admin/config/webhooks.lua` (vazio no GitHub)
2. URLs reais em `webhooks.local.lua` (**nunca commitar**)
3. Sem webhook → log no **console** + histórico interno do painel

### Categorias de log (exemplos)

| Categoria | Ações |
|---|---|
| `modostaff` | Liga/desliga modo staff |
| `tpto`, `tptome`, `tpway` | Teleportes |
| `wall`, `nc`, `spec` | Wall, noclip, spectate |
| `adv`, `ban`, `kick` | Punições |
| `giveitem`, `givemoney`, `setmoney` | Economia |
| `car`, `dv`, `fix` | Veículos |
| `wl`, `whitelist` | Whitelist |
| `streamer` | Live on/off |
| `exploit`, `suspeito` | Anti-abuso |

### Banco de dados

`domani_admin` mantém tabelas de auditoria (ADV, bans, suspeitos) — migrations no primeiro start.

---

## 13. Matriz rápida por cargo

| Cargo | Resumo do acesso |
|---|---|
| **Junior** | `/modostaff`, painel F1, chamados, grupos, `/ugroups`, `/wllista`, `/listalogin` |
| **Pleno** | + TP, noclip, wall, fix, ADV, ban, `/dv`, `/wl`, coords |
| **Senior** | + revive, god, freeze, kick, `/dvarea`, `/car`, gestão staff, spec, economia, blindados no painel |
| **Master** | + kill, setjob/setgang, viewinv, reset char, setsexo, finalizar qualquer chamado |
| **COO** | + giveitem (500), givemoney, clearinv, aba Itens no painel |
| **CEO** | + setmoney, ACE total, sem limite de itens no painel |
| **Streamer** | `/streamer` — proteção em live (extra, não é staff) |

---

## 14. Jogador comum — o que pode usar

| Recurso | Acesso |
|---|---|
| `domani_loading` | Automático ao entrar |
| `domani_pausemenu` | ESC / P |
| `domani_sidejobs` | NPCs de bico no mapa |
| `/chamado` / `/staff` | Abrir chamado para staff |
| `/id` | Ver próprio ID e CitizenID |
| `/streamer` | Só se tiver cargo Streamer |

---

## Ordem de start recomendada

```cfg
ensure ox_lib
ensure oxmysql
ensure qbx_core
ensure ox_target
ensure ox_inventory
ensure domani_loading
ensure domani_admin
ensure domani_staffpanel
ensure domani_sidejobs
ensure domani_pausemenu
ensure domani_resetcharacter
ensure domani_setgender
```

---

## Atualizar esta documentação

Ao adicionar comando ou aba no painel:

1. `domani_admin/config/permissions.lua` — cargo do comando
2. `domani_staffpanel/config.lua` — cargo da aba
3. Este arquivo + `docs/COMANDOS_STAFF.md`

*Última revisão: documentação Domani Core — scripts em `resources/[domani]/`*
