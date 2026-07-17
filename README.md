# 📚 Manga Okuyucu Uygulaması

MangaDex API üzerinden manga arayıp okuyabileceğiniz, okuma geçmişini cihazda saklayan bir Flutter mobil uygulaması.

## Özellikler

- **Manga Listeleme:** MangaDex API'den popüler ve güncel mangaları ana sayfada gösterir.
- **Arama ve Keşfet:** Kategoriye göre veya isimle arama yaparak manga bulma.
- **Kaldığın Yerden Devam Et:** Son okunan bölüm cihazda saklanır, uygulama kapatılıp açıldığında kaldığın yerden devam edersin.
- **Karanlık/Aydınlık Tema:** Ayarlar sayfasından tema değiştirme.

## Kullanılan Teknolojiler

- **Flutter & Dart** — uygulama arayüzü ve iş mantığı
- **Cubit (BLoC)** — sayfalar arası state yönetimi
- **GoRouter** — sayfa geçişleri ve yönlendirme
- **SQLite / SharedPreferences** — okuma geçmişinin cihazda saklanması
- **MangaDex API** — manga verisi ve bölüm görsellerinin çekilmesi

## Kurulum ve Çalıştırma

1. Bilgisayarınızda Flutter'ın kurulu olduğundan emin olun.
2. Terminali açıp proje klasörüne gidin.
3. Gerekli paketleri indirin:

```
flutter pub get
```

4. Uygulamayı başlatın:

```
flutter run
```

Derlenmiş bir APK için [Releases](https://github.com/beytullahdaldaban/manga_app/releases) sekmesine bakabilirsiniz.

## Geliştirici

Beytullah Daldaban — Topkapı Üniversitesi, EFC304 dersi final projesi olarak geliştirilmiştir.
