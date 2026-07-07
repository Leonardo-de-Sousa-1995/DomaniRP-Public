# DomaniRP Core

Pacote **open-source** com os scripts proprios da Domani Roleplay para servidores **Qbox (QBX)**.

Sem roupas, mapas, carros addon, celular, MDT, painel policial ou anticheat — apenas o nucleo administrativo, UX e utilitarios que desenvolvemos.

## O que inclui

| Resource | Descricao |
|---|---|
| `domani_admin` | Staff, comandos, logs (Discord opcional), WL, streamer, ADV/ban, veiculos staff |
| `domani_staffpanel` | Painel F1 — chamados, inventario, carros, economia, spec |
| `domani_sidejobs` | NPC central de empregos civis (taxi, lixeiro, etc.) |
| `domani_loading` | Loadscreen PT-BR |
| `domani_pausemenu` | Pause menu custom (ESC/P) |
| `domani_resetcharacter` | Reset de personagem (staff) |
| `domani_setgender` | Troca de genero (staff) |
| `domani_domination` | Evento de dominacao (opcional) |

## O que NAO inclui

- `domani_roupas_pack`, fardas, tattoos, illenium-appearance
- Mapas, carros addon (`[assets]`)
- `qb-phone`, `ps-mdt`, Mengazo, SecureServe
- Webhooks reais — todos vazios; configure localmente

## Instalacao rapida

1. Clone este repositorio na pasta `resources` do seu FXServer.
2. Copie `config/server.cfg.example` → `config/server.cfg` e preencha license + MySQL.
3. Copie `config/permissions.cfg.example` → `config/permissions.cfg` e adicione seus CEOs.
4. No `domani_admin`, copie `config/webhooks.local.lua.example` → `config/webhooks.local.lua` (opcional).
5. Instale dependencias listadas em `docs/DEPENDENCIES.md`.
6. No seu `server.cfg` principal: `exec config/server.cfg` ou integre o `resources_domani_core.cfg`.

Estrutura esperada:

```
seu-servidor/
  server.cfg
  config/
    permissions.cfg
    resources_domani_core.cfg
  resources/
    [domani]/          ← conteudo deste repo
      domani_admin/
      domani_staffpanel/
      ...
    [qbx]/             ← voce instala separado
    [ox]/
```

## Logs Discord

`domani_admin` registra **todos os comandos staff** em webhook por categoria (`config/webhooks.lua`).

- Repositorio: URLs **vazios**
- Producao: preencha `config/webhooks.local.lua` (gitignored)

Sem webhook configurado, logs continuam no console e no historico interno do painel.

## Licenca

MIT — veja `LICENSE`.

## Documentacao

- **[Documentacao completa da base](docs/DOCUMENTACAO_BASE.md)** — cada script, como acessar, cargo por funcao
- `docs/INSTALL.md` — passo a passo
- `docs/DEPENDENCIES.md` — o que instalar alem deste pack
- `docs/COMANDOS_STAFF.md` — referencia de comandos
