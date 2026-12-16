import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/ai_message.dart';

class AiAssistantState {
  final List<AiMessage> messages;
  final bool isThinking;
  final int remainingQuestions;
  final int dailyLimit;
  final String? errorMessage;

  const AiAssistantState({
    this.messages = const [],
    this.isThinking = false,
    this.remainingQuestions = 999,
    this.dailyLimit = 999,
    this.errorMessage,
  });

  AiAssistantState copyWith({
    List<AiMessage>? messages,
    bool? isThinking,
    int? remainingQuestions,
    int? dailyLimit,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AiAssistantState(
      messages: messages ?? this.messages,
      isThinking: isThinking ?? this.isThinking,
      remainingQuestions: remainingQuestions ?? this.remainingQuestions,
      dailyLimit: dailyLimit ?? this.dailyLimit,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// 100% Cihaz İçi (Çevrimdışı) Beyân İlmihal & Manevi Rehber Motoru.
/// Hiçbir harici yapay zekâ API'sine bağlanmaz; 4+ tüm yaş grupları için güvenlidir.
class AiAssistantNotifier extends StateNotifier<AiAssistantState> {
  AiAssistantNotifier()
      : super(const AiAssistantState(
          messages: [],
          remainingQuestions: 999,
          dailyLimit: 999,
        ));

  Future<void> refreshQuota(bool isPremium) async {
    if (!mounted) return;
    state = state.copyWith(remainingQuestions: 999, dailyLimit: 999, clearError: true);
  }

  Future<int> getRemainingQuota(bool isPremium) async => 999;

  Future<bool> canAskQuestion(bool isPremium) async => true;

  Future<void> grantBonusQuestions([int bonusCount = 1]) async {}

  void resetChat() {
    state = state.copyWith(messages: const [], isThinking: false, clearError: true);
  }

  Future<bool> askQuestion(String question, {required bool isPremium}) async {
    final query = question.trim();
    if (query.isEmpty) return false;

    final userMsg = AiMessage(
      id: 'usr_${DateTime.now().millisecondsSinceEpoch}',
      text: query,
      isUser: true,
      timestamp: DateTime.now(),
    );

    state = state.copyWith(
      messages: [...state.messages, userMsg],
      isThinking: true,
      clearError: true,
    );

    // Kısa doğal okuma gecikmesi (tamamen cihaz içi, ağ çağrısı yok)
    await Future.delayed(const Duration(milliseconds: 220));
    if (!mounted) return false;

    final reply = _generateIntelligentIslamicReply(query);

    state = state.copyWith(
      messages: [...state.messages, reply],
      isThinking: false,
    );

    return true;
  }

  static String _normalizeQuery(String text) {
    var s = text.toLowerCase().trim();
    s = s.replaceAll('ı', 'i')
         .replaceAll('ğ', 'g')
         .replaceAll('ü', 'u')
         .replaceAll('ş', 's')
         .replaceAll('ö', 'o')
         .replaceAll('ç', 'c')
         .replaceAll('â', 'a')
         .replaceAll('î', 'i')
         .replaceAll('û', 'u');
    return s;
  }

  AiMessage _generateIntelligentIslamicReply(String query) {
    final raw = query.trim();
    final q = _normalizeQuery(raw);

    // ── 1. Hz. Âdem (a.s.) Vefatı, Yaşı ve Hayatı ─────────────────────
    if (q.contains('adem')) {
      if (q.contains('olum') || q.contains('oldu') || q.contains('vefat') ||
          q.contains('yil') || q.contains('yas') || q.contains('tarih')) {
        return AiMessage(
          id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
          text: 'Hz. Âdem\'in (a.s.) Vefatı ve Yaşı Hakkında İslami Kaynaklar:\n\n'
              'Hz. Âdem (a.s.) için miladi veya hicri kesin bir takvim yılı (tarih) zikretmek mümkün değildir; '
              'zira o devirde insanlık tarafından kullanılan yazılı bir takvim ve milat sistemi bulunmamaktaydı.\n\n'
              'Ancak Sahih Sünnet, muteber tefsirler ve İslam tarihi kaynaklarında (İbn Kesir el-Bidâye ve\'n-Nihâye, Taberî) '
              'Hz. Âdem\'in vefatı hakkında şu sahih bilgiler nakledilir:\n\n'
              '• Ömrü ve Yaşı: Muteber rivayetlerde Hz. Âdem\'in yaklaşık 930 ile 1000 yıl arasında yaşadığı belirtilmektedir. '
              'Tirmizî\'de geçen sahih bir hadis rivayetine göre Hz. Âdem\'e 1000 yıl ömür takdir edilmiş, bunun bir kısmını zürriyetinden Hz. Davud\'a bağışlamıştır.\n\n'
              '• Vefat Ettiği Gün: Peygamber Efendimiz (s.a.v.) buyurmuştur ki: "Üzerine güneşin doğduğu en hayırlı gün cuma günüdür; Âdem o gün yaratılmış, o gün yeryüzüne indirilmiş, tövbesi o gün kabul edilmiş ve o gün vefat etmiştir." (Müslim, Cuma 18).\n\n'
              '• Cenazesi ve Defni: Hz. Âdem vefat ettiğinde melekler cennetten getirdikleri kefen ve kokularla cenazesini yıkamış, kefenlemiş, '
              'cenaze namazını oğlu Hz. Şit (a.s.) kıldırmış ve kabre konulmuştur. Melekler insanlığa: "Ey Âdemoğulları! İşte ölülerinizin techiz ve tekfin sünneti böyledir" buyurmuşlardır.',
          isUser: false,
          timestamp: DateTime.now(),
          references: const [
            'Sahih-i Müslim, Cuma 18 (Hadis no: 854)',
            'Tirmizî, Tefsîru\'l-Kur\'ân 7 (Hadis no: 3076)',
            'İbn Kesir, el-Bidâye ve\'n-Nihâye, Cilt 1, Hz. Âdem\'in Vefatı',
            'Taberî Tarihi, Cilt 1',
          ],
          suggestedFollowUps: const [
            'Hz. Âdem cennetten nasıl ve niçin indirilmiştir?',
            'Hz. Âdem\'in tevbesi Kur\'an\'da nasıl anlatılır?',
            'İlk insan ve peygamber olarak Hz. Âdem\'in fazileti nedir?',
          ],
        );
      }

      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Hz. Âdem (a.s.) İlk İnsan ve İlk Peygamberdir:\n\n'
            'Kur\'an-ı Kerim\'e göre Allah Teâlâ Hz. Âdem\'i topraktan (salsâl ve tîn-i lâzib) yaratmış, '
            'kendi ruhundan üflemiş ve ona bütün varlıkların isimlerini (esmâyı) öğretmiştir (Bakara Suresi, 31).\n\n'
            '• İmtihan ve Tövbe: Cennette yasaklanan ağaçtan yedikten sonra şeytanın aldatmasıyla yeryüzüne indirilmiş, '
            'ancak Rabbinden vahiy ve kelimeler alarak tövbe etmiş ve tövbesi kabul buyrulmuştur: "Rabbimiz! Biz kendimize zulmettik. Eğer bizi bağışlamaz ve bize merhamet etmezsen elbette hüsrana uğrayanlardan oluruz." (A\'râf Suresi, 23).\n\n'
            '• Peygamberliği: Hz. Âdem hem insanlığın atası hem de yeryüzündeki ilk peygamber ve ilk tevhîd tebliğcisidir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Bakara Suresi 30-38. Ayetler',
          'Kur\'an-ı Kerim, A\'râf Suresi 19-25. Ayetler',
        ],
        suggestedFollowUps: const [
          'Hz. Âdem kaç yıl yaşamış ve ne zaman vefat etmiştir?',
          'Hz. Şit ve Hz. İdris peygamberlerin hayatı nasıldır?',
        ],
      );
    }

    // ── 2. Peygamber Efendimiz Hz. Muhammed (s.a.v.) ─────────────────
    if (q.contains('muhammed') || q.contains('peygamber efendimiz') || q.contains('resulullah') ||
        (q.contains('peygamber') && (q.contains('dogum') || q.contains('vefat') || q.contains('hayat') || q.contains('kac yas')))) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Peygamber Efendimiz Hz. Muhammed Mustafa (s.a.v.):\n\n'
            '• Doğumu: 20 Nisan 571 (12 Rebiülevvel) Pazartesi sabahı Mekke-i Mükerreme\'de dünyaya teşrif etmiştir.\n'
            '• Risalet (Peygamberlik): 40 yaşında (610 Miladi) Ramazan ayında Hira Mağarası\'nda Cebrail (a.s.) vasıtasıyla Alak Suresi\'nin ilk 5 ayeti vahyedilerek peygamberlikle müjdelenmiştir.\n'
            '• Hicret: 622 yılında Mekke\'den Medine\'ye hicret etmiş, İslam Devleti ve Medine Sözleşmesi tesis edilmiştir.\n'
            '• Vefatı: 8 Haziran 632 (12 Rebiülevvel 11 Hicri) Pazartesi günü 63 yaşında Medine-i Münevvere\'de refik-i a\'lâya irtihal eylemiştir. Kabr-i şerifleri Mescid-i Nebevi\'de Hücre-i Saadet\'tedir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Ahzâb Suresi 40. Ayet: "Muhammed Allah\'ın Resûlü ve peygamberlerin sonuncusudur."',
          'Sahih-i Buhârî ve Sahih-i Müslim Siyer Kaynakları',
        ],
        suggestedFollowUps: const [
          'Veda Hutbesi\'nin ana mesajları nelerdir?',
          'Peygamber Efendimiz\'in sünnetlerine uymanın fazileti nedir?',
        ],
      );
    }

