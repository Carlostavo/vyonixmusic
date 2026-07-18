import 'package:flutter/material.dart';
import 'package:vyonixmusic/presentation/blocs/library/library_state.dart';

class LibraryTabBar extends StatefulWidget {
  const LibraryTabBar({
    super.key,
    required this.activeTab,
    required this.onTabChanged,
  });

  final LibraryTab activeTab;
  final ValueChanged<LibraryTab> onTabChanged;

  static const _tabs = [
    (LibraryTab.songs, 'Canciones'),
    (LibraryTab.favorites, 'Playlist'),
    (LibraryTab.online, 'Fuentes'),
    (LibraryTab.videos, 'Videos'),
    (LibraryTab.albums, 'Albumes'),
    (LibraryTab.artists, 'Artistas'),
    (LibraryTab.folders, 'Carpetas'),
  ];

  @override
  State<LibraryTabBar> createState() => _LibraryTabBarState();
}

class _LibraryTabBarState extends State<LibraryTabBar> {
  late final Map<LibraryTab, GlobalKey> _tabKeys = {
    for (final (tab, _) in LibraryTabBar._tabs) tab: GlobalKey(),
  };

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealActiveTab());
  }

  @override
  void didUpdateWidget(covariant LibraryTabBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.activeTab != widget.activeTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _revealActiveTab());
    }
  }

  Future<void> _revealActiveTab() async {
    if (!mounted) return;
    final tabContext = _tabKeys[widget.activeTab]?.currentContext;
    if (tabContext == null) return;
    await Scrollable.ensureVisible(
      tabContext,
      alignment: 0.5,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: LibraryTabBar._tabs.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final (tab, label) = LibraryTabBar._tabs[index];
          final selected = tab == widget.activeTab;

          return AnimatedContainer(
            key: _tabKeys[tab],
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: Material(
              color: selected
                  ? scheme.primary.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                onTap: () => widget.onTabChanged(tab),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: selected
                          ? scheme.secondary.withValues(alpha: 0.5)
                          : Colors.white24,
                    ),
                  ),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 14,
                      color: selected ? Colors.white : Colors.white70,
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
