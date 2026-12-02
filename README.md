# mailnotif

Flutter-app (Android és iOS), ami egy beillesztett szöveget, főleg forráskódot kisebb darabokra vág, és a darabokat percenként egy-egy email-szerű értesítésként küldi el. Az értesítések előre be vannak ütemezve, ezért az app nem kell, hogy nyitva legyen.

## Működés

1. Beillesztesz egy szöveget (vagy a „Vágólapról" gombbal betöltöd).
2. Beállítod a feladó nevét, az értesítések közti időt (0,5–10 perc) és a darabok maximális hosszát (100–600 karakter, alapból 200).
3. Az **Indítás** gomb szétdarabolja a szöveget, és az összes értesítést beütemezi: az első kb. 2 másodperc múlva jön, a többi az időközönként.
4. A **Leállítás** gomb törli az összes függő értesítést.

Az értesítés címe `✉ 3/10 · <a darab első sora>`. Rá koppintva megnyílik az app, és az adott darab teljes szövege egy görgethető ablakban olvasható, akkor is, ha az app előtte zárva volt.

### Darabolás

A darabok sorokból állnak, legfeljebb 200 karakter és 6 sor egy darabban. Ha vágni kell, az algoritmus a kapcsos zárójelek mélysége szerint a legalacsonyabb pontot választja (a darab második felében), így a függvények és osztályok lehetőleg egyben maradnak. A behúzás és a sortörések megmaradnak, a túl hosszú sorokat szóköznél töri. Lásd: [`lib/chunker.dart`](lib/chunker.dart).

### Platformkülönbségek

| | Android | iOS |
|---|---|---|
| Ikon | boríték ikon | az app ikonja (értesítésenként nem cserélhető) |
| Hosszú szöveg | BigText, lehúzva az egész darab látszik | a rendszer csonkítja, ezért kicsik a darabok |
| Ütemezett értesítések | korlátlan jellegű | legfeljebb 64, a többit az app eldobja és jelzi |
| Pontosság | pontos riasztás engedély kell, nélküle késhetnek | – |

## Követelmények

- Flutter 3.x (Dart 3.3 vagy újabb)
- Android: Android SDK
- iOS: Mac és Xcode

## Fejlesztés

```bash
flutter pub get
flutter test      # a darabolás egységtesztjei
flutter run
```

## Build

### Android

```bash
flutter build apk --release
```

Az APK a `build/app/outputs/flutter-apk/app-release.apk` helyen lesz. Most debug kulccsal van aláírva, ez továbbküldéshez és oldalról telepítéshez elég.

### iOS

Mac-en kell buildelni.

Saját készülékre:

1. Nyisd meg az `ios/Runner.xcworkspace` fájlt Xcode-ban.
2. Runner → Signing & Capabilities: Automatically manage signing, a Team a saját Apple ID-d, és egyedi Bundle Identifier.
3. Kapcsold be a Developer Mode-ot a telefonon, majd futtasd: `flutter run --release`.

IPA továbbküldéshez (AltStore, Sideloadly):

```bash
flutter build ios --release --no-codesign
mkdir Payload && cp -r build/ios/iphoneos/Runner.app Payload/
zip -r mailnotif.ipa Payload
```

Az aláíratlan IPA-t az AltStore a telepítő saját Apple ID-jével írja alá. Ingyenes Apple ID-vel 7 naponta újra kell telepíteni, és legfeljebb 3 app lehet így a telefonon. Az Androidos APK iPhone-ra nem telepíthető.

## Ismert korlátok

- Csak a `{ }` szerkezetet veszi figyelembe a darabolásnál. Behúzás alapú nyelveknél (Python, YAML) egyszerűen sorhatárnál vág.
- A tördelt hosszú sor folytatása elveszíti a behúzását.
- Nincs saját app ikon, az alapértelmezett Flutter-ikon szerepel.
- Eszközön vagy emulátoron még nem lett kipróbálva, csak az egységtesztek és a `flutter analyze` futottak le.
- A szöveg csak beillesztéssel érkezhet, külső forrás (API, megosztás) nincs bekötve.
