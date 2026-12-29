<!--
SPDX-FileCopyrightText: 2019-Present Christian Kußowski
SPDX-FileCopyrightText: 2019-Present Contributors to FluffyChat
SPDX-FileCopyrightText: 2026 IMFX TECH LTDA

SPDX-License-Identifier: AGPL-3.0-or-later
-->

# Neu App

Mensageiro [Matrix](https://matrix.org) da Neurama, feito em [Flutter](https://flutter.dev). É um fork do [FluffyChat](https://github.com/krille-chan/fluffychat) com a identidade visual Neurama, tradução PT-BR completa e configuração para os servidores da Neurama/IMFxTech.

Roda em Android, iOS/iPadOS, macOS, Linux, Windows e Web. É publicado na **Google Play**, na **App Store** (TestFlight), na **Mac App Store** e como `.dmg` notarizado.

| | |
|---|---|
| Repositório oficial | `neurama-organizacao/neurama-app` (desde 07/12/2026) |
| Nome exibido | Neu App |
| Android | `com.neuramatech.chat` |
| iOS | `com.imfxtech.chat`, `com.imfxtech.chat.Share`, `com.imfxtech.chat.NotificationService` |
| macOS | `com.imfxtech.chat` |
| App Group | `group.com.imfxtech.chat` |
| Time Apple | `Q9FX293J5N` |
| Versão | linha `version:` do `pubspec.yaml` (`X.Y.Z+build`) |
| Flutter | `.tool_versions.yaml` |

> O Android passou a ser `com.neuramatech.chat` em 29/12/2026: a ficha antiga da Play (`com.imfxtech.chat`) ficou presa a versões rejeitadas e o nome de pacote não pode ser reaproveitado. iOS e macOS continuam `com.imfxtech.chat` de propósito, para manter as fichas da Apple e os certificados e profiles atuais. Os esquemas de deep link e SSO (`com.imfxtech.chat://`, `com.imfxtech.chat.auth`) e as chaves internas do Matrix não mudam. Não troque esses IDs.
>
> Os repos `marcelofmatos/imfxtech-chat` e `neurama-organizacao/imfxtech-chat` estão arquivados. As GitHub Releases até a v1.1.6 ficaram em `marcelofmatos/imfxtech-chat`.

## Arquitetura

```mermaid
flowchart LR
    subgraph Dispositivo["Dispositivo do usuário"]
        App["Neu App<br/>Flutter + matrix-dart-sdk"]
        NSE["Notification Service Extension<br/>iOS"]
        Share["Share Extension<br/>iOS"]
        App --- NSE
        App --- Share
    end

    subgraph Servidor["Servidor Matrix"]
        Synapse["Synapse<br/>homeserver"]
        Emojis["Sala de emojis<br/>#emojis"]
    end

    subgraph Push["Notificações push"]
        Sygnal["Sygnal<br/>push.imfxtech.com"]
        FCM["Firebase Cloud Messaging<br/>projeto imfxtech-chat"]
        APNs["Apple APNs"]
    end

    App -- "Client-Server API (HTTPS)" --> Synapse
    Synapse --- Emojis
    Synapse -- "push gateway" --> Sygnal
    Sygnal -- "service account" --> FCM
    FCM -- "Android" --> App
    FCM -- "chave APNs" --> APNs
    APNs -- "iOS" --> NSE
```

- O app conversa com o homeserver Matrix pela Client-Server API. Toda a criptografia ponta a ponta (vodozemac) roda no dispositivo.
- O push sai do Synapse e passa pelo Sygnal (`pushNotificationsGatewayUrl`) até o Firebase. O Firebase entrega no Android direto e no iOS via APNs.
- Os pacotes de emoji da sala do servidor ficam ativos por padrão (`defaultEmoteRoomAlias`, ver [docs/SALA_DE_EMOJIS.md](docs/SALA_DE_EMOJIS.md)).

### Configuração

Os valores padrão estão em `lib/config/setting_keys.dart` e `lib/config/app_config.dart`. Também dá para sobrescrevê-los assim:

- **Web:** servindo um `config.json` ao lado do app. O modelo é o [config.sample.json](config.sample.json), e só os valores que você quiser mudar precisam entrar.
- **Android/iOS (MDM):** as chaves gerenciadas ficam em `android/app/src/main/res/xml/app_restrictions.xml`.

## Fluxo de publicação

Publicar é **manual**: alguém dispara o workflow [`release-and-build.yml`](.github/workflows/release-and-build.yml) com o tipo de bump. O workflow é a fonte da verdade. Se algum doc o contradisser, vale o workflow.

```mermaid
flowchart TD
    Gatilho["workflow_dispatch<br/>bump = patch, minor ou major"] --> Bump["bump-version<br/>scripts/bump_version.py<br/>commit, tag vX.Y.Z, push na main"]

    Bump --> Android["build-android<br/>APK + AAB assinados"]
    Bump --> IOS["build-ios<br/>IPA assinado"]
    Bump --> Mac["build-macos<br/>.dmg Developer ID"]
    Bump --> MacStore["build-macos-store<br/>.pkg Mac App Store"]

    Android --> Play["Google Play<br/>track internal, draft"]
    IOS --> TF["TestFlight<br/>xcrun altool"]
    Mac --> Notary["Notarização Apple<br/>scripts/notarize-dmg.sh"]
    MacStore --> ASC["App Store Connect<br/>macOS"]

    Android --> Release["create-release<br/>GitHub Release Neu App X.Y.Z"]
    IOS --> Release
    Notary -. "opcional" .-> Release
```

1. **Disparar** (só com pedido explícito, ver [AGENTS.md](AGENTS.md)):

   ```bash
   gh run list -R neurama-organizacao/neurama-app -w release-and-build.yml -L 3   # nada em andamento?
   gh workflow run release-and-build.yml -R neurama-organizacao/neurama-app --ref main -f bump=patch
   ```

2. **`bump-version`** soma 1 ao build number sempre, e as lojas rejeitam build repetido. Por isso nunca edite `version:` nem crie tag `v*` à mão.
3. **Builds e uploads:**
   - O upload na Play é só aviso: se falhar, não bloqueia a release.
   - O `.dmg` não bloqueia a release.
   - O `.pkg` da Mac App Store fica só como artefato do run.
4. **`create-release`** anexa `neu-app-X.Y.Z.apk`, o `.ipa` e o `neu-app-X.Y.Z-macos.dmg`.
5. **Depois do CI** ainda falta mandar para revisão na App Store/Mac App Store e promover na Play Console. Esses passos são manuais.

### Secrets

Ficam em *Settings → Secrets and variables → Actions*. Cada passo só assina ou envia se os seus secrets existirem; sem eles, o build sai sem assinatura.

| Destino | Secrets |
|---|---|
| Android / Play | `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `PLAY_STORE_JSON_KEY` (e a variável opcional `PLAY_RELEASE_STATUS`, padrão `draft`) |
| API App Store Connect | `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_CONTENT` (`.p8` em base64) |
| iOS | `IOS_CERTIFICATE_P12_BASE64`, `IOS_CERTIFICATE_PASSWORD`, `IOS_PROVISIONING_PROFILE_{APP,SHARE,NOTIFICATION}_BASE64`, `IOS_TEAM_ID` |
| macOS `.dmg` | `MACOS_CERTIFICATE_P12_BASE64`, `MACOS_CERTIFICATE_PASSWORD` |
| Mac App Store | `MACOS_APPSTORE_CERTIFICATE_P12_BASE64`, `MACOS_APPSTORE_CERTIFICATE_PASSWORD`, `MACOS_INSTALLER_CERTIFICATE_P12_BASE64`, `MACOS_INSTALLER_CERTIFICATE_PASSWORD`, `MACOS_PROVISIONING_PROFILE_STORE_BASE64` |

Os certificados e profiles vencem entre **out/2027** (iOS) e **dez/2027** (Developer ID). Para gerar ou renovar, veja os docs abaixo. Nenhum arquivo de assinatura vai para o git.

### Docs de publicação

- [docs/ARQUITETURA-PUBLICACAO-IOS.md](docs/ARQUITETURA-PUBLICACAO-IOS.md): onde fica cada peça do iOS, com diagramas.
- [docs/IOS_RELEASE_SIGNING.md](docs/IOS_RELEASE_SIGNING.md): certificado, App IDs e provisioning profiles.
- [docs/MACOS_RELEASE.md](docs/MACOS_RELEASE.md): `.dmg` com Developer ID e notarização.
- [docs/MACOS_APPSTORE_RELEASE.md](docs/MACOS_APPSTORE_RELEASE.md): `.pkg` para a Mac App Store.
- [AGENTS.md](AGENTS.md): regras de versão, PR e publicação, armadilhas conhecidas.

## Desenvolvimento

Pré-requisitos:
- [Flutter](https://flutter.dev), na versão do `.tool_versions.yaml`;
- [Rust](https://www.rust-lang.org/tools/install), para o vodozemac;
- no iOS/macOS, Xcode.

```bash
git clone https://github.com/neurama-organizacao/neurama-app.git
cd neurama-app
flutter pub get
flutter run
```

- Web: `./scripts/prepare-web.sh && flutter build web --release`
- Linux: instale `libjsoncpp-dev libsecret-1-dev libwebkit2gtk-4.1-dev lld` e rode `flutter build linux --release`
- Builds de release assinados saem **só pelo CI**, a partir de `main`.

### Checagens de PR

O PR contra `main` precisa passar no [`integrate.yaml`](.github/workflows/integrate.yaml). Antes de abrir o PR, rode localmente:

```bash
reuse lint
dart format lib/ test/ --set-exit-if-changed
flutter analyze
flutter test
```

A lista completa está no job `code_tests` e no [AGENTS.md](AGENTS.md). Regras do PR:
- branch `tipo/slug`;
- commits em Conventional Commits, em português;
- arquivo novo com cabeçalho SPDX;
- merge só por humano.

### Testes de integração

Precisam de Docker (sobe um Synapse local):

```bash
./scripts/prepare_integration_test.sh
./scripts/run_integration_test.sh
```

## Licença e créditos

AGPL-3.0-or-later. As licenças de terceiros estão em [LICENSES/](LICENSES) e o mapeamento em [REUSE.toml](REUSE.toml). As fontes Nohemi e Red Hat são OFL-1.1.

Baseado no [FluffyChat](https://github.com/krille-chan/fluffychat), de Christian Kußowski e colaboradores. Agradecimentos ao projeto original, aos tradutores e à Matrix Foundation pelas [traduções de emoji](https://github.com/matrix-org/matrix-spec/blob/main/data-definitions/sas-emoji.json) da verificação (Apache-2.0).
