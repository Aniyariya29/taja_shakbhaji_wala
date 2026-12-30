import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:url_launcher/url_launcher.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

// ============================================================
// Colours
// ============================================================
const kForest = Color(0xFF1B4332);
const kCream = Color(0xFFF8F9FA);
const kCoral = Color(0xFFE63946);
const kGreen = Color(0xFF2D6A4F);
const kGrey = Color(0xFF6C757D);

// ============================================================
// Notification
// ============================================================
const kChannelId = 'daily_prices';
const kChannelName = 'દૈનિક ભાવ';
const kChannelDesc = 'સવારે ૧૦ વાગ્યે ભાવ નાખવાની યાદ';
const kNotifTitle = '🥬 સવારના ૧૦ વાગ્યા છે!';
const kNotifBody = 'આજના શાકભાજીના ભાવ નાખવા માટે અહીં અડો.';

// ============================================================
// Spoken text
// ============================================================
const kOnboardingText =
    'નમસ્તે! આ એપ વાપરવી સાવ સહેલી છે. તમારે કંઈ જ લખવાનું નથી. '
    'હું એક-એક શાકભાજીનું નામ પૂછીશ, તમારે ફક્ત તેનો ભાવ બોલવાનો છે, જેમ કે વીસ રૂપિયા. '
    'જો કોઈ શાક આજે ન હોય તો નથી બોલજો. '
    'અને જ્યારે બધા શાક પૂરા થઈ જાય ત્યારે બસ આટલું જ બોલજો. '
    'છેલ્લે વોટ્સએપ ખૂલશે, ત્યાં તાજા શાકભાજીવાળા ગ્રુપ પર એક વાર દબાવીને મોકલો બટન દબાવજો. '
    'ચાલો શરૂ કરીએ!';

const kGreetingText = 'નમસ્તે! ચાલો આજના શાકભાજીના ભાવ લખીએ.';

// ============================================================
// Vegetable data
// ============================================================
class Veg {
  final String name;
  final String unit;
  const Veg(this.name, this.unit);
}

const String kUnitKg = '૧ કિલો';
const String kUnit250g = '૨૫૦ ગ્રામ';

const List<Veg> kSeasonalVegs = [
  Veg('બટાકા', kUnitKg),
  Veg('ડુંગળી', kUnitKg),
  Veg('ટામેટા', kUnitKg),
  Veg('રીંગણ', kUnitKg),
  Veg('ભીંડા', kUnitKg),
  Veg('ફ્લાવર', kUnitKg),
  Veg('કોબી', kUnitKg),
  Veg('દૂધી', kUnitKg),
  Veg('કારેલા', kUnitKg),
  Veg('ગવાર', kUnitKg),
  Veg('ચોળી', kUnitKg),
  Veg('તુવેર', kUnitKg),
  Veg('વટાણા', kUnitKg),
  Veg('ગાજર', kUnitKg),
  Veg('મૂળા', kUnitKg),
  Veg('બીટ', kUnitKg),
  Veg('ગલકા', kUnitKg),
  Veg('તુરિયા', kUnitKg),
  Veg('પરવળ', kUnitKg),
  Veg('ટીંડોળા', kUnitKg),
  Veg('સક્કરિયા', kUnitKg),
  Veg('સુરણ', kUnitKg),
  Veg('કેપ્સિકમ', kUnitKg),
  Veg('કાકડી', kUnitKg),
  Veg('પાલક', kUnitKg),
  Veg('મેથી', kUnitKg),
  Veg('પાપડી', kUnitKg),
  Veg('કંકોડા', kUnitKg),
  Veg('લીલા મરચા', kUnit250g),
  Veg('આદુ', kUnit250g),
  Veg('કોથમીર', kUnit250g),
  Veg('લીંબુ', kUnit250g),
  Veg('લસણ', kUnit250g),
  Veg('ફુદીનો', kUnit250g),
  Veg('મીઠો લીમડો', kUnit250g),
];

// ============================================================
// Gujarati text helpers
// ============================================================
const List<String> kGujDigits = ['૦', '૧', '૨', '૩', '૪', '૫', '૬', '૭', '૮', '૯'];

String toGujNum(int n) =>
    n.toString().split('').map((c) => kGujDigits[int.parse(c)]).join();

/// Converts Gujarati digits (૦-૯) to ASCII (0-9).
String gujToAscii(String s) {
  final b = StringBuffer();
  for (final r in s.runes) {
    if (r >= 0x0AE6 && r <= 0x0AEF) {
      b.write(r - 0x0AE6);
    } else {
      b.writeCharCode(r);
    }
  }
  return b.toString();
}

