import WidgetKit
import SwiftUI
import ActivityKit
import Foundation
import Security

private let hhmm: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "tr_TR")
    f.dateFormat = "HH:mm"
    return f
}()

/// Asla ileriye doğru (kronometre gibi) saymayan, yalnızca geriye doğru (0:00'a kadar) sayan güvenli sayaç bileşeni.
struct BeyanCountdownTimerText: View {
    let startDate: Date
    let targetDate: Date

    var body: some View {
        let now = Date()
        let effectiveStart = min(startDate, now)
        if targetDate <= now {
            Text("00:00")
        } else if #available(iOSApplicationExtension 16.0, *) {
            Text(timerInterval: effectiveStart...targetDate, countsDown: true)
        } else {
            Text(targetDate, style: .timer)
        }
    }
}

// MARK: - Paylaşımlı Veri Köprüsü (Shared Keychain + App Group UserDefaults)

enum WidgetSharedStore {
    static let appGroupId = "group.com.smhisk60.beyan"
    private static let keychainService = "com.smhisk60.beyan.widget_bridge"
    private static let keychainAccount = "shared_widget_data"
    private static let accessGroup = "6ABRXTHFD8.com.smhisk60.beyan"

    private static func readKeychainDict(group: String?) -> [String: Any]? {
        var query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: keychainService,
            kSecAttrAccount as String: keychainAccount,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        if let g = group {
            query[kSecAttrAccessGroup as String] = g
        }
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess,
              let data = item as? Data,
              let dict = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] else {
            return nil
        }
        return dict
    }

    private static var keychainCache: [String: Any]? {
        readKeychainDict(group: accessGroup) ?? readKeychainDict(group: nil)
    }

    static func object(forKey key: String) -> Any? {
        if let dict = keychainCache, let val = dict[key], !(val is NSNull) {
            return val
        }
        if let defaults = UserDefaults(suiteName: appGroupId), let val = defaults.object(forKey: key) {
            return val
        }
        return UserDefaults.standard.object(forKey: key)
    }

    static func string(forKey key: String) -> String? {
        if let dict = keychainCache, let val = dict[key] {
            if let s = val as? String, !s.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                return s
            }
            if let n = val as? NSNumber {
                return n.stringValue
            }
        }
        if let val = UserDefaults(suiteName: appGroupId)?.string(forKey: key),
           !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return val
        }
        if let val = UserDefaults.standard.string(forKey: key),
           !val.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return val
        }
        return nil
    }

    static func bool(forKey key: String) -> Bool {
        if let dict = keychainCache, let val = dict[key] {
            if let b = val as? Bool { return b }
            if let n = val as? NSNumber { return n.boolValue }
            if let s = val as? String { return s == "true" || s == "1" }
        }
        if let defaults = UserDefaults(suiteName: appGroupId), defaults.object(forKey: key) != nil {
            return defaults.bool(forKey: key)
        }
        return UserDefaults.standard.bool(forKey: key)
    }

    static func integer(forKey key: String) -> Int {
        if let dict = keychainCache, let val = dict[key] {
            if let i = val as? Int { return i }
            if let n = val as? NSNumber { return n.intValue }
            if let s = val as? String, let i = Int(s) { return i }
        }
        if let defaults = UserDefaults(suiteName: appGroupId), defaults.object(forKey: key) != nil {
            return defaults.integer(forKey: key)
        }
        return UserDefaults.standard.integer(forKey: key)
    }

    static func double(forKey key: String) -> Double {
        if let dict = keychainCache, let val = dict[key] {
            if let d = val as? Double { return d }
            if let n = val as? NSNumber { return n.doubleValue }
            if let s = val as? String, let d = Double(s) { return d }
        }
        if let defaults = UserDefaults(suiteName: appGroupId), defaults.object(forKey: key) != nil {
            return defaults.double(forKey: key)
        }
        return UserDefaults.standard.double(forKey: key)
    }
}

// MARK: - Konum

enum WidgetLocation {
    private static let latKey = "beyan_widget_lat"
    private static let lngKey = "beyan_widget_lng"

    static func coordinate() -> (lat: Double, lng: Double) {
        if WidgetSharedStore.object(forKey: latKey) != nil {
            let lat = WidgetSharedStore.double(forKey: latKey)
            let lng = WidgetSharedStore.double(forKey: lngKey)
            if lat != 0 && lng != 0 {
                return (lat, lng)
            }
        }
        return (41.0082, 28.9784) // İstanbul
    }
}

// MARK: - Widget Görünüm ve Boyut Ayarları

enum WidgetSettings {
    static var textScale: CGFloat {
        let raw = (WidgetSharedStore.string(forKey: "widget_text_size") ?? "standard").lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        if raw == "small" || raw.contains("kucuk") || raw.contains("küçük") || raw == "k" {
            return 0.85
        }
        if raw == "large" || raw.contains("buyuk") || raw.contains("büyük") || raw == "b" {
            return 1.22
        }
        return 1.0
    }

    static var prayerStyle: String {
        WidgetSharedStore.string(forKey: "widget_prayer_style") ?? "detailed"
    }

    static var countdownStyle: String {
        WidgetSharedStore.string(forKey: "widget_countdown_style") ?? "timer_and_time"
    }

    static var hijriStyle: String {
        WidgetSharedStore.string(forKey: "widget_hijri_style") ?? "hijri_and_kandil"
    }

    static var hijriOffset: Int {
        if let str = WidgetSharedStore.string(forKey: "widget_hijri_offset"),
           let val = Int(str.replacingOccurrences(of: "+", with: "")) {
            return max(-2, min(2, val))
        }
        return max(-2, min(2, WidgetSharedStore.integer(forKey: "widget_hijri_offset")))
    }

    static var kerahetMinutes: Int {
        if let str = WidgetSharedStore.string(forKey: "widget_kerahet_minutes"),
           let val = Int(str), val >= 30 && val <= 65 {
            return val
        }
        let val = WidgetSharedStore.integer(forKey: "widget_kerahet_minutes")
        return (val >= 30 && val <= 65) ? val : 45
    }

    static var sunStyle: String {
        WidgetSharedStore.string(forKey: "widget_sun_style") ?? "full"
    }
}

// MARK: - Çok Dilli Yerelleştirme (WidgetLocalization - 8 Dil)

enum WidgetLocalization {
    static var currentLanguage: String {
        if let lang = WidgetSharedStore.string(forKey: "widget_app_language"), !lang.isEmpty {
            return lang
        }
        if let pref = Locale.preferredLanguages.first {
            let prefix = String(pref.prefix(2)).lowercased()
            let supported = ["tr", "en", "ar", "id", "fr", "ur", "de", "ru"]
            if supported.contains(prefix) { return prefix }
        }
        return "en"
    }

    static func prayerName(for kind: PrayerKind) -> String {
        let lang = currentLanguage
        switch lang {
        case "en":
            switch kind {
            case .imsak: return "Fajr"
            case .gunes: return "Sunrise"
            case .ogle: return "Dhuhr"
            case .ikindi: return "Asr"
            case .aksam: return "Maghrib"
            case .yatsi: return "Isha"
            }
        case "id":
            switch kind {
            case .imsak: return "Subuh"
            case .gunes: return "Terbit"
            case .ogle: return "Dzuhur"
            case .ikindi: return "Ashar"
            case .aksam: return "Maghrib"
            case .yatsi: return "Isya"
            }
        case "ar":
            switch kind {
            case .imsak: return "الفجر"
            case .gunes: return "الشروق"
            case .ogle: return "الظهر"
            case .ikindi: return "العصر"
            case .aksam: return "المغرب"
            case .yatsi: return "العشاء"
            }
        case "fr":
            switch kind {
            case .imsak: return "Fajr"
            case .gunes: return "Lever"
            case .ogle: return "Dhuhr"
            case .ikindi: return "Asr"
            case .aksam: return "Maghrib"
            case .yatsi: return "Isha"
            }
        case "ur":
            switch kind {
            case .imsak: return "فجر"
            case .gunes: return "طلوع آفتاب"
            case .ogle: return "ظہر"
            case .ikindi: return "عصر"
            case .aksam: return "مغرب"
            case .yatsi: return "عشاء"
            }
        case "de":
            switch kind {
            case .imsak: return "Fadschr"
            case .gunes: return "Sonnenaufgang"
            case .ogle: return "Dhuhr"
            case .ikindi: return "Asr"
            case .aksam: return "Maghrib"
            case .yatsi: return "Ischaa"
            }
        case "ru":
            switch kind {
            case .imsak: return "Фаджр"
            case .gunes: return "Восход"
            case .ogle: return "Зухр"
            case .ikindi: return "Аср"
            case .aksam: return "Магриб"
            case .yatsi: return "Иша"
            }
        default: // "tr"
            switch kind {
            case .imsak: return "İmsak"
            case .gunes: return "Güneş"
            case .ogle: return "Öğle"
            case .ikindi: return "İkindi"
            case .aksam: return "Akşam"
            case .yatsi: return "Yatsı"
            }
        }
    }

