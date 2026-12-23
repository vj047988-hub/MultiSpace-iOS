# MultiSpace para iPhone 12 (iOS 17+ Nativo — Swift & SwiftUI)

Aplicativo iOS nativo desenvolvido em **Swift 5.9 + SwiftUI + MVVM + Apple Keychain + iOS 17+ `WKWebsiteDataStore(forIdentifier:)`**, focado no gerenciamento de instâncias isoladas da **Amazon Shopping** no **iPhone 12** sem modificar o aplicativo original da App Store.

---

## 1. Como funciona o isolamento real no iPhone 12 (sem truques nem modificação de IPA)

1. **Contêineres isolados oficiais do iOS 17+ (`WKWebsiteDataStore(forIdentifier: UUID)`)**:
   - Cada instância (`Amazon 01`, `Amazon 02`, `Amazon 03`, …) possui um `UUID` exclusivo vinculado a um `WKWebsiteDataStore` persistente gerenciado pelo próprio iOS.
   - Cookies, tokens de login, carrinho, LocalStorage, IndexedDB e cache ficam **100% isolados** entre as instâncias e **permanecem salvos** após fechar o app ou reiniciar o iPhone 12.
2. **Acesso direto ao app oficial nativo da Amazon**:
   - Botão dedicado detecta via `amzn://` se o aplicativo oficial da Amazon Shopping está instalado na App Store e permite abri-lo como conta nativa adicional sem alterar o binário original.
3. **Limpeza individual real**:
   - Limpar os dados de `Amazon 02` executa `WKWebsiteDataStore.remove(forIdentifier:)` exclusivamente nesse contêiner, mantendo `Amazon 01` e `Amazon 03` conectados.
4. **Armazenamento local seguro (Apple Keychain / Secure Enclave)**:
   - Nomes, cores, ícones e metadados das instâncias são gravados no Keychain do iPhone 12 (`kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly`).
5. **Atalhos na Tela de Início do iPhone 12**:
   - Suporte nativo a **App Intents** (`OpenSpaceInstanceIntent`) e deep link `multispace://open?id=<UUID>` integrados ao app **Atalhos** da Apple para fixar ícones diretos (`Amazon 01`, `Amazon 02`, `Amazon 03`) na Tela de Início.

---

## 2. Como gerar o `.ipa` e instalar no iPhone 12

> **Importante:** Compilar e assinar binários iOS (`.ipa`) exige **macOS + Xcode** (restrição da Apple). Este projeto inclui **duas opções prontas**, inclusive **sem precisar ter um Mac**:

### Opção A — Sem ter Mac (usando GitHub Actions macOS gratuito + AltStore / Sideloadly)
1. Suba a pasta `/home/antigravity/MultiSpace-iOS` para um repositório no seu GitHub.
2. O workflow [`.github/workflows/build-ios-ipa.yml`](.github/workflows/build-ios-ipa.yml) executará automaticamente em `macos-15`:
   - Gera o projeto com `xcodegen generate`
   - Executa todos os testes unitários (`xcodebuild test`) no Simulador iPhone
   - Compila o binário `arm64` Release para iPhone 12 e disponibiliza o artefato **`MultiSpace-iPhone12-unsigned.ipa`** na aba **Actions**.
3. Baixe `MultiSpace-iPhone12-unsigned.ipa` no seu PC (Windows ou Mac) e instale no **iPhone 12** via **Sideloadly** ou **AltStore** usando seu Apple ID gratuito.
4. No iPhone 12, vá em **Ajustes → Geral → Gestão de VPN e Dispositivo** e toque em **Confiar** no seu certificado de desenvolvedor.

### Opção B — Diretamente em um Mac com Xcode 15+
```bash
cd MultiSpace-iOS
brew install xcodegen
xcodegen generate
open MultiSpace.xcodeproj
```
1. Em **Signing & Capabilities**, selecione seu **Team** (Apple ID pessoal ou conta Apple Developer) e ajuste o `Bundle Identifier` se necessário (ex.: `com.seunome.multispace`).
2. Conecte o **iPhone 12** via cabo USB (com Modo Desenvolvedor habilitado em **Ajustes → Privacidade e Segurança → Modo Desenvolvedor**).
3. Selecione seu **iPhone 12** como destino e pressione **⌘R (Run)** para compilar, assinar e instalar diretamente no aparelho.
4. Para rodar os testes unitários no Xcode, pressione **⌘U**.

---

## 3. Como validar o isolamento real no iPhone 12

1. Abra o **MultiSpace** no iPhone 12 — `Amazon 01` e `Amazon 02` já vêm prontas (e você pode tocar em **Nova Amazon** para criar `Amazon 03`, `Amazon 04`, etc.).
2. Toque em **Abrir** em **Amazon 01** e faça login com sua **Conta Amazon A**.
3. Feche a aba, toque em **Abrir** em **Amazon 02** e faça login com sua **Conta Amazon B**.
4. Feche completamente o aplicativo MultiSpace (deslizando no seletor de apps) e abra-o novamente:
   - Confira em **Configurações e Isolamento** o número de contêineres persistentes ativos no iOS.
   - Reabra **Amazon 01** e **Amazon 02**: cada uma manterá sua própria conta logada sem interferência.
5. Teste **Limpar dados desta instância** em **Amazon 02** e confirme que **Amazon 01** continua conectada normalmente.
