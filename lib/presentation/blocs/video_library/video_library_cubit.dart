import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:vyonixmusic/data/repositories/video_repository.dart';
import 'package:vyonixmusic/presentation/blocs/video_library/video_library_state.dart';

class VideoLibraryCubit extends Cubit<VideoLibraryState> {
  VideoLibraryCubit(this._repository) : super(const VideoLibraryState());

  final VideoRepository _repository;

  Future<void> loadInitial() async {
    if (state.status == VideoLibraryStatus.loading ||
        state.status == VideoLibraryStatus.loaded) {
      return;
    }
    emit(state.copyWith(status: VideoLibraryStatus.loading));
    try {
      final access = await _repository.requestAccess();
      if (access == VideoAccessStatus.unsupported) {
        emit(state.copyWith(status: VideoLibraryStatus.unsupported));
        return;
      }
      if (access == VideoAccessStatus.denied) {
        emit(state.copyWith(status: VideoLibraryStatus.permissionDenied));
        return;
      }
      final result = await _repository.loadPage(0);
      emit(
        state.copyWith(
          status: VideoLibraryStatus.loaded,
          assets: result.assets,
          visibleAssets: _filter(result.assets, state.query),
          page: 0,
          totalCount: result.totalCount,
          hasMore: result.hasMore,
          loadingMore: false,
        ),
      );
    } catch (error) {
      emit(
        state.copyWith(
          status: VideoLibraryStatus.error,
          errorMessage: error.toString(),
        ),
      );
    }
  }

  Future<void> loadMore() async {
    if (state.status != VideoLibraryStatus.loaded ||
        state.loadingMore ||
        !state.hasMore) {
      return;
    }
    emit(state.copyWith(loadingMore: true));
    try {
      final nextPage = state.page + 1;
      final result = await _repository.loadPage(nextPage);
      final assets = [...state.assets, ...result.assets];
      emit(
        state.copyWith(
          assets: assets,
          visibleAssets: _filter(assets, state.query),
          page: nextPage,
          totalCount: result.totalCount,
          hasMore: result.hasMore,
          loadingMore: false,
        ),
      );
    } catch (error) {
      emit(state.copyWith(loadingMore: false, errorMessage: error.toString()));
    }
  }

  void search(String query) {
    emit(
      state.copyWith(query: query, visibleAssets: _filter(state.assets, query)),
    );
  }

  Future<void> refresh() async {
    await _repository.refresh();
    emit(const VideoLibraryState());
    await loadInitial();
  }

  Future<void> openSettings() => _repository.openSettings();

  static List<AssetEntity> _filter(List<AssetEntity> assets, String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return assets;
    return assets
        .where(
          (asset) => (asset.title ?? '').toLowerCase().contains(normalized),
        )
        .toList(growable: false);
  }
}
