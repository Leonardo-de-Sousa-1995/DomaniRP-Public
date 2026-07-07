# Comandos Staff — Domani Roleplay (Referência)

> **Status:** rascunho de referência interna  
> **Gerado em:** 2025-06-20  
> **Uso futuro:** base para documento resumido (Discord/staff) e documento completo (Notion)

---

## Regras gerais

- **Hierarquia:** CEO > COO > MASTER > SENIOR > PLENO > JUNIOR
- Cargo superior **herda** permissões dos inferiores
- Quase tudo exige **`/modostaff` ativo** antes de usar (Junior+)
- Não é possível agir em staff de cargo **igual ou superior**
- Dois sistemas de permissão:
  - **Domani** (`junior`…`ceo`) — `domani_admin` + `domani_staffpanel`
  - **`group.ceo`** (ACE FiveM) — recursos Qbox/ox legados; na prática **só CEO**

**Fontes no código:**
- `resources/[qbx]/domani_admin/config/permissions.lua`
- `resources/[qbx]/domani_admin/server/commands.lua`
- `resources/[qbx]/domani_staffpanel/config.lua`
- `permissions.cfg`

---

## domani_admin (comandos principais)

Requer **`/modostaff`**, exceto `/id`.

### Junior+

| Comando | Função |
|---------|--------|
| `/modostaff` | Liga/desliga modo staff |
| `/ugroups [id ou citizenid]` | Cargos staff, empregos, gangues e VIP |
| `/listalogin [id ou citizenid]` | Últimos logins do personagem |

### Pleno+

| Comando | Função |
|---------|--------|
| `/tpto [id]` | Teleporta até jogador |
| `/tpway` | Teleporta no waypoint |
| `/tp [id]` ou `/tp [x] [y] [z]` | TP até jogador ou coordenadas |
| `/nc` / `/noclip` | Noclip |
| `/wall` | Wall / info dos jogadores |
| `/names` | Nomes acima dos players |
| `/uncuff [id?]` | Remove algemas |
| `/fix` | Repara veículo atual |
| `/adv` / `/warn` | Painel de advertência (ADV) |
| `/advs [id]` | Lista últimas ADVs (jogador online) |
| `/ban` | Painel de banimento |
| `/dv` | Deleta 1 veículo (atual ou mais próximo em 10 m) |

### Senior+

| Comando | Função |
|---------|--------|
| `/tptome [id]` | Traz jogador até você |
| `/blips` | Blips dos jogadores no mapa |
| `/revive [id?]` | Revive |
| `/god [id?]` | Vida e colete cheios |
| `/freeze [id]` | Congela/descongela |
| `/dvarea [raio]` | Deleta todos os veículos no raio (máx. 100 m) |
| `/car [modelo]` | Spawna veículo temporário |
| `/unadv` | Remove ADV/pena |
| `/unban` | Desbanimento |
| `/kick [id] [motivo]` | Expulsa jogador |
| `/setstaff` | Atribuir cargo staff |
| `/remstaff` | Remover cargo staff |

### Master+

| Comando | Função |
|---------|--------|
| `/kill [id]` | Mata jogador |
| `/setjob [id] [job] [grade]` | Define emprego |
| `/setgang [id] [gang] [grade]` | Define gangue |
| `/viewinv [id]` | Inspeciona inventário |

### COO+

| Comando | Função |
|---------|--------|
| `/giveitem [id] [item] [qtd]` | Dá item (máx. 500) |
| `/givemoney [id] [cash/bank] [valor]` | Adiciona dinheiro |
| `/clearinv [id]` | Limpa inventário |
| `/trocarid` | Troca CitizenID |

### CEO

| Comando | Função |
|---------|--------|
| `/setmoney [id] [cash/bank] [valor]` | Define valor exato |
| `/godarea [raio?]` | God em área (máx. 50 m) |

### Sem restrição staff

| Comando | Função |
|---------|--------|
| `/id` | ID no servidor + CitizenID (qualquer jogador) |

### Extra (cliente)

| Comando | Função |
|---------|--------|
| `/domani_adv_menu` | Abre ADV direto (preferir `/adv`) |

---

## domani_staffpanel

| Comando / tecla | Quem | Função |
|-----------------|------|--------|
| `/dashboard`, `/painelstaff`, **F1** | Junior+ + `/modostaff` | Painel staff |
| `/chamado`, `/staff` | Qualquer jogador | Abrir chamado |
| `/stopspec`, `/domani_stopspec` | Staff em spectate | Parar spectate |

