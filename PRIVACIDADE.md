# Política de Privacidade — Extensão "Raio - Integração com o navegador"

Última atualização: 12 de dezembro de 2026

Esta política descreve como a extensão **Raio - Integração com o navegador** (para Google Chrome, Microsoft Edge, Mozilla Firefox e compatíveis) trata
informações. A extensão é parte do **Raio Gerenciador de Downloads**, aplicativo instalado no seu computador.

## O que a extensão faz
Ela entrega ao aplicativo Raio os downloads e vídeos que você escolhe baixar no navegador. Ela só funciona em conjunto com
o aplicativo; se o Raio estiver fechado, o navegador baixa normalmente.

## Informações que a extensão trata
Quando você inicia um download, usa "Baixar com o Raio" ou escolhe uma qualidade no botão "Baixar este vídeo", a extensão
envia ao aplicativo Raio:
- o endereço (URL) do arquivo ou da página e o endereço da página de origem (referrer);
- o nome e o tipo (MIME) do arquivo, quando o navegador os informa;
- o User-Agent do navegador;
- os cookies do site de onde o arquivo vem (exceto em páginas do YouTube), para que o Raio baixe com a mesma sessão
  que você usa no navegador, como em links que exigem login;
- quais teclas modificadoras (Ctrl, Alt, Shift) estavam pressionadas no último clique, para o recurso de impedir ou
  forçar a captura. O conteúdo digitado não é lido nem enviado;
- os endereços dos vídeos presentes na página, para listar as qualidades disponíveis;
- quando você baixa uma mídia detectada na rede, os cabeçalhos de autorização que a própria página usou para pedi-la
  (`Authorization`, `Origin` e `X-...`), porque alguns sites só entregam o arquivo com eles.

## Detecção de vídeos e áudios na rede
Com a captura ligada, a extensão observa os pedidos de mídia feitos pelas páginas (endereço, tipo, tamanho e os cabeçalhos
de autorização citados acima) para oferecer o download em sites que não são reconhecidos de outra forma. Essa lista fica na
memória do navegador, separada por aba, e é apagada quando a página muda ou a aba é fechada. Nada é enviado ao Raio enquanto
você não escolher baixar um item.

## Para onde vão os dados
**Somente para o aplicativo Raio, no seu próprio computador**, por uma conexão local (`127.0.0.1`, porta 9614). A extensão
**não envia nenhum dado** a servidores do desenvolvedor nem a terceiros, e não usa análise de uso, publicidade ou
rastreamento. Os dados **não são vendidos**, não são usados para outra finalidade além de entregar o download ao Raio e
não são usados para avaliar crédito ou empréstimos.

## O que fica salvo
No próprio navegador, a extensão guarda apenas se a captura está ligada ou desligada e a configuração do menu de clique
direito. Além da lista temporária de mídias descrita acima, ela não mantém histórico de downloads, de endereços nem de cookies.

## O aplicativo Raio
O download em si é feito pelo aplicativo Raio, que se conecta aos sites dos arquivos que você escolheu. O aplicativo guarda
a lista de downloads e as configurações no seu computador, na pasta do seu usuário, e não envia esses dados a servidores
do desenvolvedor.

### Aviso de novas versões
Ao abrir e, se ficar ligado, uma vez por dia, o aplicativo consulta o GitHub para saber se há uma versão nova. Essa consulta não envia
dados sobre você ou seus downloads; o GitHub recebe o seu endereço IP, como em qualquer acesso. Dá para desligar em
Ajuda > Avisar sobre novas versões.

### Classificação dos downloads e IA opcional
O aplicativo organiza os downloads em categorias (por exemplo, Jogos, Programas, Cursos). Essa classificação por regras
acontece **inteiramente no seu computador**: o Raio olha o nome do arquivo, o site de origem e, em compactados (ZIP, RAR,
7z, TAR, ISO), a lista de nomes de dentro do arquivo, sem extrair nada.

Existe ainda uma opção de **IA online, desligada por padrão** (Opções > Classificação). Só se você ligá-la e informar a
**sua própria chave** de um serviço de IA à sua escolha (Anthropic, Google Gemini ou qualquer serviço no formato da OpenAI),
o aplicativo envia diretamente a esse serviço (por exemplo, `api.anthropic.com` ou `generativelanguage.googleapis.com`),
apenas para os downloads que as regras locais não souberem classificar:
- o nome do arquivo e o domínio do site (não o endereço completo);
- se você marcar essa opção separadamente, os nomes dos arquivos de dentro do compactado (até 40).

Se você usar uma IA **no seu próprio computador** (como o Ollama), nada sai da sua máquina.

Para ver o que há dentro de um compactado antes de baixá-lo (opção "Espiar dentro do compactado no servidor", ligada por
padrão), o aplicativo faz alguns pedidos parciais (HTTP Range, poucas centenas de KB no total) ao **mesmo servidor de onde você
está baixando o arquivo**, e não a terceiros. Isso pode ser desligado em Opções > Classificação.

O conteúdo dos arquivos nunca é enviado. Nada passa por servidores do desenvolvedor, e as consultas são cobradas (quando
houver cobrança) na sua conta no serviço escolhido. A chave fica salva no arquivo de configurações do aplicativo, no seu
computador. O tratamento dos dados enviados segue a política de privacidade do serviço escolhido: por exemplo, nos planos
gratuitos do Google Gemini o conteúdo enviado pode ser usado para melhorar os produtos do Google. A **extensão do navegador
não participa** dessa função e continua não enviando nada a servidores externos.

### Torrent
Para baixar torrents e links magnet, o aplicativo usa o **aria2** (programa de código aberto), que ele baixa do site oficial
(`github.com/aria2`) só quando você pede, e controla apenas dentro do seu computador (`127.0.0.1`, com uma senha aleatória a
cada abertura). Pela própria natureza do protocolo BitTorrent, **o seu endereço IP fica visível para os outros participantes
do torrent e para os trackers**, e a rede distribuída (DHT) é consultada para encontrar quem compartilha o arquivo. Nada disso
passa por servidores do desenvolvedor. O Raio guarda no seu computador uma cópia do arquivo `.torrent` (na pasta de dados do
aplicativo) para poder retomar o download. O aplicativo **não compartilha** os arquivos depois de baixar e, durante o download, limita o envio
a cerca de 1 KB/s. A extensão do navegador apenas entrega ao aplicativo o endereço dos arquivos `.torrent` que você baixar,
como faz com qualquer outro tipo de arquivo, e continua sem enviar nada a servidores externos.

## Permissões do navegador e por que são necessárias
- **downloads:** detectar um download iniciado no navegador, cancelá-lo e entregá-lo ao Raio.
- **cookies** e **acesso a todos os sites:** ler os cookies do site de origem do arquivo (que pode ser qualquer site) e
  mostrar o botão de vídeo em qualquer página com vídeo.
- **webRequest:** detectar os vídeos e áudios que a página pede, como descrito em "Detecção de vídeos e áudios na rede".
- **contextMenus:** o item "Baixar com o Raio" no clique direito.
- **storage:** guardar as configurações locais acima.
- **alarms:** atualizar o menu de clique direito a cada minuto, conforme as opções do aplicativo.

A extensão não carrega nem executa código externo.

## Seus controles
Clique no ícone da extensão para desligar a captura, ou desinstale a extensão pelo navegador a qualquer momento. Ao
desinstalar, nenhum dado da extensão permanece.

## Contato
Dúvidas ou solicitações: https://github.com/WillianSoares93/RaioGD/issues

## Mudanças nesta política
Se a extensão passar a tratar dados de outra forma, esta política será atualizada e a data acima será alterada.
