<!--
SPDX-FileCopyrightText: 2026 IMFX TECH LTDA

SPDX-License-Identifier: AGPL-3.0-or-later
-->

# AGENTS.md — IMFxTech Chat

Instruções para agentes de código neste repositório. Foco em versão, release e publicação nas lojas.

## O que é este repositório

- App Flutter "IMFxTech Chat", fork do FluffyChat. O pacote Dart continua `name: fluffychat` no `pubspec.yaml`. Não renomeie.
- IDs: Android `com.neuramatech.chat` (desde 29/12/2026; a ficha antiga da Play, `com.imfxtech.chat`, foi abandonada); iOS `com.imfxtech.chat`, `com.imfxtech.chat.Share` e `com.imfxtech.chat.NotificationService`; macOS `com.imfxtech.chat`.
- O `matrix-dart-sdk` vem de um fork (ver a dependência `matrix` no `pubspec.yaml`). A versão do Flutter fica em `.tool_versions.yaml`.
- O repositório oficial é `neurama-organizacao/neurama-app` (desde 07/12/2026). PR, issue e release acontecem nele, e todo comando `gh` deste arquivo leva `-R neurama-organizacao/neurama-app`. Os secrets de publicação foram recriados nele com os mesmos nomes.
- `marcelofmatos/imfxtech-chat` e `neurama-organizacao/imfxtech-chat` estão arquivados (só leitura). As GitHub Releases v1.1.2 a v1.1.6 ficaram em `marcelofmatos/imfxtech-chat`. Não use nenhum dos dois.
- Nunca abra PR ou issue em `krille-chan/fluffychat` (upstream).

## Fonte da verdade

| Assunto | Fonte da verdade |
|---|---|
| Publicação (todas as plataformas) | `.github/workflows/release-and-build.yml` |
| Versão e build number | `scripts/bump_version.py`, chamado só pelo workflow |
| Versão atual | linha `version:` do `pubspec.yaml` (formato `X.Y.Z+B`) |
| Checagens de PR | `.github/workflows/integrate.yaml` |
| Notarização do DMG | `scripts/notarize-dmg.sh` |
| Notas de versão | `--generate-notes` da GitHub Release (não o `CHANGELOG.md`) |

Se um doc contradizer o workflow, vale o workflow. Avise a divergência no PR.

## Regras de PR

- Branch `tipo/slug` (ex.: `fix/notificacao-ios`, `ci/notarize-retry`, `docs/agents-md-publicacao`).
- Commits em Conventional Commits, descrição em português (`fix(macos): ...`, `ci(android): ...`, `docs: ...`). O CI checa o formato com `webiny/action-conventional-commits`.
- PR contra `main` de `neurama-organizacao/neurama-app`. Merge só por humano. O PR precisa passar no "Pull Request Workflow" (`integrate.yaml`), que não usa secrets.
- Antes de abrir o PR, rode localmente o que se aplica à mudança. Comandos tirados do job `code_tests` (o job tem mais checagens; na dúvida, leia o YAML):

```bash
reuse lint                                   # licença/SPDX (o CI usa fsfe/reuse-action)
./scripts/generate-locale-config.sh && git diff --exit-code
flutter pub get && git diff --exit-code pubspec.lock
dart format lib/ test/ --set-exit-if-changed
flutter analyze
flutter test
dart run dart_code_linter:metrics analyze lib --reporter=github
dart run dart_code_linter:metrics check-unused-code lib
dart run dart_code_linter:metrics check-unused-files lib
dart run dart_code_linter:metrics check-unused-l10n lib
dart run license_checker check-licenses -c licenses.yaml --problematic
```

- Arquivo novo precisa de cabeçalho SPDX. Para arquivo IMFX: `SPDX-FileCopyrightText: 2026 IMFX TECH LTDA` e `SPDX-License-Identifier: AGPL-3.0-or-later` (modelo em `docs/MACOS_RELEASE.md` ou `scripts/bump_version.py`). As pastas `android/`, `ios/`, `macos/`, `.github/` e outras já são cobertas pelo `REUSE.toml`.
- PR não altera a linha `version:` do `pubspec.yaml` nem o `snap/snapcraft.yaml`, e não cria tag. Sem segredo, dado de cliente ou dado pessoal em código, commit, PR ou issue.

## Automação de versão

