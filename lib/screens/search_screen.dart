import 'dart:async';

import 'package:flutter/material.dart';

import '../models/track.dart';
import '../services/archive_api.dart';
import '../widgets/track_tile.dart';

/// Поиск по каталогу свободной музыки.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with AutomaticKeepAliveClientMixin {
  final _controller = TextEditingController();
  Timer? _debounce;
  List<Track> _results = [];
  bool _loading = false;
  bool _searched = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String text) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (text.trim().isEmpty) {
        setState(() {
          _results = [];
          _searched = false;
          _loading = false;
        });
        return;
      }
      setState(() {
        _loading = true;
        _searched = true;
      });
      final result = await ArchiveApi.instance.search(text);
      if (!mounted) return;
      setState(() {
        _results = result;
        _loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: TextField(
            controller: _controller,
            onChanged: _onChanged,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Трек, исполнитель, жанр…',
              hintStyle: const TextStyle(color: Colors.white38),
              prefixIcon: const Icon(Icons.search, color: Colors.white54),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.clear, color: Colors.white54),
                      onPressed: () {
                        _controller.clear();
                        _onChanged('');
                      },
                    ),
              filled: true,
              fillColor: const Color(0xFF1E1E24),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(
                  child: CircularProgressIndicator(color: Color(0xFF7C5CFF)))
              : _results.isEmpty
                  ? Center(
                      child: Text(
                        _searched
                            ? 'Ничего не найдено'
                            : 'Ищите любую свободную музыку:\nрок, джаз, электронику, классику…',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white54, height: 1.5),
                      ),
                    )
                  : ListView.builder(
                      itemCount: _results.length,
                      itemBuilder: (context, i) => TrackTile(
                        track: _results[i],
                        queue: List.of(_results),
                        index: i,
                      ),
                    ),
        ),
      ],
    );
  }
}
