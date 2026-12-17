import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/quote_model.dart';

class ApiService {
  Future<QuoteModel> getRandomQuote() async {
    final url = Uri.parse('https://dummyjson.com/quotes/random');
    final response = await http.get(url).timeout(const Duration(seconds: 10));

    if (response.statusCode != 200) {
      throw Exception('Gagal mengambil kutipan (${response.statusCode})');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    return QuoteModel.fromJson(data);
  }
}