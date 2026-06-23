import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'data/local/dao/manga_dao.dart';
import 'data/repositories/manga_repository.dart';
import 'domain/cubits/manga_cubit.dart';
import 'domain/cubits/manga_state.dart';
import 'presentation/routes/app_router.dart';

// Uygulama başlangıç noktası
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final mangaDao = MangaDao();
  final mangaRepository = MangaRepository(mangaDao: mangaDao);

  runApp(MyApp(mangaRepository: mangaRepository));
}

class MyApp extends StatelessWidget {
  final MangaRepository mangaRepository;

  const MyApp({Key? key, required this.mangaRepository}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MangaCubit(repository: mangaRepository),
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          return MaterialApp.router(
            title: 'Manga Okuyucu',
            debugShowCheckedModeBanner: false, 
            themeMode: state.isDarkMode ? ThemeMode.dark : ThemeMode.light,
            theme: ThemeData(
              brightness: Brightness.light,
              scaffoldBackgroundColor: const Color(0xFFF5F5F5),
              appBarTheme: const AppBarTheme(
                backgroundColor: Colors.deepPurpleAccent,
                elevation: 0,
                foregroundColor: Colors.white,
              ),
              bottomNavigationBarTheme: const BottomNavigationBarThemeData(
                selectedItemColor: Colors.deepPurpleAccent,
                unselectedItemColor: Colors.grey,
              ),
            ),
            darkTheme: ThemeData(
              brightness: Brightness.dark,
              scaffoldBackgroundColor: const Color(0xFF121212), 
              appBarTheme: const AppBarTheme(
                backgroundColor: Color(0xFF1F1F1F),
                elevation: 0,
              ),
              bottomNavigationBarTheme: const BottomNavigationBarThemeData(
                selectedItemColor: Colors.deepPurpleAccent,
                unselectedItemColor: Colors.grey,
              ),
            ),
            routerConfig: appRouter,
          );
        },
      ),
    );
  }
}
