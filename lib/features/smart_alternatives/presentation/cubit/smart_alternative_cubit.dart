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

  bool isFavorite(String foodId) =>
      favorites.any((item) => item.id == foodId);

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
            favorites: _dataSource.getLocalFavorites(),
          ),
        );

  final SmartAlternativesLocalDataSource _dataSource;

  Future<void> loadFavorites() async {
    final loaded = await _dataSource.loadFavorites();
    if (!isClosed) {
      emit(SmartAlternativeState(swaps: state.swaps, favorites: loaded));
    }
  }

  void resetForSignedOutUser() {
    emit(SmartAlternativeState(swaps: state.swaps, favorites: const []));
  }

  Future<bool> toggleFavorite(FoodItemEntity food) async {
    final exists = state.isFavorite(food.id);
    if (exists) {
      final updated = state.favorites
          .where((f) => f.id != food.id)
          .toList(growable: false);
      emit(SmartAlternativeState(swaps: state.swaps, favorites: updated));
      await _dataSource.removeFavorite(food.id);
      return false;
    } else {
      final updated = [food, ...state.favorites];
      emit(SmartAlternativeState(swaps: state.swaps, favorites: updated));
      await _dataSource.addFavorite(food);
      return true;
    }
  }
}