    static var nextPrayerTitle: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Next Prayer"
        case "id": return "Sholat Berikutnya"
        case "ar": return "الصلاة القادمة"
        case "fr": return "Prochaine Prière"
        case "ur": return "اگلی نماز"
        case "de": return "Nächstes Gebet"
        case "ru": return "Следующий намаз"
        default:   return "Sıradaki Namaz"
        }
    }

    static var countdownTitle: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Countdown"
        case "id": return "Hitung Mundur"
        case "ar": return "العد التنازلي"
        case "fr": return "Compte à Rebours"
        case "ur": return "الٹی گنتی"
        case "de": return "Countdown"
        case "ru": return "Обратный отсчет"
        default:   return "Geri Sayım"
        }
    }

    static func timeUntil(prayer: String) -> String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Until \(prayer):"
        case "id": return "Menuju \(prayer):"
        case "ar": return "المتبقي لـ \(prayer):"
        case "fr": return "Jusqu'à \(prayer):"
        case "ur": return "\(prayer) تک:"
        case "de": return "Bis \(prayer):"
        case "ru": return "До \(prayer):"
        default:   return "\(prayer) Vaktine Kalan:"
        }
    }

    static func targetPrayerHeader(for kind: PrayerKind) -> String {
        let lang = currentLanguage
        let name = prayerName(for: kind)
        switch lang {
        case "en": return "UNTIL \(name.uppercased())"
        case "id": return "MENUJU \(name.uppercased())"
        case "ar": return "حتى صلاة \(name)"
        case "fr": return "JUSQU'À \(name.uppercased())"
        case "de": return "BIS \(name.uppercased())"
        case "ru": return "ДО \(name.uppercased())"
        case "ur": return "\(name) تک"
        default:   return "\(name.uppercased()) VAKTİNE"
        }
    }

    static func prayerAdhanLabel(for kind: PrayerKind) -> String {
        let lang = currentLanguage
        let name = prayerName(for: kind)
        if kind == .gunes {
            switch lang {
            case "en": return "Sunrise"
            case "ar": return "شروق الشمس"
            case "id": return "Terbit Fajar"
            default:   return "Güneş Doğuşu"
            }
        }
        switch lang {
        case "en": return "\(name) Adhan"
        case "ar": return "أذان \(name)"
        case "id": return "Adzan \(name)"
        case "fr": return "Adhan de \(name)"
        case "de": return "\(name) Adhan"
        default:   return "\(name) Ezanı"
        }
    }

    static func prayerTimeLabel(prayer: String, time: String) -> String {
        let lang = currentLanguage
        switch lang {
        case "en": return "\(prayer) Time: \(time)"
        case "id": return "Waktu \(prayer): \(time)"
        case "ar": return "وقت \(prayer): \(time)"
        case "fr": return "Heure de \(prayer): \(time)"
        case "ur": return "\(prayer) کا وقت: \(time)"
        case "de": return "\(prayer) Zeit: \(time)"
        case "ru": return "Время \(prayer): \(time)"
        default:   return "\(prayer) Saati: \(time)"
        }
    }

    static var verseOfTheDay: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Verse of the Day"
        case "id": return "Ayat Hari Ini"
        case "ar": return "آية اليوم"
        case "fr": return "Verset du Jour"
        case "ur": return "آج کی آیت"
        case "de": return "Vers des Tages"
        case "ru": return "Аят Дня"
        default:   return "Günün Ayeti"
        }
    }

    static var verseOfTheDayLong: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Verse of the Day"
        case "id": return "Ayat Suci Hari Ini"
        case "ar": return "آية اليوم الكريمة"
        case "fr": return "Saint Verset du Jour"
        case "ur": return "آج کی مقدس آیت"
        case "de": return "Vers des Tages"
        case "ru": return "Священный Аят Дня"
        default:   return "Günün Ayet-i Kerimesi"
        }
    }

    static var hijriCalendar: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Hijri Calendar"
        case "id": return "Kalender Hijriah"
        case "ar": return "التقويم الهجري"
        case "fr": return "Calendrier Hégirien"
        case "ur": return "ہجری کیلنڈر"
        case "de": return "Hidschri-Kalender"
        case "ru": return "Хиджри Календарь"
        default:   return "Hicri Takvim"
        }
    }

    static var sunAndIshraq: String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Sunrise & Ishraq"
        case "id": return "Terbit & Isyraq"
        case "ar": return "الشروق والإشراق"
        case "fr": return "Lever du soleil & Ishraq"
        case "ur": return "طلوع و اشراق"
        case "de": return "Sonnenaufgang & Ischraq"
        case "ru": return "Восход и Ишрак"
        default:   return "Güneş & Kerâhet Vakti"
        }
    }

    static func sunInline(sunrise: String, ishraq: String) -> String {
        let lang = currentLanguage
        switch lang {
        case "en": return "☀️ Sunrise \(sunrise) • Ishraq \(ishraq)"
        case "id": return "☀️ Terbit \(sunrise) • Isyraq \(ishraq)"
        case "ar": return "☀️ الشروق \(sunrise) • الإشراق \(ishraq)"
        case "fr": return "☀️ Lever \(sunrise) • Ishraq \(ishraq)"
        case "ur": return "☀️ طلوع \(sunrise) • اشراق \(ishraq)"
        case "de": return "☀️ Sonnenaufgang \(sunrise) • Ischraq \(ishraq)"
        case "ru": return "☀️ Восход \(sunrise) • Ишрак \(ishraq)"
        default:   return "☀️ Güneş \(sunrise) • İşrak \(ishraq)"
        }
    }

    static func sunDetail(sunrise: String, ishraq: String) -> String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Sunrise: \(sunrise) • Ishraq: \(ishraq)"
        case "id": return "Terbit: \(sunrise) • Isyraq: \(ishraq)"
        case "ar": return "الشروق: \(sunrise) • الإشراق: \(ishraq)"
        case "fr": return "Lever: \(sunrise) • Ishraq: \(ishraq)"
        case "ur": return "طلوع: \(sunrise) • اشراق: \(ishraq)"
        case "de": return "Sonnenaufgang: \(sunrise) • Ischraq: \(ishraq)"
        case "ru": return "Восход: \(sunrise) • Ишрак: \(ishraq)"
        default:   return "Güneş: \(sunrise) • İşrak: \(ishraq)"
        }
    }

    static func duhaTime(ishraq: String) -> String {
        let lang = currentLanguage
        switch lang {
        case "en": return "Duha prayer starts: \(ishraq)"
        case "id": return "Mulai sholat Dhuha: \(ishraq)"
        case "ar": return "بداية صلاة الضحى: \(ishraq)"
        case "fr": return "Prière de Douha: \(ishraq)"
        case "ur": return "نماز چاشت کا وقت: \(ishraq)"
        case "de": return "Duha-Gebet ab: \(ishraq)"
        case "ru": return "Время намаза Духа: \(ishraq)"
        default:   return "Kerâhet çıkışı: \(ishraq) (Duhâ namazı)"
        }
    }

    static var fallbackVerse: (ref: String, text: String) {
        let lang = currentLanguage
        switch lang {
        case "en":
            return ("Al-Baqarah 2:153", "O you who have believed, seek help through patience and prayer. Indeed, Allah is with the patient.")
        case "id":
            return ("Al-Baqarah 2:153", "Wahai orang-orang yang beriman! Mohonlah pertolongan (kepada Allah) dengan sabar dan sholat. Sungguh, Allah beserta orang-orang yang sabar.")
        case "ar":
            return ("البقرة ٢:١٥٣", "يَا أَيُّهَا الَّذِينَ آمَنُوا اسْتَعِينُوا بِالصَّبْرِ وَالصَّلَاةِ ۚ إِنَّ اللَّهَ مَعَ الصَّابِرِينَ")
        case "fr":
            return ("Al-Baqarah 2:153", "Ô les croyants! Cherchez secours dans l'endurance et la prière. Car Allah est avec ceux qui sont endurants.")
        case "ur":
            return ("البقرۃ 2:153", "اے ایمان والو! صبر اور نماز سے مدد لو، بیشک اللہ صبر کرنے والوں کے ساتھ ہے۔")
        case "de":
            return ("Al-Baqarah 2:153", "O die ihr glaubt, sucht Hilfe in Geduld und Gebet! Gewiss, Allah ist mit den Standhaften.")
        case "ru":
            return ("Аль-Бакара 2:153", "О те, которые уверовали! Обратитесь за помощью к терпению и молитве. Воистину, Аллах — с терпеливыми.")
        default:
            return ("Bakara 2:153", "Ey iman edenler! Sabır ve namazla yardım dileyin. Şüphesiz Allah sabredenlerle beraberdir.")
        }
    }
}

// MARK: - Namaz Vakti Hesabı (Diyanet: Fecr 18°, İşa 17°, Hanefi ikindi)

enum PrayerKind: Int, CaseIterable {
    case imsak, gunes, ogle, ikindi, aksam, yatsi

    var name: String {
        return WidgetLocalization.prayerName(for: self)
    }

    var symbol: String {
        switch self {
        case .imsak: return "moon.haze.fill"
        case .gunes: return "sunrise.fill"
        case .ogle: return "sun.max.fill"
        case .ikindi: return "sun.min.fill"
        case .aksam: return "sunset.fill"
        case .yatsi: return "moon.stars.fill"
        }
    }
}

struct PrayerTime {
    let kind: PrayerKind
    let date: Date
}

private func dsin(_ d: Double) -> Double { sin(d * .pi / 180) }
private func dcos(_ d: Double) -> Double { cos(d * .pi / 180) }
private func dtan(_ d: Double) -> Double { tan(d * .pi / 180) }
private func darcsin(_ x: Double) -> Double { asin(x) * 180 / .pi }
private func darccos(_ x: Double) -> Double { acos(x) * 180 / .pi }
private func darctan2(_ y: Double, _ x: Double) -> Double { atan2(y, x) * 180 / .pi }
private func darccot(_ x: Double) -> Double { atan(1 / x) * 180 / .pi }
private func fixed(_ a: Double, _ b: Double) -> Double {
    let r = a - b * floor(a / b)
    return r < 0 ? r + b : r
}

struct PrayerCalculator {
    let lat: Double
    let lng: Double

    private func julian(_ year: Int, _ month: Int, _ day: Int) -> Double {
        var y = year
        var m = month
        if m <= 2 { y -= 1; m += 12 }
        let a = floor(Double(y) / 100)
        let b = 2 - a + floor(a / 4)
        return floor(365.25 * Double(y + 4716)) + floor(30.6001 * Double(m + 1)) + Double(day) + b - 1524.5
    }

    private func sunPosition(_ jd: Double) -> (decl: Double, eqt: Double) {
        let d = jd - 2451545.0
        let g = fixed(357.529 + 0.98560028 * d, 360)
        let q = fixed(280.459 + 0.98564736 * d, 360)
        let l = fixed(q + 1.915 * dsin(g) + 0.020 * dsin(2 * g), 360)
        let e = 23.439 - 0.00000036 * d
        let ra = darctan2(dcos(e) * dsin(l), dcos(l)) / 15
        let eqt = q / 15 - fixed(ra, 24)
        let decl = darcsin(dsin(e) * dsin(l))
        return (decl, eqt)
    }

    func times(for date: Date, timeZone: TimeZone) -> [PrayerTime] {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = timeZone
        let c = cal.dateComponents([.year, .month, .day], from: date)
        let jDate = julian(c.year ?? 2026, c.month ?? 1, c.day ?? 1) - lng / (15 * 24)
        let dayStart = cal.startOfDay(for: date)
        let tzOffset = Double(timeZone.secondsFromGMT(for: dayStart.addingTimeInterval(12 * 3600))) / 3600

        func midDay(_ t: Double) -> Double {
            fixed(12 - sunPosition(jDate + t).eqt, 24)
        }
        func sunAngleTime(_ angle: Double, _ t: Double, ccw: Bool) -> Double {
            let decl = sunPosition(jDate + t).decl
            let noon = midDay(t)
            let v = (-dsin(angle) - dsin(decl) * dsin(lat)) / (dcos(decl) * dcos(lat))
            let span = darccos(min(1, max(-1, v))) / 15
            return noon + (ccw ? -span : span)
        }
        func asrTime(_ factor: Double, _ t: Double) -> Double {
            let decl = sunPosition(jDate + t).decl
            let angle = -darccot(factor + dtan(abs(lat - decl)))
            return sunAngleTime(angle, t, ccw: false)
        }

        var t: [Double] = [5, 6, 12, 13, 18, 18]
        for _ in 0..<2 {
            let p = t.map { $0 / 24 }
            t = [
                sunAngleTime(18, p[0], ccw: true),     // İmsak
                sunAngleTime(0.833, p[1], ccw: true),  // Güneş
                midDay(p[2]),                          // Öğle
                asrTime(1, p[3]),                      // İkindi (Diyanet resmi Asr-ı Evvel standardı)
                sunAngleTime(0.833, p[4], ccw: false), // Akşam
                sunAngleTime(17, p[5], ccw: false)     // Yatsı
            ]
        }

        // Diyanet resmi takvim temkin düzeltmeleri (dakika - Diyanet ve Adhan ile tam uyumlu)
        let adjustments: [Double] = [0, -7, 5, 4, 7, 2]

        return PrayerKind.allCases.map { kind in
            let i = kind.rawValue
            let hours = t[i] + tzOffset - lng / 15
            var seconds = hours * 3600 + adjustments[i] * 60
            seconds = (seconds / 60).rounded() * 60
            return PrayerTime(kind: kind, date: dayStart.addingTimeInterval(seconds))
        }
    }
}

