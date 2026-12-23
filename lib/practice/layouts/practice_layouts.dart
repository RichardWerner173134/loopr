import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'bar_layout.dart';
import 'desk_layout.dart';
import 'practice_layout.dart';
import 'sheet_layout.dart';

const practiceLayouts = [barLayout, sheetLayout, deskLayout];

final practiceLayoutProvider =
    NotifierProvider<PracticeLayoutChoice, PracticeLayout>(
      PracticeLayoutChoice.new,
    );

class PracticeLayoutChoice extends Notifier<PracticeLayout> {
  @override
  PracticeLayout build() => practiceLayouts.first;

  void showNext() {
    final next = practiceLayouts.indexOf(state) + 1;
    state = practiceLayouts[next % practiceLayouts.length];
  }
}
