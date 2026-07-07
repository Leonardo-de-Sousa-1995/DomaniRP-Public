# domani_setgender

Troca **administrativa** de sexo/modelo **sem abrir o creator**.

## Comandos

| Comando | Descrição |
|---------|-----------|
| `/setsexo [id] [m/f]` | Define sexo do jogador |
| `/setfeminino [id]` | Aplica `mp_f_freemode_01` |
| `/setmasculino [id]` | Aplica `mp_m_freemode_01` |

## Instalação

```cfg
ensure oxmysql
ensure qbx_core
ensure illenium-appearance
ensure domani_setgender

add_ace group.admin command.setgender allow
```

## Fluxo

1. Admin executa comando
2. Servidor valida permissão e jogador online
3. Atualiza `charinfo.gender` no Qbox
4. Client aplica modelo + roupa básica (illenium)
5. Servidor salva em `playerskins`
6. Notifica admin e jogador

## Segurança

- Jogador **não** pode solicitar troca pelo client
- Sessão temporária server-side para aplicar aparência
- Logs no console + webhook opcional (`Config.Webhook`)

## Permissões

`Config.AdminGroups`: ceo, coo, master, senior (integração `domani_admin`).
