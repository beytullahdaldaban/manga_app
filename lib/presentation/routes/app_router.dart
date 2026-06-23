import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

// Modeller ve Ekranlar
import '../../data/models/manga_model.dart';
import '../screens/home_screen.dart';
import '../screens/detail_screen.dart';
import '../screens/reader_screen.dart';

// Sayfa yönlendirme tanımları
final GoRouter appRouter = GoRouter(
  initialLocation: '/home',
  routes: [
    // Alt menü rotaları yapılandırıldı.
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return HomeScreen(navigationShell: navigationShell);
      },
      branches: [
        // İndeks 0: Ana Sayfa
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeTab(),
            ),
          ],
        ),
        // İndeks 1: Keşfet
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/explore',
              builder: (context, state) => const ExploreTab(),
            ),
          ],
        ),
        // İndeks 2: Gündem
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/trending',
              builder: (context, state) => const TrendingTab(),
            ),
          ],
        ),
        // İndeks 3: Kütüphane
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/library',
              builder: (context, state) => const LibraryTab(),
            ),
          ],
        ),
        // İndeks 4: Profil
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/profile',
              builder: (context, state) => const ProfileTab(),
            ),
          ],
        ),
      ],
    ),

    // Üst seviye rotalar
    
    // Detay Sayfası
    GoRoute(
      path: '/detail',
      builder: (context, state) {
        // extra parametresi üzerinden Manga objesini alıyoruz
        final manga = state.extra as Manga?;
        return DetailScreen(manga: manga);
      },
    ),

    // Okuyucu Sayfası
    GoRoute(
      path: '/reader',
      builder: (context, state) {
        // extra parametresi üzerinden Map verilerini alıyoruz
        final readerArgs = state.extra as Map<String, dynamic>?;
        return ReaderScreen(
          chapterId: readerArgs?['chapterId']?.toString() ?? '',
          mangaId: readerArgs?['mangaId']?.toString() ?? '',
          mangaTitle: readerArgs?['mangaTitle']?.toString() ?? 'Manga Okuyucu',
          coverUrl: readerArgs?['coverUrl']?.toString() ?? '',
          chapters: readerArgs?['chapters'] as List<Chapter>? ?? [],
        );
      },
    ),
  ],
  // 404 sayfası
  errorBuilder: (context, state) => Scaffold(
    appBar: AppBar(title: const Text('Hata')),
    body: Center(child: Text('Böyle bir rota bulunamadı: ${state.uri.toString()}')),
  ),
);