part of 'deck_bloc.dart';

class DeckState extends Equatable {
  final DeckModel deck;
  final bool isLoading;

  const DeckState({required this.deck, this.isLoading = false});

  factory DeckState.initial() => DeckState(deck: DeckModel.empty());

  DeckState copyWith({DeckModel? deck, bool? isLoading}) {
    return DeckState(
      deck: deck ?? this.deck,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props => [deck, isLoading];
}
