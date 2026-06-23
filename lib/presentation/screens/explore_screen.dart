import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/cubits/manga_cubit.dart';
import '../../domain/cubits/manga_state.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({Key? key}) : super(key: key);

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  int _selectedChipIndex = 0; // Kategori seçim durumu
  bool _isFocused = false;     // Metin kutusu odaklanma durumu
  List<String> _searchHistory = [];

  // Kategori adları (Türkçe gösterim için)
  final List<String> _kategoriler = ['Tümü', 'Aksiyon', 'Gizem', 'Romantizm', 'Psikolojik', 'Fantastik'];

  // API için kategori adları eşleştiriliyor.
  final Map<String, String?> _kategoriIdleri = {
    'Tümü':           null,
    'Aksiyon':        'Action',
    'Gizem':          'Mystery',
    'Romantizm':      'Romance',
    'Psikolojik':     'Psychological',
    'Fantastik':      'Fantasy',
  };

  static const String _gecmisKey = 'arama_gecmisi';

  @override
  void initState() {
    super.initState();
    _gecmisiYukle();
    _focusNode.addListener(() {
      setState(() => _isFocused = _focusNode.hasFocus);
    });

    // Varsayılan kategori verisi yükleniyor.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      setState(() {
        _selectedChipIndex = 1;
      });
      _genreIleAra('Aksiyon', _kategoriIdleri['Aksiyon']!);
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _gecmisiYukle() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => _searchHistory = prefs.getStringList(_gecmisKey) ?? []);
  }

  Future<void> _gecmiseEkle(String kelime) async {
    if (kelime.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    _searchHistory.remove(kelime);          // Varsa üstte tekrar çıksın diye sil
    _searchHistory.insert(0, kelime);       // En başa ekle
    if (_searchHistory.length > 5) {
      _searchHistory = _searchHistory.sublist(0, 5); // Maksimum 5 kayıt
    }
    await prefs.setStringList(_gecmisKey, _searchHistory);
    setState(() {});
  }

  Future<void> _gecmisiTemizle() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_gecmisKey);
    setState(() => _searchHistory = []);
  }

  // Metin ile arama işlemi
  void _metiyleAra(String kelime) {
    if (kelime.trim().isEmpty) return;
    _searchController.text = kelime;
    _focusNode.unfocus();
    _gecmiseEkle(kelime);
    // Çip seçimini "Tümü"ye sıfırla (çakışma olmasın)
    setState(() => _selectedChipIndex = 0);
    context.read<MangaCubit>().searchMangas(kelime);
  }

  // Seçilen kategoriye göre arama işlemi
  void _genreIleAra(String kategoriAdi, String genreName) {
    _searchController.clear();    // Yazı kutusunu temizle
    _focusNode.unfocus();
    context.read<MangaCubit>().searchByGenre(genreName);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 12.0),
              child: Text('🔍 Keşfet', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            ),

            // Arama Çubuğu
            TextField(
              controller: _searchController,
              focusNode: _focusNode,
              decoration: InputDecoration(
                hintText: 'Manga veya Webtoon ara...',
                prefixIcon: const Icon(Icons.search, color: Colors.deepPurpleAccent),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.grey),
                        onPressed: () { _searchController.clear(); setState(() {}); },
                      )
                    : null,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Colors.deepPurpleAccent, width: 2),
                ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (value) => _metiyleAra(value),
            ),
            const SizedBox(height: 12),

            // Kategori Çipleri (Yatay kaydırılabilir)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(_kategoriler.length, (index) {
                  final ad = _kategoriler[index];
                  final secili = _selectedChipIndex == index;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: ChoiceChip(
                      label: Text(ad),
                      selected: secili,
                      selectedColor: Colors.deepPurpleAccent,
                      backgroundColor: Colors.grey[850],
                      labelStyle: TextStyle(
                        color: secili ? Colors.white : Colors.white60,
                        fontWeight: secili ? FontWeight.bold : FontWeight.normal,
                      ),
                      onSelected: (_) {
                        setState(() => _selectedChipIndex = index);
                        final genreId = _kategoriIdleri[ad];
                        if (index == 0 || genreId == null) {
                          // "Tümü" seçilince arama kutusunu temizle, sonuçları sıfırla
                          _searchController.clear();
                        } else {
                          // Genre ID ile API'ye istek at (Türkçe kelime değil!)
                          _genreIleAra(ad, genreId);
                        }
                      },
                    ),
                  );
                }),
              ),
            ),
            const SizedBox(height: 16),

            // İçerik Alanı
            Expanded(
              child: _isFocused && _searchHistory.isNotEmpty
                  ? _gecmisListesi()
                  : _aramaSonuclari(),
            ),
          ],
        ),
      ),
    );
  }

  // Arama Geçmişi Listesi
  Widget _gecmisListesi() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Son Aramalar', style: TextStyle(fontSize: 15, color: Colors.white54)),
            TextButton.icon(
              onPressed: _gecmisiTemizle,
              icon: const Icon(Icons.delete_outline, size: 16, color: Colors.redAccent),
              label: const Text('Temizle', style: TextStyle(color: Colors.redAccent, fontSize: 13)),
            ),
          ],
        ),
        Expanded(
          child: ListView.builder(
            itemCount: _searchHistory.length,
            itemBuilder: (context, index) {
              final kelime = _searchHistory[index];
              return ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history, color: Colors.white38),
                title: Text(kelime, style: const TextStyle(fontSize: 15)),
                trailing: const Icon(Icons.north_west, size: 16, color: Colors.white38),
                onTap: () => _metiyleAra(kelime),
              );
            },
          ),
        ),
      ],
    );
  }

  // API Arama Sonuçları
  Widget _aramaSonuclari() {
    return RefreshIndicator(
      color: Colors.deepPurpleAccent,
      onRefresh: () async {
        final ad = _kategoriler[_selectedChipIndex];
        final genreId = _kategoriIdleri[ad];
        if (_selectedChipIndex == 0 || genreId == null) {
          if (_searchController.text.isNotEmpty) {
            context.read<MangaCubit>().searchMangas(_searchController.text);
          }
        } else {
          context.read<MangaCubit>().searchByGenre(genreId);
        }
        await Future.delayed(const Duration(milliseconds: 800));
      },
      child: BlocBuilder<MangaCubit, MangaState>(
        builder: (context, state) {
          if (state is MangaLoading) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                const Center(child: CircularProgressIndicator(color: Colors.deepPurpleAccent)),
              ],
            );
          }

          if (state is MangaError) {
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.3),
                Center(
                  child: Text(state.message,
                    style: const TextStyle(color: Colors.redAccent, fontSize: 16), textAlign: TextAlign.center),
                ),
              ],
            );
          }

          if (state is MangaLoaded) {
            final results = state.searchResults;

            if (results.isEmpty) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.of(context).size.height * 0.2),
                  const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 80, color: Colors.grey),
                        SizedBox(height: 16),
                        Text(
                          'Bu kategoride içerik bulunamadı.',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }

            return GridView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, childAspectRatio: 0.68,
                crossAxisSpacing: 12, mainAxisSpacing: 12,
              ),
              itemCount: results.length,
              itemBuilder: (context, index) {
                final manga = results[index];
                return GestureDetector(
                  onTap: () => context.push('/detail', extra: manga),
                  child: Card(
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.network(manga.coverUrl, fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const Icon(Icons.image_not_supported, size: 50, color: Colors.grey)),
                        Positioned(
                          bottom: 0, left: 0, right: 0,
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.75),
                            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                            child: Text(manga.title,
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                              textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          }

          // State MangaInitial veya diğer durumlardayken gösterilecek varsayılan görünüm
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              SizedBox(height: MediaQuery.of(context).size.height * 0.2),
              const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.manage_search, size: 80, color: Colors.grey),
                    SizedBox(height: 16),
                    Text(
                      'Arama yapmak için kutuyu kullanın\nveya yukarıdan kategori seçin.',
                      style: TextStyle(color: Colors.grey, fontSize: 16),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