- `python3 scripts/bump_version.py <patch|minor|major>` lê `version: X.Y.Z+B` do `pubspec.yaml`, sobe X, Y ou Z, soma 1 ao build number `B` sempre, grava o `pubspec.yaml` e a primeira linha `version:` do `snap/snapcraft.yaml` e imprime `X.Y.Z`. Não cria commit nem tag e não mexe no CHANGELOG.
- Quem chama é o job `bump-version` do workflow. Ele commita como `github-actions[bot]` com a mensagem `chore: bump version to X.Y.Z`, cria a tag `vX.Y.Z` e faz push da `main` e da tag.
- O build number `B` vira o `versionCode` do Android (via `flutter.versionCode` em `android/app/build.gradle.kts`) e o build do iOS e do macOS. As lojas rejeitam build number repetido. Por isso:
  - Nunca rode o script à mão para commitar. Nunca edite `version:` à mão. Nunca crie tag `v*` à mão. Nunca diminua nem reaproveite build number.
  - O comentário no topo do `pubspec.yaml` ("please also increase build number...") é herança do upstream. O script já faz isso.
- Qual bump escolher (decide o humano; o agente pode sugerir):
  - `patch`: só correções desde a última release.
  - `minor`: tem pelo menos uma feature nova (`feat:`), mesmo pequena.
  - `major`: só com pedido explícito do Marcelo.
- Para ver o que entra na próxima versão: `git fetch <remote> --tags` e `git log --oneline v1.1.6..<remote>/main`, onde `<remote>` é o remote que aponta para `neurama-organizacao/neurama-app` (no clone local costuma ser `origin`) (troque `v1.1.6` pela última tag IMFxTech).

## Como publicar (só com pedido explícito de humano)

- Único caminho: workflow "Release and Build" (`.github/workflows/release-and-build.yml`), gatilho `workflow_dispatch`, input `bump` (`patch`, `minor` ou `major`; padrão `patch`). Pela interface: Actions → Release and Build → Run workflow → branch `main` → escolher `bump`.
- Pré-condições: o que vai sair já está mergeado na `main`; o último "Pull Request Workflow" da `main` está verde; não há outro run do "Release and Build" em andamento (o `concurrency` enfileira, não cancela).
- Pela CLI:

```bash
gh workflow run release-and-build.yml -R neurama-organizacao/neurama-app --ref main -f bump=patch
```

- Sempre `--ref main`. O job `bump-version` faz `git push origin HEAD:main`: disparado de outra branch, empurraria código não revisado para a `main` ou falharia.

## O que cada job faz e para onde vai

| Job | Resultado | Destino |
|---|---|---|
| `bump-version` | commit `chore: bump version to X.Y.Z` e tag `vX.Y.Z` | `main` e tags do repo |
| `build-android` | APK e AAB assinados (os dois vão para a Release), com o `google-services.json` do secret `GOOGLE_SERVICES_JSON_BASE64` (sem ele, sai sem push via Firebase e com aviso `Firebase`) | Google Play, faixa `internal`, status `vars.PLAY_RELEASE_STATUS` ou `draft` se a variável não existir. Só sobe se `PLAY_STORE_JSON_KEY` existir. O step tem `continue-on-error`: falha vira só aviso |
| `build-ios` | IPA assinado (runner `xcode-27`) | TestFlight via `xcrun altool --upload-app --type ios`. Sem os secrets de iOS, gera IPA `-unsigned` e não envia |
| `build-macos` | DMG arm64 assinado com Developer ID e notarizado (`scripts/notarize-dmg.sh`). Sem os secrets de macOS, sai sem assinatura e com aviso | GitHub Release. Falha aqui não bloqueia a Release, ela sai sem o DMG |
| `build-macos-store` | `.pkg` assinado | App Store Connect (Mac App Store) via `xcrun altool --upload-app --type macos`. Fica fora da Release e não bloqueia nada. Sem os secrets, pula os passos e deixa aviso |
| `create-release` | `gh release create vX.Y.Z`, título "Neu App X.Y.Z", APK, AAB, IPA e DMG (se o macOS passou), notas automáticas | GitHub Releases de `neurama-organizacao/neurama-app`. Só roda se bump, Android e iOS passaram |
| `notify-release` | aviso "Novo release" com o link da GitHub Release e os títulos dos PRs que entraram (até 20), via `.github/workflows/matrix_notify.yaml` | Sala Matrix `MATRIX_RELEASE_ROOM_ID`. Só roda se `create-release` passou. Sem os secrets, pula com aviso. Falha aqui não afeta a Release, que já saiu |

- Não publica Windows, Linux, Snap, Docker, Web nem F-Droid. Nada usa fastlane.
- TestFlight e App Store Connect: o upload só entrega o build. Mandar para revisão da Apple e liberar para usuários é passo humano no App Store Connect.
- Google Play: a API só aceita upload depois que o primeiro AAB foi enviado à mão no Play Console. Enquanto o app não estiver publicado na Play, o status tem que ser `draft`. Trocar a variável `PLAY_RELEASE_STATUS` para `completed` é decisão humana.

