import 'package:kuebiko_client/kuebiko_client.dart';

/// Defaults for what only a Kuebiko server can do. The other providers mix them in, so that new
/// methods of the client library do not have to be added to each of them.
mixin UnsupportedBook implements Book {
  @override
  String? get path => null;

  @override
  Future<String> convert(Formats format) => throw UnimplementedError();

  @override
  Future<String> convertStatus(String convertId) => throw UnimplementedError();

  @override
  Future<Conversion> startConversion(Formats format) => throw UnimplementedError();

  @override
  Future<Conversion> conversionStatus(String convertId) => throw UnimplementedError();

  @override
  Future<Task> renewMetadata() => throw UnimplementedError();

  @override
  Future<void> update({
    String? name,
    String? author,
    int? series,
    num? numberOfVolume,
    String? publisher,
    String? language,
    List<String>? genre,
    List<String>? tag,
    String? description,
    String? ageRating,
    DateTime? releaseDate,
    BookType? type,
    List<String>? locked
  }) => throw UnimplementedError();
}

mixin UnsupportedLibrary implements Library {
  @override
  Future<Task> scan() => throw UnimplementedError();

  @override
  Future<Task> renewMetadata() => throw UnimplementedError();

  @override
  Future<void> update() => throw UnimplementedError();
}

mixin UnsupportedSeries implements Series {
  @override
  List<String> get genres => genre.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();

  @override
  String? get ageRatingText => ageRating?.toString();

  @override
  BookType? get bookType => null;

  @override
  List<String> get locked => const [];

  @override
  set genres(List<String> genres) => throw UnimplementedError();

  @override
  set ageRatingText(String? ageRating) => throw UnimplementedError();

  @override
  set bookType(BookType? type) => throw UnimplementedError();

  @override
  Future<void> delete() => throw UnimplementedError();
}

mixin UnsupportedClient implements Client {
  @override
  Future<ServerStatus> serverStatus() => throw UnimplementedError();

  @override
  Future<DocumentationLinks> documentationLinks() => throw UnimplementedError();

  @override
  Future<Task> scanAll() => throw UnimplementedError();

  @override
  Future<Task> renewMetadataAll() => throw UnimplementedError();

  @override
  Future<Series> createSeries({
    required String name,
    String? author,
    String? description,
    int? numberOfVolumes,
    String? publisher,
    String? language,
    String? genre,
    int? ageRating,
    String? type,
    List<String> locked = const [],
    List<String>? genres,
    String? ageRatingText,
    BookType? bookType
  }) => throw UnimplementedError();

  @override
  Future<User> createUser(
      String email,
      String name,
      String password,
      List<String> role,
      [String? anilistName,
      String? anilistToken]
  ) => throw UnimplementedError();
}

mixin UnsupportedUser implements User {
  @override
  String? get anilistName => null;

  @override
  bool get isAdmin => false;

  @override
  Future<void> tokenDelete(int tokenId) => throw UnimplementedError();

  @override
  Future<void> adminDelete() => throw UnimplementedError();

  @override
  void setAnilist({String? name, String? token}) => throw UnimplementedError();
}
