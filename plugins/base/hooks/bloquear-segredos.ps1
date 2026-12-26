# Hook PreToolUse (Bash/PowerShell): bloqueia comando que referencia arquivo de segredo e pede confirmação
# para comando que altera a configuração do Claude Code ou esconde o alvo (base64, curinga, rede), chama o instalador, lê variável de ambiente com nome de segredo, apaga dados com Docker/EF (down, volume rm/prune, system prune, database drop/update), publica pacote/imagem ou muda infraestrutura, ou descarta alteração com git checkout/switch.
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
        $pastaAtual = [string]$entrada.cwd
        $ferramentaAtual = [string]$entrada.tool_name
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

# Opções entre o programa e o subcomando (kubectl -n prod apply): só opção com valor opcional, na mesma linha e sem
# passar de um comando para outro ("npm run build && dotnet publish" não é "npm publish").
$op = '(-[^\s;&|]+[ \t]+([^-\s;&|][^\s;&|]*[ \t]+)?)*'
$publica = '(^|[\s;&|(])(' + (@(
    "docker(\.exe)?[ \t]+$op((compose|image|manifest)[ \t]+$op)?push",
    "docker(\.exe)?[ \t]+$op(buildx[ \t]+$op)?(build|bake)[ \t]+([^\s;&|]+[ \t]+)*--push",
    "docker-compose(\.exe)?[ \t]+${op}push",
    "(npm|pnpm)(\.cmd)?[ \t]+$op(un)?publish",
    "yarn(\.cmd)?[ \t]+$op(workspace[ \t]+[^\s;&|]+[ \t]+)?(npm[ \t]+$op)?publish",
    "dotnet(\.exe)?[ \t]+nuget[ \t]+(push|delete)",
    "nuget(\.exe)?[ \t]+push",
    "(terraform|tofu)(\.exe)?[ \t]+$op(apply|destroy|import|state[ \t]+(rm|mv|push))",
    "kubectl(\.exe)?[ \t]+$op(apply|delete|create|replace|patch|edit|scale|set|drain|rollout[ \t]+$op(restart|undo))",
    "helm(\.exe)?[ \t]+$op(install|upgrade|uninstall|rollback)",
    "supabase(\.exe)?[ \t]+$op(db[ \t]+$op(push|reset)|functions[ \t]+${op}deploy)"
) -join '|') + ')(?=$|[\s;&|)])'