## Acompanhar e conferir o resultado

```bash
gh run list -R neurama-organizacao/neurama-app --workflow release-and-build.yml -L 5
gh run watch <run-id> -R neurama-organizacao/neurama-app
gh run view <run-id> -R neurama-organizacao/neurama-app            # resumo e anotações (warnings)
gh run view <run-id> -R neurama-organizacao/neurama-app --log-failed
gh release view vX.Y.Z -R neurama-organizacao/neurama-app           # assets e notas
gh release list -R neurama-organizacao/neurama-app -L 5
```

A publicação está concluída quando:

1. Todos os jobs ficaram verdes, ou o que falhou foi só macOS e isso foi reportado.
2. A tag `vX.Y.Z` existe e a `main` tem o commit `chore: bump version to X.Y.Z`.
3. A Release tem `neu-app-X.Y.Z.apk`, `neu-app-X.Y.Z.aab`, o `.ipa` (assinado, sem `-unsigned`) e, se o macOS passou, `neu-app-X.Y.Z-macos.dmg`.
4. O `gh run view` não mostra o aviso `Google Play` ("Upload to Google Play failed"). Se mostrar, a Play não recebeu a versão, mesmo com o run verde. Reporte. O mesmo vale para o aviso `Firebase`: o Android saiu sem push.
5. O job `build-macos-store` terminou com o step "Upload to App Store Connect" executado (não pulado).
6. O humano recebeu o relato: versão, link do run, link da Release, o que foi para cada loja e o que ficou pendente (revisão Apple, Play).

## Secrets e variáveis

- Ficam em Settings → Secrets and variables → Actions de `neurama-organizacao/neurama-app`. Os repos antigos, arquivados, também têm uma cópia, que não deve ser usada.
- Android: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `PLAY_STORE_JSON_KEY`, `GOOGLE_SERVICES_JSON_BASE64` (`google-services.json` do projeto Firebase `imfxtech-chat`, com o app Android `com.neuramatech.chat`).
- Apple (API do App Store Connect, usada por iOS e macOS): `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT`.
- iOS: `IOS_CERTIFICATE_P12_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_APP_BASE64`, `IOS_PROVISIONING_PROFILE_SHARE_BASE64`, `IOS_PROVISIONING_PROFILE_NOTIFICATION_BASE64`, `IOS_TEAM_ID`.
- macOS DMG: `MACOS_CERTIFICATE_P12_BASE64`, `MACOS_CERTIFICATE_PASSWORD`. Mac App Store: `MACOS_APPSTORE_CERTIFICATE_P12_BASE64`, `MACOS_APPSTORE_CERTIFICATE_PASSWORD`, `MACOS_INSTALLER_CERTIFICATE_P12_BASE64`, `MACOS_INSTALLER_CERTIFICATE_PASSWORD`, `MACOS_PROVISIONING_PROFILE_STORE_BASE64`.
- Avisos no Matrix (`matrix_notify.yaml`): `MATRIX_HOMESERVER`, `MATRIX_ACCESS_TOKEN`, `MATRIX_ROOM_ID` (sala de issues e PRs novos) e `MATRIX_RELEASE_ROOM_ID` (sala de releases).
- Variável (não secret): `PLAY_RELEASE_STATUS`. Se não estiver definida, o status é `draft`.
- Nunca leia, imprima, decodifique, copie ou peça valor de secret. Nem em log de debug, nem para "testar".
- Não crie, troque ou apague secret ou variável. Se faltar ou expirar, diga qual nome e peça ao humano. Não adicione `echo`, `set -x` ou `cat` de arquivo de assinatura em workflow.
- Arquivos gerados no CI (`android/key.properties`, `android/app/imfxtech-chat-release.keystore`, `android/app/google-services.json`, `ios/ExportOptions.plist`, `.p12`, `.mobileprovision`, `.p8`) nunca vão para commit.

## Não use (órfãos do upstream)

Estes arquivos existem, mas nenhum workflow chama. Não use para publicar, não "conserte" para usar e não tome como referência de como o release funciona:

- `android/fastlane/` (`Fastfile`, `Appfile`) e `ios/fastlane/`.
- `fastlane/metadata`, symlink para `android/fastlane/metadata`, usado pelo F-Droid do upstream. Se alguém rodar o `supply` do fastlane com esse metadata, ele sobrescreve a ficha da Play com textos e imagens antigos.
- `scripts/release-ios-testflight.sh`, `scripts/build-ios.sh`, `scripts/build-macos.sh` (IDs `im.fluffychat`), `scripts/build-windows.ps1`, `scripts/prepare-android-release.sh`.
- `snap/snapcraft.yaml`, ainda com a marca FluffyChat (só a linha `version:` é mantida pelo bump). O `Dockerfile` é do upstream e não é publicado.
- `.github/workflows/main_deploy.yaml`: depende do secret `PAGES_DEPLOY_TOKEN`, que não está cadastrado no repo.

