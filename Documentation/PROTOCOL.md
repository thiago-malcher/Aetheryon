# PROTOCOL.md — Esboço de Protocolo de Rede Autoritativo (Planejado)

> **Estado:** Planejado para Fases Futuras. Nenhum código de rede ou servidor está ativo na v0.1.0.

## Princípios de Segurança e Autoridade
1. **Servidor Autoritativo:** O servidor (`Server/`, Swift/Vapor/SwiftNIO) executa a mesma simulação base de `Engine/Core` e `Engine/World` para validar movimentação, colisões, alcance de habilidades, inventário e transações.
2. **Isolamento Offline vs Online:** Saves locais SQLite nunca podem ser importados diretamente para servidores online competitivos.
3. **Transporte:** WebSockets sobre TLS (`wss://`) em produção; mensagens versionadas com `protocolVersion` explícito.

## Mensagens Previstas (Esboço Inicial)
- `ClientHello` / `ServerWelcome`: negociação de versão, tick rate e identidade de sessão.
- `InputIntent`: direção de movimento quantizada (8 direções), sequência de input e timestamp (o cliente envia intenção, não posição final confiável).
- `WorldSnapshot` / `EntityDelta`: posições autoritativas, estados de animação e reconciliação do cliente.
- `ActionRequest` / `ActionResult`: uso de habilidades, interações com NPCs e inventário validados no servidor.
