import 'package:flutter/material.dart';

class AtmosphericList extends StatelessWidget {
  const AtmosphericList({super.key, required this.children, this.controller});
  final List<Widget> children;
  final ScrollController? controller;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = ((constraints.maxWidth - 760) / 2).clamp(
        16.0,
        double.infinity,
      );
      return ListView(
        controller: controller,
        padding: EdgeInsets.symmetric(horizontal: side, vertical: 16),
        children: children,
      );
    },
  );
}