// MARK: - Namaz Vakti Widget'ı

struct PrayerScheduleItem: Codable {
    let kind: Int
    let epoch: Int
}

struct PrayerEntry: TimelineEntry {
    let date: Date
    let current: PrayerTime
    let next: PrayerTime
    let dayTimes: [PrayerTime]
}

struct PrayerProvider: TimelineProvider {
    private func calculatedSchedule(around now: Date) -> [PrayerTime] {
        let loc = WidgetLocation.coordinate()
        let calc = PrayerCalculator(lat: loc.lat, lng: loc.lng)
        var all: [PrayerTime] = []
        for offset in -1...3 {
            if let day = Calendar.current.date(byAdding: .day, value: offset, to: now) {
                all += calc.times(for: day, timeZone: TimeZone.current)
            }
        }
        return all.sorted { $0.date < $1.date }
    }

    private func schedule(around now: Date) -> [PrayerTime] {
        let fallback = calculatedSchedule(around: now)
        if let jsonStr = WidgetSharedStore.string(forKey: "widget_prayer_schedule_json"),
           let data = jsonStr.data(using: .utf8),
           let items = try? JSONDecoder().decode([PrayerScheduleItem].self, from: data),
           !items.isEmpty {
            let list = items.compactMap { item -> PrayerTime? in
                guard let kind = PrayerKind(rawValue: item.kind) else { return nil }
                return PrayerTime(kind: kind, date: Date(timeIntervalSince1970: TimeInterval(item.epoch)))
            }.sorted { $0.date < $1.date }

            // Önbellekteki JSON çizelgesi yalnızca şu andan en az 18 saat sonrasını kapsıyorsa kullan;
            // süresi geçmişse (kullanıcı uygulamayı birkaç gün açmadıysa) doğrudan canlı astronomik hesaba geç!
            if let lastDate = list.last?.date, lastDate > now.addingTimeInterval(18 * 3600) {
                var merged = list
                for f in fallback where f.date > lastDate {
                    merged.append(f)
                }
                return merged.sorted { $0.date < $1.date }
            }
        }

        return fallback
    }

    private func entry(at date: Date, in list: [PrayerTime]) -> PrayerEntry {
        let currentPrayer = list.last(where: { $0.date <= date }) ?? list.first ?? PrayerTime(kind: .imsak, date: date)
        let nextPrayer: PrayerTime = {
            if let found = list.first(where: { $0.date > date }) {
                return found
            }
            let extra = calculatedSchedule(around: date)
            return extra.first(where: { $0.date > date }) ?? PrayerTime(kind: .imsak, date: date.addingTimeInterval(3600))
        }()
        let refDate = nextPrayer.date
        let cal = Calendar.current
        var dayTimes = list.filter { cal.isDate($0.date, inSameDayAs: refDate) }
        if dayTimes.count < 6 {
            let loc = WidgetLocation.coordinate()
            let calc = PrayerCalculator(lat: loc.lat, lng: loc.lng)
            dayTimes = calc.times(for: refDate, timeZone: TimeZone.current)
        }
        return PrayerEntry(date: date, current: currentPrayer, next: nextPrayer, dayTimes: dayTimes)
    }

