# 🧠 NADIA - İngilizce Telaffuz Uygulaması

NADIA, Flutter kullanılarak geliştirilen interaktif bir İngilizce telaffuz ve konuşma pratiği uygulamasıdır. Deepgram ve ElevenLabs API'leri entegre edilerek, kullanıcıların konuşmalarını gerçek zamanlı olarak analiz eder ve kelime bazlı puanlama yapar.

## ✨ Özellikler

### 🎯 Ana Özellikler

- **🎤 Gelişmiş Ses Tanıma**: Deepgram API ile yüksek doğrulukta konuşma-metin dönüşümü
- **📊 Kelime Bazlı Puanlama**: Her kelime için detaylı skor analizi ve performans takibi
- **🎬 Video Avatar**: İnteraktif avatar ile görsel geri bildirim
- **🗣️ Text-to-Speech**: ElevenLabs API ile doğal sesli telaffuz örnekleri
- **📈 Skor Sistemi**: Gerçek zamanlı kelime doğruluğu ve genel performans skoru
- **🎨 Modern UI**: Gradient renkler ve animasyonlu modern arayüz
- **📱 Çoklu Platform**: Android, iOS, Web ve Desktop desteği

### 🔍 Detaylı Özellikler

- **Kelime Karşılaştırma**: Söylenen kelimeler ile doğru cümleyi otomatik karşılaştırma
- **Akıllı Puanlama**:
  - ✅ Tam doğru: 100 puan
  - ⚠️ Kısmen doğru: 50 puan
  - ❌ Yanlış: 0 puan
- **Güven Skorları**: Deepgram'dan gelen confidence değerleri ile analiz
- **Otomatik Döngü**: Video avatar'ın idle durumda otomatik döngüde oynatılması

## 🚀 Hızlı Başlangıç

### Gereksinimler

