import 'package:flutter/material.dart';

class LoopinLogo extends StatelessWidget {
  const LoopinLogo({super.key, required this.width, this.decorative = false});

  final double width;
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/branding/loopin_logo.png',
      width: width,
      fit: BoxFit.contain,
      semanticLabel: 'Loopin',
      excludeFromSemantics: decorative,
    );
  }
}

class LoopinAppBar extends AppBar {
  LoopinAppBar({
    super.key,
    Widget? title,
    super.actions,
    super.centerTitle,
    super.leading,
    super.backgroundColor,
    super.elevation,
    super.bottom,
  }) : super(
         title: title == null
             ? const LoopinLogo(width: 116)
             : Row(
                 spacing: 10,
                 children: [
                   const LoopinLogo(width: 72, decorative: true),
                   Flexible(child: title),
                 ],
               ),
       );
}
