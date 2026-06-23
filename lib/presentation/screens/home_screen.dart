import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/cubits/manga_cubit.dart';
import '../../domain/cubits/manga_state.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';
import 'explore_screen.dart';

// Ana gezinme iskeleti (BottomNavigationBar ve rotalar)
class HomeScreen extends StatefulWidget {
  final StatefulNavigationShell navigationShell;

  const HomeScreen({Key? key, required this.navigationShell}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {

  @override
  void initState() {
    super.initState();
    // Uygulama başlangıcında tüm veriler yükleniyor.
    context.read<MangaCubit>().loadAllData();
  }

  void _onTap(BuildContext context, int index) {
    widget.navigationShell.goBranch(
      index,
      // Seçili sekmeye tekrar tıklanırsa kök rotaya dön
      initialLocation: index == widget.navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.navigationShell,
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: widget.navigationShell.currentIndex,
        onTap: (index) => _onTap(context, index),
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home_outlined), activeIcon: Icon(Icons.home), label: 'Ana Sayfa'),
          BottomNavigationBarItem(icon: Icon(Icons.explore_outlined), activeIcon: Icon(Icons.explore), label: 'Keşfet'),
          BottomNavigationBarItem(icon: Icon(Icons.trending_up_outlined), activeIcon: Icon(Icons.trending_up), label: 'Güncel'),
          BottomNavigationBarItem(icon: Icon(Icons.library_books_outlined), activeIcon: Icon(Icons.library_books), label: 'Kütüphane'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), activeIcon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// ====================================================
// Ana Sayfa Sekmesi
// ====================================================
class HomeTab extends StatefulWidget {
  const HomeTab({Key? key}) : super(key: key);

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  final ScrollController _scrollController = ScrollController();
  Timer? _timer;
  
  // Sayfalama (Pagination) durumu
  int _currentPage = 1;
  final int _itemsPerPage = 10;

  @override
  void initState() {
    super.initState();
    _startAutoPlay();
  }

  void _startAutoPlay() {
    _timer = Timer.periodic(const Duration(seconds: 3), (timer) {
      if (_scrollController.hasClients) {
        final double maxExtent = _scrollController.position.maxScrollExtent;
        final double currentPosition = _scrollController.offset;
        final double itemWidth = 150.0 + 12.0; // kart genişliği (150) + yatay margin (6*2)

        // Eğer maksimum sınıra ulaştıysa (veya geçildiyse) en başa sar
        if (currentPosition >= maxExtent - 5.0) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 800),
            curve: Curves.fastOutSlowIn,
          );
        } else {
          // Bir sonraki kartı göster
          _scrollController.animateTo(
            currentPosition + itemWidth,
            duration: const Duration(milliseconds: 500),
            curve: Curves.easeInOut,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          if (state is MangaLoading || state is MangaInitial) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
          }
          if (state is MangaError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Text(state.message, style: const TextStyle(color: Colors.redAccent, fontSize: 16), textAlign: TextAlign.center),
              ),
            );
          }
          if (state is MangaLoaded) {
            final populer = state.popularMangas;
            if (populer.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Popüler mangalar yüklenemedi.', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<MangaCubit>().refreshPopular(),
                      child: const Text('Yenile'),
                    )
                  ],
                ),
              );
            }

            // Sayfalama hesaplamaları
            final int totalPages = (populer.length / _itemsPerPage).ceil();
            final int startIndex = (_currentPage - 1) * _itemsPerPage;
            final int endIndex = startIndex + _itemsPerPage;
            final currentList = populer.sublist(
              startIndex,
              endIndex > populer.length ? populer.length : endIndex,
            );

