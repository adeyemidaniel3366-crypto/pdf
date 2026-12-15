import 'dart:async';
import 'package:flutter/material.dart';

void main() {
  runZonedGuarded(() {
    debugPrint('Zoned start');
    runApp(const MaterialApp(
        home: Scaffold(body: Center(child: Text('Console Logger Active')))));
  }, (error, stack) {
    debugPrint('GLOBAL ERROR: $error');
    debugPrint('STACK: $stack');
  });
}
