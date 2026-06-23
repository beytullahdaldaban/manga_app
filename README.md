# Manga Okuyucu Uygulaması (EFC304 Final Projesi)

Bu proje EFC304 dersi final ödevi için geliştirilmiş bir manga okuma uygulamasıdır. Kullanıcıların internet üzerinden manga arayıp okuyabileceği sade bir mobil uygulama olarak tasarlanmıştır.

## Özellikler

- **Manga Listeleme:** MangaDex API kullanılarak popüler ve güncel mangalar ana sayfada gösterilir.
- **Arama ve Keşfet:** Kullanıcılar kategori seçerek veya doğrudan isimle arama yaparak istedikleri mangalara ulaşabilir.
- **Kaldığın Yerden Devam Et:** Okunan son bölüm cihaz hafızasına kaydedilir, böylece uygulamayı kapatıp açınca nerede kalındığı hatırlanır.
- **Tema Seçeneği:** Ayarlar sayfasından uygulamanın teması (karanlık/aydınlık) değiştirilebilir.

## Kullanılan Teknolojiler

- **Flutter & Dart:** Uygulamanın arayüzü ve temel mantığı için kullanıldı.
- **Cubit (BLoC):** Sayfalar arası veri iletimi ve state yönetimi için tercih edildi.
- **GoRouter:** Sayfa geçişleri ve alt menü yönlendirmeleri için eklendi.
- **SQLite / SharedPreferences:** Okuma geçmişini telefonda tutmak için kullanıldı.
- **MangaDex API:** Manga resimlerini ve bölüm bilgilerini internetten çekmek için bağlandı.

## Kurulum ve Çalıştırma

Projeyi kendi bilgisayarınızda çalıştırmak için:

1. Bilgisayarınızda Flutter'ın kurulu olduğundan emin olun.
2. Terminali açıp proje klasörüne gidin.
3. Gerekli kütüphaneleri indirmek için şu komutu çalıştırın:
   ```bash
   flutter pub get
   ```
4. Uygulamayı bir emülatörde veya telefonda başlatmak için:
   ```bash
   flutter run
   ```

## Hazırlayan Bilgileri

- **Öğrenci:** Beytullah Daldaban
- **Öğrenci No:** 23040101030
- **Ders:** EFC304
- **Ders Sorumlusu:** Yıldız Karadayı
- **Okul:** Topkapı Üniversitesi