    func placeholder(in context: Context) -> PrayerEntry {
        let now = Date()
        return entry(at: now, in: schedule(around: now))
    }

    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        let now = Date()
        completion(entry(at: now, in: schedule(around: now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date()
        let list = schedule(around: now)
        var entries = [entry(at: now, in: list)]
        let limit = now.addingTimeInterval(48 * 3600)
        for p in list where p.date > now && p.date <= limit {
            entries.append(entry(at: p.date.addingTimeInterval(1), in: list))
        }
        // Vakit geçişlerinde ve 2 saatte bir timeline'ı tazele
        completion(Timeline(entries: entries, policy: .after(now.addingTimeInterval(2 * 3600))))
    }
}

struct PrayerRectangularView: View {
    let entry: PrayerEntry
    private var scale: CGFloat { WidgetSettings.textScale }
    private var style: String { WidgetSettings.prayerStyle }

    var body: some View {
        VStack(alignment: .leading, spacing: 1.5) {
            if style == "compact" {
                HStack(spacing: 4) {
                    Text(entry.current.kind.name)
                        .font(.system(size: 10.5 * scale, weight: .semibold))
                    Text(hhmm.string(from: entry.current.date))
                        .font(.system(size: 10.5 * scale, weight: .bold, design: .rounded))
                    Text("•")
                        .font(.system(size: 9 * scale, weight: .bold))
                        .opacity(0.5)
                    Text(entry.next.kind.name)
                        .font(.system(size: 10.5 * scale, weight: .semibold))
                    Text(hhmm.string(from: entry.next.date))
                        .font(.system(size: 10.5 * scale, weight: .bold, design: .rounded))
                }
                .foregroundColor(.white.opacity(0.90))
                .lineLimit(1)

                BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                    .font(.system(size: 25 * scale, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            } else {
                // 1. Satır: AKŞAM VAKTİNE (Tertemiz, emojiz, büyük harfli başlık)
                Text(WidgetLocalization.targetPrayerHeader(for: entry.next.kind))
                    .font(.system(size: 11.5 * scale, weight: .bold))
                    .tracking(0.8)
                    .foregroundColor(.white.opacity(0.95))
                    .lineLimit(1)

                // 2. Satır: 18:08 • Akşam Ezanı
                HStack(spacing: 5) {
                    Text(hhmm.string(from: entry.next.date))
                        .font(.system(size: 14 * scale, weight: .bold, design: .rounded))
                    Text("•")
                        .font(.system(size: 10 * scale, weight: .bold))
                        .opacity(0.55)
                    Text(WidgetLocalization.prayerAdhanLabel(for: entry.next.kind))
                        .font(.system(size: 12.5 * scale, weight: .medium))
                        .lineLimit(1)
                }
                .foregroundColor(.white.opacity(0.85))

                // 3. Satır: 58:38 (Büyük Canlı Geri Sayım Sayacı - Asla ileriye saymaz)
                BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                    .font(.system(size: 24 * scale, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.70)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetAccentable()
    }
}

struct PrayerCircularView: View {
    let entry: PrayerEntry

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: 0) {
                Image(systemName: entry.next.kind.symbol)
                    .font(.system(size: 13, weight: .semibold))
                Text(hhmm.string(from: entry.next.date))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
            }
            .padding(4)
        }
        .widgetAccentable()
    }
}

struct PrayerInlineView: View {
    let entry: PrayerEntry

    var body: some View {
        Label("\(entry.next.kind.name) \(hhmm.string(from: entry.next.date))",
              systemImage: entry.next.kind.symbol)
    }
}

struct BeyanLuxuryHomeBackground: View {
    private let goldLight = Color(red: 1.0, green: 0.90, blue: 0.58)
    private let goldMid   = Color(red: 0.85, green: 0.68, blue: 0.25)
    private let emeraldVibrant = Color(red: 0.04, green: 0.45, blue: 0.35)

    var body: some View {
        ZStack {
            // 1. Zengin Zümrüt & Derin Gece Yeşili Tuval (Ultra-lüks iOS 18/27 Derinliği)
            LinearGradient(
                colors: [
                    Color(red: 0.025, green: 0.18, blue: 0.14),
                    Color(red: 0.012, green: 0.10, blue: 0.08),
                    Color(red: 0.003, green: 0.045, blue: 0.038)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // 2. Sağ Üst Yumuşak Altın Nur Halesi (Ambient Golden Aura)
            RadialGradient(
                colors: [
                    goldMid.opacity(0.25),
                    goldMid.opacity(0.06),
                    Color.clear
                ],
                center: .topTrailing,
                startRadius: 0,
                endRadius: 180
            )

            // 3. Sol Alt Zümrüt Işıltısı (Ambient Emerald Aurora)
            RadialGradient(
                colors: [
                    emeraldVibrant.opacity(0.20),
                    emeraldVibrant.opacity(0.04),
                    Color.clear
                ],
                center: .bottomLeading,
                startRadius: 0,
                endRadius: 160
            )

            // 4. Selçuklu / İslami Geometrik Filigran (Derinlikte Saydamca Yüzen)
            GeometryReader { geo in
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(goldLight.opacity(0.045), lineWidth: 1.0)
                        .frame(width: 84, height: 84)
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(goldLight.opacity(0.045), lineWidth: 1.0)
                        .frame(width: 84, height: 84)
                        .rotationEffect(.degrees(45))
                    Circle()
                        .stroke(goldLight.opacity(0.035), lineWidth: 0.8)
                        .frame(width: 50, height: 50)
                }
                .position(x: geo.size.width - 24, y: 24)
            }

            // 5. Apple Yeni Nesil Cam Yüzey Işık Yansıması (Top Specular Glass Sheen)
            VStack {
                LinearGradient(
                    colors: [
                        Color.white.opacity(0.12),
                        Color.white.opacity(0.02),
                        Color.clear
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 42)
                Spacer()
            }
        }
    }
}

extension View {
    @ViewBuilder
    func beyanHomePadding(_ length: CGFloat = 13) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            // iOS 17+ containerBackground zaten ~16pt sistem kenar boşluğu uygular
            self.padding(0)
        } else {
            self.padding(length)
        }
    }

    @ViewBuilder
    func beyanWidgetBackground(for family: WidgetFamily) -> some View {
        if #available(iOSApplicationExtension 17.0, *) {
            self.containerBackground(for: .widget) {
                if family == .accessoryRectangular || family == .accessoryCircular || family == .accessoryInline {
                    Color.clear
                } else {
                    BeyanLuxuryHomeBackground()
                }
            }
        } else {
            if family == .accessoryRectangular || family == .accessoryCircular || family == .accessoryInline {
                self
            } else {
                self.background(BeyanLuxuryHomeBackground())
            }
        }
    }
}

// MARK: - Namaz Vakti Widget Görünümleri

struct BeyanAppLogoBadge: View {
    var size: CGFloat = 18
    var showTitle: Bool = true
    private let gold = Color(red: 1.0, green: 0.88, blue: 0.52)

    var body: some View {
        HStack(spacing: 5) {
            // Lüks Zümrüt & Altın Uygulama İkon Rozeti (Cam Efektli)
            ZStack {
                RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [
                                Color(red: 0.04, green: 0.38, blue: 0.30),
                                Color(red: 0.015, green: 0.18, blue: 0.14)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: size, height: size)
                    .overlay(
                        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        gold.opacity(0.85),
                                        gold.opacity(0.30)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.8
                            )
                    )
                    .shadow(color: gold.opacity(0.25), radius: 3, x: 0, y: 1)

                // Beyân 'ب' Kaligrafik Monogramı
                Text("ب")
                    .font(.system(size: size * 0.65, weight: .bold, design: .serif))
                    .foregroundColor(gold)
                    .offset(y: -size * 0.04)
            }

            if showTitle {
                Text("BEYÂN")
                    .font(.system(size: 10.5, weight: .black, design: .rounded))
                    .tracking(1.0)
                    .foregroundColor(gold)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .fixedSize(horizontal: true, vertical: false)
    }
}

struct PrayerSystemSmallView: View {
    let entry: PrayerEntry
    private let gold = Color(red: 1.0, green: 0.88, blue: 0.52)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // 1. Üst Başlık: Sol tarafta Lüks Beyân İkon Rozeti & Sağda Vakit İkonu
            HStack(alignment: .center) {
                BeyanAppLogoBadge(size: 18, showTitle: true)

                Spacer(minLength: 4)

                ZStack {
                    Circle()
                        .fill(Color.white.opacity(0.07))
                        .frame(width: 24, height: 24)
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [gold.opacity(0.55), Color.white.opacity(0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 0.75
                        )
                        .frame(width: 24, height: 24)
                    Image(systemName: entry.next.kind.symbol)
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundColor(gold)
                }
                .shadow(color: gold.opacity(0.15), radius: 3, x: 0, y: 1)
            }

            Spacer(minLength: 4)

            // 2. Orta: Sıradaki Vakit Başlığı & Büyük Saat
            VStack(alignment: .leading, spacing: 1) {
                Text(WidgetLocalization.nextPrayerTitle.uppercased())
                    .font(.system(size: 8.5, weight: .heavy, design: .rounded))
                    .tracking(1.0)
                    .foregroundColor(gold.opacity(0.80))
                    .lineLimit(1)

                HStack(alignment: .firstTextBaseline) {
                    Text(entry.next.kind.name)
                        .font(.system(size: 25, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Spacer(minLength: 2)

                    Text(hhmm.string(from: entry.next.date))
                        .font(.system(size: 18, weight: .black, design: .rounded))
                        .foregroundColor(gold)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 6)

            // 3. Alt: Canlı Geri Sayım Kapsülü (Frosted Glass Pill)
            HStack(spacing: 5) {
                Image(systemName: "timer")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(gold)
                BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                    .font(.system(size: 13.5, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 0)

                Text("kaldı")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundColor(.white.opacity(0.65))
            }
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(Color.white.opacity(0.08))
                    .overlay(
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [gold.opacity(0.45), Color.white.opacity(0.10)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.75
                            )
                    )
                    .shadow(color: Color.black.opacity(0.20), radius: 3, x: 0, y: 1)
            )
        }
        .beyanHomePadding()
    }
}

struct PrayerSystemMediumView: View {
    let entry: PrayerEntry
    private let gold = Color(red: 1.0, green: 0.88, blue: 0.52)

    var body: some View {
        HStack(spacing: 8) {
            // ── SOL KART: HERO SIRADAKİ VAKİT & DİNAMİK CANLI SAYAÇ (%52) ──
            VStack(alignment: .leading, spacing: 0) {
                // Logo & Canlı Durum
                HStack(spacing: 4) {
                    BeyanAppLogoBadge(size: 16, showTitle: true)
                    Spacer()
                    Circle()
                        .fill(Color(red: 0.20, green: 0.85, blue: 0.55))
                        .frame(width: 5.5, height: 5.5)
                        .shadow(color: Color(red: 0.20, green: 0.85, blue: 0.55), radius: 3)
                }

                Spacer(minLength: 3)

                // Sıradaki Vakit Başlığı
                Text(WidgetLocalization.nextPrayerTitle.uppercased())
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .tracking(0.9)
                    .foregroundColor(gold.opacity(0.85))

                // Vakit İsmi & Saati (Hero)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(entry.next.kind.name)
                        .font(.system(size: 23, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)

                    Text(hhmm.string(from: entry.next.date))
                        .font(.system(size: 18, weight: .heavy, design: .rounded))
                        .foregroundColor(gold)
                        .lineLimit(1)
                }

                Spacer(minLength: 5)

                // Canlı Geri Sayım Cam Kapsülü
                HStack(spacing: 4) {
                    Image(systemName: "timer")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(gold)
                    BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                        .font(.system(size: 12.5, weight: .black, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                    Text("kaldı")
                        .font(.system(size: 8.5, weight: .medium))
                        .foregroundColor(.white.opacity(0.65))
                }
                .padding(.horizontal, 7.5)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(
                            Capsule().strokeBorder(
                                LinearGradient(
                                    colors: [gold.opacity(0.45), Color.white.opacity(0.10)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.7
                            )
                        )
                )

                Spacer(minLength: 4)

                // Dinamik Vakit İlerleme Çubuğu
                GeometryReader { geo in
                    let progress = prayerProgress(current: entry.current.date, next: entry.next.date, now: entry.date)
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.10))
                            .frame(height: 3)
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [Color(red: 0.10, green: 0.65, blue: 0.45), gold],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: max(6, geo.size.width * CGFloat(progress)), height: 3)
                            .shadow(color: gold.opacity(0.35), radius: 2)
                    }
                }
                .frame(height: 3)
            }
            .padding(9)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.white.opacity(0.05))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.14), Color.white.opacity(0.03)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.6
                            )
                    )
            )

            // ── SAĞ KART: DİNAMİK VAKİTLER ÇİZELGESİ (%48) ──
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    Text("GÜNÜN VAKİTLERİ")
                        .font(.system(size: 7.5, weight: .black, design: .rounded))
                        .tracking(0.8)
                        .foregroundColor(gold.opacity(0.80))
                    Spacer()
                    Image(systemName: "sun.and.horizon.fill")
                        .font(.system(size: 8.5))
                        .foregroundColor(gold.opacity(0.70))
                }
                .padding(.bottom, 3)

                VStack(spacing: 1.5) {
                    ForEach(entry.dayTimes, id: \.kind.rawValue) { p in
                        let isNext = (p.kind == entry.next.kind)
                        HStack(spacing: 3.5) {
                            Image(systemName: p.kind.symbol)
                                .font(.system(size: 8, weight: isNext ? .bold : .medium))
                                .foregroundColor(isNext ? gold : .white.opacity(0.45))
                                .frame(width: 11)

                            Text(p.kind.name)
                                .font(.system(size: 9, weight: isNext ? .heavy : .medium))
                                .foregroundColor(isNext ? .white : .white.opacity(0.70))

                            Spacer(minLength: 2)

                            Text(hhmm.string(from: p.date))
                                .font(.system(size: 9.5, weight: isNext ? .black : .semibold, design: .rounded))
                                .foregroundColor(isNext ? gold : .white.opacity(0.85))
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(
                            isNext
                                ? AnyView(
                                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                                        .fill(
                                            LinearGradient(
                                                colors: [
                                                    Color(red: 0.04, green: 0.45, blue: 0.35),
                                                    Color(red: 0.02, green: 0.25, blue: 0.20)
                                                ],
                                                startPoint: .leading,
                                                endPoint: .trailing
                                            )
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 5, style: .continuous)
                                                .strokeBorder(gold.opacity(0.75), lineWidth: 0.6)
                                        )
                                )
                                : AnyView(Color.clear)
                        )
                    }
                }
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(Color.white.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(
                                LinearGradient(
                                    colors: [Color.white.opacity(0.12), Color.white.opacity(0.02)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 0.6
                            )
                    )
            )
        }
        .beyanHomePadding()
    }

    private func prayerProgress(current: Date, next: Date, now: Date) -> Double {
        let total = next.timeIntervalSince(current)
        guard total > 0 else { return 0.5 }
        let elapsed = now.timeIntervalSince(current)
        return min(max(elapsed / total, 0.0), 1.0)
    }
}

struct PrayerWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: PrayerEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular: PrayerCircularView(entry: entry)
            case .accessoryInline: PrayerInlineView(entry: entry)
            case .systemSmall: PrayerSystemSmallView(entry: entry)
            case .systemMedium: PrayerSystemMediumView(entry: entry)
            default: PrayerRectangularView(entry: entry)
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(URL(string: "beyan://prayer?homeWidget=true"))
    }
}

