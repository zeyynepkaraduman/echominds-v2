# 🔐 Ortam Değişkenleri Kurulum Rehberi

Bu dosya, NADIA uygulaması için gerekli API anahtarlarının nasıl yapılandırılacağını açıklar.

## 📋 Gereksinimler

1. **Deepgram API Key**: [Deepgram](https://deepgram.com/) hesabından alınabilir
2. **ElevenLabs API Key** (Opsiyonel): [ElevenLabs](https://elevenlabs.io/) hesabından alınabilir

## 🚀 Kurulum Adımları

### 1. .env Dosyası Oluşturma

Proje kök dizinindeki `assets/` klasöründe `.env` dosyası oluşturun:

```bash
cd assets/
touch .env
```

### 2. API Anahtarlarını Ekleme

`.env` dosyasını bir metin editörü ile açın ve aşağıdaki formatı kullanarak API anahtarlarınızı ekleyin:

```env
# Deepgram API Configuration (ZORUNLU)
DEEPGRAM_API_KEY=3c6cb0fb7e129afc8ec4913f3d47c8508f9450c3

# ElevenLabs API Configuration (OPSIYONEL - Text-to-Speech için)
ELEVENLABS_API_KEY=your_elevenlabs_api_key_here
ELEVENLABS_VOICE_ID=your_voice_id_here
ELEVENLABS_STT_MODEL=scribe_v1

# Local TTS Server (OPSIYONEL)
# LOCAL_TTS_URL=http://localhost:8000/tts
```

### 3. Dosya Konumu

`.env` dosyası şu konumda olmalıdır:

```
speech-to-text/speech_to_text/assets/.env
```

### 4. Güvenlik Uyarısı

⚠️ **ÖNEMLİ**: `.env` dosyası `.gitignore` içinde saklanır ve asla GitHub'a commit edilmemelidir!

## 🔑 API Anahtarı Alma

### Deepgram API Key

1. [Deepgram](https://deepgram.com/) web sitesine gidin
2. Hesap oluşturun veya giriş yapın
3. Dashboard'dan "API Keys" bölümüne gidin
4. Yeni bir API key oluşturun
5. Key'i kopyalayıp `.env` dosyasına yapıştırın

### ElevenLabs API Key (Opsiyonel)

1. [ElevenLabs](https://elevenlabs.io/) web sitesine gidin
2. Hesap oluşturun veya giriş yapın
3. Profile ayarlarından API key alın
4. Voice ID'yi alın (TTS için gerekli)
5. Key'leri `.env` dosyasına ekleyin

## ✅ Doğrulama

Uygulamayı çalıştırdığınızda:

1. Deepgram API key doğru çalışmalı (ses kayıt sonrası transkripsiyon çalışmalı)
2. ElevenLabs API key varsa TTS çalışmalı ("Dinle" butonu çalışmalı)

## 🐛 Sorun Giderme

### API Key Çalışmıyor

- API key'in doğru kopyalandığından emin olun
- Boşluk veya özel karakterler olmamalı
- `.env` dosyasının doğru konumda olduğundan emin olun

### .env Dosyası Okunmuyor

- Dosyanın `assets/` klasöründe olduğundan emin olun
- Dosya adının `.env` olduğundan emin olun (`.env.txt` değil)
- Uygulamayı yeniden başlatın

## 📞 Yardım

Sorun yaşıyorsanız:
- GitHub Issues açın
- README.md dosyasını kontrol edin
- API sağlayıcılarının dokümantasyonlarını inceleyin

