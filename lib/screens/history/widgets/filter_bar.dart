import 'package:flutter/material.dart';

enum DateFilter { today, week, all }

class FilterBar extends StatelessWidget {
  final DateFilter selected;
  final ValueChanged<DateFilter> onChanged;

  const FilterBar({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: DateFilter.values.map((filter) {
          final isSelected = filter == selected;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(_label(filter)),
              selected: isSelected,
              onSelected: (_) => onChanged(filter),
              showCheckmark: false,
            ),
          );
        }).toList(),
      ),
    );
  }

  String _label(DateFilter filter) {
    switch (filter) {
      case DateFilter.today:
        return 'Today';
      case DateFilter.week:
        return 'Last 7 days';
      case DateFilter.all:
        return 'All';
    }
  }
}
