class QuoteModel {
  final int id;
  final String quote;
  final String author;

  QuoteModel({required this.id, required this.quote, required this.author});

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    return QuoteModel(
      id: (json['id'] ?? 0) as int,
      quote: (json['quote'] ?? 'Tetap konsisten setiap hari!').toString(),
      author: (json['author'] ?? 'Anonim').toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'quote': quote, 'author': author};
  }
}
