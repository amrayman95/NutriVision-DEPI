import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../food_database/domain/entities/food_item_entity.dart';
import '../../data/datasources/smart_alternatives_local_datasource.dart';
import '../../domain/entities/smart_swap_entity.dart';

class SmartAlternativeState extends Equatable {
  const SmartAlternativeState({
    required this.swaps,
    required this.favorites,
  });

  final List<SmartSwapEntity> swaps;
  final List<FoodItemEntity> favorites;

  @override
  List<Object?> get props => [swaps, favorites];
}

class SmartAlternativeCubit extends Cubit<SmartAlternativeState> {
  SmartAlternativeCubit({
    required SmartAlternativesLocalDataSource dataSource,
  }) : this._(dataSource: dataSource);

  SmartAlternativeCubit._({required this._dataSource})
      : super(
          SmartAlternativeState(
            swaps: _dataSource.getSmartSwaps(),
            favorites: _dataSource.getDefaultFavorites(),
          ),
        );

  final SmartAlternativesLocalDataSource _dataSource;

  Future<void> toggleFavorite(FoodItemEntity food) async {
    final exists = state.favorites.any((f) => f.id == food.id);
    final updated = exists
        ? state.favorites.where((f) => f.id != food.id).toList()
        : [food, ...state.favorites];
    emit(SmartAlternativeState(swaps: state.swaps, favorites: updated));
    await _dataSource.saveFavorites(updated);
  }
}
