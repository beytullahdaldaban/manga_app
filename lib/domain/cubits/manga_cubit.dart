import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';
import 'manga_state.dart';

class MangaCubit extends Cubit<MangaState> {
  final MangaRepository _repository;

  MangaCubit({required MangaRepository repository})
      : _repository = repository,
        super(MangaInitial());

  Future<void> loadAllData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDark = prefs.getBool('isDarkMode') ?? true;

      emit(MangaLoading(isDarkMode: isDark));

      final libraryMangas = await _repository.getSavedMangas();

      List<Manga> popularMangas = [];
      try {
        popularMangas = await _repository.fetchTopMangas();
      } catch (e) {
        popularMangas = [];
      }

      // API istek limitlerine takılmamak için bekleme süresi ekleniyor.
      await Future.delayed(const Duration(milliseconds: 600));

      List<Manga> trendingMangas = [];
      try {
        trendingMangas = await _repository.fetchPublishingMangas();
      } catch (e) {
        trendingMangas = [];
      }

      emit(MangaLoaded(
        popularMangas: popularMangas,
        libraryMangas: libraryMangas,
        trendingMangas: trendingMangas,
        isDarkMode: isDark,
      ));
    } catch (e) {
      emit(MangaError("Veriler yüklenirken hata oluştu: $e", isDarkMode: true));
    }
  }

  Future<void> refreshPopular() async {
    final currentState = state;
    try {
      final popularMangas = await _repository.fetchTopMangas();
      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(popularMangas: popularMangas));
      } else {
        emit(MangaLoaded(popularMangas: popularMangas));
      }
    } catch (e) {
      if (currentState is MangaLoaded) {
        emit(currentState);
      } else {
        emit(MangaError("Popüler mangalar güncellenirken hata oluştu: $e"));
      }
    }
  }

  Future<void> refreshTrending() async {
    final currentState = state;
    try {
      final trendingMangas = await _repository.fetchPublishingMangas();
      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(trendingMangas: trendingMangas));
      } else {
        emit(MangaLoaded(trendingMangas: trendingMangas));
      }
    } catch (e) {
      if (currentState is MangaLoaded) {
        emit(currentState);
      } else {
        emit(MangaError("Gündem güncellenirken hata oluştu: $e"));
      }
    }
  }

  Future<void> refreshLibrary() async {
    try {
      final currentState = state;
      final libraryMangas = await _repository.getSavedMangas();

      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(libraryMangas: libraryMangas));
      } else {
        emit(MangaLoaded(libraryMangas: libraryMangas));
      }
    } catch (e) {
      emit(MangaError("Kütüphane güncellenirken hata oluştu: $e"));
    }
  }

  Future<void> saveManga(Manga manga) async {
    try {
      await _repository.saveMangaToLocal(manga);
      await refreshLibrary();
    } catch (e) {
      emit(MangaError("Manga kaydedilirken hata oluştu: $e"));
    }
  }

  Future<void> removeManga(String id) async {
    try {
      await _repository.removeMangaFromLocal(id);
      await refreshLibrary();
    } catch (e) {
      emit(MangaError("Manga silinirken hata oluştu: $e"));
    }
  }

  Future<void> searchMangas(String query) async {
    if (query.trim().isEmpty) return;

    try {
      final currentState = state;
      emit(MangaLoading());

      final searchResults = await _repository.searchMangaFromApi(query);

      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(searchResults: searchResults));
      } else {
        emit(MangaLoaded(searchResults: searchResults));
      }
    } catch (e) {
      emit(MangaError(e.toString()));
    }
  }

  Future<void> searchByGenre(String genreName) async {
    try {
      final currentState = state;
      emit(MangaLoading());

      final genreResults = await _repository.fetchMangaByGenre(genreName);

      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(searchResults: genreResults));
      } else {
        emit(MangaLoaded(searchResults: genreResults));
      }
    } catch (e) {
      emit(MangaError(e.toString()));
    }
  }

  Future<List<Chapter>> fetchMangaChapters(String mangaId) {
    return _repository.fetchMangaChapters(mangaId);
  }

  Future<List<String>> fetchChapterPages(String chapterId) {
    return _repository.fetchChapterPages(chapterId);
  }

  void toggleViewMode() {
    final currentState = state;
    if (currentState is MangaLoaded) {
      emit(currentState.copyWith(isGridView: !currentState.isGridView));
    }
  }

  Future<void> toggleTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final newThemeState = !state.isDarkMode;
    await prefs.setBool('isDarkMode', newThemeState);

    final currentState = state;
    if (currentState is MangaLoaded) {
      emit(currentState.copyWith(isDarkMode: newThemeState));
    } else if (currentState is MangaInitial) {
      emit(MangaInitial(isDarkMode: newThemeState));
    } else if (currentState is MangaLoading) {
      emit(MangaLoading(isDarkMode: newThemeState));
    } else if (currentState is MangaError) {
      emit(MangaError(currentState.message, isDarkMode: newThemeState));
    }
  }

  Future<void> clearAllHistory() async {
    try {
      final currentState = state;
      await _repository.clearAllMangasFromLocal();
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('arama_gecmisi');
      await prefs.remove('last_read_manga');

      if (currentState is MangaLoaded) {
        emit(currentState.copyWith(
          libraryMangas: [],
          searchResults: [],
        ));
      } else {
        await refreshLibrary();
      }
    } catch (e) {
      emit(MangaError("Geçmiş temizlenirken hata oluştu: $e", isDarkMode: state.isDarkMode));
    }
  }
}
