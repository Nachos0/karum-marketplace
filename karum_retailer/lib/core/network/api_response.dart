// Envelope: { success, data, message, pagination }
// All API calls return this shape.
class ApiResponse<T> {
  final bool success;
  final T? data;
  final String? message;
  final Pagination? pagination;
  final int? unreadCount;

  const ApiResponse({
    required this.success,
    this.data,
    this.message,
    this.pagination,
    this.unreadCount,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic) fromData,
  ) {
    return ApiResponse(
      success: json['success'] as bool? ?? false,
      data: json['data'] != null ? fromData(json['data']) : null,
      message: json['message'] as String?,
      pagination: json['pagination'] != null
          ? Pagination.fromJson(json['pagination'] as Map<String, dynamic>)
          : null,
      unreadCount: json['unreadCount'] as int?,
    );
  }
}

class Pagination {
  final int page;
  final int pageSize;
  final int total;

  const Pagination({
    required this.page,
    required this.pageSize,
    required this.total,
  });

  factory Pagination.fromJson(Map<String, dynamic> json) => Pagination(
        page: json['page'] as int? ?? 1,
        pageSize: json['pageSize'] as int? ?? 20,
        total: json['total'] as int? ?? 0,
      );
}
