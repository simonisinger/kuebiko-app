import 'file_store.dart';
import 'memory_file_store.dart';

/// A browser has no folder for the app. Books stay in memory until the page is closed.
FileStore createFileStore() => MemoryFileStore();
