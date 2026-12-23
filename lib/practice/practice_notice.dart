import 'dart:async';

import 'package:flutter/foundation.dart';

class PracticeNotice {
  const PracticeNotice(this.text, {this.actionLabel, this.onAction});

  final String text;
  final String? actionLabel;
  final VoidCallback? onAction;
}

class PracticeNoticeController extends ValueNotifier<PracticeNotice?> {
  PracticeNoticeController() : super(null);

  static const visibleFor = Duration(seconds: 6);
  Timer? _expiry;

  void show(PracticeNotice notice, {bool keepLonger = false}) {
    _expiry?.cancel();
    value = notice;
    _expiry = Timer(keepLonger ? visibleFor * 5 : visibleFor, hide);
  }

  void hide() {
    _expiry?.cancel();
    value = null;
  }

  @override
  void dispose() {
    _expiry?.cancel();
    super.dispose();
  }
}
