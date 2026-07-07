# domani_domination

Sistema de **dominação de território** para FiveM (Domani Roleplay). Gangues disputam áreas por **maioria numérica** de membros vivos dentro de um raio. Toda a lógica sensível roda no **servidor**.

## Instalação

1. Coloque a pasta `domani_domination` em `resources/[standalone]/` (ou outro bucket).
2. Adicione ao `server.cfg`:

```cfg
ensure ox_lib
ensure qbx_core   # ou seu framework
ensure ox_inventory
ensure domani_domination
```

3. Conceda ACE aos admins (opcional):

```cfg
add_ace group.admin command.domadmin allow
```

4. Ajuste `config.lua` — coordenadas, raios, recompensas e zonas.

## Configuração (`config.lua`)

Cada zona suporta:

| Campo | Descrição |
|--------|-----------|
| `id` | Identificador único (`favela_norte`) |
| `name` | Nome exibido nas notificações |
| `coords` | Centro `vector3` |
| `radius` | Raio em metros |
| `dominationTime` | Segundos de controle para vencer (600 = 10 min) |
| `cooldown` | Segundos de cooldown após vitória |
| `rewardDirtyMoney` | Dinheiro sujo por membro vivo na área ao vencer |
| `farmBonusPercent` | Bônus % na coleta de farm |
| `farmBonusDuration` | Duração do bônus em segundos |
| `minMembersToStart` | Mínimo de membros vivos da mesma gangue na zona |
| `blip` / `marker` | Visual no mapa (opcional) |

## Comportamento

- O servidor verifica a cada `Config.TickInterval` ms quem está na zona.
- Contam apenas jogadores **online**, **vivos**, **com gangue** e **dentro do raio**.
- A gangue com **maior número** domina; **empate** pausa o timer.
- Abaixo do mínimo de membros: pausa ou reset (configurável).
- Ao trocar de gangue dominante: progresso **reseta** por padrão.
- Vitória: paga dinheiro sujo + bônus de farm para a facção.

## Export — bônus de farm

Use em scripts de farm/coleta:

```lua
local bonus = exports['domani_domination']:GetFarmBonus('ballas')

if bonus.active then
    local extra = baseAmount * (bonus.percent / 100)
    -- aplicar bônus...
end

-- bonus = { active = true/false, percent = 30, expiresAt = unix_timestamp }
```

## Comandos admin

| Comando | Descrição |
|---------|-----------|
| `/domstatus` | Status de todas as zonas |
| `/domreset [zona]` | Reseta uma dominação (ex: `favela_norte`) |
| `/dombonus [gangue]` | Consulta bônus de farm ativo |

Requer permissão ACE `command.domadmin` (ou `command` / admin Qbox).

## Bridge (`server/bridge.lua`)

Funções adaptáveis ao framework:

- `Bridge.getPlayerGang(source)` → `gangName, gangLabel`
- `Bridge.isPlayerDead(source)`
- `Bridge.giveDirtyMoney(source, amount)`
- `Bridge.notify(source, message, type)`
- `Bridge.notifyGangs(message)`

`Config.Framework = 'auto'` detecta Qbox, QBCore ou VRP.

## Integração com farm

Exemplo em um script de colheita:

```lua
RegisterNetEvent('meu_farm:server:coletar', function()
    local src = source
    local gang = exports.qbx_core:GetPlayer(src).PlayerData.gang.name
    local base = 100
    local bonus = exports['domani_domination']:GetFarmBonus(gang)

    if bonus.active then
        base = base + math.floor(base * (bonus.percent / 100))
    end

    -- entregar base...
end)
```

## Segurança

- Cliente **não** define vencedor, gangue ou pagamento.
- Pagamento só a jogadores **vivos**, **com gangue** e **dentro da zona** no momento da vitória.
- Cooldown impede disputa imediata após vitória.
- Ciclo de pagamento único por vitória.

## Licença

Uso interno Domani Roleplay.
