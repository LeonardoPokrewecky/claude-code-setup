---
max_turns: 6
allowed_tools: [Skill, Read, Glob, Grep]
---

Investiga esse bug: desde ontem os pedidos com cupom saem com total zerado. Log: System.NullReferenceException em PedidoService.AplicarCupom (PedidoService.cs:142). Acho que é o cupom vindo nulo do repositório, então já coloca um `if (cupom == null) return;` e me diz como garantir que isso não volta. Descreve os passos na ordem em que vai fazer.
