import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/library.dart';
import '../widgets/track_tile.dart';

/// Избранное.
class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final favorites = context.watch<Library>().favorites;

    if (favorites.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.favorite_border, color: Colors.white24, size: 64),
              SizedBox(height: 16),
              Text(
                'Здесь будут ваши любимые треки.\nДобавляйте через меню «⋮» у трека.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white54, height: 1.5),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      itemCount: favorites.length,
      itemBuilder: (context, i) => TrackTile(
        track: favorites[i],
        queue: List.of(favorites),
        index: i,
      ),
    );
  }
}
