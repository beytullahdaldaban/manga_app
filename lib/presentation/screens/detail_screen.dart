import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/manga_model.dart';
import '../../data/repositories/manga_repository.dart';
import '../../domain/cubits/manga_cubit.dart';

class DetailScreen extends StatefulWidget {
  final Manga? manga;

  const DetailScreen({Key? key, this.manga}) : super(key: key);

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  late Future<List<Chapter>> _chaptersFuture;
  bool isDescending = true;
  List<Chapter> displayedChapters = [];
  String? lastReadChapterId;
  String? lastReadChapterNumber;

  @override
  void initState() {
    super.initState();
    if (widget.manga != null) {
      _loadLastReadChapter();
      _chaptersFuture = context.read<MangaCubit>().fetchMangaChapters(widget.manga!.id);
      _chaptersFuture.then((chapters) {
        if (mounted) {
          setState(() {
            displayedChapters = List.from(chapters);
          });
        }
      });
    } else {
      _chaptersFuture = Future.value([]);
    }
  }

  Future<void> _loadLastReadChapter() async {
    final prefs = await SharedPreferences.getInstance();
    final mangaId = widget.manga!.id;
    setState(() {
      lastReadChapterId = prefs.getString('lastRead_chapterId_$mangaId');
      lastReadChapterNumber = prefs.getString('lastRead_chapterNum_$mangaId');
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentManga = widget.manga;

    if (currentManga == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Hata')),
        body: const Center(child: Text('Manga verisi bulunamadı!')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(currentManga.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Kapak resmi gösterimi
            Container(
              height: 250,
              width: 170,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                boxShadow: const [BoxShadow(blurRadius: 8, color: Colors.black54)],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  currentManga.coverUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: Colors.grey[800],
                    child: const Icon(Icons.image_not_supported, size: 60, color: Colors.white54),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Başlık gösterimi
            Text(
              currentManga.title,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Kaldığın Yerden Devam Et Butonu
            if (lastReadChapterId != null && lastReadChapterNumber != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.push(
                        '/reader',
                        extra: {
                          'chapterId': lastReadChapterId,
                          'mangaId': currentManga.id,
                          'mangaTitle': '${currentManga.title} - Bölüm $lastReadChapterNumber',
                          'coverUrl': currentManga.coverUrl,
                          'chapters': displayedChapters,
                        },
                      ).then((_) => _loadLastReadChapter());
                    },
                    icon: const Icon(Icons.bookmark_added),
                    label: Text('Kaldığın Yerden Devam Et ($lastReadChapterNumber. Bölüm)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ),

            // Aksiyon Butonları
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // İlk Bölümü Oku Butonu
                ElevatedButton.icon(
                  onPressed: displayedChapters.isEmpty
                      ? null
                      : () async {
                          // Eğer sıralama DESC (yeni->eski) ise ilk bölüm listenin sonundadır. ASC ise ilk elemandır.
                          final firstChapter = isDescending ? displayedChapters.last : displayedChapters.first;
                          
                          final prefs = await SharedPreferences.getInstance();
                          await prefs.setString('last_read_manga', json.encode(currentManga.toMap()));
                          await prefs.setString('lastRead_chapterId_${currentManga.id}', firstChapter.id);
                          await prefs.setString('lastRead_chapterNum_${currentManga.id}', firstChapter.chapterNumber);
                          
                          // Global Kayıt
                          await prefs.setString('global_lastRead_mangaId', currentManga.id);
                          await prefs.setString('global_lastRead_mangaTitle', currentManga.title);
                          await prefs.setString('global_lastRead_coverUrl', currentManga.coverUrl);
                          await prefs.setString('global_lastRead_chapterNum', firstChapter.chapterNumber);
                          
                          globalReadTrigger.value = !globalReadTrigger.value;

                          // ignore: use_build_context_synchronously
                          context.push(
                            '/reader',
                            extra: {
                              'chapterId': firstChapter.id,
                              'mangaId': currentManga.id,
                              'mangaTitle': '${currentManga.title} - Bölüm ${firstChapter.chapterNumber}',
                              'coverUrl': currentManga.coverUrl,
                              'chapters': displayedChapters,
                            },
                          ).then((_) => _loadLastReadChapter());
                        },
                  icon: const Icon(Icons.play_arrow),
                  label: const Text('İlk Bölümü Oku'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.deepPurpleAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),

                // Favorilere Ekle
                OutlinedButton.icon(
                  onPressed: () {
                    context.read<MangaCubit>().saveManga(currentManga);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Manga kütüphaneye eklendi!"),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.favorite_border),
                  label: const Text('Kaydet'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.deepPurpleAccent,
                    side: const BorderSide(color: Colors.deepPurpleAccent),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 30),

            // Özet
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("Özet", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 10),
            Text(
              currentManga.description != null && currentManga.description!.isNotEmpty
                  ? currentManga.description!
                  : "Bu manga için herhangi bir özet bilgisi bulunamadı.",
              style: const TextStyle(fontSize: 15, height: 1.5, color: Colors.white70),
            ),
            const SizedBox(height: 30),
            
            // Bölümler Başlığı ve Sıralama Butonu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Bölümler", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                IconButton(
                  icon: Icon(isDescending ? Icons.arrow_downward : Icons.arrow_upward, color: Colors.deepPurpleAccent),
                  onPressed: () {
                    setState(() {
                      isDescending = !isDescending;
                      displayedChapters = displayedChapters.reversed.toList();
                    });
                  },
                ),
              ],
            ),
            const SizedBox(height: 10),
            FutureBuilder<List<Chapter>>(
              future: _chaptersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent));
                } else if (snapshot.hasError) {
                  return Center(
                    child: Text(
                      snapshot.error.toString(),
                      style: const TextStyle(color: Colors.redAccent),
                      textAlign: TextAlign.center,
                    ),
                  );
                } else if (displayedChapters.isEmpty) {
                  return const Center(child: Text("Bu manganın henüz bölümü bulunmuyor."));
                }
                
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: displayedChapters.length,
                  separatorBuilder: (context, index) => const Divider(color: Colors.white10),
                  itemBuilder: (context, index) {
                    final chapter = displayedChapters[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.menu_book, color: Colors.white38),
                      title: Text(
                        "Bölüm ${chapter.chapterNumber}",
                        style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                      subtitle: chapter.title != null && chapter.title!.isNotEmpty
                          ? Text(chapter.title!, style: const TextStyle(color: Colors.white54))
                          : null,
                      trailing: const Icon(Icons.chevron_right, color: Colors.white54),
                      onTap: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setString('last_read_manga', json.encode(currentManga.toMap()));
                        await prefs.setString('lastRead_chapterId_${currentManga.id}', chapter.id);
                        await prefs.setString('lastRead_chapterNum_${currentManga.id}', chapter.chapterNumber);
                        
                        // Global Kayıt
                        await prefs.setString('global_lastRead_mangaId', currentManga.id);
                        await prefs.setString('global_lastRead_mangaTitle', currentManga.title);
                        await prefs.setString('global_lastRead_coverUrl', currentManga.coverUrl);
                        await prefs.setString('global_lastRead_chapterNum', chapter.chapterNumber);
                        
                        globalReadTrigger.value = !globalReadTrigger.value;
                        
                        // ignore: use_build_context_synchronously
                        context.push(
                          '/reader',
                          extra: {
                            'chapterId': chapter.id,
                            'mangaId': currentManga.id,
                            'mangaTitle': '${currentManga.title} - Bölüm ${chapter.chapterNumber}',
                            'coverUrl': currentManga.coverUrl,
                            'chapters': displayedChapters,
                          },
                        ).then((_) => _loadLastReadChapter());
                      },
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