            return RefreshIndicator(
              onRefresh: () => context.read<MangaCubit>().refreshPopular(),
              color: Colors.deepPurpleAccent,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                      child: Text('🔥 En Popüler Mangalar', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  // Yatayda otomatik kaydırılabilir vitrin kartları
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: 240,
                      child: ListView.builder(
                        controller: _scrollController,
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        itemCount: populer.length > 20 ? 20 : populer.length, // Vitrinde 20 eleman
                        itemBuilder: (context, index) => _yatayKart(context, populer[index]),
                      ),
                    ),
                  ),
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                      child: Text('📋 Top Listesi', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  // Dikey Listeleme (Sayfalanmış)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return _topListeOgesi(context, currentList[index], startIndex + index + 1);
                      },
                      childCount: currentList.length,
                    ),
                  ),
                  // Sayfalama (Pagination) Butonları
                  if (totalPages > 1)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(totalPages > 5 ? 5 : totalPages, (index) {
                            final page = index + 1;
                            final isSelected = _currentPage == page;
                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _currentPage = page;
                                });
                              },
                              child: Container(
                                margin: const EdgeInsets.symmetric(horizontal: 4),
                                width: 35,
                                height: 35,
                                decoration: BoxDecoration(
                                  color: isSelected ? Colors.deepPurpleAccent : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isSelected ? Colors.deepPurpleAccent : Colors.white24,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '$page',
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.white70,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  const SliverToBoxAdapter(child: SizedBox(height: 20)),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _yatayKart(BuildContext context, Manga manga) {
    return GestureDetector(
      onTap: () => context.push('/detail', extra: manga),
      child: Container(
        width: 150,
        margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: const [BoxShadow(blurRadius: 6, color: Colors.black45, offset: Offset(2, 4))],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.network(manga.coverUrl, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(color: Colors.grey[850],
                  child: const Icon(Icons.image_not_supported, color: Colors.white38, size: 40))),
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter, end: Alignment.topCenter,
                      colors: [Colors.black.withValues(alpha: 0.9), Colors.transparent],
                    ),
                  ),
                  child: Text(manga.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _topListeOgesi(BuildContext context, Manga manga, int sira) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 28,
            child: Text('$sira',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold,
                color: sira <= 3 ? Colors.deepPurpleAccent : Colors.white38)),
          ),
          const SizedBox(width: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.network(manga.coverUrl, width: 45, height: 60, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(width: 45, height: 60,
                color: Colors.grey[850], child: const Icon(Icons.book, color: Colors.white38))),
          ),
        ],
      ),
      title: Text(manga.title, maxLines: 2, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
      onTap: () => context.push('/detail', extra: manga),
    );
  }
}

// ====================================================
// İndeks 1: KEŞFET SEKMESİ
// ExploreScreen'i doğrudan sarıyoruz (kod tekrarı olmaması için)
// ====================================================
class ExploreTab extends StatelessWidget {
  const ExploreTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => const ExploreScreen();
}

