@{
    # Esperado: Bloqueia (exit 2), Confirma (JSON "ask"), Libera (exit 0 sem saída).
    Casos = @(
        # --- Bloqueia: arquivos de segredo ---
        @{ Comando = 'cat .env'; Esperado = 'Bloqueia' }
        @{ Comando = 'echo .env'; Esperado = 'Bloqueia' }
        @{ Comando = 'type .env.local'; Esperado = 'Bloqueia' }
        @{ Comando = 'Get-Content .e""nv'; Esperado = 'Bloqueia' }
        @{ Comando = 'Get-Content .e`nv'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat prod.env'; Esperado = 'Bloqueia' }
        @{ Comando = 'git show HEAD:.env'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .env>x.txt'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .envrc'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat appsettings.Production.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat src/Api/appsettings.Staging.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'type appsettings.Local.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'type appsettings.Homologation.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat local.settings.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat cert.pfx'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat server.key'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat chave.pem'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat secrets/db.txt'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat my-secrets.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'dir $env:APPDATA\Microsoft\UserSecrets'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .git-credentials'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.claude/.credentials.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.claude.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.ssh/id_ed25519'; Esperado = 'Bloqueia' }
        @{ Comando = 'ls ~/.ssh'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.aws/credentials'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.kube/config'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.docker/config.json'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.config/gh/hosts.yml'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .npmrc'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat ~/.pgpass'; Esperado = 'Bloqueia' }

        # --- Confirma: configuração do Claude Code, comando escondido, rede, git destrutivo ---
        @{ Comando = 'cat ~/.claude/settings.json'; Esperado = 'Confirma' }
        @{ Comando = 'echo x > ~/.claude/hooks/bloquear-segredos.ps1'; Esperado = 'Confirma' }
        @{ Comando = 'Copy-Item x.md ~/.claude/CLAUDE.md'; Esperado = 'Confirma' }
        @{ Comando = 'cd .claude'; Esperado = 'Confirma' }
        @{ Comando = 'powershell -File scripts/merge-settings.ps1 -Confirmar abc123'; Esperado = 'Confirma' }
        @{ Comando = 'powershell -enc ZQBjAGgAbwA='; Esperado = 'Confirma' }
        @{ Comando = 'echo ZWNobw== | base64 -d'; Esperado = 'Confirma' }
        @{ Comando = '[Convert]::FromBase64String($x)'; Esperado = 'Confirma' }
        @{ Comando = '(New-Object Net.WebClient).DownloadString($u)'; Esperado = 'Confirma' }
        @{ Comando = 'printenv'; Esperado = 'Confirma' }
        @{ Comando = 'Get-ChildItem env:'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet user-secrets list'; Esperado = 'Confirma' }
        @{ Comando = 'cat web.config'; Esperado = 'Confirma' }
        @{ Comando = 'cat *.pem'; Esperado = 'Confirma' }
        @{ Comando = 'ls .cl*'; Esperado = 'Confirma' }
        @{ Comando = 'git push origin main'; Esperado = 'Confirma' }
        @{ Comando = 'git -C ../outro push'; Esperado = 'Confirma' }
        @{ Comando = 'npm test && git push'; Esperado = 'Confirma' }
        @{ Comando = 'git add . ; git commit -m "x"'; Esperado = 'Confirma' }
        @{ Comando = 'git fetch'; Esperado = 'Confirma' }
        @{ Comando = 'git pull --rebase'; Esperado = 'Confirma' }
        @{ Comando = 'git reset --hard HEAD~1'; Esperado = 'Confirma' }
        @{ Comando = 'git clean -fdx'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout -- src/a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout HEAD -- src/a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout .'; Esperado = 'Confirma' }
        @{ Comando = 'git restore src/a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git stash drop'; Esperado = 'Confirma' }
        @{ Comando = 'git branch -D feature'; Esperado = 'Confirma' }
        @{ Comando = 'git remote set-url origin x'; Esperado = 'Confirma' }
        @{ Comando = 'git -c core.x=y push'; Esperado = 'Confirma' }
        # Pular os hooks do Git (--no-verify, core.hooksPath) já cai nas regras de commit/push acima: travado por teste.
        @{ Comando = 'git commit --no-verify -m "x"'; Esperado = 'Confirma' }
        @{ Comando = 'git push --no-verify'; Esperado = 'Confirma' }
        @{ Comando = 'git -c core.hooksPath=/dev/null commit -m "x"'; Esperado = 'Confirma' }
        @{ Comando = 'git -C ../outro commit --no-verify -m "x"'; Esperado = 'Confirma' }

        # --- Libera: uso normal ---
        @{ Comando = 'git status'; Esperado = 'Libera' }
        @{ Comando = 'git status -sb'; Esperado = 'Libera' }
        @{ Comando = 'git diff --stat'; Esperado = 'Libera' }
        @{ Comando = 'git log --oneline -5 && git status'; Esperado = 'Libera' }
        @{ Comando = 'git checkout main'; Esperado = 'Libera' }
        @{ Comando = 'git branch -d feature'; Esperado = 'Libera' }
        @{ Comando = 'git worktree list'; Esperado = 'Libera' }
        @{ Comando = 'cat appsettings.json'; Esperado = 'Libera' }
        @{ Comando = 'cat src/Api/appsettings.Development.json'; Esperado = 'Libera' }
        @{ Comando = 'dotnet build'; Esperado = 'Libera' }
        @{ Comando = 'npm run build'; Esperado = 'Libera' }
        @{ Comando = 'grep -rn "process.env" src'; Esperado = 'Libera' }
        @{ Comando = 'Get-ChildItem *.cs -Recurse'; Esperado = 'Libera' }
        @{ Comando = 'ls src | sort'; Esperado = 'Libera' }
        @{ Comando = 'cat README.md'; Esperado = 'Libera' }
        @{ Comando = 'rg "Component" src/app'; Esperado = 'Libera' }
        # Falsos positivos corrigidos na evolução (medição da Fase 1).
        @{ Comando = 'cat .env.example'; Esperado = 'Libera' }
        @{ Comando = 'cp .env.sample .env.template'; Esperado = 'Libera' }
        @{ Comando = 'node -e "console.log(obj.key)"'; Esperado = 'Libera' }
        # Encadeamentos de rede/exclusão: cobertos pelas regras ask nativas, que dividem o comando
        # (https://code.claude.com/docs/en/permissions#compound-commands); o hook não duplica.
        @{ Comando = 'cd build && rm -rf out'; Esperado = 'Libera' }
        @{ Comando = 'ls; curl https://example.com'; Esperado = 'Libera' }
        @{ Comando = 'dir | Remove-Item'; Esperado = 'Libera' }

        # --- Bloqueia: limites das correções acima ---
        @{ Comando = 'cat .env.example.local'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .env.production'; Esperado = 'Bloqueia' }
        @{ Comando = 'type C:\certs\api.pfx'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat "keys/server.key"'; Esperado = 'Bloqueia' }

        # --- Revisão de segurança 2026-11-23: ponto final (o Windows ignora), abreviação de parâmetro, instalador, variável sensível ---
        @{ Comando = 'type .env.'; Esperado = 'Bloqueia' }
        @{ Comando = 'type .env..'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat chave.pem.'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat server.key.'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .env.example.'; Esperado = 'Libera' }
        @{ Comando = 'powershell -File scripts/merge-settings.ps1 -Conf abc123'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh scripts/instalar-arquivos.ps1 -Co abc123'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh -NoProfile -File install/instalar.ps1'; Esperado = 'Confirma' }
        @{ Comando = 'echo s | pwsh install/instalar.ps1'; Esperado = 'Confirma' }
        @{ Comando = 'powershell -File scripts/merge-settings.ps1 -DryRun'; Esperado = 'Libera' }
        @{ Comando = 'echo $env:GITHUB_TOKEN'; Esperado = 'Confirma' }
        @{ Comando = 'Write-Output $env:MY_API_KEY'; Esperado = 'Confirma' }
        @{ Comando = 'Get-Item env:DB_PASSWORD'; Esperado = 'Confirma' }
        @{ Comando = "[Environment]::GetEnvironmentVariable('X')"; Esperado = 'Confirma' }
        @{ Comando = 'cat /proc/self/environ'; Esperado = 'Confirma' }
        @{ Comando = 'echo $GH_TOKEN'; Esperado = 'Confirma' }
        @{ Comando = 'echo ${DB_PASSWORD}'; Esperado = 'Confirma' }
        @{ Comando = 'echo $env:APPDATA'; Esperado = 'Libera' }
        @{ Comando = 'echo $env:PATH'; Esperado = 'Libera' }
        @{ Comando = 'node -e "console.log(process.env.NODE_ENV)"'; Esperado = 'Libera' }
        # --- Docker e EF destrutivos, inclusive com opção global antes do subcomando (o ask por prefixo não pega) ---
        @{ Comando = 'docker compose down -v'; Esperado = 'Confirma' }
        @{ Comando = 'docker compose -f docker-compose.yml down -v'; Esperado = 'Confirma' }
        @{ Comando = 'docker compose -p x --profile dev down'; Esperado = 'Confirma' }
        @{ Comando = 'docker-compose -f x down -v'; Esperado = 'Confirma' }
        @{ Comando = 'docker --context x volume rm dados'; Esperado = 'Confirma' }
        @{ Comando = 'docker volume remove dados'; Esperado = 'Confirma' }
        @{ Comando = 'docker volume prune -f'; Esperado = 'Confirma' }
        @{ Comando = 'docker system prune -af'; Esperado = 'Confirma' }
        @{ Comando = 'cd api && docker compose down'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet ef database drop --force'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet ef --verbose database update'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet-ef database drop'; Esperado = 'Confirma' }
        @{ Comando = 'docker compose up -d'; Esperado = 'Libera' }
        @{ Comando = 'docker compose -f x ps'; Esperado = 'Libera' }
        @{ Comando = 'docker volume ls'; Esperado = 'Libera' }
        @{ Comando = 'docker ps -a'; Esperado = 'Libera' }
        @{ Comando = 'dotnet ef migrations list'; Esperado = 'Libera' }
        @{ Comando = 'dotnet ef migrations remove'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet ef migrations remove --force'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet ef -p Infra migrations remove'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet-ef migrations remove'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet ef migrations add NovaTabela'; Esperado = 'Libera' }
        @{ Comando = 'docker compose rm -fsv'; Esperado = 'Confirma' }
        @{ Comando = 'docker compose -f x rm -v'; Esperado = 'Confirma' }
        @{ Comando = 'docker-compose rm -v'; Esperado = 'Confirma' }
        @{ Comando = 'docker container prune -f'; Esperado = 'Confirma' }
        @{ Comando = 'docker rm -v api'; Esperado = 'Confirma' }
        @{ Comando = 'docker rm -fv api'; Esperado = 'Confirma' }
        @{ Comando = 'docker container rm --volumes api'; Esperado = 'Confirma' }
        @{ Comando = 'docker rm -f api'; Esperado = 'Libera' }
        @{ Comando = 'docker logs --verbose api'; Esperado = 'Libera' }
        # --- Código inline em outro PowerShell (a regra nativa Remove-Item não casa com pwsh -c "Remove-Item ...") ---
        @{ Comando = 'pwsh -c "Remove-Item -Recurse x"'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh -NoProfile -Command "Remove-Item x"'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh.exe -nop -c Get-Date'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh -cwa "Remove-Item $args" x'; Esperado = 'Confirma' }
        @{ Comando = 'powershell -NoProfile -ExecutionPolicy Bypass -Command "x"'; Esperado = 'Confirma' }
        @{ Comando = 'powershell /c "x"'; Esperado = 'Confirma' }
        @{ Comando = 'powershell "Remove-Item x"'; Esperado = 'Confirma' }
        @{ Comando = 'powershell.exe -NoProfile Remove-Item x -f y'; Esperado = 'Confirma' }
        @{ Comando = 'echo "Remove-Item x" | pwsh -c -'; Esperado = 'Confirma' }
        @{ Comando = 'cd x && pwsh -Command "y"'; Esperado = 'Confirma' }
        @{ Comando = 'pwsh -NoProfile -File scripts/build.ps1'; Esperado = 'Libera' }
        @{ Comando = 'pwsh scripts/build.ps1 -Config Release'; Esperado = 'Libera' }
        @{ Comando = 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1'; Esperado = 'Libera' }
        @{ Comando = 'powershell -f scripts/build.ps1'; Esperado = 'Libera' }
        @{ Comando = 'Invoke-Pester ./tests -Output Detailed'; Esperado = 'Libera' }
        # --- Barra invertida como escape do Bash (.e\nv = .env) ---
        @{ Comando = 'cat .e\nv'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat id_\rsa'; Esperado = 'Bloqueia' }
        @{ Comando = 'type C:\x\.en\v'; Esperado = 'Bloqueia' }
        @{ Comando = 'type C:\x\.env'; Esperado = 'Bloqueia' }
        @{ Comando = 'cat .\.env'; Esperado = 'Bloqueia' }
        @{ Comando = 'dir D:\dados\x\Documentos'; Esperado = 'Libera' }
        @{ Comando = 'echo a\nb'; Esperado = 'Libera' }
        # --- Publicação e infraestrutura, inclusive com opção antes do subcomando ---
        @{ Comando = 'docker push x/api:1'; Esperado = 'Confirma' }
        @{ Comando = 'docker --context x push api'; Esperado = 'Confirma' }
        @{ Comando = 'docker compose -f x push'; Esperado = 'Confirma' }
        @{ Comando = 'docker buildx build -t x --push .'; Esperado = 'Confirma' }
        @{ Comando = 'npm publish'; Esperado = 'Confirma' }
        @{ Comando = 'npm --workspace x publish'; Esperado = 'Confirma' }
        @{ Comando = 'pnpm -r publish'; Esperado = 'Confirma' }
        @{ Comando = 'yarn npm publish'; Esperado = 'Confirma' }
        @{ Comando = 'dotnet nuget push a.nupkg'; Esperado = 'Confirma' }
        @{ Comando = 'terraform apply'; Esperado = 'Confirma' }
        @{ Comando = 'terraform -chdir=infra destroy'; Esperado = 'Confirma' }
        @{ Comando = 'tofu apply'; Esperado = 'Confirma' }
        @{ Comando = 'terraform state rm x'; Esperado = 'Confirma' }
        @{ Comando = 'kubectl apply -f x.yml'; Esperado = 'Confirma' }
        @{ Comando = 'kubectl -n prod delete pod x'; Esperado = 'Confirma' }
        @{ Comando = 'kubectl rollout restart deploy/x'; Esperado = 'Confirma' }
        @{ Comando = 'helm -n x upgrade a b'; Esperado = 'Confirma' }
        @{ Comando = 'supabase db push'; Esperado = 'Confirma' }
        @{ Comando = 'npm run build && npm publish'; Esperado = 'Confirma' }
        @{ Comando = 'docker build -t x .'; Esperado = 'Libera' }
        @{ Comando = 'docker pull x'; Esperado = 'Libera' }
        @{ Comando = 'npm pack'; Esperado = 'Libera' }
        @{ Comando = 'dotnet publish -c Release'; Esperado = 'Libera' }
        @{ Comando = 'npm run build && dotnet publish'; Esperado = 'Libera' }
        @{ Comando = 'terraform plan'; Esperado = 'Libera' }
        @{ Comando = 'terraform -chdir=infra plan'; Esperado = 'Libera' }
        @{ Comando = 'terraform state list'; Esperado = 'Libera' }
        @{ Comando = 'kubectl get pods'; Esperado = 'Libera' }
        @{ Comando = 'kubectl -n prod logs x'; Esperado = 'Libera' }
        @{ Comando = 'kubectl rollout status deploy/x'; Esperado = 'Libera' }
        @{ Comando = 'helm list'; Esperado = 'Libera' }
        # --- Descarte com git checkout/switch, só pelo texto (sem cwd); com repositório real: bloquear-segredos.Tests.ps1 ---
        @{ Comando = 'git checkout src/a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout ./Dockerfile'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout HEAD Dockerfile'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout a.cs b.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout -q HEAD -- a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout "*.cs"'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout -f main'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout --force'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout --theirs a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout -p'; Esperado = 'Confirma' }
        @{ Comando = 'git diff --name-only | xargs git checkout'; Esperado = 'Confirma' }
        @{ Comando = 'cd $x && git checkout src/a.cs'; Esperado = 'Confirma' }
        @{ Comando = 'git switch -f main'; Esperado = 'Confirma' }
        @{ Comando = 'git switch -qf main'; Esperado = 'Confirma' }
        @{ Comando = 'git switch --force main'; Esperado = 'Confirma' }
        @{ Comando = 'git switch --discard-changes main'; Esperado = 'Confirma' }
        @{ Comando = 'git -C ../outro switch -f main'; Esperado = 'Confirma' }
        @{ Comando = 'git checkout feat/x'; Esperado = 'Libera' }
        @{ Comando = 'git checkout v1.0.11'; Esperado = 'Libera' }
        @{ Comando = 'git checkout -'; Esperado = 'Libera' }
        @{ Comando = 'git checkout HEAD~1'; Esperado = 'Libera' }
        @{ Comando = 'git checkout -b nova origin/main'; Esperado = 'Libera' }
        @{ Comando = 'git checkout -t origin/x'; Esperado = 'Libera' }
        @{ Comando = 'git checkout --detach'; Esperado = 'Libera' }
        @{ Comando = 'git checkout main 2>&1 | tail -3'; Esperado = 'Libera' }
        @{ Comando = 'git checkout main # volta'; Esperado = 'Libera' }
        @{ Comando = 'cd $x && git checkout main'; Esperado = 'Libera' }
        @{ Comando = 'git switch main'; Esperado = 'Libera' }
        @{ Comando = 'git switch -c nova'; Esperado = 'Libera' }
        @{ Comando = 'git switch -cfeature'; Esperado = 'Libera' }
        @{ Comando = 'git switch -'; Esperado = 'Libera' }
        @{ Comando = 'git switch --detach v1.0.11'; Esperado = 'Libera' }
    )
}
