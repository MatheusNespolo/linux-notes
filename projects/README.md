# Projetos hands-on

Propostas de projetos práticos para aprender Linux em casa, usando hardware simples (Raspberry Pi, mini PC ou uma VM/máquina velha). Cada arquivo descreve objetivo, hardware sugerido, software, passo a passo em alto nível e ideias de evolução — não é um tutorial linha a linha, e sim um roteiro para pesquisar e executar.

## Iniciante

- [Servidor de arquivos (NAS caseiro)](./servidor-arquivos.md) — compartilhar arquivos e fazer backup familiar na rede local com Samba/NFS.
- [Pi-hole (bloqueador de anúncios/DNS)](./pi-hole-dns.md) — bloquear anúncios e rastreadores para toda a rede via um DNS local.

## Intermediário

- [Automação residencial](./automacao-residencial.md) — controlar luzes, tomadas e sensores de casa com Home Assistant, Node-RED e MQTT.
- [Servidor de mídia](./servidor-midia.md) — centralizar filmes, séries e músicas com Jellyfin.
- [Backup automatizado](./backup-automatizado.md) — rotina de backup incremental e criptografado com Restic/Borg + systemd timers.
- [Stack de dados com Docker Compose](./stack-dados/README.md) — Postgres + Grafana provisionado (painel de ciclos/hora) em um comando; exercício executado e validado.

## Avançado

- [Servidor VPN pessoal](./servidor-vpn.md) — acesso remoto seguro à rede de casa com WireGuard.
