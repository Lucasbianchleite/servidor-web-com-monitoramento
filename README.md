# Servidor web com monitoramento

Laboratório com **Nginx**, um site estático e um verificador de saúde que registra falhas, tenta reiniciar o serviço e pode enviar alertas ao Discord.

## Instalação em Ubuntu

```bash
git clone https://github.com/Lucasbianchleite/servidor-web-com-monitoramento.git
cd servidor-web-com-monitoramento
sudo bash script-install.sh
```

O instalador publica os arquivos de [docs](docs), instala o script em `/usr/local/bin/monitoramento.sh` e agenda a execução a cada minuto com `flock` para evitar execuções simultâneas. A configuração fica em `/etc/monitoramento.env`.

## Configuração

Edite `/etc/monitoramento.env` depois da instalação. O arquivo [.env.example](.env.example) documenta as opções:

| Variável | Uso |
| --- | --- |
| `SITE_URL` | URL verificada pelo healthcheck |
| `SERVICE_NAME` | Serviço reiniciado em caso de falha |
| `WEBHOOK_URL` | Webhook opcional para alertas |
| `MAX_RESPONSE_TIME` | Limite de latência em segundos |
| `CONNECT_TIMEOUT` e `MAX_TIME` | Limites da requisição |

Teste manualmente com `sudo /usr/local/bin/monitoramento.sh` e acompanhe `/var/log/monitoramento.log`. O healthcheck espera HTTP 200. Se uma falha ocorrer, o script reinicia o serviço e testa de novo antes de informar o resultado.

**Segurança:** mantenha o webhook fora do Git. Se um webhook já foi versionado, substitua ou revogue esse endereço no Discord; removê-lo do arquivo atual não apaga o histórico do repositório.

## Estrutura

- [Site estático](docs/index.html)
- [Script de instalação](script-install.sh)
- [Script de monitoramento](etapas/monitoramento.sh)
- [Etapas do laboratório](etapas)
