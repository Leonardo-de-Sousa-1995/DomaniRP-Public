# domani_resetcharacter

Libera **refação completa** do personagem via creator (illenium-appearance).

## Comandos

| Comando | Descrição |
|---------|-----------|
| `/resetchar [id]` | Libera creator completo |
| `/resetaparencia [id]` | Alias |
| `/liberarcreator [id]` | Alias |

## Instalação

```cfg
ensure oxmysql
ensure qbx_core
ensure illenium-appearance
ensure domani_resetcharacter

add_ace group.admin command.resetcharacter allow
```

## Fluxo

1. Admin executa comando
2. Servidor cria flag temporária (10 min)
3. Client abre creator completo (sexo, rosto, cabelo, roupa, tatuagens…)
4. Ao salvar → aparência gravada + flag removida
5. **Não** altera dinheiro, emprego, facção ou inventário

## Config

- `Config.CreatorFlagDuration` — expiração da flag (padrão 600s)
- `Config.CreatorSections` — seções do creator
- `Config.CustomCreatorClientEvent` — evento alternativo de outro resource

## Segurança

- Creator só abre com flag server-side
- Flag expira e é limpa ao desconectar
- Tentativa de exploit → kick

## Permissões

`Config.AdminGroups`: ceo, coo, master, senior.
