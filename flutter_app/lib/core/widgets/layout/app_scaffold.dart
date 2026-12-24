import 'package:flutter/material.dart';

import '../../themes/app_spacing.dart';

class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.body,
    this.appBar,
    this.bottomNavigationBar,
    this.floatingActionButton,
    this.backgroundColor,
    this.padding = AppSpacing.screenPadding,
    this.useSafeArea = true,
    this.resizeToAvoidBottomInset = true,
    this.maxContentWidth = 900,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;

  final Widget? bottomNavigationBar;
  final Widget? floatingActionButton;

  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;

  final bool useSafeArea;
  final bool resizeToAvoidBottomInset;

  final double maxContentWidth;

  @override
  Widget build(BuildContext context) {
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final extraPadding = constraints.maxWidth > maxContentWidth
            ? (constraints.maxWidth - maxContentWidth) / 2
            : 0.0;

        return Padding(
          padding: EdgeInsets.symmetric(horizontal: extraPadding),

          child: Padding(padding: padding, child: body),
        );
      },
    );

    return Scaffold(
      appBar: appBar,
      backgroundColor: backgroundColor,

      bottomNavigationBar: bottomNavigationBar,
      floatingActionButton: floatingActionButton,

      resizeToAvoidBottomInset: resizeToAvoidBottomInset,

      body: useSafeArea
          ? SafeArea(top: appBar == null, child: content)
          : content,
    );
  }
}
