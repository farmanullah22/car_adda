import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_colors.dart';
import '../../core/providers/app_providers.dart';
import '../../core/routes/app_routes.dart';
import '../../core/widgets/app_widgets.dart';
import '../../core/widgets/responsive_layout.dart';

class FavoritesScreen extends ConsumerStatefulWidget {
  const FavoritesScreen({super.key});

  @override
  ConsumerState<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends ConsumerState<FavoritesScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _favorites = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final client = ref.read(dioClientProvider);
    try {
      final res = await client.dio.get('/favorites');
      final list = (res.data['data']['favorites'] as List<dynamic>? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      if (!mounted) return;
      setState(() {
        _favorites = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = client.parseError(e).message;
        _loading = false;
      });
    }
  }

  Future<void> _remove(String favId) async {
    final client = ref.read(dioClientProvider);
    try {
      await client.dio.delete('/favorites/$favId');
      setState(() => _favorites.removeWhere((f) => f['_id'] == favId));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final apiBase = ref.watch(apiBaseUrlProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Saved Favorites')),
      body: ResponsiveCenter(
        maxWidth: 880,
        child: _loading
          ? const Padding(padding: EdgeInsets.all(16), child: ShimmerCardList(count: 3))
          : _error != null
              ? ErrorStateView(message: _error!, onRetry: _load)
              : _favorites.isEmpty
                  ? const EmptyStateView(
                      icon: Icons.favorite_border_rounded,
                      title: 'No favorites yet',
                      subtitle: 'Tap the heart icon on any bus or car to save it here for quick booking.',
                    )
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: _favorites.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, idx) {
                          final fav = _favorites[idx];
                          final type = fav['targetType']?.toString() ?? 'Bus';
                          final target = fav['targetId'] as Map<String, dynamic>? ?? {};
                          final title = target['name']?.toString() ?? 'Saved Vehicle';
                          final subtitle = type == 'Bus'
                              ? '${target['busType'] ?? ''} Coach'
                              : '${target['category'] ?? ''} • ${target['city'] ?? ''}';
                          final imageRef = target['primaryImage']?.toString() ??
                              (type == 'Bus' ? 'asset:luxury_coach' : 'asset:sedan_car');

                          return Card(
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(12),
                              leading: AppVehicleImage(
                                imageRef: imageRef,
                                apiBaseUrl: apiBase,
                                width: 64,
                                height: 64,
                                fallbackIcon: type == 'Bus'
                                    ? Icons.directions_bus_rounded
                                    : Icons.directions_car_rounded,
                              ),
                              title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
                              subtitle: Text(subtitle),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.error),
                                onPressed: () => _remove(fav['_id'].toString()),
                              ),
                              onTap: () {
                                final id = target['_id']?.toString();
                                if (id == null) return;
                                Navigator.of(context).pushNamed(
                                  type == 'Bus' ? AppRoutes.busDetails : AppRoutes.carDetails,
                                  arguments: id,
                                );
                              },
                            ),
                          );
                        },
                      ),
                    ),
      ),
    );
  }
}