/// Keeps only Gujarati letters, ASCII letters and digits, separated by single spaces.
String normalizeText(String s) => s
    .replaceAll(RegExp(r'[^\u0A80-\u0AFFa-zA-Z0-9\s]', unicode: true), ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

// Spoken Gujarati numbers
const Map<String, int> kNumWords = {
  'એક': 1, 'બે': 2, 'ત્રણ': 3, 'ચાર': 4, 'પાંચ': 5, 'છ': 6, 'સાત': 7,
  'આઠ': 8, 'નવ': 9, 'દસ': 10, 'અગિયાર': 11, 'બાર': 12, 'તેર': 13,
  'ચૌદ': 14, 'પંદર': 15, 'સોળ': 16, 'સત્તર': 17, 'અઢાર': 18,
  'ઓગણીસ': 19, 'વીસ': 20, 'પચીસ': 25, 'પચ્ચીસ': 25, 'ત્રીસ': 30,
  'ચાલીસ': 40, 'પચાસ': 50, 'સાઠ': 60, 'સિત્તેર': 70, 'એંસી': 80,
  'નેવું': 90, 'સો': 100, 'દોઢસો': 150, 'અઢીસો': 250, 'સવાસો': 125,
  'બસો': 200, 'ત્રણસો': 300, 'ચારસો': 400, 'પાંચસો': 500, 'છસો': 600,
  'સાતસો': 700, 'આઠસો': 800, 'નવસો': 900, 'હજાર': 1000,
};

// "સવા સો" / "દોઢ સો" / "અઢી સો" written as two words
const Map<String, int> kPrefixHundreds = {
  'સવા': 125,
  'દોઢ': 150,
  'અઢી': 250,
};

const List<String> kExtraWords = [
  'રૂપિયા', 'રુપિયા', 'ભાવ', 'કિલો', 'ગ્રામ', 'નો', 'નું', 'છે', 'ના', 'હા',
];

// Answers while asking for a price
const List<String> kStopWords = ['બસ આટલું જ', 'બસ આટલું', 'પૂરું', 'પૂરું થયું'];
const List<String> kYesterdayWords = ['કાલ વાળો', 'કાલ વાળો ભાવ', 'એ જ', 'કાલનો', 'કાલ નો', 'ગઈકાલ', 'ગઇકાલ'];
const List<String> kSkipWords = ['નથી', 'ના', 'આગળ', 'આજે નથી', 'નહીં', 'નહિ'];

// Yes / no answers
const List<String> kYesWords = ['હા', 'હા મોકલો', 'મોકલો', 'બરાબર', 'બરોબર', 'સાચું', 'ઓકે'];
const List<String> kNoWords = ['ના', 'નહીં', 'ખોટું'];

bool containsAny(String text, List<String> words) {
  final padded = ' ${normalizeText(text)} ';
  return words.any((w) => padded.contains(' $w '));
}

bool _isNumberish(String token) =>
    RegExp(r'^\d+$').hasMatch(token) ||
    kNumWords.containsKey(token) ||
    kPrefixHundreds.containsKey(token);

/// Finds the first number in a spoken or typed phrase.
int? parseNumber(String raw) {
  final s = gujToAscii(raw);
  final digits = RegExp(r'\d+').firstMatch(s);
  if (digits != null) return int.tryParse(digits.group(0)!);

  final tokens = normalizeText(s).split(' ').where((t) => t.isNotEmpty).toList();
  for (int i = 0; i < tokens.length; i++) {
    final t = tokens[i];
    if (i + 1 < tokens.length &&
        tokens[i + 1] == 'સો' &&
        kPrefixHundreds.containsKey(t)) {
      return kPrefixHundreds[t];
    }
    if (kNumWords.containsKey(t)) return kNumWords[t];
  }
  return null;
}

// ============================================================
// Data class for a newly spoken vegetable
// ============================================================
class _NewVeg {
  final String name;
  final int price;
  const _NewVeg(this.name, this.price);
}

class _Cancelled implements Exception {}

// ============================================================
// App
// ============================================================
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const TajaApp());
}

