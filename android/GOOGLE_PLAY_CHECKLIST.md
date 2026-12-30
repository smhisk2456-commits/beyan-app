# Beyân - Google Play Yayın Kontrol Listesi

Bu projede Google Play teknik uyumluluğu için entegre edilenler ve mağaza panelinde tamamlanması gereken manuel adımlar aşağıdadır.

## Projede Hazır / Entegre Edilenler
- **Paket Adı (`applicationId`):** `com.smhisk60.beyan`
- **Minimum & Hedef SDK:** `minSdkVersion 23` (Google Mobile Ads / Play Services uyumlu), `compileSdk` ve `targetSdk` Flutter 3.50 üzerinden güncel API seviyesi.
- **Gradle & AGP Uyumu:** Gradle Wrapper `9.5.0`, AGP `9.1.1`, Kotlin `2.2.20` (`build.gradle` ve `settings.gradle` hizalı).
- **R8 / ProGuard (`android/app/proguard-rules.pro`):** Release derlemelerinde küçültme (`minifyEnabled` + `shrinkResources`) aktif; Flutter, WorkManager, `home_widget`, `flutter_local_notifications`, Gson ve AdMob sınıfları korunuyor.
- **Manifest Uyumluluğu:**
  - Google Play'in saat/takvim dışı uygulamalarda reddettiği `USE_EXACT_ALARM` izni kaldırıldı; yerine `SCHEDULE_EXACT_ALARM` kullanılıyor.
  - Kullanılmayan `FOREGROUND_SERVICE` izni kaldırıldı (API 34+ foregroundServiceType red riskini önler).
  - `INTERNET` izni açıkça tanımlandı.
  - `android:allowBackup="false"` (eski widget/bildirim tercihlerinin bozulmaması için).
  - `android:enableOnBackInvokedCallback="true"` (Android 13+/15 predictive back desteği).
  - Tüm Activity ve Receiver'larda `android:exported` açıkça tanımlı.
- **Gizlilik Politikası (`PRIVACY_POLICY.md`):** Android yerel bildirim servisi ve Android Reklam Kimliği (AAID) beyanı eklendi.
- **Açık Tema Açılış Ekranı:** `launch_background.xml`, `values/styles.xml` ve `values-v31/styles.xml` sıcak fildişi (`#F6F4EE`) olarak hizalandı.
- **Release İmzalama Desteği:** `android/key.properties` ve `android/app/upload-keystore.jks` varsa otomatik release imzalanır; yoksa CI debug-signed APK üretir.
- **Ezan Sesleri & Widget:** 8 makam `res/raw/` altında, `IslamicAppWidget` ve `WidgetUpdateWorker` hazır.
- **CI Workflow:** `.github/workflows/build_android.yml` (AAB ve APK artifact üretimi).

## Google Play Yayını Öncesi Manuel Yapılacaklar
1. **Gerçek Android AdMob App ID ve Birim ID'leri:**
   - AdMob panelinde `com.smhisk60.beyan` için Android uygulaması oluşturun.
   - `android/app/src/main/AndroidManifest.xml` içindeki `ca-app-pub-3940256099942544~3347511713` test App ID'sini gerçek ID ile değiştirin.
   - `lib/features/monetization/services/ad_service.dart` içindeki Android reklam birim ID'lerini güncelleyin.
2. **GitHub Actions Release İmzalama Secrets (Opsiyonel ama Önerilen):**
   - `ANDROID_KEYSTORE_BASE64`: `upload-keystore.jks` dosyasının base64 çıktısı.
   - `ANDROID_KEY_PROPERTIES`: `key.properties` içeriği.
   - Bu iki secret eklendiğinde CI otomatik imzalı **`.aab` (Google Play)** ve **`.apk`** üretir.
3. **Google Play Console Formları:**
   - **Gizlilik Politikası URL'si:** Mevcut canlı gizlilik politikası bağlantısını ekleyin.
   - **Veri Güvenliği (Data Safety):** Konum (yaklaşık/tam — sadece yerel vakit hesabı) ve AdMob reklam kimliği bildirimini girin.
   - **İçerik Derecelendirmesi (IARC):** 4+ / Herkes (offline İlmihal).
   - **Reklam İçeriyor mu?:** Evet (AdMob).
   - **Kapalı Test (Yeni Kişisel Hesaplar):** Google Play'in yeni kişisel geliştirici hesapları için istediği **12 test kullanıcısı / 14 gün** şartını tamamlayın.
4. **Mağaza Görselleri:**
   - 512x512 ikon: `android/app/src/main/res/playstore-icon.png` hazır.
   - 1024x500 Özellik Grafiği (Feature Graphic) ve en az 2 telefon ekran görüntüsü ekleyin.
