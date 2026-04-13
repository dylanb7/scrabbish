import 'receiver_tile.dart';

sealed class SeekerState<T> {}

class SeekerDormant<T> extends SeekerState<T> {}

class SeekerMidSeek<T> extends SeekerState<T> {}

class SeekerHoveredValid<T> extends SeekerState<T> {
  final ReceiverTile<T> target;
  SeekerHoveredValid(this.target);
}

class SeekerHoveredInvalid<T> extends SeekerState<T> {
  final ReceiverTile<T> target;
  SeekerHoveredInvalid(this.target);
}

// ----------------------------------------------------

sealed class ReceiverState<T> {}

class ReceiverDormant<T> extends ReceiverState<T> {}

class ReceiverPotential<T> extends ReceiverState<T> {}

class ReceiverHoveredValid<T> extends ReceiverState<T> {}

class ReceiverHoveredInvalid<T> extends ReceiverState<T> {}