class TajaApp extends StatelessWidget {
  const TajaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'તાજા શાકભાજીવાળા',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: kForest),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();
  final FlutterLocalNotificationsPlugin _notif = FlutterLocalNotificationsPlugin();

  late SharedPreferences _prefs;

  bool _sttReady = false;
  String _sttLocale = 'gu-IN';

  bool _sessionRunning = false;
  bool _cancel = false;
  bool _stopRequested = false;

  bool _speaking = false;
  bool _listening = false;
  String _statusText = 'તૈયાર છું';

  String _currentName = '';
  String _currentUnit = '';
  int _currentIndex = 0;
  int _total = 0;

  List<Veg> _customVegs = [];
  Map<String, int> _todayPrices = {};
  Map<String, int> _prevPrices = {};

  Completer<String>? _pending;
  String _lastHeard = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _init());
  }

  void _ui(VoidCallback f) {
    if (mounted) setState(f);
  }

  // --------------------------------------------------------
  // Startup
  // --------------------------------------------------------
  Future<void> _init() async {
    _prefs = await SharedPreferences.getInstance();
    final firstTime = _prefs.getBool('isFirstLaunch') ?? true;

    await _setupTts();
    await _setupStt();
    await _setupNotifications(firstTime: firstTime);

    _customVegs = (_prefs.getStringList('custom_vegs') ?? [])
        .map((n) => Veg(n, kUnitKg))
        .toList();
    _loadPriceMemory();

    await _prefs.setBool('isFirstLaunch', false);
    await _startSession(firstTime: firstTime);
  }

  Future<void> _setupTts() async {
    await _tts.awaitSpeakCompletion(true);
    await _tts.setLanguage('gu-IN');
    await _tts.setVolume(1.0);
    await _tts.setSpeechRate(0.42);
    // Pitch lowered for a deeper, calmer voice. Most Android engines do not
    // expose gender, so this is the main way to get a male-sounding voice.
    await _tts.setPitch(0.88);

    try {
      final raw = await _tts.getVoices;
      if (raw is List) {
        final voices = raw
            .whereType<Map>()
            .map((m) => Map<String, dynamic>.from(m))
            .toList();
        final gu = voices
            .where((v) => (v['locale'] ?? '').toString().toLowerCase().startsWith('gu'))
            .toList();
        if (gu.isNotEmpty) {
          final male = gu.where((v) {
            final n = (v['name'] ?? '').toString().toLowerCase();
            return n.contains('male') && !n.contains('female');
          }).toList();
          final chosen = male.isNotEmpty ? male.first : gu.first;
          await _tts.setVoice({
            'name': chosen['name'].toString(),
            'locale': chosen['locale'].toString(),
          });
        }
      }
    } catch (e) {
      debugPrint('voice selection failed: $e');
    }
  }

  Future<void> _setupStt() async {
    try {
      _sttReady = await _stt.initialize(
        onError: (e) => debugPrint('stt error: ${e.errorMsg}'),
        onStatus: (s) => debugPrint('stt status: $s'),
      );
      final locales = await _stt.locales();
      final hasGujarati = locales.any((l) => l.localeId.toLowerCase().startsWith('gu'));
      if (!hasGujarati) _sttLocale = 'hi-IN'; // closest fallback that is not English
    } catch (e) {
      _sttReady = false;
      debugPrint('stt init failed: $e');
    }
  }

  Future<void> _setupNotifications({required bool firstTime}) async {
    const init = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _notif.initialize(
      init,
      onDidReceiveNotificationResponse: (NotificationResponse r) {
        _startSession(firstTime: false);
      },
    );

    final android = _notif.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(const AndroidNotificationChannel(
      kChannelId,
      kChannelName,
      description: kChannelDesc,
      importance: Importance.max,
    ));
    await android?.requestNotificationsPermission();
    if (firstTime) {
      // Android 14+ may open a settings page here. The son can allow it once.
      try {
        await android?.requestExactAlarmsPermission();
      } catch (e) {
        debugPrint('exact alarm permission: $e');
      }
    }

    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));
    await _scheduleDaily10am();
  }

  Future<void> _scheduleDaily10am() async {
    final now = tz.TZDateTime.now(tz.local);
    var when = tz.TZDateTime(tz.local, now.year, now.month, now.day, 10);
    if (!when.isAfter(now)) when = when.add(const Duration(days: 1));

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        kChannelId,
        kChannelName,
        channelDescription: kChannelDesc,
        importance: Importance.max,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
      ),
    );

    try {
      await _notif.zonedSchedule(
        1,
        kNotifTitle,
        kNotifBody,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily',
      );
    } catch (e) {
      // Exact alarms not allowed: fall back to a slightly inexact daily alarm.
      debugPrint('exact schedule failed, using inexact: $e');
      await _notif.zonedSchedule(
        1,
        kNotifTitle,
        kNotifBody,
        when,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: DateTimeComponents.time,
        payload: 'daily',
      );
    }
  }

  // --------------------------------------------------------
  // Price memory (today / yesterday)
  // --------------------------------------------------------
  String _dateKey(DateTime d) => '${d.year}-${d.month}-${d.day}';

  Map<String, int> _decodeMap(String? s) {
    if (s == null || s.isEmpty) return {};
    final m = jsonDecode(s) as Map<String, dynamic>;
    return m.map((k, v) => MapEntry(k, (v as num).toInt()));
  }

  void _loadPriceMemory() {
    final today = _dateKey(DateTime.now());
    final storedDate = _prefs.getString('prices_date');
    final storedToday = _decodeMap(_prefs.getString('prices_today'));

    if (storedDate == null) {
      _prevPrices = {};
      _todayPrices = {};
    } else if (storedDate == today) {
      _prevPrices = _decodeMap(_prefs.getString('prices_prev'));
      _todayPrices = storedToday;
    } else {
      // New day: yesterday's prices are whatever was saved last
      _prevPrices = storedToday;
      _todayPrices = {};
    }
  }

  Future<void> _saveDay() async {
    await _prefs.setString('prices_date', _dateKey(DateTime.now()));
    await _prefs.setString('prices_today', jsonEncode(_todayPrices));
    await _prefs.setString('prices_prev', jsonEncode(_prevPrices));
  }

  List<Veg> _allVegs() => [...kSeasonalVegs, ..._customVegs];

  // --------------------------------------------------------
  // Speech in / out
  // --------------------------------------------------------
  Future<void> _say(String text) async {
    if (_cancel) throw _Cancelled();
    _ui(() {
      _speaking = true;
      _listening = false;
      _statusText = 'હું બોલું છું, સાંભળો...';
    });
    await _tts.speak(text);
    _ui(() {
      _speaking = false;
    });
    if (_cancel) throw _Cancelled();
    await Future.delayed(const Duration(milliseconds: 350));
  }

  Future<String> _listenAnswer() async {
    if (_cancel) throw _Cancelled();
    if (!_sttReady) return '';

    _ui(() {
      _listening = true;
      _speaking = false;
      _statusText = 'હવે તમે બોલો...';
    });

    final completer = Completer<String>();
    _pending = completer;
    _lastHeard = '';
    String heard = '';

    try {
      await _stt.listen(
        localeId: _sttLocale,
        listenFor: const Duration(seconds: 12),
        pauseFor: const Duration(seconds: 3),
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: true,
        ),
        onResult: (r) {
          _lastHeard = r.recognizedWords;
          if (r.finalResult && !completer.isCompleted) {
            completer.complete(_lastHeard);
          }
        },
      );
      heard = await completer.future.timeout(
        const Duration(seconds: 16),
        onTimeout: () => _lastHeard,
      );
      await _stt.stop();
    } catch (e) {
      debugPrint('listen error: $e');
      heard = '';
    }

    _pending = null;
    _ui(() => _listening = false);
    if (_cancel) throw _Cancelled();
    return heard.trim();
  }

  // --------------------------------------------------------
  // Session flow
  // --------------------------------------------------------
  Future<void> _startSession({required bool firstTime}) async {
    if (_sessionRunning || !mounted) return;
    _sessionRunning = true;
    _cancel = false;
    _stopRequested = false;
    await WakelockPlus.enable();

    try {
      await _say(firstTime ? kOnboardingText : kGreetingText);
      await _collectPrices();
      await _askNewVegetables();
      await _confirmAndSend();
    } on _Cancelled {
      // Restarted by the user; nothing else to do.
    } catch (e) {
      debugPrint('session error: $e');
    } finally {
      _sessionRunning = false;
      await WakelockPlus.disable();
      _ui(() {
        _speaking = false;
        _listening = false;
        _statusText = 'તૈયાર છું';
        _currentName = '';
        _currentUnit = '';
        _currentIndex = 0;
        _total = 0;
      });
    }
  }

  Future<void> _restart({required bool firstTime}) async {
    _cancel = true;
    if (_pending != null && !_pending!.isCompleted) _pending!.complete('');
    await _tts.stop();
    await _stt.cancel();
    while (_sessionRunning) {
      await Future.delayed(const Duration(milliseconds: 100));
    }
    await _startSession(firstTime: firstTime);
  }

  Future<void> _collectPrices() async {
    final list = _allVegs();
    _ui(() => _total = list.length);

    for (int i = 0; i < list.length; i++) {
      final v = list[i];
      _ui(() {
        _currentIndex = i + 1;
        _currentName = v.name;
        _currentUnit = v.unit;
      });

      await _say('${v.name} નો ભાવ શું છે?');
      final price = await _askPriceFor(v.name);

      if (_stopRequested) {
        // "બસ આટલું જ": everything not yet asked is treated as unavailable
        _ui(() {
          for (int j = i; j < list.length; j++) {
            _todayPrices.remove(list[j].name);
          }
        });
        break;
      }

      _ui(() {
        if (price == null) {
          _todayPrices.remove(v.name);
        } else {
          _todayPrices[v.name] = price;
        }
      });
    }
  }

  Future<int?> _askPriceFor(String name) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      final heard = await _listenAnswer();

      if (heard.isEmpty) {
        await _say('સંભળાયું નહીં. ફરીથી બોલો.');
        continue;
      }
      if (containsAny(heard, kStopWords)) {
        _stopRequested = true;
        return null;
      }
      if (containsAny(heard, kYesterdayWords)) {
        final prev = _prevPrices[name];
        if (prev == null) {
          await _say('કાલનો ભાવ મળ્યો નથી. આજે ભાવ બોલો.');
          continue;
        }
        await _say('ઠીક છે, કાલનો ભાવ ${toGujNum(prev)} રૂપિયા લખ્યો છે.');
        return prev;
      }
      if (containsAny(heard, kSkipWords)) return null;

      final n = parseNumber(heard);
      if (n != null) return n;

      await _say('ભાવ સમજાયો નહીં. ફરીથી ભાવ બોલો.');
    }
    return null;
  }

  _NewVeg? _parseNewVeg(String raw) {
    final ascii = gujToAscii(raw);
    final price = parseNumber(ascii);
    if (price == null) return null;

    final tokens = normalizeText(ascii)
        .split(' ')
        .where((t) => t.isNotEmpty && !_isNumberish(t))
        .where((t) => !kExtraWords.contains(t))
        .toList();
    final name = tokens.join(' ');
    if (name.isEmpty) return null;
    return _NewVeg(name, price);
  }

  Future<void> _askNewVegetables() async {
    for (int round = 0; round < 5; round++) {
      await _say('બીજું કોઈ નવું શાક ઉમેરવું છે? શાકનું નામ અને ભાવ બોલો, અથવા ના બોલો.');
      final heard = await _listenAnswer();
      if (heard.isEmpty || containsAny(heard, kNoWords)) return;

      _NewVeg? cand = _parseNewVeg(heard);
      if (cand == null) {
        await _say('નામ કે ભાવ સમજાયો નહીં. શાકનું નામ અને ભાવ ફરીથી બોલો.');
        final again = await _listenAnswer();
        cand = again.isEmpty ? null : _parseNewVeg(again);
        if (cand == null) continue;
      }

      final verified = await _verifyNewVeg(cand);
      if (verified != null) await _addNewVeg(verified);
    }
  }

  Future<_NewVeg?> _verifyNewVeg(_NewVeg first) async {
    var cand = first;
    for (int i = 0; i < 3; i++) {
      await _say(
          'નવું શાક ${cand.name}, ભાવ ${toGujNum(cand.price)} રૂપિયા. શું આ સાચું છે? હા કે ના બોલો.');
      final ans = await _listenAnswer();

      if (containsAny(ans, kYesWords)) return cand;

      if (containsAny(ans, kNoWords)) {
        await _say('ઠીક છે, શાકનું નામ અને ભાવ ફરીથી બોલો.');
        final again = await _listenAnswer();
        final p = again.isEmpty ? null : _parseNewVeg(again);
        if (p != null) cand = p;
      } else {
        await _say('સમજાયું નહીં. હા કે ના બોલો.');
      }
    }
    return null;
  }

  Future<void> _addNewVeg(_NewVeg v) async {
    _ui(() {
      _todayPrices[v.name] = v.price;
      final exists = kSeasonalVegs.any((s) => s.name == v.name) ||
          _customVegs.any((c) => c.name == v.name);
      if (!exists) _customVegs.add(Veg(v.name, kUnitKg));
    });
    await _prefs.setStringList(
        'custom_vegs', _customVegs.map((c) => c.name).toList());
  }

  String _buildMessage() {
    final b = StringBuffer('🥬 *તાજા શાકભાજીવાળા - આજના ભાવ*\n\n');
    for (final v in _allVegs()) {
      final p = _todayPrices[v.name];
      if (p == null) {
        b.writeln('• ${v.name} (${v.unit}) - આજે નથી');
      } else {
        b.writeln('• ${v.name} (${v.unit}) - ${toGujNum(p)} રૂ.');
      }
    }
    return b.toString();
  }

  Future<void> _confirmAndSend() async {
    final list = _allVegs();

    await _say('આજનું લિસ્ટ આ પ્રમાણે છે.');
    for (int i = 0; i < list.length; i += 6) {
      final chunk = list.skip(i).take(6).map((v) {
        final p = _todayPrices[v.name];
        return p == null ? '${v.name} નથી' : '${v.name} ${toGujNum(p)} રૂપિયા';
      }).join(', ');
      await _say(chunk);
    }

    await _say('શું આ લિસ્ટ તાજા શાકભાજીવાળા ગ્રુપમાં મોકલી દઉં? હા કે ના બોલો.');
    await _saveDay();

    final ans = await _listenAnswer();
    if (containsAny(ans, kYesWords)) {
      await _sendToWhatsApp();
    } else if (containsAny(ans, kNoWords)) {
      await _say('ઠીક છે, મેસેજ મોકલ્યો નથી.');
    } else {
      await _say('સમજાયું નહીં. મેસેજ મોકલવો હોય તો હા બોલો.');
    }
  }

  Future<void> _sendToWhatsApp() async {
    final msg = _buildMessage();
    final uri = Uri.parse('whatsapp://send?text=${Uri.encodeComponent(msg)}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // WhatsApp not found: fall back to the normal share sheet
        await Share.share(msg);
      }
      await _say('મેસેજ તૈયાર છે. વોટ્સએપમાં તાજા શાકભાજીવાળા ગ્રુપ પસંદ કરીને મોકલો બટન દબાવો.');
    } catch (e) {
      debugPrint('share failed: $e');
      await _say('વોટ્સએપ ખોલી શકાયું નહીં.');
    }
  }

  // --------------------------------------------------------
  // UI
  // --------------------------------------------------------
  Widget _hintBubble(String quote, String desc) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0x331B4332), width: 2),
      ),
      child: Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 24, color: kForest),
          children: [
            const TextSpan(text: '💬 '),
            TextSpan(
              text: quote,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            TextSpan(
              text: '  $desc',
              style: const TextStyle(fontSize: 22, color: kGrey),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _tts.stop();
    _stt.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color circleColor = _listening ? kCoral : (_speaking ? kGreen : kForest);
    final String icon = _listening ? '🎙️' : (_speaking ? '🔊' : '🥬');

    return Scaffold(
      backgroundColor: kCream,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Top bar
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'તાજા શાકભાજીવાળા',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: kForest,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _restart(firstTime: true),
                    child: const Text(
                      'મદદ (કેવી રીતે વાપરવું)',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: kForest,
                      ),
                    ),
                  ),
                ],
              ),

              // Giant state circle + current vegetable
              Expanded(
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 400),
                        width: 230,
                        height: 230,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: circleColor,
                          boxShadow: [
                            BoxShadow(
                              color: circleColor.withAlpha(90),
                              blurRadius: 30,
                              spreadRadius: 6,
                            ),
                          ],
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(icon, style: const TextStyle(fontSize: 60)),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 14),
                                child: Text(
                                  _statusText,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 24,
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (_currentName.isNotEmpty) ...[
                        Text(
                          _currentName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w800,
                            color: kForest,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _currentUnit,
                          style: const TextStyle(fontSize: 24, color: kGrey),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${toGujNum(_currentIndex)} / ${toGujNum(_total)}',
                          style: const TextStyle(fontSize: 24, color: kForest),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Hint bubbles
              _hintBubble('"વીસ રૂપિયા"', '(ભાવ બોલવા)'),
              _hintBubble('"આજે નથી"', '(શાક ન હોય તો)'),
              _hintBubble('"બસ આટલું જ"', '(લિસ્ટ પૂરું કરવા)'),

              const SizedBox(height: 12),

              SizedBox(
                width: double.infinity,
                height: 64,
                child: ElevatedButton(
                  onPressed: () => _restart(firstTime: false),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kForest,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'ફરી શરૂ કરો',
                    style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
