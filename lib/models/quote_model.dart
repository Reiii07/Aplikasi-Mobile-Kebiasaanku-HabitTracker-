/// Model kutipan motivasi dari REST API publik.
class QuoteModel {
  final int id;
  final String quote;
  final String author;

  const QuoteModel({
    required this.id,
    required this.quote,
    required this.author,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? 0;
    return QuoteModel(
      id: rawId is int ? rawId : (int.tryParse(rawId.toString()) ?? 0),
      quote: (json['quote'] ?? '').toString(),
      author: (json['author'] ?? 'Anonim').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'quote': quote, 'author': author};
  }
}
