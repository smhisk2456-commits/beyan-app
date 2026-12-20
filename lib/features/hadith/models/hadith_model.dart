/// HadeethEnc.com (IslamHouse) üzerinden sağlanan çevrimdışı doğrulanmış hadis modeli.
/// Metinler hiçbir değişiklik yapılmadan ve "Kaynak: HadeethEnc.com" belirtilerek sunulur.
class HadithEntry {
  final String id;
  final String title;
  final String hadeeth;
  final String hadeethAr;
  final String attribution;
  final String grade;
  final String explanation;
  final List<String> hints;
  final String source;

  const HadithEntry({
    required this.id,
    required this.title,
    required this.hadeeth,
    required this.hadeethAr,
    required this.attribution,
    required this.grade,
    required this.explanation,
    required this.hints,
    this.source = 'HadeethEnc.com',
  });

  factory HadithEntry.fromMap(Map<String, dynamic> map) {
    final rawHints = map['hints'] as List<dynamic>? ?? const [];
    return HadithEntry(
      id: (map['id'] ?? '').toString(),
      title: (map['title'] ?? '').toString(),
      hadeeth: (map['hadeeth'] ?? '').toString(),
      hadeethAr: (map['hadeeth_ar'] ?? '').toString(),
      attribution: (map['attribution'] ?? '').toString(),
      grade: (map['grade'] ?? '').toString(),
      explanation: (map['explanation'] ?? '').toString(),
      hints: rawHints
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      source: (map['source'] ?? 'HadeethEnc.com').toString(),
    );
  }

  /// HadeethEnc.com #4498 (Sahur Hadisi) — doğrudan orijinal metin
  static const HadithEntry fallbackSahurHadith = HadithEntry(
    id: '4498',
    title: 'Sahur yapın, çünkü sahurda bereket vardır',
    hadeeth:
        "Enes b. Mâlik -radıyallahu anh-'dan rivayet edildiğine göre, o şöyle demiştir: Peygamber -sallallahu aleyhi ve sellem- şöyle buyurmuştur: «Sahur yapın, çünkü sahurda bereket vardır.»",
    hadeethAr:
        'عن أَنَسِ بْنِ مَالِكٍ رَضِيَ اللَّهُ عَنْهُ قَالَ: قَالَ النَّبِيُّ صَلَّى اللهُ عَلَيْهِ وَسَلَّمَ: «تَسَحَّرُوا، فَإِنَّ فِي السَّحُورِ بَرَكَةً».',
    attribution: 'Muttefekun aleyh',
    grade: 'Sahih Hadis',
    explanation:
        'Peygamber Efendimiz -sallallahu aleyhi ve sellem- sahur yapmaya teşvik etmiştir. Sahur, oruca hazırlanmak için gecenin sonunda yemek yemektir. Çünkü onda büyük bir bereket ve çok hayır vardır: ecir ve sevap kazanmak, gecenin son vaktinde kalkıp dua etmek, oruca güç kazanmak, ibadete daha zinde olmak ve orucun meşakkatini hafifletmek gibi faydalar içerir.',
    hints: [
      'Hadiste, sahurun müstehap oluşu ve onu yaparak şer‘î emre uymanın teşvik edilmesi vardır.',
      'İbn Hacer -rahimehullah- şöyle demiştir: Sahur, bir kişinin yiyecek ve içeceklerden çok az bir miktar atıştırmasıyla da gerçekleşmiş olur.',
    ],
    source: 'HadeethEnc.com',
  );
}
