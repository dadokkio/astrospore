# Astrospore

Gioco arcade per Android in cui ti muovi **inclinando il telefono** e tocchi lo
schermo per sparare plasma verso l'alto. Le spore aliene grandi si dividono in
spore più piccole; i colpi sono limitati (max 5) e vanno recuperati da terra.

- **Campagna**: 9 pianeti × 4 livelli, ognuno con un pericolo diverso (suolo
  incandescente, vento, nebbia, ossigeno e mine, fenditure nel vuoto, ghiaccio e
  stalattiti, buio con spettri e fari, mutanti radioattivi).
- **Sopravvivenza**: ondate infinite su un pianeta a scelta.
- **Cristalli** (power-up e malus): Furia solare, Cella extra, Gravità inversa,
  Buco nero, Supernova, Statua di stasi, Plasma adesivo, Sisma (si scuote il telefono).
- **Medaglie**: Destrezza (3+ spore con un colpo), Coraggio, Precisione.
- **Classifica online** opzionale con Firebase.

Fatto in Flutter, senza asset esterni: tutta la grafica è disegnata a codice in
`lib/game/painter.dart`.

## Sviluppo

```bash
flutter pub get
flutter test
flutter run            # su telefono collegato via USB
flutter run -d chrome  # su PC: frecce/A-D per muoversi, spazio per sparare, S per scuotere
```

Struttura:

| File | Contenuto |
| --- | --- |
| `lib/game/defs.dart` | costanti, pianeti, livelli (timeline di comparsa), cristalli |
| `lib/game/engine.dart` | simulazione: fisica, collisioni, pericoli, punteggio |
| `lib/game/painter.dart` | grafica vettoriale e HUD |
| `lib/screens/` | menu, campagna, sopravvivenza, partita, medaglie, classifica, impostazioni |
| `lib/services/` | salvataggi locali e classifica Firebase |

Per aggiungere un livello basta una riga in `defs.dart`:
`LevelDef('1-5', 'Nome', [_s(0, 2, .5), _s(6, 1, .2)])` = al secondo 0 una spora
di taglia 2 al centro, al secondo 6 una di taglia 1 a sinistra.

## Build automatica (GitHub Actions)

`.github/workflows/build.yml` a ogni push su `main` e a ogni PR:

1. `flutter analyze` + `flutter test`
2. APK e AAB di release (scaricabili dagli *Artifacts* della run)
3. build web

Creando un tag `v*` (es. `git tag v1.0.0 && git push --tags`) l'APK viene
allegato a una **Release** di GitHub, comodo da scaricare direttamente dal telefono.

### Secret opzionali

| Secret | A cosa serve |
| --- | --- |
| `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` | firma stabile: senza, ogni build usa una chiave debug diversa e per aggiornare bisogna disinstallare |
| `FIREBASE_OPTIONS_DART` | base64 di `lib/firebase_options.dart` generato da FlutterFire, per attivare la classifica online |

Creare il keystore:

```bash
keytool -genkey -v -keystore release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias astrospore
base64 -w0 release.jks   # → ANDROID_KEYSTORE_BASE64
```

## Classifica online (Firebase)

1. Crea un progetto su <https://console.firebase.google.com>, abilita
   **Authentication → Anonimo** e **Firestore**.
2. `dart pub global activate flutterfire_cli && flutterfire configure`
   (rigenera `lib/firebase_options.dart`).
3. Pubblica le regole: `firebase deploy --only firestore:rules` (file `firestore.rules`).
4. Per la CI: `base64 -w0 lib/firebase_options.dart` → secret `FIREBASE_OPTIONS_DART`.

Senza configurazione il gioco funziona offline e la schermata Classifica lo segnala.