## Armadilhas conhecidas

- Até 25/11/2026 nenhum release rodou no repo oficial. No primeiro run, confira que o job `bump-version` conseguiu dar push na `main` e na tag (a org pode restringir a permissão de escrita do `GITHUB_TOKEN` ou proteger a `main`) e que os uploads usaram os secrets novos. Se falhar por permissão, avise o humano em vez de mexer no workflow.
- Não use `pull_request_target` em workflow: o GitHub bloqueia esse evento por padrão em repo público, e o run termina em `startup_failure`, sem job nem log. A mensagem real só aparece na página do run.
- Run verde não garante Play. Na v1.1.6 a Play respondeu "The app is suspended." e o upload falhou. Por causa do `continue-on-error`, o run ficou verde e só deixou um warning. Sempre leia os warnings do run.
- O repo tem cerca de 200 tags herdadas do upstream (`v1.2x`, `v2.x`), e `git tag | tail` mostra versões que não são do IMFxTech. Use `gh release list -R neurama-organizacao/neurama-app` (as releases até a v1.1.6 estão em `marcelofmatos/imfxtech-chat`) ou `git tag -l 'v1.1.*'` (ajuste ao major/minor atual).
- O `CHANGELOG.md` é do upstream (v2.9.x) e não tem entradas do IMFxTech. Não edite para release e não use como fonte. `README.md` e `CONTRIBUTING.md` são do upstream e não descrevem o release do IMFxTech.
- O cabeçalho do `release-and-build.yml` cita `docs/GOOGLE_PLAY_PUBLISHING.md`, que não existe.
- Depois do bump, a tag e o commit já estão na `main`. Se um build falhar depois disso, não dispare um novo run para "consertar" sem falar com o humano: um novo run gera outra versão. Reexecutar só os jobs falhos (`gh run rerun <run-id> --failed`) reaproveita a mesma tag, mas pode reenviar um build number que a loja já recebeu. Decisão humana.
- O build do iOS precisa do SDK do iOS 27 (Xcode 27+, exigido pela App Store a partir de abril de 2027 — `ITMS-90725`), disponível apenas em Apple Silicon (`xcode-27`). Os builds de macOS seguem em `macos-26-intel`. Não troque os runners sem motivo.
- A primeira notarização de um Developer ID novo pode levar horas. O script espera até 90 min; depois disso, o ID da submission sai no log.

## Quando falhar

- Diagnostique pelo `--log-failed`, explique a causa e reporte. Se for código ou workflow, proponha a correção em PR.
- Nunca contorne desligando assinatura, removendo upload, trocando `draft` por outro status, tirando `continue-on-error` de um lado e pondo em outro, ou pulando job.
- Se a causa for conta, certificado, perfil ou secret (expirado, suspenso, revogado), pare e avise o humano.

## Exige aprovação humana explícita

- Disparar o "Release and Build" (e escolher `patch`, `minor` ou `major`).
- Reexecutar jobs de um run de release.
- Criar, editar ou apagar release, tag, secret ou variável.
- Mudar `PLAY_RELEASE_STATUS`, a faixa da Play, o runner Apple ou qualquer passo de assinatura ou upload no `release-and-build.yml`.
- Qualquer ação no Play Console ou no App Store Connect (envio para revisão, liberação, ficha da loja).
- Mergear PR.

O agente nunca faz, mesmo com pedido vago:

- Rodar fastlane, `xcrun altool`, `notarytool` ou upload para lojas da própria máquina.
- `gh release create`, `git tag v*` ou `git push --tags` manuais.
- Apagar tag ou release, inclusive as herdadas do upstream.
- Force-push na `main`.

## Docs: quando ler

| Doc | Leia quando |
|---|---|
| `docs/ARQUITETURA-PUBLICACAO-IOS.md` | For mexer no job `build-ios`, nos perfis, nos bundles da extensão ou no upload ao TestFlight. Está atual. |
| `docs/MACOS_RELEASE.md` | For mexer no DMG, no Developer ID ou na notarização. A parte que diz que a Mac App Store não está implementada está desatualizada. |
| `docs/MACOS_APPSTORE_RELEASE.md` | For mexer no job `build-macos-store`. |
| `docs/IOS_RELEASE_SIGNING.md` | Só como histórico de como os secrets do iOS foram gerados. Está desatualizado: diz que não há secrets e que o upload é por fastlane. |
