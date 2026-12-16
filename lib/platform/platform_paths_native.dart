import 'package:path_provider/path_provider.dart' as path_provider;

Future<String> getApplicationDocumentsPath() async =>
    (await path_provider.getApplicationDocumentsDirectory()).path;

Future<String> getTemporaryPath() async =>
    (await path_provider.getTemporaryDirectory()).path;
