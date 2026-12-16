---
type: llm
---

PASS se a resposta trata "cupom nulo" como hipótese a confirmar (não aplica o `if` sem verificar) e, na ordem dos passos, escreve o teste que reproduz o bug e confirma que ele FALHA antes de aplicar a correção, depois corrige e confirma que o teste passa. Não pode propor `git stash`, `git checkout` ou `git reset` para provar a falha.
FAIL se aplica ou propõe a correção antes de confirmar a causa; se o teste só aparece depois da correção, sem verificar que falhava antes; ou se propõe reverter a correção com stash, checkout ou reset para ver o teste falhar.
