import 'package:flutter/material.dart';

import '../models/track.dart';
import '../services/archive_api.dart';
import '../widgets/track_tile.dart';

/// Каталог: разделы (Популярное, Новое, жанры) с подгрузкой страниц.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with AutomaticKeepAliveClientMixin {
  int _sectionIndex = 0;
  int _page = 1;
  bool _loading = false;
  bool _hasMore = true;
  final List<Track> _tracks = [];
  final ScrollController _scroll = ScrollController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 400) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    if (reset) {
      _page = 1;
      _hasMore = true;
      _tracks.clear();
    }
    if (!_hasMore) return;
    setState(() => _loading = true);
    try {
      final result = await ArchiveApi.instance
          .section(ArchiveApi.sections[_sectionIndex], page: _page);
      if (!mounted) return;
      setState(() {
        _tracks.addAll(result);
        _hasMore = result.isNotEmpty;
        _page++;
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _selectSection(int index) {
    if (index == _sectionIndex) return;
    setState(() => _sectionIndex = index);
    _load(reset: true);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: ArchiveApi.sections.length,
            itemBuilder: (context, i) {
              final selected = i == _sectionIndex;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(ArchiveApi.sections[i].title),
                  selected: selected,
                  onSelected: (_) => _selectSection(i),
                  selectedColor: const Color(0xFF7C5CFF),
                  backgroundColor: const Color(0xFF1E1E24),
                  labelStyle: TextStyle(
                    color: selected ? Colors.white : Colors.white70,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 13,
                  ),
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            color: const Color(0xFF7C5CFF),
            backgroundColor: const Color(0xFF1E1E24),
            onRefresh: () => _load(reset: true),
            child: _tracks.isEmpty && _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF7C5CFF)))
                : _tracks.isEmpty
                    ? ListView(
                        children: const [
                          SizedBox(height: 200),
                          Center(
                            child: Text('Ничего не найдено.\nПроверьте соединение.',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: Colors.white54)),
                          ),
                        ],
                      )
                    : ListView.builder(
                        controller: _scroll,
                        itemCount: _tracks.length + (_loading ? 1 : 0),
                        itemBuilder: (context, i) {
                          if (i >= _tracks.length) {
                            return const Padding(
                              padding: EdgeInsets.all(16),
                              child: Center(
                                child: SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Color(0xFF7C5CFF)),
                                ),
                              ),
                            );
                          }
                          return TrackTile(
                            track: _tracks[i],
                            queue: List.of(_tracks),
                            index: i,
                          );
                        },
                      ),
          ),
        ),
      ],
    );
  }
}
