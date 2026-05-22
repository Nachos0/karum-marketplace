import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ToastNotifier extends Notifier<String?> {
  Timer? _timer;

  @override
  String? build() => null;

  void showToast(String text) {
    _timer?.cancel();
    state = text;
    _timer = Timer(const Duration(seconds: 2), () {
      state = null;
    });
  }


}

final toastProvider = NotifierProvider<ToastNotifier, String?>(ToastNotifier.new);
