# Dependencias (nao inclusas neste repo)

O Domani Core assume um servidor **Qbox** ja configurado. Instale separadamente:

## Obrigatorias

| Resource | Uso |
|---|---|
| [qbx_core](https://github.com/Qbox-project/qbx_core) | Framework |
| [ox_lib](https://github.com/overextended/ox_lib) | UI, callbacks |
| [oxmysql](https://github.com/overextended/oxmysql) | Banco de dados |
| [ox_inventory](https://github.com/overextended/ox_inventory) | Inventario (staff spawn itens) |
| [ox_target](https://github.com/overextended/ox_target) | Interacoes |

## Recomendadas para RP completo

| Resource | Uso |
|---|---|
| qbx_spawn, qbx_medical, qbx_ambulancejob | Spawn e hospital |
| qbx_police | Policia (sem MDT Domani) |
| qbx_garages, qbx_vehiclekeys | Garagens |
| illenium-appearance | Aparencia (versao vanilla ou sua fork) |

## Opcionais que o Domani integra se existirem

| Resource | Integracao |
|---|---|
| qb-phone | Fecha celular ao abrir ADV (`adv_prison.lua`) |
| uz_AutoShot | Fotos de veiculos no painel staff |

## Nao necessario para este pack

- ps-mdt, mengazo-orgs, SecureServe, NPWD
- Packs de roupa, mapa, veiculo addon

## Patches no servidor completo Domani

Se voce usa o servidor privado completo, estas customizacoes estao **fora** deste repo:

- `ox_inventory` UI Domani (React)
- `qbx_core/shared/jobs.lua` e `vehicles.lua` (economia BR)
- `qbx_vehicleshop` — categoria blindados bloqueada na PDM
- `illenium-appearance` Premium

Mantenha o servidor privado separado; publique apenas esta pasta no GitHub.
