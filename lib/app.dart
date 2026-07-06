import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:vyonixmusic/core/theme/app_theme.dart';
import 'package:vyonixmusic/data/repositories/library_repository.dart';
import 'package:vyonixmusic/data/repositories/recent_repository.dart';
import 'package:vyonixmusic/data/repositories/theme_repository.dart';
import 'package:vyonixmusic/data/services/audio_handler.dart';
import 'package:vyonixmusic/presentation/blocs/equalizer/equalizer_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/player/player_state.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_bloc.dart';
import 'package:vyonixmusic/presentation/blocs/theme/theme_state.dart';
import 'package:vyonixmusic/presentation/screens/home/home_screen.dart';

class VyonixApp extends StatelessWidget {
  const VyonixApp({super.key, required this.audioHandler});

  final VyonixAudioHandler audioHandler;

  @override
  Widget build(BuildContext context) {
    final libraryRepository = LibraryRepository();
    final recentRepository = RecentRepository();
    final themeRepository = ThemeRepository();

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: libraryRepository),
        RepositoryProvider.value(value: recentRepository),
        RepositoryProvider.value(value: themeRepository),
        RepositoryProvider.value(value: audioHandler),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => LibraryBloc(
              libraryRepository: libraryRepository,
              recentRepository: recentRepository,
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
          BlocProvider(
            create: (_) => ThemeBloc(themeRepository: themeRepository)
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
