import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';

class DaySelector extends StatelessWidget {
  const DaySelector({
    super.key,
    required this.selectedDayIndex,
    required this.onDaySelected,
  });

  /// 0 = Lundi, 1 = Mardi, ..., 5 = Samedi
  final int selectedDayIndex;
  final ValueChanged<int> onDaySelected;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 56,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: AppConstants.shortDaysOfWeek.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final isSelected = index == selectedDayIndex;

          return ChoiceChip(
            label: Text(
              AppConstants.shortDaysOfWeek[index],
              style: TextStyle(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? colorScheme.onPrimary
                    : colorScheme.onSurface,
              ),
            ),
            selected: isSelected,
            selectedColor: colorScheme.primary,
            backgroundColor: colorScheme.surfaceContainerHighest,
            showCheckmark: false,
            onSelected: (_) => onDaySelected(index),
          );
        },
      ),
    );
  }
}// TODO: Build the reusable day selector.
