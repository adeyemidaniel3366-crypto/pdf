import 'dart:io';

import 'package:flutter/material.dart';

Widget platformFileImage(
  String path, {
  int? cacheWidth,
  BoxFit? fit,
}) {
  return Image.file(
    File(path),
    cacheWidth: cacheWidth,
    fit: fit,
  );
}
