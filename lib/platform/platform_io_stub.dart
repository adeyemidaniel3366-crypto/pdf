import 'dart:async';
import 'dart:typed_data';

/// Minimal web-safe stand-ins for the small part of `dart:io` used by the
/// shared app code. Native builds export the real `dart:io` library instead.
/// File-system operations are guarded by `kIsWeb` in the app; these methods
/// exist so the web compiler can type-check those guarded branches.
class Platform {
  Platform._();

  static bool get isAndroid => false;
  static bool get isIOS => false;
  static bool get isLinux => false;
  static bool get isMacOS => false;
  static bool get isWindows => false;
}

class FileSystemException implements Exception {
  const FileSystemException([this.message = '', this.path]);

  final String message;
  final String? path;

  @override
  String toString() =>
      path == null ? 'FileSystemException: $message' : 'FileSystemException: $message, path = $path';
}

class FileMode {
  const FileMode._(this._value);

  final int _value;

  static const FileMode read = FileMode._(0);
  static const FileMode write = FileMode._(1);
  static const FileMode append = FileMode._(2);
  static const FileMode writeOnly = FileMode._(3);
  static const FileMode writeOnlyAppend = FileMode._(4);

  @override
  String toString() => 'FileMode($_value)';
}

abstract class FileSystemEntity {
  FileSystemEntity(this.path);

  final String path;

  Directory get parent {
    final normalized = path.replaceAll('\\', '/');
    final index = normalized.lastIndexOf('/');
    return Directory(index <= 0 ? '/' : normalized.substring(0, index));
  }

  Future<bool> exists() async => false;

  bool existsSync() => false;

  Future<FileSystemEntity> delete({bool recursive = false}) async {
    throw UnsupportedError('File deletion is not available on the web.');
  }
}

class IOSink {
  void add(List<int> data) {
    throw UnsupportedError('File writing is not available on the web.');
  }

  Future<void> flush() async {}

  Future<void> close() async {}
}

class RandomAccessFile {
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    throw UnsupportedError('File writing is not available on the web.');
  }

  Future<RandomAccessFile> flush() async => this;

  Future<void> close() async {}
}

class File extends FileSystemEntity {
  File(super.path);

  Future<Uint8List> readAsBytes() async {
    throw UnsupportedError('Reading local file paths is not available on the web.');
  }

  Future<File> writeAsBytes(List<int> bytes, {bool flush = false}) async {
    throw UnsupportedError('Writing local file paths is not available on the web.');
  }

  IOSink openWrite({FileMode mode = FileMode.write}) => IOSink();

  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      RandomAccessFile();

  Future<int> length() async => 0;

  int lengthSync() => 0;

  DateTime lastModifiedSync() => DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Future<File> delete({bool recursive = false}) async => this;
}

class Directory extends FileSystemEntity {
  Directory(super.path);

  Future<Directory> create({bool recursive = false}) async => this;

  Stream<FileSystemEntity> list({
    bool recursive = false,
    bool followLinks = true,
  }) async* {}

  @override
  Future<Directory> delete({bool recursive = false}) async => this;
}
