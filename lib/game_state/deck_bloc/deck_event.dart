part of 'deck_bloc.dart';

sealed class DeckEvent extends Equatable {
  const DeckEvent();

  @override
  List<Object?> get props => [];
}

class DeckInitialized extends DeckEvent {}

class DeckRecycled extends DeckEvent {}

class _DeckExternallyChanged extends DeckEvent {
  final DeckModel deck;
  const _DeckExternallyChanged(this.deck);

  @override
  List<Object?> get props => [deck];
}