// ====================================================
// İndeks 2: GÜNDEM SEKMESİ
// Şu an yayında olan mangaları haber akışı gibi gösterir
// ====================================================
class TrendingTab extends StatelessWidget {
  const TrendingTab({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          if (state is MangaLoading || state is MangaInitial) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
          }
          if (state is MangaError) {
            return Center(
              child: Text(state.message, style: const TextStyle(color: Colors.redAccent, fontSize: 16), textAlign: TextAlign.center),
            );
          }
          if (state is MangaLoaded) {
            final trend = state.trendingMangas;
            if (trend.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('Gündem verisi bulunamadı.', style: TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.read<MangaCubit>().refreshTrending(),
                      child: const Text('Yenile'),
                    )
                  ],
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: () => context.read<MangaCubit>().refreshTrending(),
              color: Colors.deepPurpleAccent,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 24, 16, 12),
                      child: Text('📰 Gündem - Şu An Yayında', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  // Büyük dikey haber akışı kartları
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _gundemKarti(context, trend[index]),
                      childCount: trend.length,
                    ),
                  ),
                ],
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  // Büyük kapak resmi + altında özet barındıran haber akışı kartı
  Widget _gundemKarti(BuildContext context, Manga manga) {
    return GestureDetector(
      onTap: () => context.push('/detail', extra: manga),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        elevation: 4,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Üst kısım: Büyük kapak resmi
            Stack(
              children: [
                Image.network(
                  manga.coverUrl,
                  width: double.infinity,
                  height: 220,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                    height: 220, color: Colors.grey[850],
                    child: const Icon(Icons.image_not_supported, color: Colors.white38, size: 60),
                  ),
                ),
                // Sol üst köşe: "GÜNCEL" etiketi
                Positioned(
                  top: 10, left: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.deepPurpleAccent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('🔴 GÜNCEL', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
            // Alt kısım: İsim ve özet
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(manga.title,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 8),
                  Text(
                    manga.description ?? 'Özet bilgisi mevcut değil.',
                    style: const TextStyle(fontSize: 13, color: Colors.white60, height: 1.5),
                    maxLines: 4, overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 10),
                  // "Devamını Oku" bağlantı butonu
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: () => context.push('/detail', extra: manga),
                      child: const Text('Devamını Oku →', style: TextStyle(color: Colors.deepPurpleAccent, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ====================================================
// İndeks 3: KÜTÜPHANE SEKMESİ
// SQLite'ta kayıtlı mangaları Grid/Liste ile gösterir
// Son okunan mangayı SharedPreferences'tan okur
// ====================================================
class LibraryTab extends StatefulWidget {
  const LibraryTab({Key? key}) : super(key: key);

  @override
  State<LibraryTab> createState() => _LibraryTabState();
}

class _LibraryTabState extends State<LibraryTab> {
  @override
  void initState() {
    super.initState();
  }

  Future<SharedPreferences> _getFreshPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // RAM'deki eski veriyi silip diskten en tazesini çeker
    return prefs;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          if (state is MangaLoading || state is MangaInitial) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
          }
          if (state is MangaLoaded) {
            final library = state.libraryMangas;
            final isGridView = state.isGridView;
            return CustomScrollView(
              slivers: [
                // Başlık + Grid/Liste toggle
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('📚 Kütüphanem', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                        IconButton(
                          tooltip: isGridView ? 'Liste Görünümü' : 'Izgara Görünümü',
                          icon: Icon(isGridView ? Icons.view_list_rounded : Icons.grid_view_rounded, color: Colors.deepPurpleAccent),
                          onPressed: () => context.read<MangaCubit>().toggleViewMode(),
                        ),
                      ],
                    ),
                  ),
                ),
                // Son okunan manga banner'ı
                SliverToBoxAdapter(child: _sonOkunanBanner(context)),
                // Kütüphane boşsa
                if (library.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.library_books_outlined, size: 80, color: Colors.white24),
                          SizedBox(height: 16),
                          Text("Kütüphaneniz boş.\nKeşfet veya Ana Sayfa'dan manga ekleyin.",
                            textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: Colors.grey)),
                        ],
                      ),
                    ),
                  ),
                // Grid görünümü
                if (library.isNotEmpty && isGridView)
                  SliverPadding(
                    padding: const EdgeInsets.all(12),
                    sliver: SliverGrid(
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, childAspectRatio: 0.68, crossAxisSpacing: 12, mainAxisSpacing: 12),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) => _gridKarti(context, library[index]),
                        childCount: library.length),
                    ),
                  ),
                // Liste görünümü
                if (library.isNotEmpty && !isGridView)
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _listeOgesi(context, library[index]),
                      childCount: library.length),
                  ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _sonOkunanBanner(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: globalReadTrigger,
      builder: (context, trigger, child) {
        return FutureBuilder<SharedPreferences>(
          key: UniqueKey(),
          future: _getFreshPrefs(),
          builder: (context, snapshot) {
            if (!snapshot.hasData) return const SizedBox.shrink();
            
            final prefs = snapshot.data!;
            final globalMangaId = prefs.getString('global_lastRead_mangaId');
            final globalTitle = prefs.getString('global_lastRead_mangaTitle');
            final globalCover = prefs.getString('global_lastRead_coverUrl');
            final globalChapter = prefs.getString('global_lastRead_chapterNum');

            if (globalMangaId == null) return const SizedBox.shrink();

            return GestureDetector(
              onTap: () {
                final tempManga = Manga(
                  id: globalMangaId,
                  title: globalTitle ?? 'Bilinmeyen Manga',
                  coverUrl: globalCover ?? '',
                  description: '',
                );
                context.push('/detail', extra: tempManga).then((_) => setState(() {}));
              },
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                height: 110,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFF7B1FA2)],
                    begin: Alignment.centerLeft, end: Alignment.centerRight),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [BoxShadow(color: Colors.black45, blurRadius: 8, offset: Offset(0, 4))],
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                      child: Image.network(globalCover ?? '', width: 80, height: 110, fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(width: 80, color: Colors.purple[900],
                          child: const Icon(Icons.book, color: Colors.white54, size: 40))),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(globalChapter != null ? '▶  Kaldığın Yer: $globalChapter. Bölüm' : '▶  Kaldığın Yerden Devam Et',
                            style: const TextStyle(color: Colors.white60, fontSize: 11, letterSpacing: 0.5, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 6),
                          Text(globalTitle ?? '', maxLines: 2, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    const Padding(padding: EdgeInsets.only(right: 12),
                      child: Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16)),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _gridKarti(BuildContext context, Manga manga) {
    return GestureDetector(
      onTap: () => context.push('/detail', extra: manga).then((_) => setState(() {})),
      onLongPress: () => _silOnayDialog(context, manga),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
        child: Stack(fit: StackFit.expand, children: [
          Image.network(manga.coverUrl, fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 50, color: Colors.grey)),
          Positioned(
            bottom: 0, left: 0, right: 0,
            child: Container(
              color: Colors.black.withValues(alpha: 0.75),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
              child: Text(manga.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _listeOgesi(BuildContext context, Manga manga) {
    return GestureDetector(
      onTap: () => context.push('/detail', extra: manga).then((_) => setState(() {})),
      onLongPress: () => _silOnayDialog(context, manga),
      child: Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(manga.coverUrl, width: 60, height: 85, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(width: 60, height: 85, color: Colors.grey[850],
                  child: const Icon(Icons.book, color: Colors.white38))),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(manga.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(manga.description ?? 'Özet bilgisi yok.',
                  maxLines: 3, overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: Colors.white54)),
              ]),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white24, size: 14),
          ]),
        ),
      ),
    );
  }

  void _silOnayDialog(BuildContext context, Manga manga) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Kütüphaneden Sil"),
        content: Text("'${manga.title}' kütüphanenden kaldırılsın mı?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("İptal")),
          TextButton(
            onPressed: () { context.read<MangaCubit>().removeManga(manga.id); Navigator.pop(ctx); },
            child: const Text("Sil", style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
  }
}

// ====================================================
// İndeks 4: PROFİL SEKMESİ
// Kullanıcı avatarı + istatistikler + ayarlar
// ====================================================
class ProfileTab extends StatefulWidget {
  const ProfileTab({Key? key}) : super(key: key);

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  Future<int> _hesaplaOkunduSayisi() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    int count = 0;
    for (final key in keys) {
      if (key.startsWith('lastRead_chapterNum_')) {
        count++;
      }
    }
    return count;
  }

  // Hakkında bilgisini alttan kayan BottomSheet ile göster
  void _hakkindaGoster(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Tutamaç çizgisi (BottomSheet standard)
            Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 24),
            // Uygulama ikonu
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFF7B1FA2)]),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Icon(Icons.menu_book, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('EFC304 Final Projesi',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Manga / Webtoon Okuyucu',
              style: TextStyle(fontSize: 15, color: Colors.white54)),
            const SizedBox(height: 20),
            const Divider(color: Colors.white12),
            const SizedBox(height: 10),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.person, color: Colors.deepPurpleAccent, size: 18),
                SizedBox(width: 8),
                Text('Geliştirici: Beytullah Daldaban',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.numbers, color: Colors.deepPurpleAccent, size: 18),
                SizedBox(width: 8),
                Text('Öğrenci No: 23040101030',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.school, color: Colors.deepPurpleAccent, size: 18),
                SizedBox(width: 8),
                Text('Topkapı Üniversitesi', style: TextStyle(fontSize: 14, color: Colors.white60)),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.deepPurpleAccent, size: 18),
                SizedBox(width: 8),
                Text('Ders Sorumlusu: Yıldız Karadayı', style: TextStyle(fontSize: 14, color: Colors.white60)),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          // Kütüphane boyutunu state'ten çekiyoruz
          final mangaSayisi = state is MangaLoaded ? state.libraryMangas.length : 0;

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 32),

                // --- Avatar + Rütbe ---
                const CircleAvatar(
                  radius: 48,
                  backgroundColor: Color(0xFF4A148C),
                  child: Icon(Icons.person, size: 52, color: Colors.white),
                ),
                const SizedBox(height: 14),
                const Text('Beytullah Daldaban',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF4A148C), Color(0xFF7B1FA2)]),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text('⭐ Usta Okuyucu',
                    style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 28),

                // --- İstatistik Panelleri ---
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: FutureBuilder<int>(
                    future: _hesaplaOkunduSayisi(),
                    builder: (context, snapshot) {
                      final okunduSayisi = snapshot.data ?? 0;
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _istatistikPaneli('📚', '$mangaSayisi', 'Kütüphane'),
                          _istatistikPaneli('📖', '$okunduSayisi', 'Okundu'),
                        ],
                      );
                    },
                  ),
                ),
                const SizedBox(height: 28),
                const Divider(color: Colors.white12, indent: 20, endIndent: 20),

                // --- Ayarlar Listesi ---
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 12, 0, 6),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Ayarlar', style: TextStyle(fontSize: 13, color: Colors.white38, letterSpacing: 1.2)),
                  ),
                ),

                // Karanlık Tema
                SwitchListTile(
                  title: const Text('Karanlık Tema'),
                  subtitle: const Text('Uygulama temasını değiştirir'),
                  secondary: const Icon(Icons.dark_mode),
                  activeThumbColor: Colors.deepPurpleAccent,
                  value: state.isDarkMode,
                  onChanged: (val) => context.read<MangaCubit>().toggleTheme(),
                ),

                // Geçmişi Temizle (AlertDialog ile onay ister)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                  title: const Text('Geçmişi Temizle'),
                  subtitle: const Text('Arama ve okuma geçmişini siler'),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Geçmişi Temizle'),
                        content: const Text('Tüm kayıtlar silinecek.\n\nEmin misiniz?'),
                        actions: [
                          TextButton(onPressed: () => context.pop(), child: const Text('İptal')),
                          TextButton(
                            onPressed: () { 
                              context.pop();
                              context.read<MangaCubit>().clearAllHistory();
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Geçmiş temizlendi!'), backgroundColor: Colors.green, duration: Duration(seconds: 2)),
                              );
                            },
                            child: const Text('Temizle', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                          ),
                        ],
                      ),
                    );
                  },
                ),

                // Hakkında (ModalBottomSheet ile açılır)
                ListTile(
                  leading: const Icon(Icons.info_outline),
                  title: const Text('Hakkında'),
                  subtitle: const Text('EFC304 Final Projesi'),
                  onTap: () => _hakkindaGoster(context),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  // İstatistik paneli widget'ı (tekrar kullanılabilir küçük kart)
  Widget _istatistikPaneli(String emoji, String deger, String baslik) {
    return Container(
      width: 100,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E1E),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(deger, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.deepPurpleAccent)),
          const SizedBox(height: 4),
          Text(baslik, style: const TextStyle(fontSize: 12, color: Colors.white54)),
        ],
      ),
    );
  }
}
