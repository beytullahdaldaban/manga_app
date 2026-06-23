import '../../data/models/manga_model.dart';

// Cubit durum (state) sınıfları
abstract class MangaState {
  final bool isDarkMode;
  MangaState({this.isDarkMode = true});
}

class MangaInitial extends MangaState {
  MangaInitial({bool isDarkMode = true}) : super(isDarkMode: isDarkMode);
}

class MangaLoading extends MangaState {
  MangaLoading({bool isDarkMode = true}) : super(isDarkMode: isDarkMode);
}

class MangaLoaded extends MangaState {
  final List<Manga> popularMangas;
  final List<Manga> libraryMangas;
  final List<Manga> searchResults;
  final List<Manga> trendingMangas;
  final bool isGridView;

  MangaLoaded({
    this.popularMangas = const [],
    this.libraryMangas = const [],
    this.searchResults = const [],
    this.trendingMangas = const [],
    this.isGridView = true,
    bool isDarkMode = true,
  }) : super(isDarkMode: isDarkMode);

  MangaLoaded copyWith({
    List<Manga>? popularMangas,
    List<Manga>? libraryMangas,
    List<Manga>? searchResults,
    List<Manga>? trendingMangas,
    bool? isGridView,
    bool? isDarkMode,
  }) {
    return MangaLoaded(
      popularMangas: popularMangas ?? this.popularMangas,
      libraryMangas: libraryMangas ?? this.libraryMangas,
      searchResults: searchResults ?? this.searchResults,
      trendingMangas: trendingMangas ?? this.trendingMangas,
      isGridView: isGridView ?? this.isGridView,
      isDarkMode: isDarkMode ?? this.isDarkMode,
    );
  }
}

class MangaError extends MangaState {
  final String message;
  MangaError(this.message, {bool isDarkMode = true}) : super(isDarkMode: isDarkMode);
}
