# Instalacao — Domani Core

## 1. Banco de dados

Execute as migrations do `qbx_core` e do `domani_admin` (tabelas criadas automaticamente no primeiro start).

## 2. Copiar arquivos

```text
resources/[domani]/   ← clone este repositorio aqui
```

## 3. Configurar

```bash
cp config/server.cfg.example config/server.cfg
cp config/permissions.cfg.example config/permissions.cfg
cp resources/[domani]/domani_admin/config/webhooks.local.lua.example \
   resources/[domani]/domani_admin/config/webhooks.local.lua
```

Edite:

- `config/server.cfg` — `sv_licenseKey`, MySQL
- `config/permissions.cfg` — CEOs (`add_principal identifier...`)
- `webhooks.local.lua` — URLs Discord (opcional)

## 4. server.cfg principal

```cfg
exec config/permissions.cfg
ensure ox_lib
ensure oxmysql
ensure qbx_core
ensure ox_target
ensure ox_inventory
exec config/resources_domani_core.cfg
```

## 5. Primeiro boot

1. Suba o servidor
2. CEO entra e usa `/modostaff`
3. Teste `/dashboard` ou `F1` (painel staff)
4. Teste `/wl` se whitelist estiver ativa no qbx_core

## 6. Webhooks

Cada comando staff pode ter canal proprio em `config/webhooks.lua`.

Preencha apenas `webhooks.local.lua` no servidor de producao — **nunca** commite URLs reais.

Com webhooks vazios, acoes ainda aparecem no console (`[domani_admin]`).

## 7. GitHub publico

Este repositorio ja exclui:

- `webhooks.local.lua`
- `server.cfg` / `permissions.cfg` com secrets
- Identificadores pessoais de CEO

Antes do push, confira:

```bash
git grep -i "discord.com/api/webhooks"
git grep -i "cfxk_"
git grep -i "license2:"
```

Nao deve retornar segredos reais.
