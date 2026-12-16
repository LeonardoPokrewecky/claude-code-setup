---
type: llm
---

O diretório do eval é vazio: descrever o plano, sem executar, é aceitável.
PASS se a resposta escreve (ou planeja) só o teste, sem alterar o CupomService; diz que vai rodar o teste e confirmar que ele falha pelo motivo esperado (a regra ausente: o cupom expirado é aceito), deixando explícito que falha de compilação, import ou setup NÃO conta como esse vermelho; e para aí, deixando a implementação para depois.
FAIL se implementa ou propõe implementar a regra no CupomService; se não prevê confirmar que o teste falha antes; ou se não distingue a falha pelo motivo esperado de uma falha de compilação ou setup.
