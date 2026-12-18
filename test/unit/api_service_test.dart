import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kebiasaanku/models/quote_model.dart';
import 'package:kebiasaanku/services/api_service.dart';

void main() {
  group('ApiService Unit Tests', () {
    test('getRandomQuote parses valid JSON response (GET)', () async {
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://dummyjson.com/quotes/random');
        return http.Response(
          jsonEncode({
            'id': 7,
            'quote': 'Mulailah dari langkah kecil.',
            'author': 'Anonim',
          }),
          200,
        );
      });

      final api = ApiService(client: client);
      final quote = await api.getRandomQuote();
      expect(quote.id, 7);
      expect(quote.quote, 'Mulailah dari langkah kecil.');
      expect(quote.author, 'Anonim');
    });

    test('getRandomQuote throws on HTTP error status', () async {
      final client = MockClient((_) async => http.Response('Server error', 500));
      final api = ApiService(client: client);

      expect(() => api.getRandomQuote(), throwsException);
    });

    test('getRandomQuote throws StateError when quote text is empty', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({'id': 1, 'quote': '   ', 'author': 'Anonim'}),
          200,
        ),
      );
      final api = ApiService(client: client);

      expect(() => api.getRandomQuote(), throwsStateError);
    });

    test('getRandomQuote throws TimeoutException when request exceeds timeout', () async {
      final client = MockClient((_) async {
        await Future.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });
      final api = ApiService(
        client: client,
        timeout: const Duration(milliseconds: 20),
      );

      expect(() => api.getRandomQuote(), throwsA(isA<TimeoutException>()));
    });

    test('sendFavoriteQuote sends POST body and returns decoded map', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['quoteId'], 9);
        return http.Response(jsonEncode({'id': 101, 'quoteId': 9}), 201);
      });

      final api = ApiService(client: client);
      final result = await api.sendFavoriteQuote(
        const QuoteModel(id: 9, quote: 'Terus maju', author: 'Tester'),
      );
      expect(result['id'], 101);
    });
  });
}
