import '../models/quote_model.dart';

class QuoteService {
  final List<QuoteModel> _fallbackQuotes = [
    QuoteModel(
      id: 1,
      quote: 'Konsistensi kecil setiap hari mengalahkan usaha besar yang jarang dilakukan.',
      author: 'KebiasaanKu',
    ),
    QuoteModel(
      id: 2,
      quote: 'Kamu tidak perlu sempurna hari ini, cukup lebih baik dari kemarin.',
      author: 'KebiasaanKu',
    ),
    QuoteModel(
      id: 3,
      quote: 'Kebiasaan yang baik dimulai dari langkah sederhana yang diulang.',
      author: 'KebiasaanKu',
    ),
  ];

  int _index = 0;

  Future<QuoteModel> fetchDailyQuote() async {
    await Future.delayed(const Duration(milliseconds: 150));
    final item = _fallbackQuotes[_index % _fallbackQuotes.length];
    _index++;
    return item;
  }
}