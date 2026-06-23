import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';
import '../../domain/cubits/manga_cubit.dart';

class ReaderScreen extends StatefulWidget {
  final String chapterId;
  final String mangaId;
  final String mangaTitle;
  final String coverUrl;
  final List<Chapter> chapters;

  const ReaderScreen({
    Key? key,
    required this.chapterId,
    required this.mangaId,
    required this.mangaTitle,
    required this.coverUrl,
    required this.chapters,
  }) : super(key: key);

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  late Future<List<String>> _pagesFuture;
  late String currentChapterId;
  late String currentMangaTitle;
  List<Chapter> sortedChapters = [];
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    currentChapterId = widget.chapterId;
    currentMangaTitle = widget.mangaTitle;

    // Bölümler numaralarına göre kronolojik olarak sıralanıyor.
    if (widget.chapters.isNotEmpty) {
      sortedChapters = List.from(widget.chapters);
      sortedChapters.sort((a, b) {
        final aNum = double.tryParse(a.chapterNumber) ?? 0.0;
        final bNum = double.tryParse(b.chapterNumber) ?? 0.0;
        return aNum.compareTo(bNum);
      });
    }

    _loadPages();
  }

  void _loadPages() {
    _pagesFuture = context.read<MangaCubit>().fetchChapterPages(currentChapterId);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _changeChapter(Chapter newChapter) async {
    // Son okunan bölüm ve manga bilgileri yerel hafızaya kaydediliyor.
    if (widget.mangaId.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('lastRead_chapterId_${widget.mangaId}', newChapter.id);
      await prefs.setString('lastRead_chapterNum_${widget.mangaId}', newChapter.chapterNumber);
      
      // Ana manga başlığı ayrıştırılıyor.
      final baseTitle = widget.mangaTitle.split(' - Bölüm')[0];
      await prefs.setString('global_lastRead_mangaId', widget.mangaId);
      await prefs.setString('global_lastRead_mangaTitle', baseTitle);
      await prefs.setString('global_lastRead_coverUrl', widget.coverUrl);
      await prefs.setString('global_lastRead_chapterNum', newChapter.chapterNumber);
      
      globalReadTrigger.value = !globalReadTrigger.value;
    }

    setState(() {
      currentChapterId = newChapter.id;
      // Yeni bölüm numarası ile sayfa başlığı güncelleniyor.
      final baseTitle = widget.mangaTitle.split(' - Bölüm')[0];
      currentMangaTitle = '$baseTitle - Bölüm ${newChapter.chapterNumber}';
      _loadPages();
    });

    // Sayfanın en üstüne çık
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  @override
  Widget build(BuildContext context) {
    int currentIndex = -1;
    if (sortedChapters.isNotEmpty) {
      currentIndex = sortedChapters.indexWhere((c) => c.id == currentChapterId);
    }

    final bool hasPrevious = currentIndex > 0;
    final bool hasNext = currentIndex != -1 && currentIndex < sortedChapters.length - 1;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(currentMangaTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
        backgroundColor: Colors.black87,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white70),
      ),
      body: FutureBuilder<List<String>>(
        future: _pagesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
          } else if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ),
            );
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text(
                'Sayfa bulunamadı.',
                style: TextStyle(color: Colors.white70, fontSize: 16),
              ),
            );
          }

          final pages = snapshot.data!;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'Toplam ${pages.length} sayfa',
                  style: const TextStyle(color: Colors.white38, fontSize: 12),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: pages.length,
                  itemBuilder: (context, index) {
                    return _buildSayfaWidget(index + 1, pages[index]);
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: sortedChapters.isEmpty
          ? null
          : BottomAppBar(
              color: Colors.black87,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton.icon(
                    onPressed: hasPrevious ? () => _changeChapter(sortedChapters[currentIndex - 1]) : null,
                    icon: const Icon(Icons.skip_previous),
                    label: const Text("Önceki Bölüm"),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.deepPurpleAccent,
                      disabledForegroundColor: Colors.grey,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: hasNext ? () => _changeChapter(sortedChapters[currentIndex + 1]) : null,
                    icon: const Icon(Icons.skip_next),
                    label: const Text("Sonraki Bölüm"),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.deepPurpleAccent,
                      disabledForegroundColor: Colors.grey,
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildSayfaWidget(int sayfaNo, String imageUrl) {
    return Column(
      children: [
        Image.network(
          imageUrl,
          width: double.infinity,
          fit: BoxFit.fitWidth,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return Container(
              height: 400,
              color: Colors.grey[900],
              child: Center(
                child: CircularProgressIndicator(
                  color: Colors.deepPurpleAccent,
                  value: loadingProgress.expectedTotalBytes != null
                      ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                      : null,
                ),
              ),
            );
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(
              height: 300,
              color: Colors.grey[850],
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.broken_image_outlined, size: 50, color: Colors.white30),
                    SizedBox(height: 12),
                    Text(
                      'Sayfa yüklenemedi',
                      style: TextStyle(color: Colors.white38, fontSize: 14),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 6.0),
          child: Text(
            '$sayfaNo',
            style: const TextStyle(color: Colors.white24, fontSize: 11),
          ),
        ),
        const Divider(color: Colors.white10, height: 1),
      ],
    );
  }
}
