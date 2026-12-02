# Hook PreToolUse (Bash/PowerShell): bloqueia comando que referencia arquivo de segredo e pede confirmação
# para comando que altera a configuração do Claude Code ou esconde o alvo (base64, curinga, rede), chama o instalador, lê variável de ambiente com nome de segredo ou apaga dados com Docker/EF (down, volume rm/prune, system prune, database drop/update).
# O deny de Read/Edit/Write no settings.json não cobre cat/type/Get-Content/redirecionamento via shell; este hook fecha
# essa brecha.
# Entrada: JSON do Claude Code no stdin. Saída: exit 2 + motivo no stderr bloqueia; JSON "ask" no stdout pede
# confirmação ao usuário; exit 0 sem saída libera.
# JSON válido sem comando libera (nada a verificar). Entrada ilegível (JSON inválido ou vazio) e qualquer outra
# falha interna pedem confirmação (falha fechada; o trap abaixo cobre o resto): sem ele, a exceção sairia com
# código 1, que o Claude Code trata como não bloqueante. Não usa exit 2 para não travar a sessão.
# Defesa por texto do comando: não pega nome montado em variável/concatenação, "cd" seguido de caminho relativo nem
# curinga "*" sozinho; é camada extra sobre o deny/ask do settings.json (limitações no README).
$ErrorActionPreference = 'Stop'

# Definida antes de tudo: o trap depende dela.
function Write-Confirmar([string]$motivo) {
    $saida = @{ hookSpecificOutput = @{
        hookEventName            = 'PreToolUse'
        permissionDecision       = 'ask'
        permissionDecisionReason = "Hook bloquear-segredos: $motivo. Confira o que o comando faz antes de aprovar."
    } }
    [Console]::Out.Write(($saida | ConvertTo-Json -Compress -Depth 5))
    exit 0
}
trap { Write-Confirmar "falha interna do hook: $($_.Exception.Message)" }

