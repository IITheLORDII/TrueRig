# TrueRig — PC, Telefon ve Akıllı Saat Performans Uygulaması

Google Play, App Store ve **web sitesi** için tek Flutter kod tabanı.
**PC, telefon ve akıllı saat** ayrı ayrı seçilip analiz edilir.

- **Uyumluluk:** soket, BIOS, RAM tipi/slot/hız, kasa–anakart, GPU boyu, soğutucu (soket/TDP/yükseklik), PSU watt ve 12V-2x6 konnektörü, iGPU kontrolü
- **Darboğaz:** CPU'nun besleyebildiği ve GPU'nun çizebildiği FPS'ten darboğaz yüzdesi; çözünürlük/ayar seçimi
- **Performans:** 13 oyun (CS2, Valorant, RDR2, Cyberpunk, GTA V, GTA VI projeksiyonu…), 10 profesyonel uygulama (SolidWorks, AutoCAD, Blender…), 16 yerel LLM (Qwen3, Llama, DeepSeek, Gemma, gpt-oss… Ollama/LM Studio token/sn)
- **Darboğazı azalt:** uyumlu yükseltmeleri "100 $ başına FPS" ile sıralar + ücretsiz ipuçları
- **Telefon:** ~105 iOS/Android model, 50+ SoC; darboğaz puanı, mobil oyun FPS'i (ilk/ısınınca, önerilen ayar), uygulama ve telefonda yapay zekâ; uygulama telefonun kendi modelini tanır
- **Akıllı saat:** ~35 model; telefonla uyumluluk (platform, OS sürümü, Samsung'a özel özellikler), akıcılık, pil, özellikler
- **Donanım algılama (web):** site açılınca izin istenir, tarayıcıdan ekran kartı + iş parçacığı + ekran okunur; Windows aracıyla işlemci, RAM ve anakart dahil tam algılama

## Yapı

```
app/                      Flutter uygulaması (Riverpod 3, go_router)
packages/perf_engine/     Saf Dart hesap motoru + seed katalog (offline)
```

## Çalıştırma

> ⚠️ Proje yolunda `'` karakteri (ör. `KULLANICI'S PC`) Dart test derleyicisini ve
> Android Gradle'ı bozuyor. Komutları **`C:\src\darbogaz`** junction'ı
> üzerinden çalıştır (aynı klasörü gösterir) ya da projeyi apostrofsuz bir
> yola taşı.

```bash
# Flutter 3.47.6 (CI de bu sürümü kullanır)
# Junction yoksa bir kez (cmd): mklink /J C:\src\darbogaz "<proje klasörü>"
cd C:/src/darbogaz/packages/perf_engine && dart pub get && dart test
cd C:/src/darbogaz/app && flutter pub get && flutter test
cd C:/src/darbogaz/app && flutter run
```

## Web sürümü ve donanım algılama

```bash
cd C:/src/darbogaz/app && flutter build web --release --pwa-strategy=none --csp --no-web-resources-cdn
```

`build/web` statik olarak herhangi bir yerde yayınlanabilir; site Ana
Sayfa ile açılır. `--csp` ve `--no-web-resources-cdn` gerekli: sayfadaki
içerik güvenlik politikası (CSP) yalnızca kendi sunucumuzdaki kodu çalıştırır.
`web/_headers` dosyası Netlify / Cloudflare Pages biçiminde güvenlik
başlıklarını (çerçeveye gömmeyi yasaklama, HSTS vb.) içerir; başka bir
sunucuda aynı başlıkları elle ekle.

**Tarayıcının verdiği bilgiler (izin istenip okunur):** ekran kartı adı
(WebGL), mantıksal iş parçacığı sayısı, ekran çözünürlüğü. Tarayıcılar
işlemci modelini, RAM'i ve anakartı hiçbir izinle vermez. Bu yüzden işlemci,
thread sayısına uyan adaylardan seçtirilir. Dizüstülerde tarayıcı çoğunlukla
tümleşik GPU'yu raporlar; ekran bunu algılayıp uyarır.

**Tam algılama:** `web/detect.ps1` (sitede `/detect.ps1`) yalnızca WMI'dan
okur (Win32_Processor, Win32_VideoController, Win32_PhysicalMemory,
Win32_BaseBoard). Sonucu base64url koda çevirip panoya kopyalar;
kullanıcı kodu sayfadaki kutuya yapıştırır. Araç kendiliğinden site açmaz.
`-Site https://<adres>` verilirse siteyi `#/detect?hw=<kod>` ile açar
(`#` sonrası sunucuya gitmez), `-Json` yalnızca JSON yazdırır.

## Android sürüm imzası

Sürüm derlemesi `app/android/key.properties` dosyasındaki anahtarla imzalanır
(git'e girmez). Dosya yoksa derleme uyarı verip debug anahtarı kullanır; o
APK yayınlanmamalıdır. Bir kez anahtar oluştur ve güvenli bir yerde yedekle:

```bash
keytool -genkey -v -keystore C:/src/truerig-release.jks -keyalg RSA -keysize 2048 -validity 10000 -alias truerig
```

`app/android/key.properties`:

```properties
storeFile=C:/src/truerig-release.jks
storePassword=<şifre>
keyAlias=truerig
keyPassword=<şifre>
```

## Tahmin modeli

Referans platform: Ryzen 7 7800X3D + RTX 4090, Ultra. Her oyun için
`cpuRefFps` ve çözünürlük başına `gpuRefFps` kalibre edilir; sistemin FPS'i
CPU ve GPU limitlerinin yumuşak minimumudur. Darboğaz % = `1 − min/max`.
LLM hızı = bellek bant genişliği / token başına okunan bayt (MoE'de aktif
parametre). Değerler ölçüm değil, tahmindir.

## Yayın öncesi veri kontrolü

- `app/lib/core/money.dart`: `kUsdTry` ve `kUsdTryDate` (TCMB satış kuru)
- `packages/perf_engine/lib/src/data/`: `refPriceUsd` liste fiyatları, yeni
  işlemci, ekran kartı, telefon ve saatler
- `advisor/purchase_advisor.dart`: `kLaptopTierUsd` ve önerilen parça listeleri

## Yol haritası

- [x] Faz 0–3: iskelet, motor (TDD), Kur/Analiz/Performans ekranları, yükseltme önerileri
- [x] Web sürümü + tarayıcı / Windows aracı ile donanım algılama
- [x] v2: PC / Telefon / Saat, kompakt 4 sekmeli arayüz, genişletilmiş katalog (100+ CPU, 90+ GPU, genel anakart/RAM/PSU sınıfları)
- [ ] Faz 5: Google/Apple ile giriş, build kaydet/paylaş, Pro (RevenueCat), AdMob
- [ ] Faz 6: ikon/splash, gizlilik politikası (KVKK), mağaza formları, TestFlight / Play iç test