struct BeyanPrayerWidget: Widget {
    let kind = "BeyanPrayerWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerProvider()) { entry in
            PrayerWidgetView(entry: entry)
        }
        .configurationDisplayName("Namaz Vakti")
        .description("Şu anki vakit, sıradaki vakit ve canlı geri sayım.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

// MARK: - Ayet Widget'ı

struct VerseEntry: TimelineEntry {
    let date: Date
    let ref: String
    let text: String
}

struct DynamicVerseJsonItem: Codable {
    let ref: String
    let text: String
}

struct VerseProvider: TimelineProvider {
    private static func string(forKey key: String) -> String? {
        WidgetSharedStore.string(forKey: key)
    }

    private static func bool(forKey key: String) -> Bool {
        WidgetSharedStore.bool(forKey: key)
    }

    private static func int(forKey key: String) -> Int {
        WidgetSharedStore.integer(forKey: key)
    }

    private static func slotDuration() -> TimeInterval {
        let intervalStr = Self.string(forKey: "widget_refresh_interval") ?? "1h"
        switch intervalStr {
        case "15m": return 15 * 60
        case "30m": return 30 * 60
        case "1h":  return 60 * 60
        case "1d":  return 24 * 3600
        default:    return 60 * 60
        }
    }

    private static func loadDynamicVerses() -> [(ref: String, text: String)] {
        if let jsonString = Self.string(forKey: "widget_verses_json"),
           let data = jsonString.data(using: .utf8),
           let items = try? JSONDecoder().decode([DynamicVerseJsonItem].self, from: data),
           !items.isEmpty {
            return items.map { ($0.ref, $0.text) }
        }
        return []
    }

    private static func allVerses() -> [(ref: String, text: String)] {
        let dynamic = loadDynamicVerses()
        if !dynamic.isEmpty {
            return dynamic
        }
        let lang = WidgetLocalization.currentLanguage
        if lang != "tr" {
            let localized = WidgetVerseData.multilingualFallbacks(for: lang)
            if !localized.isEmpty {
                return localized
            }
        }
        return WidgetVerseData.all
    }

    private func verse(at date: Date) -> VerseEntry {
        let isPinned = Self.bool(forKey: "widget_is_pinned")
        // Yalnızca kullanıcı özellikle "Bu Âyeti Sabitle" dediyse sabit ayet döner
        if isPinned,
           let appliedRef = Self.string(forKey: "widget_applied_verse_ref"),
           let appliedText = Self.string(forKey: "widget_applied_verse_text"),
           !appliedRef.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
           !appliedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return VerseEntry(date: date, ref: appliedRef, text: appliedText)
        }

        let pool = Self.allVerses()
        guard !pool.isEmpty else {
            let fallback = WidgetLocalization.fallbackVerse
            return VerseEntry(date: date, ref: fallback.ref, text: fallback.text)
        }

        let slot = Self.slotDuration()
        let calendar = Calendar.current
        let dayOfYear = calendar.ordinality(of: .day, in: .year, for: date) ?? 1
        let year = calendar.component(.year, from: date)
        let startOfDay = calendar.startOfDay(for: date)
        let slotIndex = Int(date.timeIntervalSince(startOfDay) / slot)
        let nonce = Self.int(forKey: "widget_apply_nonce")

        // Her slotta (15dk, 30dk, 1saat) farklı ve zengin bir ayete geçiş sağlayan karıştırma
        let hash = abs((dayOfYear * 7919) ^ (year * 104729) ^ (slotIndex * 31) ^ (nonce * 17))
        let index = hash % pool.count
        let item = pool[index]
        return VerseEntry(date: date, ref: item.ref, text: item.text)
    }

    func placeholder(in context: Context) -> VerseEntry {
        if let appliedRef = Self.string(forKey: "widget_applied_verse_ref"),
           let appliedText = Self.string(forKey: "widget_applied_verse_text"),
           !appliedRef.isEmpty && !appliedText.isEmpty {
            return VerseEntry(date: Date(), ref: appliedRef, text: appliedText)
        }
        return verse(at: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (VerseEntry) -> Void) {
        if let appliedRef = Self.string(forKey: "widget_applied_verse_ref"),
           let appliedText = Self.string(forKey: "widget_applied_verse_text"),
           !appliedRef.isEmpty && !appliedText.isEmpty {
            completion(VerseEntry(date: Date(), ref: appliedRef, text: appliedText))
            return
        }
        completion(verse(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<VerseEntry>) -> Void) {
        let now = Date()
        let isPinned = Self.bool(forKey: "widget_is_pinned")
        let appliedRef = Self.string(forKey: "widget_applied_verse_ref") ?? ""
        let appliedText = Self.string(forKey: "widget_applied_verse_text") ?? ""
        let hasApplied = !appliedRef.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
                         !appliedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty

        if isPinned && hasApplied {
            let singleEntry = VerseEntry(date: now, ref: appliedRef, text: appliedText)
            completion(Timeline(entries: [singleEntry], policy: .never))
            return
        }

        let slot = Self.slotDuration()
        let slotStart = Date(timeIntervalSince1970: floor(now.timeIntervalSince1970 / slot) * slot)
        var entries: [VerseEntry] = []

        // 24 ila 48 aralık üretip widget kit döngüsüne sun
        let count = min(48, max(24, Int(86400 / slot)))
        for i in 0..<count {
            let nextDate = slotStart.addingTimeInterval(Double(i) * slot)
            if i == 0 && hasApplied {
                entries.append(VerseEntry(date: nextDate, ref: appliedRef, text: appliedText))
            } else {
                entries.append(verse(at: nextDate))
            }
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

struct VerseRectangularView: View {
    let entry: VerseEntry
    private var scale: CGFloat { WidgetSettings.textScale }

    var body: some View {
        VStack(alignment: .leading, spacing: 2.5) {
            // Sûre Adı ve Âyet Numarası (Büyük ve kalın, görsel 1 ile birebir uyumlu)
            Text(entry.ref)
                .font(.system(size: 13 * scale, weight: .bold))
                .foregroundColor(.white)
                .lineLimit(1)
            // Âyet Meali / Arapça
            Text(entry.text)
                .font(.system(size: 10.5 * scale, weight: .medium))
                .foregroundColor(.white.opacity(0.92))
                .lineLimit(entry.text.contains("\n") ? 3 : (scale > 1.1 ? 2 : 3))
                .minimumScaleFactor(0.68)
                .multilineTextAlignment(.leading)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .widgetAccentable()
    }
}

struct VerseInlineView: View {
    let entry: VerseEntry

    var body: some View {
        Label("\(entry.ref): \(entry.text.replacingOccurrences(of: "\n", with: " "))", systemImage: "book.closed.fill")
    }
}

struct VerseSystemSmallView: View {
    let entry: VerseEntry
    private let gold = Color(red: 1.0, green: 0.88, blue: 0.52)
    private let cream = Color(red: 0.99, green: 0.97, blue: 0.92)
    private var scale: CGFloat { WidgetSettings.textScale }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Üst Başlık: Beyân Logosu & Âyet Rozeti
            HStack(spacing: 4) {
                BeyanAppLogoBadge(size: 18, showTitle: true)

                Spacer(minLength: 2)

                HStack(spacing: 3.5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(gold)
                    Text("Âyet")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(gold)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    Capsule()
                        .fill(gold.opacity(0.14))
                        .overlay(Capsule().strokeBorder(gold.opacity(0.36), lineWidth: 0.7))
                )
            }

            Spacer(minLength: 4)

            // Orta: Zarif Serif Ayet Metni
            Text("“\(entry.text)”")
                .font(.system(size: 12 * scale, weight: .medium, design: .serif))
                .foregroundColor(cream)
                .lineSpacing(2.0)
                .multilineTextAlignment(.leading)
                .lineLimit(scale > 1.1 ? 3 : 4)
                .minimumScaleFactor(0.70)
                .frame(maxWidth: .infinity, alignment: .leading)

            Spacer(minLength: 4)

            // Alt: Altın Varak Çizgi & Sure/Ayet Referansı
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [gold.opacity(0.05), gold.opacity(0.42), gold.opacity(0.05)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 0.8)
                .padding(.bottom, 5)

            HStack(spacing: 4) {
                Image(systemName: "book.closed.fill")
                    .font(.system(size: 9, weight: .semibold))
                    .foregroundColor(gold)
                Text(entry.ref)
                    .font(.system(size: 10.5 * scale, weight: .bold))
                    .foregroundColor(gold)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Spacer(minLength: 2)
                Text("Beyân")
                    .font(.system(size: 9, weight: .semibold, design: .serif))
                    .foregroundColor(.white.opacity(0.55))
            }
        }
        .beyanHomePadding()
    }
}

struct VerseSystemMediumView: View {
    let entry: VerseEntry
    private let gold = Color(red: 1.0, green: 0.88, blue: 0.52)
    private let cream = Color(red: 0.99, green: 0.97, blue: 0.92)
    private var scale: CGFloat { WidgetSettings.textScale }

    var body: some View {
        let hijri = HijriHelper.info(for: entry.date)

        VStack(alignment: .leading, spacing: 0) {
            // Üst Başlık: Günün Ayet-i Kerimesi Rozeti & Sure/Ayet Kapsülü
            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "book.closed.fill")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundColor(gold)
                    Text(WidgetLocalization.verseOfTheDayLong)
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundColor(gold)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(gold.opacity(0.15))
                        .overlay(Capsule().strokeBorder(gold.opacity(0.38), lineWidth: 0.8))
                )

                Spacer(minLength: 4)

                HStack(spacing: 4) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 8.5, weight: .bold))
                        .foregroundColor(gold)
                    Text(entry.ref)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3.5)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .overlay(Capsule().strokeBorder(gold.opacity(0.35), lineWidth: 0.7))
                )
            }

            Spacer(minLength: 5)

            // Orta: Altın Varak Dikey Sütun & Serif Ayet-i Kerime Metni
            HStack(alignment: .center, spacing: 10) {
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [gold, gold.opacity(0.35)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .frame(width: 2.5)
                    .frame(maxHeight: 46)

                Text("“\(entry.text)”")
                    .font(.system(size: 13.5 * scale, weight: .medium, design: .serif))
                    .foregroundColor(cream)
                    .lineSpacing(2.5)
                    .multilineTextAlignment(.leading)
                    .lineLimit(scale > 1.1 ? 2 : 3)
                    .minimumScaleFactor(0.70)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            Spacer(minLength: 5)

            // Alt: Müzehhep Çizgi + Hicri Tarih & Beyân Mührü
            Rectangle()
                .fill(
                    LinearGradient(
                        colors: [gold.opacity(0.05), gold.opacity(0.38), gold.opacity(0.05)],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .frame(height: 0.8)
                .padding(.bottom, 5)

            HStack(spacing: 6) {
                HStack(spacing: 4) {
                    Image(systemName: "moon.stars.fill")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundColor(gold.opacity(0.85))
                    Text("\(hijri.day) \(hijri.monthName) \(String(hijri.year))")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(1)
                }

                Spacer()

                Text("۞ Beyân")
                    .font(.system(size: 10.5, weight: .bold, design: .serif))
                    .foregroundColor(gold.opacity(0.92))
            }
        }
        .beyanHomePadding()
    }
}

struct VerseWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: VerseEntry

    private var targetUrl: URL? {
        let cleanRef = entry.ref
        var surahStr = ""
        var verseStr = ""

        let arabicToAscii: [Character: Character] = [
            "٠": "0", "١": "1", "٢": "2", "٣": "3", "٤": "4",
            "٥": "5", "٦": "6", "٧": "7", "٨": "8", "٩": "9"
        ]
        let normalizedRef = String(cleanRef.map { arabicToAscii[$0] ?? $0 })

        // 1. entry.ref içerisindeki sure ve ayet numarasını kesin regex ile bul (örn: "Bakara 2:153", "İnşirâh 94:6", "Tâhâ 20:25-26", "2:153")
        if let regex = try? NSRegularExpression(pattern: #"(\d+)\s*[:\.]\s*(\d+)"#) {
            let nsString = normalizedRef as NSString
            let results = regex.matches(in: normalizedRef, range: NSRange(location: 0, length: nsString.length))
            if let match = results.first, match.numberOfRanges >= 3 {
                surahStr = nsString.substring(with: match.range(at: 1))
                verseStr = nsString.substring(with: match.range(at: 2))
            }
        }

        // 2. Eğer entry.ref içinde numara bulunamadıysa, kaydedilen özel ayet bu ref ile eşleşiyorsa paylaşımlı depoya başvur
        if surahStr.isEmpty {
            let savedRef = WidgetSharedStore.string(forKey: "widget_applied_verse_ref") ?? ""
            let savedSurah = WidgetSharedStore.integer(forKey: "widget_applied_verse_surah")
            let savedVerse = WidgetSharedStore.integer(forKey: "widget_applied_verse_number")
            if savedSurah > 0 && (cleanRef == savedRef || cleanRef.isEmpty) {
                surahStr = String(savedSurah)
                verseStr = savedVerse > 0 ? String(savedVerse) : ""
            }
        }

        let encodedRef = cleanRef.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        return URL(string: "beyan://verse?homeWidget=true&surah=\(surahStr)&verse=\(verseStr)&ref=\(encodedRef)")
    }

    var body: some View {
        Group {
            switch family {
            case .systemSmall: VerseSystemSmallView(entry: entry)
            case .systemMedium: VerseSystemMediumView(entry: entry)
            case .accessoryInline: VerseInlineView(entry: entry)
            default: VerseRectangularView(entry: entry)
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(targetUrl)
    }
}

struct BeyanVerseWidget: Widget {
    let kind = "BeyanVerseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: VerseProvider()) { entry in
            VerseWidgetView(entry: entry)
        }
        .configurationDisplayName("Ayet & Meal")
        .description("Kilit ekranınızda ilham verici Kur'an ayeti ve meali.")
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryRectangular, .accessoryInline])
    }
}

