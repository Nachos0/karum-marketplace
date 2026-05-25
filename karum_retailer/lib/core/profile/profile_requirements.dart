import '../../data/api_models.dart';

class ProfileValidationResult {
  final bool isValid;
  final String? message;
  final String? location;

  const ProfileValidationResult({
    required this.isValid,
    this.message,
    this.location,
  });
}

abstract final class ProfileRequirements {
  static ProfileValidationResult validate(ApiUser? retailer) {
    if (retailer == null) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'تعذر تحميل بيانات الحساب. لا يمكن متابعة الطلب.',
      );
    }
    if (retailer.id.trim().isEmpty) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'رقم حساب المتجر غير متوفر. يرجى تحديث الحساب.',
      );
    }
    if (retailer.shopName.trim().isEmpty) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'اسم المتجر مطلوب لإتمام الطلب.',
      );
    }
    if (retailer.phone.trim().isEmpty) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'رقم الهاتف أو واتساب مطلوب لإتمام الطلب.',
      );
    }

    final city = (retailer.city ?? '').trim();
    final address = (retailer.address ?? '').trim();
    if (city.isEmpty && address.isEmpty) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'عنوان المتجر أو المدينة مطلوب لإتمام الطلب.',
      );
    }

    final verification = retailer.verificationStatus?.trim().toLowerCase();
    if (verification != null && verification.isNotEmpty) {
      if (verification != 'verified' && verification != 'premium') {
        return const ProfileValidationResult(
          isValid: false,
          message: 'الحساب غير موثّق بعد. لا يمكن إرسال الطلب قبل التوثيق.',
        );
      }
    } else if (retailer.isVerified != null && retailer.isVerified == false) {
      return const ProfileValidationResult(
        isValid: false,
        message: 'الحساب غير موثّق بعد. لا يمكن إرسال الطلب قبل التوثيق.',
      );
    }

    return ProfileValidationResult(
      isValid: true,
      location: address.isNotEmpty ? address : city,
    );
  }
}
