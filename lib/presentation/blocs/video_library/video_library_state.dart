import 'package:equatable/equatable.dart';
import 'package:photo_manager/photo_manager.dart';

enum VideoLibraryStatus {
  initial,
  loading,
  loaded,
  permissionDenied,
  unsupported,
  error,
}

class VideoLibraryState extends Equatable {
  const VideoLibraryState({
    this.status = VideoLibraryStatus.initial,
    this.assets = const [],
    this.visibleAssets = const [],
    this.query = '',
    this.page = 0,
    this.totalCount = 0,
    this.hasMore = true,
    this.loadingMore = false,
    this.errorMessage,
  });

  final VideoLibraryStatus status;
  final List<AssetEntity> assets;
  final List<AssetEntity> visibleAssets;
  final String query;
  final int page;
  final int totalCount;
  final bool hasMore;
  final bool loadingMore;
  final String? errorMessage;

  VideoLibraryState copyWith({
    VideoLibraryStatus? status,
    List<AssetEntity>? assets,
    List<AssetEntity>? visibleAssets,
    String? query,
    int? page,
    int? totalCount,
    bool? hasMore,
    bool? loadingMore,
    String? errorMessage,
  }) {
    return VideoLibraryState(
      status: status ?? this.status,
      assets: assets ?? this.assets,
      visibleAssets: visibleAssets ?? this.visibleAssets,
      query: query ?? this.query,
      page: page ?? this.page,
      totalCount: totalCount ?? this.totalCount,
      hasMore: hasMore ?? this.hasMore,
      loadingMore: loadingMore ?? this.loadingMore,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    assets,
    visibleAssets,
    query,
    page,
    totalCount,
    hasMore,
    loadingMore,
    errorMessage,
  ];
}
