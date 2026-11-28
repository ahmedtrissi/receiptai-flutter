import 'category.dart';

class ReceiptModel {
  final int? id;
  final String? storeName;
  final double totalAmount;
  final String receiptDate;
  final CategoryModel? category;
  final int? categoryId;
  final List<dynamic>? items;
  final String? photoPath;
  final String source; // 'scan' | 'manual'
  final String? note;
  final bool isArchived;
  final double? confidence;
  final bool isMock;

  ReceiptModel({
    this.id,
    this.storeName,
    required this.totalAmount,
    required this.receiptDate,
    this.category,
    this.categoryId,
    this.items,
    this.photoPath,
    required this.source,
    this.note,
    this.isArchived = false,
    this.confidence,
    this.isMock = false,
  });

  factory ReceiptModel.fromExtracted(Map<String, dynamic> json) {
    return ReceiptModel(
      storeName:    json['store_name'] as String?,
      totalAmount:  (json['total_amount'] as num).toDouble(),
      receiptDate:  json['receipt_date'] as String,
      categoryId:   json['category_id'] as int?,
      category:     json['category'] != null
          ? CategoryModel.fromJson(json['category']) : null,
      items:        json['items'] as List?,
      photoPath:    json['photo_path'] as String?,
      source:       json['source'] as String? ?? 'scan',
      confidence:   json['confidence'] != null
          ? (json['confidence'] as num).toDouble() : null,
      isMock:       json['is_mock'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toSaveJson() => {
    'store_name':   storeName,
    'total_amount': totalAmount,
    'receipt_date': receiptDate,
    'category_id':  categoryId,
    'items':        items,
    'photo_path':   photoPath,
    'source':       source,
    'note':         note,
  };
}