// MARK: - Namaz Geri Sayımı Widget'ı (Canlı Sayaç)

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: PrayerEntry
    private var scale: CGFloat { WidgetSettings.textScale }
    private var countdownStyle: String { WidgetSettings.countdownStyle }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                HStack(spacing: 3) {
                    Image(systemName: "timer")
                    Text("\(entry.next.kind.name) ")
                    BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                }
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 1) {
                        Image(systemName: entry.next.kind.symbol)
                            .font(.system(size: 12 * scale))
                        BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                            .font(.system(size: 11 * scale, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                    }
                    .padding(2)
                }
                .widgetAccentable()
            case .systemSmall:
                let gold = Color(red: 1.0, green: 0.88, blue: 0.52)
                VStack(alignment: .leading, spacing: 0) {
                    // Üst Başlık: Sol tarafta Beyân İkon Rozeti & Sağda Vakit İkonu
                    HStack(alignment: .center) {
                        BeyanAppLogoBadge(size: 18, showTitle: true)
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.07))
                                .frame(width: 24, height: 24)
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [gold.opacity(0.55), Color.white.opacity(0.12)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.75
                                )
                                .frame(width: 24, height: 24)
                            Image(systemName: entry.next.kind.symbol)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(gold)
                        }
                        .shadow(color: gold.opacity(0.15), radius: 3, x: 0, y: 1)
                    }

                    Spacer(minLength: 4)

                    // Orta: Vakte Kalan Metni & Devasa Canlı Sayaç
                    VStack(alignment: .leading, spacing: 1) {
                        Text(WidgetLocalization.timeUntil(prayer: entry.next.kind.name).uppercased())
                            .font(.system(size: 8.5 * scale, weight: .heavy, design: .rounded))
                            .tracking(1.0)
                            .foregroundColor(gold.opacity(0.80))
                            .lineLimit(1)

                        BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                            .font(.system(size: 27 * scale, weight: .black, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.70)
                    }

                    Spacer(minLength: 6)

                    // Alt: Ezan Vakti Rozeti (Frosted Glass Pill)
                    HStack(spacing: 5) {
                        Image(systemName: "bell.fill")
                            .font(.system(size: 9.5))
                            .foregroundColor(gold)
                        Text(entry.next.kind.name)
                            .font(.system(size: 11 * scale, weight: .bold))
                            .foregroundColor(.white)
                        Spacer()
                        Text(hhmm.string(from: entry.next.date))
                            .font(.system(size: 13 * scale, weight: .black, design: .rounded))
                            .foregroundColor(gold)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(Color.white.opacity(0.08))
                            .overlay(
                                RoundedRectangle(cornerRadius: 11, style: .continuous)
                                    .strokeBorder(
                                        LinearGradient(
                                            colors: [gold.opacity(0.42), Color.white.opacity(0.08)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        ),
                                        lineWidth: 0.75
                                    )
                            )
                            .shadow(color: Color.black.opacity(0.20), radius: 3, x: 0, y: 1)
                    )
                }
                .beyanHomePadding()
            default: // .accessoryRectangular
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "timer")
                            .font(.system(size: 11 * scale, weight: .semibold))
                        Text(WidgetLocalization.timeUntil(prayer: entry.next.kind.name))
                            .font(.system(size: 11.5 * scale, weight: .bold))
                            .lineLimit(1)
                    }
                    .foregroundColor(.white.opacity(0.85))
                    BeyanCountdownTimerText(startDate: entry.date, targetDate: entry.next.date)
                        .font(.system(size: (countdownStyle == "timer_only" ? 28 : 24) * scale, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundColor(.white)
                        .minimumScaleFactor(0.70)
                        .lineLimit(1)
                    if countdownStyle != "timer_only" {
                        Text(WidgetLocalization.prayerTimeLabel(prayer: entry.next.kind.name, time: hhmm.string(from: entry.next.date)))
                            .font(.system(size: 10.5 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.75))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetAccentable()
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(URL(string: "beyan://prayer?countdownWidget=true"))
    }
}

struct BeyanCountdownWidget: Widget {
    let kind = "BeyanCountdownWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerProvider()) { entry in
            CountdownWidgetView(entry: entry)
        }
        .configurationDisplayName("Namaz Geri Sayımı")
        .description("Sıradaki vakte kalan süreyi canlı geri sayımla gösterir.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .systemSmall])
    }
}

// MARK: - Hicri Takvim & Kandiller Widget'ı

enum HijriHelper {
    private static let monthsTr = [
        "", "Muharrem", "Safer", "Rebîülevvel", "Rebîülâhir",
        "Cemâziyelevvel", "Cemâziyelâhir", "Recep", "Şâban",
        "Ramazan", "Şevval", "Zilkade", "Zilhicce"
    ]
    private static let monthsId = [
        "", "Muharram", "Safar", "Rabiul Awal", "Rabiul Akhir",
        "Jumadil Awal", "Jumadil Akhir", "Rajab", "Sya'ban",
        "Ramadhan", "Syawal", "Dzulkaidah", "Dzulhijjah"
    ]
    private static let monthsEn = [
        "", "Muharram", "Safar", "Rabi' al-Awwal", "Rabi' al-Thani",
        "Jumada al-Awwal", "Jumada al-Thani", "Rajab", "Sha'ban",
        "Ramadan", "Shawwal", "Dhu al-Qadah", "Dhu al-Hijjah"
    ]
    private static let monthsAr = [
        "", "محرم", "صفر", "ربيع الأول", "ربيع الآخر",
        "جمادى الأولى", "جمادى الآخرة", "رجب", "شعبان",
        "رمضان", "شوال", "ذو القعدة", "ذو الحجة"
    ]

    static func info(for date: Date) -> (day: Int, monthName: String, year: Int, specialNotice: String) {
        let offsetDays = WidgetSettings.hijriOffset
        let adjustedDate = Calendar.current.date(byAdding: .day, value: offsetDays, to: date) ?? date
        var cal = Calendar(identifier: .islamicUmmAlQura)
        cal.timeZone = TimeZone.current
        let day = cal.component(.day, from: adjustedDate)
        let month = cal.component(.month, from: adjustedDate)
        let year = cal.component(.year, from: adjustedDate)

        let lang = WidgetLocalization.currentLanguage
        let months: [String] = {
            switch lang {
            case "id": return monthsId
            case "ar": return monthsAr
            case "tr": return monthsTr
            default:   return monthsEn
            }
        }()

        let monthName = (month >= 1 && month <= 12) ? months[month] : (months.count > 9 ? months[9] : "Ramadan")

        var notice = ""
        switch lang {
        case "id":
            if month == 9 {
                if day == 27 {
                    notice = "✨ Malam Lailatul Qadr"
                } else if day < 27 {
                    notice = "\(27 - day) hari menuju Lailatul Qadr"
                } else {
                    notice = "\(30 - day + 1) hari menuju Idul Fitri"
                }
            } else if month == 10 && day <= 3 {
                notice = "🎉 Hari Raya Idul Fitri"
            } else if month == 12 && day >= 10 && day <= 13 {
                notice = "🐑 Hari Raya Idul Adha"
            } else if month == 12 && day == 9 {
                notice = "🤲 Hari Arafah"
            } else if month == 8 && day == 15 {
                notice = "✨ Malam Nisfu Sya'ban"
            } else if month == 7 && day == 27 {
                notice = "✨ Isra Mi'raj"
            } else if month == 1 && day == 10 {
                notice = "Hari Asyura"
            } else if month == 3 && day == 12 {
                notice = "✨ Maulid Nabi Muhammad"
            } else {
                notice = "Tahun Baru Hijriah \(year)"
            }
        case "ar":
            if month == 9 {
                if day == 27 {
                    notice = "✨ ليلة القدر المباركة"
                } else if day < 27 {
                    notice = "بقي \(27 - day) يوم على ليلة القدر"
                } else {
                    notice = "بقي \(30 - day + 1) يوم على عيد الفطر"
                }
            } else if month == 10 && day <= 3 {
                notice = "🎉 عيد الفطر المبارك"
            } else if month == 12 && day >= 10 && day <= 13 {
                notice = "🐑 عيد الأضحى المبارك"
            } else if month == 12 && day == 9 {
                notice = "🤲 يوم عرفة"
            } else if month == 8 && day == 15 {
                notice = "✨ ليلة النصف من شعبان"
            } else if month == 7 && day == 27 {
                notice = "✨ ليلة الإسراء والمعراج"
            } else if month == 1 && day == 10 {
                notice = "يوم عاشوراء"
            } else if month == 3 && day == 12 {
                notice = "✨ المولد النبوي الشريف"
            } else {
                notice = "سنة هجرية مباركة \(year)"
            }
        case "tr":
            if month == 9 {
                if day == 27 {
                    notice = "✨ Mübarek Kadir Gecesi"
                } else if day < 27 {
                    notice = "Kadir Gecesine \(27 - day) gün kaldı"
                } else {
                    notice = "Ramazan Bayramına \(30 - day + 1) gün kaldı"
                }
            } else if month == 10 && day <= 3 {
                notice = "🎉 Ramazan Bayramı"
            } else if month == 12 && day >= 10 && day <= 13 {
                notice = "🐑 Kurban Bayramı"
            } else if month == 12 && day == 9 {
                notice = "🤲 Arefe Günü"
            } else if month == 8 && day == 15 {
                notice = "✨ Mübarek Berat Kandili"
            } else if month == 7 && day == 27 {
                notice = "✨ Mübarek Miraç Kandili"
            } else if month == 1 && day == 10 {
                notice = "Aşure Günü"
            } else if month == 3 && day == 12 {
                notice = "✨ Mevlid Kandili"
            } else {
                notice = "Mübarek Hicri \(year)"
            }
        default: // en, fr, de, ru, ur
            if month == 9 {
                if day == 27 {
                    notice = "✨ Blessed Laylat al-Qadr"
                } else if day < 27 {
                    notice = "\(27 - day) days to Laylat al-Qadr"
                } else {
                    notice = "\(30 - day + 1) days to Eid al-Fitr"
                }
            } else if month == 10 && day <= 3 {
                notice = "🎉 Eid al-Fitr"
            } else if month == 12 && day >= 10 && day <= 13 {
                notice = "🐑 Eid al-Adha"
            } else if month == 12 && day == 9 {
                notice = "🤲 Day of Arafah"
            } else if month == 8 && day == 15 {
                notice = "✨ Night of Mid-Sha'ban"
            } else if month == 7 && day == 27 {
                notice = "✨ Night of Isra & Mi'raj"
            } else if month == 1 && day == 10 {
                notice = "Day of Ashura"
            } else if month == 3 && day == 12 {
                notice = "✨ Mawlid al-Nabi"
            } else {
                notice = "Blessed Hijri \(year)"
            }
        }

        return (day, monthName, year, notice)
    }
}

struct HijriEntry: TimelineEntry {
    let date: Date
    let day: Int
    let monthName: String
    let year: Int
    let notice: String
}