# Não bloqueiam (há uso legítimo), pedem confirmação ao usuário pela própria interface do Claude Code.
$padroesConfirmar = @(
    # As regras "ask" nativas casam por prefixo; aqui entram também as formas com opção antes do subcomando.
    @{ Padrao = $publica; Motivo = 'publica pacote ou imagem, ou muda infraestrutura' },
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

# Caminho de $nome a partir de $base; '' quando não dá para saber (variável, ~, base desconhecida).
function Resolve-Pasta([string]$base, [string]$nome) {
    if (-not $nome -or $nome -match '[$~*?%]') { return '' }
    if ($env:OS -eq 'Windows_NT' -and $nome -match '^/([A-Za-z])(/.*)?$') { $nome = $Matches[1] + ':/' + "$($Matches[2])".TrimStart('/') }
    try {
        if ([IO.Path]::IsPathRooted($nome)) { return $nome }
        if (-not $base) { return '' }
        return [IO.Path]::Combine($base, $nome)
    } catch { return '' }
}

# O único nome de "git checkout <nome>" é arquivo ou pasta (descarta alteração) e não branch, tag ou commit?
function Test-NomeDeArquivo([string]$pasta, [string]$nome) {
    if ($nome -match '^:|[*?\[]') { return $true }          # pathspec mágico ou curinga: nunca é branch
    if ($nome.Contains('$')) { return $false }              # variável: não dá para saber (limitação no README)
    $caminho = Resolve-Pasta $pasta $nome
    if (-not $pasta -or -not [IO.Directory]::Exists($pasta) -or -not $caminho) {
        return $nome -match '^\.{1,2}([\\/]|$)|\\|/$|\.[A-Za-z]\w{0,9}$'    # sem pasta conhecida: decide pelo texto
    }
    if (-not ([IO.File]::Exists($caminho) -or [IO.Directory]::Exists($caminho))) { return $false }
    # Mesmo nome para arquivo e branch: o Git troca de branch. Só consulta, não altera nada.
    $ErrorActionPreference = 'Continue'    # no PowerShell 5.1 o stderr do git viraria exceção
    try { $null = & git -C $pasta rev-parse --verify --quiet ($nome + '^{commit}') 2>$null } catch { return $true }
    return $LASTEXITCODE -ne 0
}

# "git checkout arquivo" e "git switch -f" descartam alteração sem commit. O texto não separa arquivo de branch, então
# a decisão olha o disco, na pasta do comando (cwd do hook, "cd" literal antes e git -C).
function Test-DescarteGit([string]$texto, [string]$pasta, [string]$ferramenta) {
    if ($texto -notmatch 'git') { return $false }
    $limpo = $texto -replace '[\\`]\r?\n', ' ' -replace '[\d&*]?>{1,2}\s*(&\d|[^\s;&|()<>]+)', ' '    # continuação de linha e redirecionamento
    $segmentos = New-Object Collections.ArrayList
    $atual = New-Object Collections.Generic.List[string]
    foreach ($m in [regex]::Matches($limpo, '(?<sep>[;&|()\r\n]+)|(?<tok>("[^"]*"|''[^'']*''|[^\s;&|()"''])+)')) {
        if ($m.Groups['sep'].Success) {
            [void]$segmentos.Add($atual.ToArray())
            $atual = New-Object Collections.Generic.List[string]
            foreach ($c in $m.Value.ToCharArray()) { if ($c -in [char]'(', [char]')') { [void]$segmentos.Add([string[]]@("`0$c")) } }
        } else { $atual.Add(($m.Value -replace '["''`]', '')) }
    }
    [void]$segmentos.Add($atual.ToArray())

    $pilha = New-Object Collections.Stack    # no Bash, o cd dentro de ( ) não vale depois do parêntese; no PowerShell vale
    foreach ($seg in $segmentos) {
        $tokens = @($seg | Where-Object { $_ -and $_ -notin '{', '}' })
        if (-not $tokens.Count) { continue }
        if ($tokens[0] -ceq "`0(") { $pilha.Push($pasta); continue }
        if ($tokens[0] -ceq "`0)") {
            if ($pilha.Count) { $anterior = $pilha.Pop(); if ($ferramenta -ne 'PowerShell') { $pasta = $anterior } }
            continue
        }
        if ($tokens[0] -in 'cd', 'chdir', 'sl', 'Set-Location', 'pushd', 'Push-Location') {
            $destino = @($tokens | Select-Object -Skip 1 | Where-Object { $_ -notmatch '^-' }) | Select-Object -Last 1
            $pasta = Resolve-Pasta $pasta $destino
            continue
        }
        if ($tokens[0] -in 'popd', 'Pop-Location') { $pasta = ''; continue }

        $i = 0
        while ($i -lt $tokens.Count -and $tokens[$i] -notmatch '(^|[\\/])git(\.exe)?$') { $i++ }
        $porXargs = $i -gt 0 -and $i -lt $tokens.Count -and @($tokens[0..($i - 1)]) -contains 'xargs'
        $i++
        $onde = $pasta
        while ($i -lt $tokens.Count -and $tokens[$i] -match '^-') {
            if ($tokens[$i] -ceq '-C' -and $i + 1 -lt $tokens.Count) { $onde = Resolve-Pasta $onde $tokens[$i + 1]; $i += 2 }
            elseif ($tokens[$i] -cin '-c', '--git-dir', '--work-tree', '--namespace') { $i += 2 }
            else { $i++ }
        }
        if ($i -ge $tokens.Count) { continue }
        $sub = $tokens[$i] -replace '\\', ''
        if ($sub -cnotin 'checkout', 'switch') { continue }
        $resto = @($tokens | Select-Object -Skip ($i + 1))

        if ($sub -ceq 'switch') {
            foreach ($a in $resto) {
                if ($a -match '^#' -or $a -eq '--') { break }
                if ($a -cmatch '^--force$|^--di|^-[dmqt]*f') { return $true }    # --force-create (-C) não é --force
            }
            continue
        }

        if ($porXargs) { return $true }    # os nomes vêm da entrada: lista de arquivos
        $nomes = New-Object Collections.Generic.List[string]
        $cria = $false
        for ($k = 0; $k -lt $resto.Count; $k++) {
            $a = $resto[$k]
            if ($a -match '^#') { break }
            if ($a -eq '--') { if ($k + 1 -lt $resto.Count) { return $true }; break }
            if ($a -eq '-' -or $a -notmatch '^-') { $nomes.Add($a); continue }
            if ($a -cmatch '^--(f|pa|ou|th)|^-[dlmqt]*[fp23]') { return $true }    # --force, --patch, --pathspec-*, --ours, --theirs
            if ($a -cmatch '^--orphan|^-[dlmqt]*[bB]') { $cria = $true }
            elseif ($a -ceq '--conflict') { $k++ }
        }
        if ($cria -or -not $nomes.Count) { continue }
        if ($nomes.Count -gt 1) { return $true }    # git checkout HEAD arquivo, git checkout a.cs b.cs
        if ($nomes[0] -ne '-' -and (Test-NomeDeArquivo $onde $nomes[0])) { return $true }
    }
    return $false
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
if (Test-DescarteGit $comando $pastaAtual $ferramentaAtual) { Write-Confirmar 'git checkout/switch que descarta alteração sem commit' }
exit 0
