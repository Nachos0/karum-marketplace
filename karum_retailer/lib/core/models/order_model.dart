class OrderItemModel {
  final String id;
  final String productId;
  final String productName;
  final int quantity;
  final double unitPriceIQD;
  final double subtotalIQD;
  final String? imageUrl;

  const OrderItemModel({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPriceIQD,
    required this.subtotalIQD,
    this.imageUrl,
  });

  factory OrderItemModel.fromJson(Map<String, dynamic> j) => OrderItemModel(
    id: j['id']?.toString() ?? '',
    productId: j['productId']?.toString() ?? '',
    productName: j['productName'] ?? '',
    quantity: j['quantity'] ?? 0,
    unitPriceIQD: (j['unitPriceIQD'] ?? 0).toDouble(),
    subtotalIQD: (j['subtotalIQD'] ?? 0).toDouble(),
    imageUrl: j['imageUrl'],
  );
}

class OrderModel {
  final String id;
  final String orderNumber;
  final String merchantId;
  final String? merchantName;
  final String? merchantLogoUrl;
  final DateTime orderDate;
  final double finalTotalIQD;
  final String status;
  final String paymentMethod;
  final List<OrderItemModel> orderItems;
  final DateTime? paymentDue;
  final bool invoiceReady;

  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.merchantId,
    this.merchantName,
    this.merchantLogoUrl,
    required this.orderDate,
    required this.finalTotalIQD,
    required this.status,
    required this.paymentMethod,
    required this.orderItems,
    this.paymentDue,
    this.invoiceReady = false,
  });

  factory OrderModel.fromJson(Map<String, dynamic> j) => OrderModel(
    id: j['id']?.toString() ?? '',
    orderNumber: (j['orderNumber'] != null && j['orderNumber'].toString().isNotEmpty)
        ? j['orderNumber'].toString()
        : () { final s = j['id']?.toString() ?? ''; return '#${s.length > 6 ? s.substring(s.length - 6) : s}'.toUpperCase(); }(),
    merchantId: j['merchantId']?.toString() ?? '',
    merchantName: j['merchantName'],
    merchantLogoUrl: j['merchantLogoUrl'],
    orderDate: DateTime.tryParse(j['orderDate'] ?? '') ?? DateTime.now(),
    finalTotalIQD: (j['finalTotalIQD'] ?? 0).toDouble(),
    status: j['status'] ?? 'Pending',
    paymentMethod: j['paymentMethod'] ?? 'COD',
    orderItems: ((j['items'] ?? j['orderItems']) as List?)?.map((i) => OrderItemModel.fromJson(i)).toList() ?? [],
    paymentDue: j['paymentDue'] != null ? DateTime.tryParse(j['paymentDue']) : null,
    invoiceReady: j['invoiceReady'] ?? false,
  );
}
