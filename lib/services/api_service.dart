import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/quote_model.dart';

/// Service REST API publik untuk mengambil kutipan motivasi (GET)
/// dan mengirim kutipan favorit (POST) dengan penanganan timeout dan error.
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

  Future<Map<String, dynamic>> sendFavoriteQuote(QuoteModel quote) async {
    final url = Uri.parse('https://jsonplaceholder.typicode.com/posts');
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
      throw Exception('Gagal mengirim kutipan favorit (${response.statusCode})');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    return {'status': 'ok'};
  }

  void dispose() {
    _client.close();
  }
}
