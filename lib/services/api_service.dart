import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/quote_model.dart';

/// Hasil penyimpanan kutipan favorit (lokal vs sinkronisasi server).
class FavoriteQuoteSyncResult {
  final bool savedLocally;
  final bool synced;
  final bool isOffline;
  final String message;
  final Map<String, dynamic>? serverResponse;

  const FavoriteQuoteSyncResult({
    required this.savedLocally,
    required this.synced,
    required this.isOffline,
    required this.message,
    this.serverResponse,
  });
}

/// Service REST API publik untuk mengambil kutipan motivasi (GET)
/// dan mengirim kutipan favorit (POST) dengan penanganan timeout dan offline.
class ApiService {
  static const Duration defaultTimeout = Duration(seconds: 10);

  final http.Client _client;
  final Duration timeout;

  ApiService({
    http.Client? client,
    this.timeout = defaultTimeout,
  }) : _client = client ?? http.Client();

  Future<QuoteModel> getRandomQuote() async {
    final url = Uri.parse('https://dummyjson.com/quotes/random');
    final response = await _client.get(url).timeout(timeout);

    if (response.statusCode != 200) {
      throw Exception('Gagal mengambil kutipan (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format respons API tidak valid.');
    }

    final quote = QuoteModel.fromJson(decoded);
    if (quote.quote.trim().isEmpty) {
      throw StateError('Kutipan dari server kosong.');
    }
    return quote;
  }

  /// Mengirim kutipan favorit ke server. Jika sedang offline / timeout,
  /// tidak melempar exception mentah agar UI bisa menampilkan status tersimpan lokal.
  Future<FavoriteQuoteSyncResult> sendFavoriteQuote(QuoteModel quote) async {
    final url = Uri.parse('https://jsonplaceholder.typicode.com/posts');

    try {
      final response = await _client
          .post(
            url,
            headers: {'Content-Type': 'application/json; charset=UTF-8'},
            body: jsonEncode({
              'title': 'Kutipan Favorit KebiasaanKu',
              'body': '"${quote.quote}" — ${quote.author}',
              'quoteId': quote.id,
            }),
          )
          .timeout(timeout);

      if (response.statusCode != 200 && response.statusCode != 201) {
        return FavoriteQuoteSyncResult(
          savedLocally: true,
          synced: false,
          isOffline: false,
          message:
              'Kutipan tersimpan, tetapi gagal disinkronkan (${response.statusCode}).',
        );
      }

      final decoded = jsonDecode(response.body);
      final map = decoded is Map<String, dynamic>
          ? decoded
          : <String, dynamic>{'status': 'ok'};

      return FavoriteQuoteSyncResult(
        savedLocally: true,
        synced: true,
        isOffline: false,
        message: 'Kutipan tersimpan dan berhasil disinkronkan.',
        serverResponse: map,
      );
    } on SocketException {
      return const FavoriteQuoteSyncResult(
        savedLocally: true,
        synced: false,
        isOffline: true,
        message:
            'Kutipan tersimpan, tetapi tidak bisa disinkronkan karena sedang offline.',
      );
    } on TimeoutException {
      return const FavoriteQuoteSyncResult(
        savedLocally: true,
        synced: false,
        isOffline: true,
        message:
            'Kutipan tersimpan, tetapi sinkronisasi tertunda karena koneksi timeout.',
      );
    } on http.ClientException {
      return const FavoriteQuoteSyncResult(
        savedLocally: true,
        synced: false,
        isOffline: true,
        message:
            'Kutipan tersimpan, tetapi tidak bisa disinkronkan karena jaringan tidak tersedia.',
      );
    }
  }

  void dispose() {
    _client.close();
  }
}