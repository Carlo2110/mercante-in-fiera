# Sviluppo su un altro PC

Installa Git e Codex. Per una prima copia esegui in una cartella dedicata ai progetti:

```sh
git clone https://github.com/Carlo2110/mercante-in-fiera.git
cd mercante-in-fiera
```

Apri la cartella mercante-in-fiera in Codex e chiedi di riprendere da PROJECT_CONTEXT.md. Per copie già esistenti controlla git status e usa git pull --ff-only quando il lavoro locale è al sicuro. Prima di cambiare PC verifica che i commit da trasferire siano su GitHub.

## Sviluppo locale

Usa la versione Flutter indicata in .github/workflows/android.yml, Android Studio e Android SDK. Aggiungi flutter/bin al PATH. Esegui flutter doctor -v, verifica le licenze Android con flutter doctor --android-licenses e segui i comandi del README. Per i test Flutter non occorre il telefono. Prova il debug su un emulatore o un dispositivo distinto da quello con la release per evitare conflitti di firma.

## Pubblicazione

Per sviluppare non servono chiavi. Per aggiornare la release incrementa versione e codice in pubspec.yaml, controlla il workflow sul commit scelto e segui il README. La compilazione su GitHub permette di mantenere attive le protezioni di Windows se il compilatore locale è bloccato.

Recupera il PKCS#12 fuori dalla repo e la password dal gestore di password. Con il JDK di Android Studio nel PATH verifica il certificato in modalità interattiva:

```sh
keytool -J-Duser.language=en -list -keystore mercante.p12 -alias mercante
```

Confronta l’impronta SHA-256 con quella pubblica della v0.4.0:

```
A0:63:A2:6A:1F:1F:2D:0E:8C:95:47:32:09:79:0F:D9:E2:4D:8E:AF:59:56:61:B7:EF:59:E1:74:7F:1C:DC:C6
```

Usa apksigner dagli Android SDK Build Tools in una cartella privata con i file necessari. Digita la password al prompt, senza inserirla in comandi o chat.

```sh
apksigner sign --ks mercante.p12 --ks-key-alias mercante --out mercante-in-fiera.apk app-release.apk
apksigner verify --verbose --print-certs mercante-in-fiera.apk
```

Controlla di nuovo l’impronta prima della pubblicazione. Distribuisci solo mercante-in-fiera.apk come allegato della release. Verifica il download dal README.
