import '../models/quote_model.dart';
import '../storage/prefs_helper.dart';
import 'api_service.dart';

/// Mengelola pengambilan kutipan motivasi dari REST API dan cache lokal di SharedPreferences.
class QuoteService {
  final ApiService _apiService;
  final PrefsHelper _prefsHelper;

  static const QuoteModel defaultFallbackQuote = QuoteModel(
    id: 0,
    quote:
        'Konsistensi kecil setiap hari mengalahkan usaha besar yang jarang dilakukan.',
    author: 'KebiasaanKu',
  );

  QuoteService({ApiService? apiService, PrefsHelper? prefsHelper})
    : _apiService = apiService ?? ApiService(),
      _prefsHelper = prefsHelper ?? PrefsHelper();

  /// Mengambil kutipan langsung dari REST API dan menyimpannya ke cache lokal.
  /// Melempar exception jika offline, error, atau timeout agar FutureBuilder
  /// dapat menampilkan state error/timeout secara eksplisit.
  Future<QuoteModel> fetchRemoteQuote() async {
    final quote = await _apiService.getRandomQuote();
    await _prefsHelper.saveQuote(quote);
    return quote;
  }

  /// Mengambil kutipan tersimpan terakhir dari shared_preferences.
  Future<QuoteModel?> getCachedQuote() async {
    return _prefsHelper.getCachedQuote();
  }

  /// Mengambil kutipan dengan fallback otomatis ke cache lokal (untuk state background).
  Future<QuoteModel> fetchDailyQuote() async {
    try {
      return await fetchRemoteQuote();
    } catch (_) {
      final cached = await _prefsHelper.getCachedQuote();
      return cached ?? defaultFallbackQuote;
    }
  }

  /// Menyimpan kutipan favorit ke lokal terlebih dahulu, lalu mencoba sinkronisasi
  /// ke endpoint REST API (operasi tulis POST).
  Future<FavoriteQuoteSyncResult> sendFavoriteQuote(QuoteModel quote) async {
    // 1. Pastikan kutipan tetap tersimpan di lokal (offline-first).
    await _prefsHelper.saveQuote(quote);

    // 2. Coba kirim ke server; jika offline/timeout, hasilnya tetap savedLocally: true.
    return _apiService.sendFavoriteQuote(quote);
  }
}