# Astrospore

[![Build](https://github.com/dadokkio/astrospore/actions/workflows/build.yml/badge.svg)](https://github.com/dadokkio/astrospore/actions/workflows/build.yml)

Gioco arcade per Android in cui l'astronauta si muove **inclinando il telefono**.
Toccando lo schermo spari plasma verso l'alto, e più inclini il telefono più la
parabola del colpo si allunga. Le spore aliene grandi si dividono in spore più
piccole. I colpi sono limitati (al massimo 5) e vanno recuperati da terra.

*A tilt-controlled space arcade game for Android, made with Flutter. You move by
tilting the phone and tap to throw plasma orbs at alien spores, which split when
hit. The game is in Italian.*

<p align="center"><img src="docs/gameplay.gif" alt="Una partita sul pianeta Tempestia" width="640"></p>

| Menu | Campagna |
| --- | --- |
| <img src="docs/menu.jpg" alt="Menu principale in orizzontale" width="420"> | <img src="docs/campaign.jpg" alt="Selezione dei livelli della campagna" width="420"> |

| Menu in verticale | Partita in verticale |
| --- | --- |
| <img src="docs/menu-portrait.jpg" alt="Menu principale in verticale" width="220"> | <img src="docs/gameplay-portrait.jpg" alt="Una partita su Magmara in verticale" width="220"> |

## Contenuto

- **Campagna**: 9 pianeti da 4 livelli ciascuno, e ogni pianeta ha il suo
  pericolo: suolo incandescente, vento, nebbia, ossigeno e mine, fenditure nel
  vuoto, ghiaccio e stalattiti, buio con spettri e fari, mutanti radioattivi.
- **Sopravvivenza**: ondate senza fine su un pianeta a scelta.
- **Cristalli**, tra power-up e malus: Furia solare, Cella extra, Gravità
  inversa, Buco nero, Supernova, Statua di stasi, Plasma adesivo e Sisma (per
  attivarlo si scuote il telefono).
- **Medaglie**: Destrezza (3 o più spore con un solo colpo), Coraggio, Precisione.
- **Classifica online**, opzionale, con Firebase.
- Si gioca in orizzontale o in verticale. Ci sono la calibrazione
  dell'inclinazione, i controlli touch in alternativa, tre livelli di difficoltà
  e la musica.

Il gioco non usa grafica esterna: tutto è disegnato a codice in
`lib/game/painter.dart`. Anche la musica è sintetizzata da uno script,
[`tool/make_music.py`](tool/make_music.py), e lo stesso vale per l'icona, fatta
da [`tool/make_icon.py`](tool/make_icon.py).

## Installare sul telefono

1. Apri la pagina [**Releases**](https://github.com/dadokkio/astrospore/releases/latest)
   dal telefono e scarica `app-release.apk`.
2. Aprilo. Android chiede di permettere al browser (o al file manager) di
   **installare app sconosciute**: consentilo per quell'app.
3. Installa. Le versioni successive si installano sopra la precedente e i
   progressi restano.

Serve Android 7.0 (API 24) o superiore. Al primo avvio vai in **Impostazioni** e
premi **Calibra** tenendo il telefono nella posizione in cui giochi. Se il
movimento va al contrario, attiva **Inverti inclinazione**.

## Compilare dai sorgenti

Requisiti:

- [Flutter](https://docs.flutter.dev/get-started/install) stable. La CI usa la
  versione 3.27.1, ma funzionano anche le più recenti.
- Android SDK e JDK 17, se vuoi generare l'APK. Il modo più semplice è
  installare Android Studio.

```bash
git clone https://github.com/dadokkio/astrospore.git
cd astrospore
flutter pub get
flutter test
```

Per provarlo:

```bash
flutter run            # sul telefono collegato via USB, con il debug USB attivo
flutter run -d chrome  # sul PC
```

Nel browser si gioca con la tastiera: frecce o A/D per muoversi, spazio o
freccia su per sparare, S per scuotere.

Per creare l'APK:

```bash
flutter build apk --release
# → build/app/outputs/flutter-apk/app-release.apk
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

Senza `android/key.properties` la build di release viene firmata con la chiave
di debug. Va bene per provarla, ma un APK firmato con un'altra chiave non può
aggiornare quello delle Release: prima va disinstallato.

### Firmare con la propria chiave

```bash
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias astrospore
```

Metti il keystore in `android/app/release.jks` e crea il file
`android/key.properties`:

```properties
storeFile=release.jks
storePassword=...
keyAlias=astrospore
keyPassword=...
```

Questi due file sono in `.gitignore` e non vanno mai committati. Conserva una
copia del keystore in un posto sicuro: se lo perdi, non potrai più pubblicare
aggiornamenti installabili sopra le versioni precedenti.

### Firebase (classifica online)

`lib/firebase_options.dart` e `android/app/google-services.json` puntano al
progetto Firebase di questo repository. Le chiavi che contengono sono
identificativi pubblici dell'app, non password: chiunque estrae un APK può
leggerle. La protezione dei dati sta nelle regole di Firestore in
[`firestore.rules`](firestore.rules).

Se fai un fork, collega il **tuo** progetto, altrimenti i punteggi finiscono
nella classifica di questo:

1. Crea un progetto su <https://console.firebase.google.com> e abilita
   **Authentication → Anonimo** e **Firestore Database**.
2. Rigenera la configurazione:

   ```bash
   npm install -g firebase-tools && firebase login
   dart pub global activate flutterfire_cli
   flutterfire configure --project <id-progetto> --platforms android,web
   ```

3. Pubblica le regole: `firebase deploy --only firestore:rules --project <id-progetto>`.

Se Firebase non è raggiungibile il gioco funziona offline, e la schermata
Classifica lo segnala.

## Build automatica (GitHub Actions)

Il workflow `.github/workflows/build.yml` parte a ogni push su `main` e a ogni
pull request:

1. `flutter analyze` e `flutter test`;
2. APK e AAB di release, scaricabili dagli *Artifacts* della run;
3. build web.

Quando pubblichi un tag `v*` (per esempio `git tag v1.0.0 && git push origin v1.0.0`),
l'APK e l'AAB vengono allegati a una **Release**.

Per firmare con una chiave stabile, imposta questi *repository secret* in
**Settings → Secrets and variables → Actions**:

| Secret | Valore |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64` | `base64 -w0 release.jks` |
| `ANDROID_KEYSTORE_PASSWORD` | password del keystore |
| `ANDROID_KEY_ALIAS` | alias della chiave (per esempio `astrospore`) |
| `ANDROID_KEY_PASSWORD` | password della chiave |
| `FIREBASE_OPTIONS_DART` | opzionale: `base64 -w0 lib/firebase_options.dart`, per sostituire la configurazione Firebase committata |

Senza questi secret la CI firma con una chiave di debug. Le pull request che
arrivano da un fork non ricevono mai i secret.

## Struttura

| Percorso | Contenuto |
| --- | --- |
| `lib/game/defs.dart` | costanti, pianeti, livelli (sequenza di comparsa delle spore), cristalli |
| `lib/game/engine.dart` | simulazione: fisica, collisioni, pericoli, punteggio |
| `lib/game/painter.dart` | grafica vettoriale e HUD |
| `lib/screens/` | menu, campagna, sopravvivenza, partita, medaglie, classifica, impostazioni |
| `lib/services/` | salvataggi, inclinazione, musica, classifica Firebase |
| `tool/` | script per rigenerare icona (`make_icon.py`, Pillow) e musica (`make_music.py`, numpy e ffmpeg) |
| `tool/render_gif_test.dart`, `tool/make_gif.sh` | GIF di gioco del README: un giocatore automatico gioca un livello e i fotogrammi vengono uniti con ffmpeg (`flutter test tool/render_gif_test.dart --dart-define=LEVEL=3-3 && tool/make_gif.sh`) |
| `docs/` | GIF e screenshot del README |
| `test/` | test del motore di gioco |

Per aggiungere un livello basta una riga in `defs.dart`:
`LevelDef('1-5', 'Nome', [_s(0, 2, .5), _s(6, 1, .2)])` fa comparire al secondo
0 una spora di taglia 2 al centro e al secondo 6 una spora di taglia 1 a sinistra.

## Licenza

[MIT](LICENSE): codice, grafica generata, icona e musica si possono usare,
modificare e ridistribuire liberamente, mantenendo l'avviso di copyright.
