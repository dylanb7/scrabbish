import 'dart:async';

import 'package:flamegame/data/models/deck_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flamegame/data/repositories/repository_interfaces.dart';
import 'package:equatable/equatable.dart';
part 'deck_event.dart';
part 'deck_state.dart';

class DeckBloc extends Bloc<DeckEvent, DeckState> {
  final IDeckRepository _deckRepository;
  late final StreamSubscription<DeckModel> _repoSubscription;

  DeckBloc({required IDeckRepository deckRepository})
    : _deckRepository = deckRepository,
      super(DeckState.initial()) {
    on<DeckInitialized>(_onDeckInitialized);
    on<DeckRecycled>(_onDeckRecycled);
    on<_DeckExternallyChanged>(_onExternallyChanged);

    // Stay in sync when other blocs (e.g. HandBloc) mutate the shared repo
    _repoSubscription = _deckRepository.changes.listen((deck) {
      add(_DeckExternallyChanged(deck));
    });
  }

  Future<void> _onDeckInitialized(
    DeckInitialized event,
    Emitter<DeckState> emit,
  ) async {
    emit(state.copyWith(isLoading: true));
    await _deckRepository.initialize();
    emit(state.copyWith(deck: _deckRepository.current, isLoading: false));
  }

  Future<void> _onDeckRecycled(
    DeckRecycled event,
    Emitter<DeckState> emit,
  ) async {
    await _deckRepository.recycleDiscard();
    emit(state.copyWith(deck: _deckRepository.current));
  }

  void _onExternallyChanged(
    _DeckExternallyChanged event,
    Emitter<DeckState> emit,
  ) {
    emit(state.copyWith(deck: event.deck));
  }

  @override
  Future<void> close() {
    _repoSubscription.cancel();
    return super.close();
  }
}
