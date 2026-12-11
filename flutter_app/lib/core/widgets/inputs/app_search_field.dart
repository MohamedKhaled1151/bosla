import 'dart:async';
import 'package:flutter/material.dart';

import '../../constants/app_durations.dart';
import 'app_text_field.dart';

class AppSearchField extends StatefulWidget {
  const AppSearchField({
    super.key,
    required this.onSearch,
    this.hint = 'Search...',
    this.debounce = AppDurations.searchDebounce,
  });

  final ValueChanged<String> onSearch;
  final String hint;
  final Duration debounce;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  final _controller = TextEditingController();
  Timer? _timer;

  void _onChanged(String value) {
    _timer?.cancel();

    setState(() {});

    _timer = Timer(widget.debounce, () {
      widget.onSearch(value.trim());
    });
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();

    setState(() {});

    widget.onSearch('');
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppTextField(
      controller: _controller,
      hint: widget.hint,
      prefixIcon: Icons.search,
      textInputAction: TextInputAction.search,
      onChanged: _onChanged,
      onSubmitted: (value) {
        _timer?.cancel();
        widget.onSearch(value.trim());
      },
      suffixIcon: _controller.text.isNotEmpty
          ? IconButton(
              tooltip: 'Clear search',
              onPressed: _clear,
              icon: const Icon(Icons.close),
            )
          : null,
    );
  }
}