struct HijriProvider: TimelineProvider {
    private func entry(at date: Date) -> HijriEntry {
        let info = HijriHelper.info(for: date)
        return HijriEntry(date: date, day: info.day, monthName: info.monthName, year: info.year, notice: info.specialNotice)
    }

    func placeholder(in context: Context) -> HijriEntry { entry(at: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (HijriEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HijriEntry>) -> Void) {
        let now = Date()
        let cur = entry(at: now)
        let tomorrow = Calendar.current.startOfDay(for: now.addingTimeInterval(24 * 3600))
        completion(Timeline(entries: [cur], policy: .after(tomorrow)))
    }
}

struct HijriWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: HijriEntry
    private var scale: CGFloat { WidgetSettings.textScale }
    private var hijriStyle: String { WidgetSettings.hijriStyle }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text("🌙 \(entry.day) \(entry.monthName) \(String(entry.year))")
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 0) {
                        Text("\(entry.day)")
                            .font(.system(size: 16 * scale, weight: .bold, design: .rounded))
                        Text(entry.monthName.prefix(4))
                            .font(.system(size: 9 * scale, weight: .semibold))
                            .lineLimit(1)
                    }
                    .padding(2)
                }
                .widgetAccentable()
            case .systemSmall:
                let gold = Color(red: 1.0, green: 0.88, blue: 0.52)
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        BeyanAppLogoBadge(size: 18, showTitle: true)
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.07))
                                .frame(width: 24, height: 24)
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [gold.opacity(0.55), Color.white.opacity(0.12)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.75
                                )
                                .frame(width: 24, height: 24)
                            Image(systemName: "calendar")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(gold)
                        }
                        .shadow(color: gold.opacity(0.15), radius: 3, x: 0, y: 1)
                    }
                    Spacer(minLength: 4)
                    HStack(alignment: .firstTextBaseline, spacing: 5) {
                        Text("\(entry.day)")
                            .font(.system(size: 28 * scale, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                        Text(entry.monthName)
                            .font(.system(size: 13.5 * scale, weight: .bold, design: .serif))
                            .foregroundColor(gold)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    Text("\(String(entry.year)) Hicrî")
                        .font(.system(size: 10.5 * scale, weight: .semibold))
                        .foregroundColor(.white.opacity(0.68))
                    Spacer(minLength: 4)
                    if !entry.notice.isEmpty && hijriStyle != "hijri_only" {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 8))
                                .foregroundColor(gold)
                            Text(entry.notice)
                                .font(.system(size: 9.5 * scale, weight: .bold))
                                .foregroundColor(gold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(gold.opacity(0.14))
                                .overlay(Capsule().strokeBorder(gold.opacity(0.35), lineWidth: 0.7))
                        )
                    }
                }
                .beyanHomePadding()
            default: // .accessoryRectangular
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "moon.fill")
                            .font(.system(size: 11 * scale))
                            .foregroundColor(Color(red: 1.0, green: 0.85, blue: 0.45))
                        Text("\(entry.day) \(entry.monthName) \(String(entry.year))")
                            .font(.system(size: 13 * scale, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    if hijriStyle != "hijri_only" {
                        Text(entry.notice)
                            .font(.system(size: 11 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.88))
                            .lineLimit(2)
                            .minimumScaleFactor(0.8)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetAccentable()
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(URL(string: "beyan://calendar?hijriWidget=true"))
    }
}

struct BeyanHijriWidget: Widget {
    let kind = "BeyanHijriWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: HijriProvider()) { entry in
            HijriWidgetView(entry: entry)
        }
        .configurationDisplayName("Hicri Takvim & Kandil")
        .description("Hicri tarih, mübarek kandiller ve dini günleri takip edin.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .systemSmall])
    }
}

// MARK: - Güneş & Kerâhet Vakti Widget'ı

struct SunEntry: TimelineEntry {
    let date: Date
    let sunrise: Date
    let ishraq: Date
}

struct SunProvider: TimelineProvider {
    private func entry(at date: Date) -> SunEntry {
        let loc = WidgetLocation.coordinate()
        let calc = PrayerCalculator(lat: loc.lat, lng: loc.lng)
        let list = calc.times(for: date, timeZone: TimeZone.current)
        let gunes = list.first { $0.kind == .gunes }?.date ?? date
        let kerahetMins = Double(WidgetSettings.kerahetMinutes)
        let ishraq = gunes.addingTimeInterval(kerahetMins * 60)
        return SunEntry(date: date, sunrise: gunes, ishraq: ishraq)
    }

    func placeholder(in context: Context) -> SunEntry { entry(at: Date()) }

    func getSnapshot(in context: Context, completion: @escaping (SunEntry) -> Void) {
        completion(entry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SunEntry>) -> Void) {
        let now = Date()
        let cur = entry(at: now)
        let nextDay = Calendar.current.startOfDay(for: now.addingTimeInterval(24 * 3600))
        completion(Timeline(entries: [cur], policy: .after(nextDay)))
    }
}

struct SunWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: SunEntry
    private var scale: CGFloat { WidgetSettings.textScale }
    private var sunStyle: String { WidgetSettings.sunStyle }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                Text(WidgetLocalization.sunInline(sunrise: hhmm.string(from: entry.sunrise), ishraq: hhmm.string(from: entry.ishraq)))
            default: // .accessoryRectangular
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "sunrise.fill")
                            .font(.system(size: 11 * scale))
                            .foregroundColor(Color(red: 1.0, green: 0.85, blue: 0.45))
                        Text(WidgetLocalization.sunAndIshraq)
                            .font(.system(size: 12.5 * scale, weight: .bold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                    }
                    Text(WidgetLocalization.sunDetail(sunrise: hhmm.string(from: entry.sunrise), ishraq: hhmm.string(from: entry.ishraq)))
                        .font(.system(size: 11.5 * scale, weight: .semibold, design: .rounded))
                        .foregroundColor(.white.opacity(0.95))
                    if sunStyle != "compact" {
                        Text(WidgetLocalization.duhaTime(ishraq: hhmm.string(from: entry.ishraq)))
                            .font(.system(size: 10 * scale, weight: .medium))
                            .foregroundColor(.white.opacity(0.72))
                            .lineLimit(1)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .widgetAccentable()
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(URL(string: "beyan://prayer?sunWidget=true"))
    }
}

struct BeyanSunWidget: Widget {
    let kind = "BeyanSunWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SunProvider()) { entry in
            SunWidgetView(entry: entry)
        }
        .configurationDisplayName("Güneş & Kerâhet Vakti")
        .description("Güneş doğuşu, kerâhet çıkışı ve işrak namazı vaktini gösterir.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline])
    }
}

// MARK: - ActivityKit Live Activity & Dynamic Island (Apple Ekosistemi & Donanım)

struct BeyanPrayerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var prayerName: String
        var prayerTime: String
        var targetTimestamp: Double
        var cityName: String
        var isKerahat: Bool
        var triggerMinutes: Int?
    }

    var title: String
}

// MARK: - Live Activity Visuals Helper

private func prayerVisuals(for prayerName: String) -> (icon: String, gradient: [Color], accentColor: Color) {
    let lower = prayerName.lowercased()
    if lower.contains("imsak") || lower.contains("fajr") || lower.contains("subuh") || lower.contains("فجر") {
        return (
            "moon.stars.fill",
            [Color(red: 0.10, green: 0.20, blue: 0.35), Color(red: 0.03, green: 0.08, blue: 0.18)],
            Color(red: 0.75, green: 0.88, blue: 1.0)
        )
    } else if lower.contains("güneş") || lower.contains("gunes") || lower.contains("sunrise") || lower.contains("terbit") || lower.contains("lever") || lower.contains("شروق") || lower.contains("طلوع") {
        return (
            "sunrise.fill",
            [Color(red: 0.98, green: 0.58, blue: 0.12), Color(red: 0.82, green: 0.30, blue: 0.08)],
            Color(red: 1.0, green: 0.84, blue: 0.42)
        )
    } else if lower.contains("öğle") || lower.contains("ogle") || lower.contains("dhuhr") || lower.contains("dzuhur") || lower.contains("ظهر") {
        return (
            "sun.max.fill",
            [Color(red: 0.98, green: 0.72, blue: 0.14), Color(red: 0.84, green: 0.48, blue: 0.08)],
            Color(red: 1.0, green: 0.90, blue: 0.48)
        )
    } else if lower.contains("ikindi") || lower.contains("asr") || lower.contains("ashar") || lower.contains("عصر") {
        return (
            "sun.haze.fill",
            [Color(red: 0.92, green: 0.50, blue: 0.18), Color(red: 0.72, green: 0.26, blue: 0.10)],
            Color(red: 1.0, green: 0.80, blue: 0.50)
        )
    } else if lower.contains("akşam") || lower.contains("aksam") || lower.contains("maghrib") || lower.contains("مغرب") {
        return (
            "sunset.fill",
            [Color(red: 0.86, green: 0.32, blue: 0.28), Color(red: 0.52, green: 0.16, blue: 0.24)],
            Color(red: 1.0, green: 0.75, blue: 0.62)
        )
    } else if lower.contains("yatsı") || lower.contains("yatsi") || lower.contains("isha") || lower.contains("isya") || lower.contains("عشاء") {
        return (
            "moon.fill",
            [Color(red: 0.08, green: 0.26, blue: 0.22), Color(red: 0.02, green: 0.10, blue: 0.09)],
            Color(red: 0.62, green: 0.95, blue: 0.80)
        )
    }
    return (
        "moon.stars.fill",
        [Color(red: 0.08, green: 0.30, blue: 0.24), Color(red: 0.02, green: 0.12, blue: 0.10)],
        Color(red: 1.0, green: 0.87, blue: 0.48)
    )
}

@available(iOSApplicationExtension 16.1, *)
struct BeyanLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BeyanPrayerAttributes.self) { context in
            let targetDate = Date(timeIntervalSince1970: context.state.targetTimestamp)
            let now = Date()
            let isPast = now >= targetDate
            let visuals = prayerVisuals(for: context.state.prayerName)