- Flutter SDK (3.8.1 veya üzeri)
- Dart SDK
- Deepgram API Key ([Alın](https://deepgram.com/))
- ElevenLabs API Key ([Alın](https://elevenlabs.io/))

### Kurulum

1. **Depoyu klonlayın**
```bash
git clone https://github.com/zeyynepkaraduman/echominds.git
cd echominds/speech-to-text/speech_to_text
```

2. **Bağımlılıkları yükleyin**
```bash
flutter pub get
```

3. **API Anahtarlarını Yapılandırın**

`assets/.env` dosyası oluşturun (veya mevcut `.env` dosyasını düzenleyin):

```env
# Deepgram API Key
DEEPGRAM_API_KEY=your_deepgram_api_key_here

# ElevenLabs API Key (opsiyonel - TTS için)
ELEVENLABS_API_KEY=your_elevenlabs_api_key_here
ELEVENLABS_VOICE_ID=your_voice_id_here
ELEVENLABS_STT_MODEL=scribe_v1
```

⚠️ **Güvenlik Notu**: `.env` dosyası `.gitignore` içinde olmalı ve asla git'e commit edilmemelidir!

4. **Uygulamayı çalıştırın**

```bash
# Mobil için
flutter run

# Web için
flutter run -d chrome

# Belirli bir cihaz için
flutter devices
flutter run -d <device_id>
```

## 📁 Proje Yapısı

```
lib/
├── main.dart                 # Ana giriş noktası
├── ui/
│   └── home_page.dart       # Ana sayfa UI ve state yönetimi
├── services/
│   ├── deepgram_service.dart    # Deepgram API entegrasyonu
│   ├── elevenlabs_service.dart  # ElevenLabs API entegrasyonu
│   └── word_scorer.dart         # Kelime karşılaştırma ve puanlama
└── platform/
    ├── recorder.dart            # Ses kayıt arayüzü
    ├── recorder_io.dart         # Mobil/Desktop ses kayıt implementasyonu
    └── recorder_web.dart       # Web ses kayıt implementasyonu

assets/
├── .env                    # API anahtarları (git'e eklenmez)
├── nadia_idle.mp4         # Idle avatar videosu
└── nadia_first_sentence.mp4 # Örnek cümle videosu
```

## 🎮 Kullanım

### Temel Kullanım

1. **Cümle Seçimi**: Üst kısımdaki kaydırılabilir kartlardan pratik yapmak istediğiniz cümleyi seçin
2. **Telaffuz Dinleme**: "Dinle" butonuna tıklayarak doğru telaffuzu dinleyin
3. **Kayıt Yapma**: "Kaydet" butonuna tıklayın ve cümleyi söyleyin, "Stop" ile kaydı durdurun
4. **Skor Görüntüleme**: Kayıt sonrası otomatik olarak görüntülenen skor tablosunda:
   - Her kelime için söylenen vs. doğru kelime karşılaştırması
   - Kelime bazlı puanlar
   - Toplam skor ve yüzde

### Gelişmiş Özellikler

- **Avatar Video**: "Avatarı konuştur" butonu ile cümleyi avatarın video ile gösterimi
- **Ses Oynatma**: Kaydettiğiniz sesinizi "Sesimi Dinle" ile tekrar dinleyebilirsiniz
- **Otomatik Döngü**: Idle video otomatik olarak döngüde oynatılır

## 🔧 API Entegrasyonları

### Deepgram API

Konuşma-metin dönüşümü için Deepgram kullanılmaktadır:

```dart
// Kullanım örneği
final deepgramService = DeepgramService(apiKey: 'your_api_key');
final transcript = await deepgramService.speechBytesToText(
  bytes: audioBytes,
  mimeType: 'audio/mp4',
);
```

**Özellikler:**
- Yüksek doğrulukta transkripsiyon
- Kelime bazlı confidence skorları
- Gerçek zamanlı işleme

### ElevenLabs API

Text-to-Speech için ElevenLabs kullanılmaktadır:

```dart
// Kullanım örneği
final service = ElevenLabsService();
final audioBytes = await service.textToSpeech(text: 'Hello World');
```

## 🎨 UI Özellikleri

- **Modern Gradient Tasarım**: Pembe-mor tonlarında modern gradientler
- **Animasyonlu Kartlar**: Kaydırılabilir cümle kartları
- **Dinamik Skor Tablosu**: Renk kodlu skor gösterimi
  - 🟢 Yeşil: Tam doğru (100 puan)
  - 🟠 Turuncu: Kısmen doğru (50 puan)
  - 🔴 Kırmızı: Yanlış (0 puan)
- **Responsive Tasarım**: Tüm ekran boyutlarına uyumlu

## 📊 Skor Sistemi

Skor sistemi şu şekilde çalışır:

1. **Kelime Normalizasyonu**: Her kelime küçük harfe çevrilir ve noktalama işaretleri temizlenir
2. **Eşleşme Kontrolü**: 
   - Tam eşleşme → 100 puan
   - Benzerlik algoritması (Levenshtein distance) → 50 puan (eğer benzerlik > %70)
   - Yanlış eşleşme → 0 puan
3. **Toplam Skor**: Tüm kelime skorlarının toplamı
4. **Yüzde Hesaplama**: (Toplam Skor / Maksimum Skor) × 100

## 🛠️ Geliştirme

### Yeni Cümle Ekleme

`lib/ui/home_page.dart` dosyasındaki `sentences` listesine yeni cümleler ekleyebilirsiniz:

```dart
final List<String> sentences = [
  'I woke up early this morning',
  'Your new sentence here',
  // ...
];
```

### Video Dosyaları Ekleme

1. Video dosyasını `assets/` klasörüne ekleyin
2. `pubspec.yaml` dosyasına ekleyin:
```yaml
assets:
  - assets/your_video.mp4
```
3. `videoMap` içine ekleyin (home_page.dart)

### Platform Özel Ayarlar

#### Android

AndroidManifest.xml'de mikrofon izni gereklidir (otomatik eklenmiştir).

#### iOS

Info.plist'te mikrofon kullanım açıklaması gereklidir (otomatik eklenmiştir).

## 📦 Bağımlılıklar

Ana bağımlılıklar:

- `flutter`: SDK
- `http: ^1.5.0`: HTTP istekleri
- `record: ^6.1.2`: Ses kayıt
- `audioplayers: ^6.5.1`: Ses oynatma
- `video_player: ^2.8.1`: Video oynatma
- `permission_handler: ^12.0.1`: İzin yönetimi
- `flutter_dotenv: ^6.0.0`: Environment değişkenleri

## 🐛 Bilinen Sorunlar

- Web platformunda bazı tarayıcılarda ses kayıt formatı uyumsuzlukları olabilir
- iOS'ta ilk ses kayıt izni isteği gösterilmeyebilir (manuel olarak Settings'ten açılmalı)

## 🔒 Güvenlik

- ✅ API anahtarları `.env` dosyasında saklanır
- ✅ `.env` dosyası `.gitignore` içindedir
- ✅ Hassas bilgiler commit edilmez

## 🤝 Katkıda Bulunma

Katkılarınızı bekliyoruz! Lütfen:

1. Fork edin
2. Feature branch oluşturun (`git checkout -b feature/amazing-feature`)
3. Commit edin (`git commit -m 'Add amazing feature'`)
4. Push edin (`git push origin feature/amazing-feature`)
5. Pull Request açın

## 📄 Lisans

Bu proje açık kaynaklıdır ve MIT lisansı altında lisanslanmıştır.

## 👤 Yazar

**Zeynep Karaduman**

- GitHub: [@zeyynepkaraduman](https://github.com/zeyynepkaraduman)

## 🙏 Teşekkürler

- [Deepgram](https://deepgram.com/) - Gelişmiş Speech-to-Text API
- [ElevenLabs](https://elevenlabs.io/) - Doğal Text-to-Speech API
- [Flutter](https://flutter.dev/) - Güçlü UI framework

## 📞 İletişim

Sorularınız veya önerileriniz için:

- GitHub Issues: [Issue açın](https://github.com/zeyynepkaraduman/echominds/issues)
- Email: GitHub profilinden ulaşabilirsiniz

---

⭐ Bu projeyi beğendiyseniz yıldız vermeyi unutmayın!
