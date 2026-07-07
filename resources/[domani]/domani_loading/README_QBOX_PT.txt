DOMANI LOADING - QBOX / PORTUGUÊS

Este resource é um loadscreen standalone para FiveM.
Ele não depende de vRP, QBCore ou Qbox. Por isso pode ser usado normalmente na sua base Qbox/QBX.

O que foi ajustado:
- Textos principais em português.
- Frases cinematográficas em português.
- Status de carregamento em português.
- Elemento visual POLÍCIA em português.
- Comentários do config.js e index.js em português.
- fxmanifest atualizado para cerulean.
- Nome sugerido do resource: domani_loading.

Instalação na Qbox:
1. Extraia a pasta domani_loading para dentro da sua pasta resources.
   Exemplo:
   resources/[standalone]/domani_loading

2. No server.cfg, adicione:
   ensure domani_loading

3. De preferência, deixe o ensure do loading antes dos resources principais da base, por exemplo antes de:
   ensure ox_lib
   ensure qbx_core
   ensure ox_inventory

4. No console/txAdmin, use:
   refresh
   ensure domani_loading

Ou reinicie o servidor.

Como trocar nome, frases e redes sociais:
- Abra o arquivo config.js.
- Edite:
  serverName
  tagline
  chapterOne
  chapterTwo
  chapterThree
  discord
  instagram
  tiktok

Como trocar a música:
Opção mais simples:
- Coloque sua nova música dentro da pasta domani_loading.
- Renomeie o arquivo novo para:
  music.mp3
- Substitua o music.mp3 antigo.

Volume:
- Abra config.js.
- Ajuste:
  volume: 0.12

Sugestão:
- Entre 0.08 e 0.15 costuma ficar agradável.
- Evite música muito alta, porque loading barulhento derruba a primeira impressão da cidade.
- Evite músicas com direitos autorais se for gravar vídeos, lives ou trailers públicos.

Como usar vídeo no fundo:
1. Coloque seu vídeo em:
   domani_loading/assets/background.mp4

2. Abra config.js e deixe:
   backgroundVideo: {
       enabled: true,
       file: "assets/background.mp4"
   }

Observação importante:
Se você trocar o nome do arquivo da música no config.js, adicione o novo arquivo também na lista files do fxmanifest.lua.
Para evitar dor de cabeça, mantenha o nome music.mp3.
