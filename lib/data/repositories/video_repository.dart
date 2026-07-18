import 'package:flutter/foundation.dart';
import 'package:photo_manager/photo_manager.dart';

enum VideoAccessStatus { authorized, limited, denied, unsupported }

class VideoPage {
  const VideoPage({
    required this.assets,
    required this.totalCount,
    required this.hasMore,
  });

  final List<AssetEntity> assets;
  final int totalCount;
  final bool hasMore;
}

class VideoRepository {
  static const int pageSize = 48;

  static const PermissionRequestOption _permissionOption =
      PermissionRequestOption(
        androidPermission: AndroidPermission(
          type: RequestType.video,
          mediaLocation: false,
        ),
      );

  AssetPathEntity? _allVideos;

  bool get _isSupported {
    if (kIsWeb) return false;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS => true,
      _ => false,
    };
  }

  Future<VideoAccessStatus> requestAccess() async {
    if (!_isSupported) return VideoAccessStatus.unsupported;
    final permission = await PhotoManager.requestPermissionExtend(
      requestOption: _permissionOption,
    );
    if (permission.isAuth) return VideoAccessStatus.authorized;
    if (permission.hasAccess) return VideoAccessStatus.limited;
    return VideoAccessStatus.denied;
  }

  Future<VideoPage> loadPage(int page) async {
    final path = await _resolveAllVideos();
    if (path == null) {
      return const VideoPage(assets: [], totalCount: 0, hasMore: false);
    }

    final total = await path.assetCountAsync;
    final assets = await path.getAssetListPaged(
      page: page,
      size: pageSize,
      type: RequestType.video,
    );
    final loadedCount = (page * pageSize) + assets.length;
    return VideoPage(
      assets: assets,
      totalCount: total,
      hasMore: loadedCount < total && assets.isNotEmpty,
    );
  }

  Future<void> refresh() async {
    _allVideos = null;
    await PhotoManager.clearFileCache();
  }

  Future<void> openSettings() => PhotoManager.openSetting();

  Future<AssetPathEntity?> _resolveAllVideos() async {
    if (_allVideos != null) return _allVideos;
    final paths = await PhotoManager.getAssetPathList(
      type: RequestType.video,
      onlyAll: true,
      filterOption: FilterOptionGroup(
        videoOption: const FilterOption(needTitle: true),
        orders: const [OrderOption(type: OrderOptionType.createDate)],
      ),
    );
    _allVideos = paths.isEmpty ? null : paths.first;
    return _allVideos;
  }
}