    // ── 3. Diğer Ulû\'l-Azm Peygamberler ──────────────────────────────
    if (q.contains('nuh') || q.contains('tufan') || q.contains('ibrahim') || q.contains('musa') ||
        q.contains('isa') || q.contains('yusuf') || q.contains('yunus') || q.contains('eyyub')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Kur\'an-ı Kerim\'de Bildirilen Mübarek Peygamberler:\n\n'
            'İslam akidesine göre bütün peygamberler Allah tarafından insanlığa tevhid inancını tebliğ etmek üzere gönderilmiş hak elçilerdir (Bakara, 285):\n\n'
            '• Hz. Nuh (a.s.): 950 sene kavmini tevhide davet etmiş (Ankebût, 14), tufan ile inananlar gemide necat bulmuştur.\n'
            '• Hz. İbrahim (a.s.): Halîlullah\'tır; Nemrud\'un ateşi ona gül bahçesi olmuş, Kâbe-i Muazzama\'yı oğlu Hz. İsmail ile inşa etmiştir.\n'
            '• Hz. Musa (a.s.): Kelîmullah\'tır; Firavun zulmüne karşı Kızıldeniz mucizesiyle kavmini kurtarmış ve Tevrat kendisine indirilmiştir.\n'
            '• Hz. İsa (a.s.): Rûhullah\'tır; Hz. Meryem\'den babasız olarak mucizevi biçimde dünyaya gelmiş, semaya yükseltilmiştir (Nisa, 157-158).\n'
            '• Hz. Yusuf (a.s.): Ahsenü\'l-Kasas (kıssaların en güzeli) sahibi, sabır, iffet ve tevekkül timsalidir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Bakara Suresi 285. Ayet',
          'Kur\'an-ı Kerim, Enbiyâ Suresi',
          'Kur\'an-ı Kerim, Yûsuf Suresi',
        ],
        suggestedFollowUps: const [
          'Hz. Yunus\'un balığın karnındaki duası nedir?',
          'Hz. Eyyub\'un şifa ve sabır duası nasıldır?',
        ],
      );
    }

    // ── 4. Kabir, Ölüm, Ahiret ve Cennet-Cehennem ───────────────────
    if (q.contains('olum') || q.contains('kabir') || q.contains('ahiret') ||
        q.contains('cennet') || q.contains('cehennem') || q.contains('kiyamet') ||
        q.contains('munker') || q.contains('sual') || q.contains('azap')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Ölüm, Kabir Hayatı (Berzah) ve Ahiret İnancı:\n\n'
            'Ölüm bir yok oluş değil, fani dünyadan ebedi ahiret yurduna geçiş köprüsüdür. '
            'Kur\'an-ı Kerim\'de: "Her nefis ölümü tadacaktır; sonra bize döndürüleceksiniz." (Ankebût, 57) buyrulur.\n\n'
            '• Kabir ve Münker-Nekir Sualleri: Vefat eden kimseye kabirde Münker ve Nekir melekleri: "Rabbin kim? Dinin ne? Peygamberin kim?" suallerini tevcih ederler. İman ve salih amel sahibi kimse bu suallere sükunetle cevap verir ve kabri cennet bahçelerinden bir bahçe olur.\n\n'
            '• Kıyamet ve Diriliş (Ba\'s): İsrafil\'in (a.s.) Sûr\'a üflemesiyle bütün mahlukat diriltilip Mahşer meydanında toplanır.\n\n'
            '• Mizan ve Sırat: İyilikler ve kötülükler hassas adalet mizanında tartılır; Sırat köprüsünden geçilerek cennet veya cehennem menziline varılır.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Âl-i İmrân Suresi 185. Ayet',
          'Kur\'an-ı Kerim, Ankebût Suresi 57. Ayet',
          'Tirmizî, Cenâiz 70 (Kabir suali ve berzah hadisi)',
        ],
        suggestedFollowUps: const [
          'Kabir azabından korunmak için hangi sure okunur (Mülk Suresi)?',
          'Vefat eden yakınlarımız için ne yapabiliriz?',
        ],
      );
    }

    // ── 5. Kaza Namazları ve Borçlar ─────────────────────────────────
    if (q.contains('kaza') || q.contains('borc')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Kaza Namazları ve Borçların İfası:\n\n'
            'Geçmişte kılınamayan farz namazların ve vitir namazının kazası farzdır. '
            'Sünnet namazların (sabah namazının sünneti o günün öğle vaktine kadar hariç) kazası kılınmaz.\n\n'
            'Kaza Namazına Nasıl Niyet Edilir?\n'
            '• "Niyet ettim Allah rızası için, üzerimde borç olan ilk (veya son) kazaya kalmış sabah / öğle / ikindi / akşam / yatsı namazının farzını kılmaya."\n'
            '• Vitir namazı için: "Üzerimde borç olan ilk vitir namazının vacibini kılmaya."\n\n'
            'Tavsiye Edilen Kılınış Düzeni:\n'
            'Her vakit namazının ardından o vaktin bir kaza namazını kılmak (örneğin öğle namazından sonra 4 rekat öğle kazası) '
            'düzenli ve aksatmadan borçları eritmenin en kolay ve mübarek yoludur.\n\n'
            'Kaza namazı kılınırken kamet getirmek sünnettir; peş peşe kılınacaksa tek kamet de yeterlidir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Sahih-i Müslim, Mesâcid 314: "Kim bir namazı unutur veya uykuda kalırsa, hatırladığı vakit onu kılsın."',
          'Diyanet İşleri Başkanlığı Din İşleri Yüksek Kurulu Kaza Namazı Fetvası',
        ],
        suggestedFollowUps: const [
          'Sehiv secdesi hangi durumlarda gerekir?',
          'Kaza namazı hangi vakitlerde (kerahat) kılınmaz?',
        ],
      );
    }

    // ── 6. Sehiv Secdesi (Yanılma Secdesi) ───────────────────────────
    if (q.contains('sehiv') || q.contains('yanilma')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Sehiv Secdesi Nedir ve Nasıl Yapılır?\n\n'
            'Sehiv secdesi, namazın rükünlerinden (farzlarından) birinin unutularak geciktirilmesi '
            'veya vaciplerinden birinin unutularak terk edilmesi ya da geciktirilmesi halinde yapılan telafi secdesidir.\n\n'
            'Sehiv Secdesinin Yapılışı:\n'
            '1. Son oturuşta sadece Ettehiyyâtü duası okunur.\n'
            '2. Yalnızca sağ tarafa selâm verilir.\n'
            '3. "Allâhu Ekber" diyerek peş peşe iki defa secdeye gidilir; secdelerde üçer kez "Sübhâne Rabbiye\'l-a\'lâ" denir.\n'
            '4. İkinci secdeden kalkıp tekrar oturulur; Ettehiyyâtü, Allâhümme Salli, Allâhümme Bârik ve Rabbenâ duaları okunur.\n'
            '5. Önce sağa, sonra sola selâm verilerek namaz tamamlanır.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Sahih-i Buhârî, Sehv 1',
          'Diyanet İslam İlmihali, İbadetler Bölümü',
        ],
        suggestedFollowUps: const [
          'Fatiha\'dan sonra zammı sure unutulursa ne yapılır?',
          'Namazda rekat sayısı unutulursa ne yapılmalıdır?',
        ],
      );
    }

    // ── 7. Abdest ve Gusül (Boy Abdesti) ──────────────────────────────
    if (q.contains('abdest') || q.contains('gusul') || q.contains('boy abdesti') ||
        q.contains('teyemmum') || q.contains('hayiz') || q.contains('cunupluk')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Abdest ve Guslün Hükümleri:\n\n'
            'Namaz Abdestinin 4 Farzı (Mâide Suresi, 6. Ayet):\n'
            '1. Yüzü bir defa yıkamak.\n'
            '2. Kolları dirseklerle beraber yıkamak.\n'
            '3. Başın en az dörtte birini ıslak elle mesh etmek.\n'
            '4. Ayakları topuklarla beraber yıkamak.\n\n'
            'Gusül (Boy Abdesti) Farzları:\n'
            '1. Ağza bol su alıp boğaza kadar çalkalamak (Mazmaza).\n'
            '2. Burna genze kadar su çekip temizlemek (İstinşak).\n'
            '3. Bütün vücudu iğne ucu kadar kuru yer kalmayacak şekilde yıkamak.\n\n'
            'Abdesti Bozan Başlıca Haller:\n'
            'Ön ve arkadan çıkan her türlü necaset, vücuttan kan veya cerahat akması, ağız dolusu kusmak, yan yatarak veya dayanarak uyumak ve namazda sesli gülmek.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Mâide Suresi 6. Ayet',
          'Sahih-i Müslim, Tahâret 1',
        ],
        suggestedFollowUps: const [
          'Mest üzerine mesh nasıl yapılır?',
          'Teyemmüm hangi şartlarda ve nasıl alınır?',
        ],
      );
    }

    // ── 8. Oruç, Ramazan, Sahur ve İftar ─────────────────────────────
    if (q.contains('oruc') || q.contains('ramazan') || q.contains('sahur') ||
        q.contains('iftar') || q.contains('kefaret') || q.contains('fidye')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Oruç, Kaza ve Kefaret Hükümleri:\n\n'
            'Orucu Bozmayan Haller:\n'
            '• Unutarak bir şey yemek veya içmek (hatırlanınca hemen bırakıp ağzı çalkalamak şartıyla oruç bozulmaz; Efendimiz "Allah ona yedirip içirmiştir" buyurmuştur).\n'
            '• Koku koklamak, göze damla damlatmak.\n'
            '• Boğaza su kaçırmamak şartıyla duş almak veya serinlemek.\n'
            '• Diş fırçalamak (macun boğaza yutulmadığı takdirde).\n\n'
            'Yalnızca Kazayı Gerektirenler:\n'
            'Hata ile boğaza su kaçması, besleyici olmayan şeylerin yutulması, ilaç almak veya iğne yaptırmak.\n\n'
            'Kefareti (60 Gün Kesintisiz + 1 Gün Kaza) Gerektirenler:\n'
            'Ramazan orucunu mazeretsiz, bilerek ve kasten yiyip içmek veya cinsi münasebette bulunmak.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Bakara Suresi 183-187. Ayetler',
          'Sahih-i Buhârî, Savm 26',
        ],
        suggestedFollowUps: const [
          'Fidye kimlere verilir ve miktarı nedir?',
          'İğne yaptırmak orucu bozar mı?',
        ],
      );
    }

    // ── 9. Zekat, Fitre, Sadaka ve Kurban ────────────────────────────
    if (q.contains('zekat') || q.contains('fitre') || q.contains('sadaka') ||
        q.contains('nisap') || q.contains('kurban')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Zekât, Sadaka ve Mali İbadetler:\n\n'
            'Zekât Kimlere Farzdır?\n'
            'Asli ihtiyaçları ve borçları dışında nisap miktarı (80.18 gram altın veya buna denk nakit para/ticaret malı) '
            'mala sahip olan ve bu malın üzerinden bir kameri yıl (354 gün) geçen her hür ve baliğ Müslümana farzdır.\n\n'
            'Oran ve Hesaplama:\n'
            'Nakit para, altın, gümüş ve ticaret mallarında oran %2.5 (1/40) olarak verilir.\n\n'
            'Kimlere Verilir?\n'
            'Fakirlere, yoksullara (miskinlere), borçlulara, yolda kalmış muhtaçlara verilir (Tevbe Suresi 60. Ayet).\n\n'
            'Kimlere Verilmez?\n'
            'Kişinin bakmakla yükümlü olduğu usûl (anne, baba, dede, nine) ve fürûuna (evlat, torunlar), eşine ve zengin kişilere zekât verilmez.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Tevbe Suresi 60. Ayet',
          'Sahih-i Buhârî, Zekât 1',
        ],
        suggestedFollowUps: const [
          'Fitre (Sadaka-i Fıtır) ne zaman ve kime verilir?',
          'Kurban kesmenin fıkhi hükümleri nelerdir?',
        ],
      );
    }

    // ── 10. Vesvese, Nazar, Manevi Korunma ve Şifa ───────────────────
    if (q.contains('vesvese') || q.contains('nazar') || q.contains('korku') ||
        q.contains('huzur') || q.contains('felak') || q.contains('nas') || q.contains('ayetel kursi')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Vesvese, Nazar ve Manevi Korunma Yolları:\n\n'
            'Vesvese Geldiğinde Ne Yapılmalıdır?\n'
            'Vesvese şeytanın kalbe attığı kuruntudur. Peygamber Efendimiz (s.a.v.) kalbe vesvese geldiğinde üzerinde durulmamasını, '
            '"Âmentü billâhi ve rusulih" (Allah\'a ve peygamberlerine iman ettim) denilerek Eûzü-Besmele çekilmesini öğütlemiştir.\n\n'
            'Nazara ve Şerre Karşı En Güçlü Manevi Kalkanlar:\n'
            '• Âyetü\'l-Kürsî: Namazlardan sonra ve yatarken okunduğunda sabaha dek Allah\'ın hıfz ve himayesi altına alır.\n'
            '• Muavvizeteyn (Felak ve Nâs Sureleri) ve İhlâs: Sabah ve akşam üçer defa okunması her türlü şerden muhafaza eder.\n'
            '• Efendimiz\'in Şifa Duası: "Eûzü bi-kelimâtillâhi\'t-tâmmâti min külli şeytânin ve hâmmetin ve min külli aynin lâmmeh." (Her türlü şeytandan, zararlı mahluktan ve kem gözlerden Allah\'ın tastamam kelimelerine sığınırım).',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Sahih-i Müslim, Îmân 212',
          'Sahih-i Buhârî, Tıbb 38 (Muavvizeteyn ve Nazar)',
        ],
        suggestedFollowUps: const [
          'Âyetü\'l-Kürsî\'nin faziletleri nelerdir?',
          'İstihare namazı ve duası nasıl yapılır?',
        ],
      );
    }

    // ── 11. Dinler Tarihi ve İslam\'ın Bakışı ──────────────────────────
    if (q.contains('dinler') || q.contains('hristiyan') || q.contains('yahudi') ||
        q.contains('incil') || q.contains('tevrat')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'İslam\'ın Diğer Semavi Dinlere ve Peygamberlere Bakışı:\n\n'
            'İslam inancına göre Hz. Âdem\'den Hz. Muhammed (s.a.v.)\'e kadar gönderilen bütün peygamberler '
            'aynı tevhid davasını tebliğ etmişlerdir. Bir Müslüman; Hz. İbrahim, Hz. Musa ve Hz. İsa (aleyhimüsselâm) '
            'dahil olmak üzere bütün peygamberlere ve onlara vahyedilen kitapların asıllarına iman etmekle mükelleftir (Bakara, 285).\n\n'
            'Kur\'an-ı Kerim\'in Konumu:\n'
            '• Kur\'an-ı Kerim, önceki ilahi mesajları tasdik edici ve kemale erdirici son ilahi vahiydir.\n'
            '• İslam, Ehl-i Kitap ile adalet, nezaket ve güzel ahlak çerçevesinde bir arada yaşamayı emreder (Ankebût Suresi, 46. Ayet).\n'
            '• Din ve vicdan özgürlüğü esastır: "Dinde zorlama yoktur; artık hak ile batıl apaçık ayrılmıştır." (Bakara, 256).',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Bakara Suresi 136 ve 285. Ayetler',
          'Kur\'an-ı Kerim, Ankebût Suresi 46. Ayet',
        ],
        suggestedFollowUps: const [
          'Peygamberlere iman İslam\'da ne anlama gelir?',
          'İslam\'da din ve vicdan hürriyeti nasıldır?',
        ],
      );
    }

    // ── 12. Kul Hakkı, Anne-Baba ve Ahlak ─────────────────────────────
    if (q.contains('kul hakki') || q.contains('anne') || q.contains('baba') ||
        q.contains('giybet') || q.contains('yalan') || q.contains('tovbe') || q.contains('tevbe')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Kul Hakkı, Anne-Baba Rızası ve Tövbe Hükümleri:\n\n'
            '• Kul Hakkının Ağırlığı: Allah Teâlâ kendi hakkı olan günahları tövbe ile affedebilir; ancak kul hakkını, hak sahibi kul hakkından vazgeçmedikçe veya helalleşmedikçe bağışlamaz. Kul hakkına giren kimsenin dünyada helalleşmesi farzdır.\n\n'
            '• Anne-Baba Hakkı: Kur\'an-ı Kerim\'de Allah\'a ibadetten hemen sonra anne-babaya iyilik emredilmiştir: "Onlara \'öf\' bile deme, onları azarlama; ikisine de güzel ve tatlı söz söyle." (İsrâ Suresi, 23).\n\n'
            '• Samimi Tövbe (Tevbe-i Nasûh): Günahı hemen terk etmek, işlediğine pişman olmak, bir daha dönmemeye azmetmek ve varsa kul hakkını ödeyip helalleşmekle tamam olur.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, İsrâ Suresi 23-24. Ayetler',
          'Sahih-i Buhârî, Mezâlim 10 (Kul hakkı ve helalleşme)',
          'Tirmizî, Daavât 88 (Seyyidü\'l-İstiğfar)',
        ],
        suggestedFollowUps: const [
          'Seyyidü\'l-İstiğfar (büyük tevbe) duası nasıldır?',
          'Gıybetten kurtulmak için ne yapılmalıdır?',
        ],
      );
    }

    // ── 13. Sehiv Secdesi ────────────────────────────────────────────
    if (q.contains('sehiv') || q.contains('yanilma') || q.contains('unut')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Sehiv (Yanılma) Secdesi Nasıl Yapılır?\n\n'
            'Namazın farzlarından birini geciktirme veya vaciplerinden birini unutarak terk etme ya da geciktirme durumunda sehiv secdesi vacip olur.\n\n'
            '• Yapılışı: Namazın son oturuşunda sadece Ettehiyyâtü okunur ve sağ tarafa selam verilir.\n'
            '• Ardından "Allâhü Ekber" diyerek iki defa secdeye gidilir ve tekrar oturulur.\n'
            '• Bu oturuşta Ettehiyyâtü, Salli-Bârik ve Rabbenâ duaları okunarak önce sağa sonra sola selam verilip namaz tamamlanır.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Diyanet İşleri Başkanlığı, İslam İlmihali (Sehiv Secdesi)',
          'Sahih-i Buhârî, Sehv 1-5',
        ],
        suggestedFollowUps: const [
          'Seferilik (yolculukta namaz) nasıl kılınır?',
          'Kaza namazına nasıl niyet edilir?',
        ],
      );
    }

    // ── 14. Seferilik / Yolculukta Namaz ─────────────────────────────
    if (q.contains('seferi') || q.contains('yolcu') || q.contains('seyahat')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Seferilik (Yolculukta Namaz) Hükümleri:\n\n'
            'Hanefî mezhebine göre ikamet ettiği yerden en az 90 km uzaklığa gitmek ve orada 15 günden az kalmak niyetiyle yola çıkan kimse seferi sayılır.\n\n'
            '• Dört Rekatlı Farzlar: Öğle, ikindi ve yatsı namazlarının 4 rekatlık farzları 2 rekat olarak kısaltılarak kılınır.\n'
            '• Sabah, Akşam ve Vitir: Sabah (2), akşam (3) ve vitir (3) namazları kısaltılmaz, normal kılınır.\n'
            '• Sünnetler: İmkân ve huzur varsa kılınması faziletlidir; telaş ve zorluk halinde terk edilebilir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Nisâ Suresi 101. Ayet',
          'Diyanet İşleri Başkanlığı, İlmihal I (Seferilik)',
        ],
        suggestedFollowUps: const [
          'Teheccüd namazı nasıl ve ne zaman kılınır?',
          'Gusül ve teyemmüm nasıl alınır?',
        ],
      );
    }

    // ── 15. Teheccüd, Vitir ve Gece Namazları ────────────────────────
    if (q.contains('teheccud') || q.contains('vitir') || q.contains('teravih')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Teheccüd, Vitir ve Gece Namazları:\n\n'
            '• Teheccüd Namazı: Yatsı namazından sonra bir miktar uyuyup uyanarak imsak vaktine kadar kılınan çok faziletli bir nafile namazdır. En az 2, tercihen 8 veya 12 rekat (ikişer rekat halinde) kılınır.\n'
            '• Vitir Namazı: Yatsı namazının ardından imsak vaktine kadar kılınan 3 rekatlık vacip namazdır. Üçüncü rekatta zamm-ı sureden sonra tekbir alınıp Kunut duaları okunur.\n'
            '• Teravih Namazı: Ramazan ayına mahsus, yatsı namazından sonra kılınan 20 rekatlık sünnet-i müekkededir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, İsrâ Suresi 79. Ayet',
          'Diyanet İşleri Başkanlığı, İslam İlmihali',
        ],
        suggestedFollowUps: const [
          'Sehiv secdesi nasıl yapılır?',
          'Sabah namazına rahat kalkmak için tavsiyeler',
        ],
      );
    }

    // ── 16. Gusül ve Teyemmüm ────────────────────────────────────────
    if (q.contains('gusul') || q.contains('boy abdesti') || q.contains('teyemmum')) {
      return AiMessage(
        id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
        text: 'Gusül (Boy Abdesti) ve Teyemmüm:\n\n'
            '• Guslün 3 Farzı (Hanefî): Ağza su verip çalkalamak, buruna su çekip temizlemek ve iğne ucu kadar kuru yer kalmayacak şekilde bütün bedeni yıkamaktır.\n'
            '• Sünnete Uygun Gusül: Besmele ve niyetle başlanır, normal abdest alınır, ardından önce başa, sonra sağ ve sol omuza üçer kez su dökülerek tüm beden yıkanır.\n'
            '• Teyemmüm: Su bulunmadığında veya suyu kullanmaya sağlık/imkân engeli olduğunda temiz toprak cinsinden bir yüzeye eller iki kez vurularak önce yüz, sonra kollar meshedilir.',
        isUser: false,
        timestamp: DateTime.now(),
        references: const [
          'Kur\'an-ı Kerim, Mâide Suresi 6. Ayet',
          'Diyanet İşleri Başkanlığı, Temel İlmihal',
        ],
        suggestedFollowUps: const [
          'Abdestin farzları ve bozan durumlar nelerdir?',
          'Seferilikte namaz nasıl kılınır?',
        ],
      );
    }

    // ── 17. Genel İslami Rehberlik ve Hikmet Yanıtı ───────────────────
    return AiMessage(
      id: 'ai_ans_${DateTime.now().millisecondsSinceEpoch}',
      text: 'Beyân Çevrimdışı İlmihal & Manevi Rehber:\n\n'
          'Bu rehber tamamen cihazınızda (internetsiz ve gizlilik odaklı) çalışır. Sorduğunuz konuda doğrudan eşleşen bir ilmihal maddesi bulunamadı; ancak Kur\'an-ı Kerim ve Sahih Sünnet\'in temel ölçüsü şudur:\n\n'
          'Peygamber Efendimiz (s.a.v.) buyurmuştur ki: "Kolaylaştırınız, zorlaştırmayınız; müjdeleyiniz, nefret ettirmeyiniz." (Buhârî, İlim 11).\n\n'
          'Aşağıdaki konulardan birini yazarak anında detaylı bilgi alabilirsiniz:\n'
          '• Abdest, Gusül ve Teyemmüm\n'
          '• Namaz, Kaza Namazı, Sehiv Secdesi, Seferilik, Teheccüd, Vitir\n'
          '• Oruç, Zekât, Fitre ve Günlük Dualar\n'
          '• İnşirah Suresi, Tevbe & İstiğfar, Peygamberler Tarihi',
      isUser: false,
      timestamp: DateTime.now(),
      references: const [
        'Kur\'an-ı Kerim, Bakara Suresi 153. Ayet',
        'Diyanet İşleri Başkanlığı Temel İlmihal Kaynakları',
      ],
      suggestedFollowUps: const [
        'Sehiv secdesi nasıl yapılır?',
        'Seferilik (yolculukta namaz) nasıl kılınır?',
        'Teheccüd ve vitir namazı nasıl kılınır?',
      ],
    );
  }
}

final aiAssistantProvider =
    StateNotifierProvider<AiAssistantNotifier, AiAssistantState>((ref) {
  return AiAssistantNotifier();
});