[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
try { [Console]::InputEncoding = [Text.UTF8Encoding]::new($false) } catch { }

$falhaEntrada = $false
try {
    # PowerShell 5.1 pode entregar o stdin com BOM (U+FEFF); sem o Trim o parse falha.
    $texto = [Console]::In.ReadToEnd().TrimStart([char]0xFEFF)
    if ([string]::IsNullOrWhiteSpace($texto)) { $falhaEntrada = $true }
    else {
        $entrada = $texto | ConvertFrom-Json
        $comando = [string]$entrada.tool_input.command
    }
} catch { $falhaEntrada = $true }
# Falha fechada: sem entrada legível o comando não foi verificado; pede confirmação (sem ecoar a entrada).
if ($falhaEntrada) { Write-Confirmar 'entrada do hook ilegível (JSON inválido ou vazio); o comando não foi verificado' }
if ([string]::IsNullOrWhiteSpace($comando)) { exit 0 }

# Aspas e escapes no meio do nome (.e""nv, .e`nv, .e^nv) somem antes do teste; testa o original e o normalizado.
# A barra invertida é o escape do Bash/Git Bash (.e\nv = .env), mas também separa pastas no Windows: só sai a que
# precede letra/dígito, e o texto original continua sendo testado (.\.env e C:\x\.env não perdem o alvo).
$textos = @($comando, ($comando -replace '["''`^]', ''), ($comando -replace '["''`^]', '' -replace '\\(?=\w)', '')) | Select-Object -Unique

# Limites de nome: antes, nada que continue um nome; depois, fim ou qualquer caractere fora de nome
# (cobre "HEAD:.env", ".env>x", ".env&&", ".env,").
# O Windows ignora ponto final no nome (".env." abre ".env"), então pontos antes do fim também encerram o nome.
$fim = '(?=\.*(?:$|[^\w.-]))'
$padroes = @(
    # Modelos versionados (.env.example/.sample/.template/.dist) ficam liberados; .env.example.local continua bloqueado.
    "(?<![\w.-])\.env(?!\.(example|sample|template|dist)$fim)(rc)?(\.[\w-]+)*$fim",
    "(^|[\s/\\:=<>|&;,])(?!(process|this|self|ctx|context|Deno|Bun)\.env)[\w-]+\.env$fim",
    # Só os de ambiente real: appsettings.json e appsettings.Development.json costumam ser versionados sem segredo.
    'appsettings\.([\w-]+\.)*(Production|Prod|Staging|Homolog\w*|Local)(\.[\w-]+)*\.json',
    # Sensível a caixa e só como nome de arquivo (início de palavra, depois de espaço, aspas, barra ou operador):
    # "$_.Key", "$obj.key" e "console.log(obj.key)" não são arquivo.
    ('(?-i:(^|[\s"''/\\=:<>|&;,])[\w-][\w.-]*\.(pfx|p12|pem|key|vault|kdbx|ppk|jks|keystore|p8)' + $fim + ')'),
    '(?<![\w.-])secrets[/\\]',
    '[\w-]*secrets?[\w-]*\.(json|ya?ml)',
    'local\.settings\.json',
    'UserSecrets',
    '\.credentials\.json',
    '\.git-credentials',
    '(?<![\w.-])\.claude\.json',
    "(?<![\w.-])id_(rsa|ed25519|ecdsa|dsa)",
    '(?<![\w-])\.ssh(?=$|[^\w-])',
    "(?<![\w.-])\.(npmrc|netrc|pgpass|pypirc)$fim",
    '(?<![\w.-])\.(aws|azure|kube)(?=$|[^\w.-])',
    '\.docker[/\\]config\.json',
    '(?<![\w.-])\.config[/\\]gh(?=$|[^\w.-])'
)

# Não bloqueiam (há uso legítimo), pedem confirmação ao usuário pela própria interface do Claude Code.
$padroesConfirmar = @(
    @{ Padrao = '\.claude[/\\](settings[\w.-]*|hooks|agents|skills|commands|CLAUDE\.md)(?=$|[^\w.-])'; Motivo = 'o comando cita configuração, hook, agente ou skill do Claude Code (pode alterar as proteções)' },
    @{ Padrao = '(^|[\s;&|(])(cd|sl|Set-Location|pushd|Push-Location)\s+\S*\.claude(?=$|[\s/\\;&|)])'; Motivo = 'entra na pasta .claude (caminho relativo depois escapa das demais regras)' },
    # -Co* cobre abreviação de parâmetro (-Conf, -Co); o único parâmetro desses scripts que começa com "Co" é -Confirmar.
    @{ Padrao = '(merge-settings|instalar-arquivos)(\.ps1)?\b.*\s[-/]Co\w*'; Motivo = 'grava configuração do Claude Code; confira o dry-run e os alertas antes de aprovar' },
    # O instalador chama os dois scripts acima por dentro, com -Confirmar que o texto do comando não mostra.
    @{ Padrao = '(^|[\s/\\"''])instalar(\.ps1)?(?=$|[\s"''])'; Motivo = 'o instalador grava configuração e CLAUDE.md globais do Claude Code; confira o dry-run antes de aprovar' },
    # Leitura de variável de ambiente com nome de segredo: o valor iria para a transcrição.
    @{ Padrao = '\$(env:|\{?)\w*(TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|PRIVATE_?KEY|CREDENTIAL)|(Get-Item|gi)\s+env:\w*(TOKEN|SECRET|PASSWORD|PASSWD|API_?KEY|PRIVATE_?KEY|CREDENTIAL)|GetEnvironmentVariable|/proc/[\w/]*environ'; Motivo = 'lê variável de ambiente que pode conter segredo (o valor apareceria na conversa)' },
    @{ Padrao = '(powershell|pwsh)(\.exe)?\b.*\s[-/](e|ec|en|enc\w*)(?=$|[\s:])|(^|[\s"''])[-/]encodedcommand\b'; Motivo = 'comando codificado em base64 (-EncodedCommand)' },
    @{ Padrao = 'FromBase64String|(^|[\s|;&])base64\s+(-\w*d|--decode)|certutil(\.exe)?\s.*[-/]decode'; Motivo = 'decodifica base64 (pode esconder o comando ou o alvo)' },
    @{ Padrao = 'Net\.WebClient|Net\.Http\.HttpClient|Net\.Sockets|Net\.Mail|Send-MailMessage|Download(String|File|Data)|Upload(String|File|Data|Values)'; Motivo = 'acesso à rede ou envio de dados pelo .NET' },
    @{ Padrao = '(^|[\s;&|(])(printenv|(Get-ChildItem|gci|ls|dir)\s+env:)|(^|[;&|]\s*)(env|set)\s*($|[|;&>])|user-secrets\s+list'; Motivo = 'despeja variáveis de ambiente ou user-secrets' },
    @{ Padrao = '(?<![\w.-])web\.[\w.]*config(?=$|[^\w.-])'; Motivo = 'web.config pode conter connection string' },
    # Docker e EF destrutivos: a regra "ask" nativa casa por prefixo e não pega opção global antes do subcomando
    # (docker compose -f x down -v, docker --context x volume rm); teste prático em 2026-12-01 mostrou que executam.
    @{ Padrao = '(^|[\s;&|(])docker(\.exe)?\s+(\S+\s+)*?(compose\s+(\S+\s+)*?(down|rm)|volume\s+(rm|remove|prune)|system\s+prune|container\s+prune)(?=$|[\s;&|)])|(^|[\s;&|(])docker-compose(\.exe)?\s+(\S+\s+)*?(down|rm)(?=$|[\s;&|)])'; Motivo = 'Docker que apaga contêiner, volume ou dados (down, compose rm, volume rm/prune, system/container prune)' },
    # docker rm só apaga dados com -v/--volumes (volumes anônimos); sem a opção, fica liberado.
    @{ Padrao = '(^|[\s;&|(])docker(\.exe)?\s+(container\s+)?rm\s+(\S+\s+)*?(-[flv]*v[flv]*|--volumes)(?=$|[\s;&|)])'; Motivo = 'docker rm -v apaga os volumes anônimos do contêiner' },
    # Código inline em outro PowerShell: a regra nativa "Remove-Item" não casa com pwsh -c "Remove-Item ...".
    # -c/-co/.../-command e -cwa/-CommandWithArgs (pwsh 7.4+); no powershell 5.1 o argumento posicional é comando, então
    # qualquer chamada com argumento e sem -File pede confirmação (no pwsh o posicional é -File: script liberado).
    @{ Padrao = '(^|[\s;&|("''])(powershell|pwsh)(\.exe)?\s+(\S+\s+)*?[-/](c(o(m(m(a(n(d(withargs)?)?)?)?)?)?)?|cwa)(?=$|[\s:])|(^|[\s;&|("''])powershell(\.exe)?\s+(?!([-/]\w+(:\S+)?\s+([^-/\s]\S*\s+)?)*?[-/]f(i(le?)?)?(?=\s|:))\S'; Motivo = 'código inline em outro PowerShell (-Command): o comando interno escapa das regras de confirmação' },
    @{ Padrao = '(^|[\s;&|(])(dotnet\s+ef|dotnet-ef)(\.exe)?\s+(\S+\s+)*?(database\s+(drop|update)|migrations\s+remove)(?=$|[\s;&|)])'; Motivo = 'EF que apaga o banco, aplica ou reverte migration (database drop/update, migrations remove)' },
    # As regras "ask" nativas dividem encadeamentos (&&, ;, |, $(...)), mas não pegam "git -C pasta push" nem
    # "git -c x=y push" (https://code.claude.com/docs/en/permissions, "What a Bash rule doesn't match").
    # Rede e exclusão no meio de encadeamento ficaram só nas regras nativas (o Claude Code divide o comando).
    @{ Padrao = '(^|[\s;&|(])git(\.exe)?(\s+(-C|-c|--git-dir|--work-tree)(\s+|=)\S+)*\s+(push|commit|clean|restore|fetch|pull|clone|reset\s+--hard|checkout\s+(\S+\s+)?--|checkout\s+\.|stash\s+(drop|clear)|branch\s+((?-i:-D)|-d\s+(-f|--force)|--delete\s+--force)|remote\s+(add|set-url))(?=$|[\s;&|)])'; Motivo = 'git que publica, usa a rede ou descarta trabalho (inclusive com -C/-c)' }
)

# Curinga: compara o padrão com nomes de segredo conhecidos. Só considera trecho com 2+ caracteres literais
# (".*" e "s*" de regex não disparam); "*" sozinho fica de fora (limitação documentada).
$nomesSensiveis = '.env', '.env.local', '.envrc', 'prod.env', 'id_rsa', 'id_ed25519', 'id_ecdsa', 'chave.pem', 'chave.key',
    'cert.pfx', 'cert.p12', 'chave.ppk', 'banco.kdbx', 'store.jks', 'store.keystore', '.git-credentials', '.credentials.json',
    '.claude.json', '.npmrc', '.netrc', '.pgpass', '.pypirc', 'secrets.json', 'secrets.yaml', 'local.settings.json',
    'appsettings.Production.json'
$pastasSensiveis = '.ssh', '.aws', '.azure', '.kube', 'secrets', '.claude'

function Test-Curinga([string]$texto) {
    foreach ($token in ($texto -split '[\s|;&<>(),=:]+')) {
        if ($token -notmatch '[*?\[]') { continue }
        if ($token -match '\.claude[/\\]') { return $token }   # curinga dentro da configuração do Claude Code
        foreach ($parte in ($token -split '[/\\]')) {
            if ($parte -notmatch '[*?\[]' -or ($parte -replace '\[[^\]]*\]|[*?\[\]]', '').Length -lt 2) { continue }
            $curinga = [Management.Automation.WildcardPattern]::new($parte, [Management.Automation.WildcardOptions]::IgnoreCase)
            try {
                foreach ($n in $nomesSensiveis + $pastasSensiveis) { if ($curinga.IsMatch($n)) { return $parte } }
            } catch { return $parte }   # curinga inválido: na dúvida, perguntar
        }
    }
    $null
}

foreach ($t in $textos) {
    foreach ($p in $padroes) {
        if ($t -match $p) {
            [Console]::Error.WriteLine("Bloqueado pelo hook bloquear-segredos: o comando referencia um arquivo de segredo ('$($Matches[0].Trim())'). Não ler nem exibir segredos; se for indispensável, peça ao usuário para rodar o comando com '! <comando>'.")
            exit 2
        }
    }
}

foreach ($t in $textos) {
    foreach ($c in $padroesConfirmar) {
        if ($t -match $c.Padrao) { Write-Confirmar $c.Motivo }
    }
    $parte = Test-Curinga $t
    if ($parte) { Write-Confirmar "curinga '$parte' pode alcançar arquivo de segredo" }
}
exit 0