            // Ultra-Sleek Glassmorphic iOS Lock Screen Banner (Uncluttered & Wallpaper-Friendly)
            HStack(spacing: 12) {
                // Sleek Circular Icon Container
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.10, green: 0.28, blue: 0.22).opacity(0.85),
                                    Color(red: 0.03, green: 0.14, blue: 0.11).opacity(0.95)
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 38, height: 38)
                        .overlay(
                            Circle()
                                .stroke(Color(red: 1.0, green: 0.88, blue: 0.52).opacity(0.4), lineWidth: 1)
                        )

                    Image(systemName: visuals.icon)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(visuals.accentColor)
                }

                // Prayer Name & Subtitle
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(context.state.prayerName)
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.62))

                        let city = context.state.cityName.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !city.isEmpty &&
                            !city.lowercased().contains("mevcut konum") &&
                            !city.lowercased().contains("default") {
                            Text("• \(city)")
                                .font(.system(size: 11.5, weight: .medium, design: .rounded))
                                .foregroundColor(.white.opacity(0.65))
                                .lineLimit(1)
                        }
                    }

                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundColor(.white.opacity(0.65))
                        Text("Ezan: \(context.state.prayerTime)")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundColor(.white.opacity(0.85))
                    }
                }

                Spacer()

                // Right Side: Always Active Countdown or Vakit Girdi Status
                if isPast {
                    VStack(alignment: .trailing, spacing: 2) {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color(red: 0.20, green: 0.85, blue: 0.45))
                                .frame(width: 6, height: 6)
                            Text("VAKİT GİRDİ")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.45))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(
                            Capsule()
                                .fill(Color(red: 0.05, green: 0.25, blue: 0.18).opacity(0.7))
                        )

                        Text("00:00")
                            .font(.system(size: 12.5, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundColor(.white.opacity(0.65))
                    }
                } else {
                    VStack(alignment: .trailing, spacing: 1) {
                        BeyanCountdownTimerText(startDate: now, targetDate: targetDate)
                            .font(.system(size: 17, weight: .heavy, design: .rounded))
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                            .foregroundColor(Color(red: 1.0, green: 0.88, blue: 0.52))

                        Text("kaldı")
                            .font(.system(size: 9.5, weight: .medium, design: .rounded))
                            .textCase(.uppercase)
                            .tracking(0.8)
                            .foregroundColor(.white.opacity(0.6))
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.vertical, 10)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(.ultraThinMaterial)
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(Color(red: 0.01, green: 0.07, blue: 0.05).opacity(0.55))
                }
            )
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(
                        Color(red: 1.0, green: 0.88, blue: 0.52).opacity(0.22),
                        lineWidth: 0.8
                    )
            )
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .widgetURL(URL(string: "beyan://prayer"))
        } dynamicIsland: { context in
            let targetDate = Date(timeIntervalSince1970: context.state.targetTimestamp)
            let now = Date()
            let isPast = now >= targetDate
            let visuals = prayerVisuals(for: context.state.prayerName)

            return DynamicIsland {
                // Expanded UI (Long press on Dynamic Island)
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(
                                    LinearGradient(
                                        colors: visuals.gradient,
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    )
                                )
                                .frame(width: 28, height: 28)

                            Image(systemName: visuals.icon)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text(context.state.prayerName)
                                .font(.system(size: 14.5, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.60))

                            let city = context.state.cityName.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !city.isEmpty &&
                                !city.lowercased().contains("mevcut konum") &&
                                !city.lowercased().contains("default") {
                                Text(city)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundColor(.white.opacity(0.65))
                                    .lineLimit(1)
                            }
                        }
                    }
                    .padding(.leading, 6)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        if isPast {
                            Text("VAKİT GİRDİ")
                                .font(.system(size: 10.5, weight: .black, design: .rounded))
                                .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.45))
                            Text("00:00")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .monospacedDigit()
                                .foregroundColor(.white.opacity(0.7))
                        } else {
                            BeyanCountdownTimerText(startDate: now, targetDate: targetDate)
                                .font(.system(size: 15, weight: .heavy, design: .rounded))
                                .monospacedDigit()
                                .multilineTextAlignment(.trailing)
                                .foregroundColor(Color(red: 1.0, green: 0.88, blue: 0.52))

                            Text("kalan süre")
                                .font(.system(size: 9.5, weight: .medium))
                                .foregroundColor(.white.opacity(0.6))
                        }
                    }
                    .padding(.trailing, 6)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        HStack(spacing: 4) {
                            Image(systemName: "clock.fill")
                                .font(.system(size: 10))
                                .foregroundColor(visuals.accentColor)
                            Text("Ezan Vakti: \(context.state.prayerTime)")
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                .foregroundColor(.white.opacity(0.9))
                        }

                        Spacer()

                        HStack(spacing: 3) {
                            Text("Beyân")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(Color(red: 1.0, green: 0.88, blue: 0.52))
                            Image(systemName: "sparkles")
                                .font(.system(size: 9))
                                .foregroundColor(Color(red: 1.0, green: 0.88, blue: 0.52))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                    )
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                Image(systemName: visuals.icon)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(visuals.accentColor)
                    .frame(width: 20, height: 20, alignment: .center)
            } compactTrailing: {
                Group {
                    if isPast {
                        Text("00:00")
                            .foregroundColor(Color(red: 0.20, green: 0.85, blue: 0.45))
                    } else {
                        BeyanCountdownTimerText(startDate: now, targetDate: targetDate)
                            .foregroundColor(Color(red: 1.0, green: 0.88, blue: 0.52))
                    }
                }
                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.trailing)
                .frame(width: 52, alignment: .trailing)
            } minimal: {
                Image(systemName: visuals.icon)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(visuals.accentColor)
                    .frame(width: 16, height: 16, alignment: .center)
            }
            .widgetURL(URL(string: "beyan://prayer"))
        }
    }
}

// MARK: - Kaza Namazı & Oruç Borcu Widget'ı

struct KazaEntry: TimelineEntry {
    let date: Date
    let totalPrayers: Int
    let fajr: Int
    let dhuhr: Int
    let asr: Int
    let maghrib: Int
    let isha: Int
    let vitr: Int
    let fasting: Int
    let summary: String
}

struct KazaProvider: TimelineProvider {
    private func readEntry(at date: Date) -> KazaEntry {
        let total = WidgetSharedStore.integer(forKey: "widget_kaza_total")
        let fajr = WidgetSharedStore.integer(forKey: "widget_kaza_fajr")
        let dhuhr = WidgetSharedStore.integer(forKey: "widget_kaza_dhuhr")
        let asr = WidgetSharedStore.integer(forKey: "widget_kaza_asr")
        let maghrib = WidgetSharedStore.integer(forKey: "widget_kaza_maghrib")
        let isha = WidgetSharedStore.integer(forKey: "widget_kaza_isha")
        let vitr = WidgetSharedStore.integer(forKey: "widget_kaza_vitr")
        let fasting = WidgetSharedStore.integer(forKey: "widget_kaza_fasting")
        let summary = WidgetSharedStore.string(forKey: "widget_kaza_summary") ?? "Kaza takibi hazır"

        return KazaEntry(
            date: date,
            totalPrayers: total,
            fajr: fajr,
            dhuhr: dhuhr,
            asr: asr,
            maghrib: maghrib,
            isha: isha,
            vitr: vitr,
            fasting: fasting,
            summary: summary
        )
    }

    func placeholder(in context: Context) -> KazaEntry {
        KazaEntry(date: Date(), totalPrayers: 42, fajr: 7, dhuhr: 7, asr: 7, maghrib: 7, isha: 7, vitr: 7, fasting: 3, summary: "S:7 Ö:7 İ:7 A:7 Y:7")
    }

    func getSnapshot(in context: Context, completion: @escaping (KazaEntry) -> Void) {
        completion(readEntry(at: Date()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<KazaEntry>) -> Void) {
        let entry = readEntry(at: Date())
        let nextUpdate = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1800)
        completion(Timeline(entries: [entry], policy: .after(nextUpdate)))
    }
}

struct KazaWidgetView: View {
    @Environment(\.widgetFamily) var family
    let entry: KazaEntry

    var body: some View {
        Group {
            switch family {
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 1) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11, weight: .bold))
                        Text("\(entry.totalPrayers)")
                            .font(.system(size: 14, weight: .black, design: .rounded))
                            .minimumScaleFactor(0.7)
                        Text("KAZA")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundColor(.secondary)
                    }
                }
                .widgetAccentable()

            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.system(size: 10, weight: .bold))
                        Text("Kaza Borcu: \(entry.totalPrayers) Vakit")
                            .font(.system(size: 11, weight: .bold))
                    }
                    Text("Sabah:\(entry.fajr) • Öğle:\(entry.dhuhr) • İkindi:\(entry.asr)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                    Text("Akşam:\(entry.maghrib) • Yatsı:\(entry.isha) • Vitir:\(entry.vitr)")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .widgetAccentable()

            case .accessoryInline:
                HStack {
                    Image(systemName: "clock.arrow.circlepath")
                    Text("Kaza: \(entry.totalPrayers) Vakit Kaldı")
                }

            case .systemSmall:
                let gold = Color(red: 1.0, green: 0.88, blue: 0.52)
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        BeyanAppLogoBadge(size: 18, showTitle: true)
                        Spacer()
                        ZStack {
                            Circle()
                                .fill(Color.white.opacity(0.07))
                                .frame(width: 24, height: 24)
                            Circle()
                                .strokeBorder(
                                    LinearGradient(
                                        colors: [gold.opacity(0.55), Color.white.opacity(0.12)],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ),
                                    lineWidth: 0.75
                                )
                                .frame(width: 24, height: 24)
                            Image(systemName: "clock.arrow.circlepath")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(gold)
                        }
                        .shadow(color: gold.opacity(0.15), radius: 3, x: 0, y: 1)
                    }

                    Spacer(minLength: 4)

                    VStack(alignment: .leading, spacing: 1) {
                        Text("\(entry.totalPrayers)")
                            .font(.system(size: 26, weight: .black, design: .rounded))
                            .foregroundColor(gold)
                        Text(entry.totalPrayers > 0 ? "Kalan Kaza Vakti" : "Tüm Borçlar Bitti ✨")
                            .font(.system(size: 9.5, weight: .medium))
                            .foregroundColor(.white.opacity(0.70))
                    }

                    Spacer(minLength: 6)

                    VStack(spacing: 3) {
                        HStack {
                            Text("S: \(entry.fajr)")
                            Spacer()
                            Text("Ö: \(entry.dhuhr)")
                            Spacer()
                            Text("İ: \(entry.asr)")
                        }
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))

                        HStack {
                            Text("A: \(entry.maghrib)")
                            Spacer()
                            Text("Y: \(entry.isha)")
                            Spacer()
                            Text("V: \(entry.vitr)")
                        }
                        .font(.system(size: 9.5, weight: .semibold))
                        .foregroundColor(.white.opacity(0.85))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(Color.white.opacity(0.06))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(Color.white.opacity(0.08), lineWidth: 0.6)
                            )
                    )
                }
                .beyanHomePadding()

            default:
                EmptyView()
            }
        }
        .beyanWidgetBackground(for: family)
        .widgetURL(URL(string: "beyan://kaza"))
    }
}

struct BeyanKazaWidget: Widget {
    let kind = "BeyanKazaWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: KazaProvider()) { entry in
            KazaWidgetView(entry: entry)
        }
        .configurationDisplayName("Kaza Namazı & Oruç")
        .description("Kilit ve ana ekranda kalan kaza namazı borçlarınızı takip edin.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .systemSmall])
    }
}

// MARK: - Bundle

@main
struct BeyanWidgetBundle: WidgetBundle {
    @WidgetBundleBuilder
    var body: some Widget {
        BeyanVerseWidget()
        BeyanPrayerWidget()
        BeyanCountdownWidget()
        BeyanHijriWidget()
        BeyanSunWidget()
        BeyanKazaWidget()
        if #available(iOSApplicationExtension 16.1, *) {
            BeyanLiveActivity()
        }
    }
}
