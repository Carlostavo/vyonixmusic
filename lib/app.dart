import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_theme.dart';
import 'package:vyonixmusic/data/repositories/favorites_repository.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/data/repositories/lyrics_repository.dart';
import 'package:vyonixmusic/data/repositories/online_music_repository.dart';
import 'package:vyonixmusic/data/repositories/recent_repository.dart';
import 'package:vyonixmusic/data/repositories/theme_repository.dart';
import 'package:vyonixmusic/data/repositories/video_history_repository.dart';
import 'package:vyonixmusic/data/repositories/video_repository.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/data/services/newpipe_service.dart';
import 'package:vyonixmusic/presentation/blocs/equalizer/equalizer_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/online_music/online_music_cubit.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_state.dart';
import 'package:vyonixmusic/presentation/blocs/video_library/video_library_cubit.dart';
import 'package:vyonixmusic/presentation/screens/home/home_screen.dart';

class VyonixApp extends StatelessWidget {
  const VyonixApp({super.key, required this.audioHandler});

  final VyonixAudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final libraryRepository = LibraryRepository();
    final recentRepository = RecentRepository();
    final lyricsRepository = LyricsRepository();
    final newPipeService = NewPipeService();
    final onlineMusicRepository = OnlineMusicRepository(
      newPipeService: newPipeService,
    );
    final favoritesRepository = FavoritesRepository();
    final themeRepository = ThemeRepository();
    final videoRepository = VideoRepository();
    final videoHistoryRepository = VideoHistoryRepository();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: libraryRepository),
        RepositoryProvider.value(value: recentRepository),
        RepositoryProvider.value(value: lyricsRepository),
        RepositoryProvider.value(value: onlineMusicRepository),
        RepositoryProvider.value(value: favoritesRepository),
        RepositoryProvider.value(value: themeRepository),
        RepositoryProvider.value(value: videoRepository),
        RepositoryProvider.value(value: videoHistoryRepository),
        RepositoryProvider.value(value: audioHandler),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => LibraryBloc(
              libraryRepository: libraryRepository,
              recentRepository: recentRepository,
              favoritesRepository: favoritesRepository,
            ),
          ),
          BlocProvider(
            create: (_) => PlayerBloc(
              audioHandler: audioHandler,
              recentRepository: recentRepository,
            )..add(const PlayerSubscriptionStarted()),
          ),
          BlocProvider(
            create: (_) => EqualizerBloc(audioHandler: audioHandler),
          ),
          BlocProvider(create: (_) => VideoLibraryCubit(videoRepository)),
          BlocProvider(create: (_) => OnlineMusicCubit(onlineMusicRepository)),
          BlocProvider(
            create: (_) =>
                ThemeBloc(themeRepository: themeRepository)
                  ..add(const ThemeStarted()),
          ),
        ],
        child: BlocBuilder<ThemeBloc, ThemeState>(
          builder: (context, state) {
            return MaterialApp(
              title: 'Vyonix Music',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme(state.profile),
              home: const HomeScreen(),
            );
          },
        ),
      ),
    );
  }
}
