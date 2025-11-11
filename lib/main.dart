import 'package:flutter/material.dart';
import 'screens/game_screen.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: FarmGame(),
    ),
  ));
}