### Funções no painel (cargo mínimo)

| Função | Cargo |
|--------|-------|
| Painel, chamados, grupos, aceitar chamado, TP até player | Junior |
| Retenção de players | Pleno |
| Spawn de itens (aba Items) | COO |
| Gestão staff, spectate, radar econômico | Senior |
| Finalizar qualquer chamado | Master |

---

## qbx_core (ativos — duplicatas legadas desativadas)

`useDomaniAdminCommands = true` → `/tp`, `/car`, `/dv`, `/givemoney`, `/setmoney`, `/setjob`, `/setgang` legados **desativados**.

Todos abaixo: **`group.ceo`** + na maioria **`/modostaff`**.

| Comando | Função |
|---------|--------|
| `/togglepvp` | PVP global |
| `/addpermission` / `/removepermission` | Permissões Qbox (legado) |
| `/openserver` / `/closeserver` | Abrir/fechar servidor |
| `/changejob` / `/addjob` / `/removejob` | Gestão de jobs |
| `/logout` | Desloga personagem |
| `/deletechar` | Deleta personagem |

Console: `/convertjobs`, `/cleanplayergroups`

---

## qbx_adminmenu

Duplicatas desativadas: `/noclip`, `/names`, `/blips` → usar `domani_admin`.

| Comando | Cargo | Função |
|---------|-------|--------|
| `/admin` | CEO | Menu admin Qbox |
| `/admincar` | CEO | Salva veículo na garagem |
| `/setmodel` | Master | Muda ped/modelo |
| `/vec2`, `/vec3`, `/vec4`, `/heading` | CEO | Copia coords |
| `/report` | Jogadores | Envia report |

---

## ox_inventory

Com `domani:staffCommands = 1`, use `domani_admin` para: `/giveitem`, `/clearinv`, `/viewinv`.

Ativos (**`group.ceo`**):

| Comando | Função |
|---------|--------|
| `/removeitem` | Remove item |
| `/setitem` | Define quantidade |
| `/takeinv` | Confisca inventário |
| `/restoreinv` / `/returninv` | Restaura inventário |
| `/saveinv` | Salva no banco |
| `/clearevidence` | Limpa locker (chefe polícia, não staff) |

---

## Outros (group.ceo)

| Resource | Comandos | Função |
|----------|----------|--------|
| Renewed-Weathersync | `/weather`, `/blackout`, `/time`, `/noon`, `/morning`, `/evening`, `/night`, `/timescale`, `/freezetime` | Clima e horário |
| vehiclehandler | `/fix`, `/wash`, `/setfuel` | Veículo (duplica `/fix`) |
| qbx_medical | `/revive`, `/kill`, `/aheal` | Médico (duplica domani_admin) |
| qbx_hud | `/dev` | Modo dev |
| qbx_vehiclekeys | `/addkeys` | Chaves |
| ox_doorlock | `/doorlock` | Portas |
| qbx_drugs | `/newdealer`, `/deletedealer`, `/dealers`, `/dealergoto` | Dealers |
| qbx_fireworks | `/startshow` | Fogos |
| qbx_garbagejob | `/cleargarbroutes` | Rotas lixeiro |
| npwd_qbx_mail | `/testemail` | E-mail teste |

---

## Configurados mas sem comando ativo

- `/addcar`, `/remcar`, `/rename`, `/aspetto`, `/restartserver`
- `/spec` — spectate só pelo painel (Senior+)

---

## Resumo por cargo

| Cargo | Acesso principal |
|-------|------------------|
| **Junior** | `/modostaff`, painel F1, chamados, `/ugroups`, `/listalogin` |
| **Pleno** | + TP, noclip, wall, fix, ADV, ban, uncuff, **/dv** |
| **Senior** | + revive, god, freeze, kick, **/dvarea**, car, gestão staff, spectate |
| **Master** | + kill, setjob/setgang, viewinv, finalizar qualquer chamado |
| **COO** | + giveitem, givemoney, clearinv, trocarid, itens no painel |
| **CEO** | + setmoney, godarea, comandos group.ceo |

---

## TODO (documentação futura)

- [ ] **Documento resumido** — Discord / onboarding staff (só comandos do dia a dia, sem duplicatas)
- [ ] **Documento completo** — Notion (com exemplos, fluxos ADV/ban, prints do painel, políticas internas)
