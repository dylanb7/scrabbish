import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/game_state/hand_bloc/hand_bloc.dart';
import 'package:flamegame/utils/layouts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

class SpelldrifterControls extends StatelessWidget {
  const SpelldrifterControls({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<SpelldrifterBloc>();
    final handBloc = context.read<HandBloc>();

    return BlocBuilder<SpelldrifterBloc, SpelldrifterState>(
      builder: (context, spelldrifterState) {
        final isScoring = spelldrifterState.status == GameStatus.scoring;

        return BlocBuilder<HandBloc, HandState>(
          builder: (context, handState) {
            final isDiscardMode = handState.isDiscardMode;

            return AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.symmetric(
                horizontal: GamePadding.medium,
                vertical: GamePadding.medium,
              ),
              decoration: BoxDecoration(
                color: isDiscardMode ? const Color(0xFF1A0A0A) : Colors.black,
                border: Border(
                  top: BorderSide(
                    color: isDiscardMode
                        ? Colors.redAccent.withAlpha(80)
                        : Colors.white.withAlpha(40),
                  ),
                ),
              ),
              child: isDiscardMode
                  ? _buildDiscardModeControls(
                      context,
                      handBloc,
                      bloc,
                      handState,
                      isScoring,
                    )
                  : _buildNormalControls(
                      context,
                      handBloc,
                      bloc,
                      spelldrifterState,
                      isScoring,
                    ),
            );
          },
        );
      },
    );
  }

  Widget _buildNormalControls(
    BuildContext context,
    HandBloc handBloc,
    SpelldrifterBloc bloc,
    SpelldrifterState spelldrifterState,
    bool isScoring,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _ControlButton(
          icon: Icons.check_circle_outline,
          label: 'SUBMIT',
          onPressed: isScoring
              ? null
              : () {
                  bloc.add(const MoveSubmitted());
                },
          color: Colors.greenAccent,
        ),
        const SizedBox(width: 12),
        _ControlButton(
          icon: Icons.replay_outlined,
          label: 'RECALL',
          onPressed: isScoring
              ? null
              : () {
                  handBloc.add(const HandRecallFromBoardRequested());
                },
        ),
        const SizedBox(width: 12),
        _ControlButton(
          icon: Icons.shuffle,
          label: 'SHUFFLE',
          onPressed: isScoring
              ? null
              : () => handBloc.add(HandShuffleRequested()),
        ),
        const SizedBox(width: 12),
        _ControlButton(
          icon: spelldrifterState.showingInventory
              ? Icons.grid_on
              : Icons.backpack_outlined,
          label: spelldrifterState.showingInventory ? 'TILES' : 'POUCH',
          onPressed: isScoring
              ? null
              : () {
                  bloc.add(const InventoryToggled());
                },
          color: Colors.indigoAccent,
        ),
        const SizedBox(width: 12),
        _ControlButton(
          icon: Icons.delete_outline,
          label: 'DISCARD',
          onPressed: isScoring
              ? null
              : () {
                  handBloc.add(const HandDiscardModeEntered());
                },
          color: Colors.redAccent,
        ),
        const SizedBox(width: 12),
        _ControlButton(
          icon: Icons.flag_outlined,
          label: 'RESIGN',
          onPressed: isScoring
              ? null
              : () {
                  _showResignConfirmation(context, bloc);
                },
          color: Colors.grey.shade400,
        ),
      ],
    );
  }

  void _showResignConfirmation(BuildContext context, SpelldrifterBloc bloc) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          title: const Text(
            'Resign Strategy?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'You will lose all progress and return to Level 1. Are you sure?',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('CANCEL', style: TextStyle(color: Colors.grey)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                bloc.add(const GameResigned());
              },
              child: const Text('RESIGN', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDiscardModeControls(
    BuildContext context,
    HandBloc handBloc,
    SpelldrifterBloc bloc,
    HandState handState,
    bool isScoring,
  ) {
    final selectedCount = handState.selectedTileIds.length;
    final hasSelection = selectedCount > 0;

    return Row(
      children: [
        // Cancel button
        _ControlButton(
          icon: Icons.close,
          label: 'CANCEL',
          onPressed: isScoring
              ? null
              : () {
                  handBloc.add(const HandDiscardModeCancelled());
                },
          color: Colors.white70,
        ),
        // Center — selection status
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                hasSelection
                    ? '$selectedCount tile${selectedCount == 1 ? '' : 's'} selected'
                    : 'Tap tiles to select',
                style: TextStyle(
                  color: hasSelection
                      ? Colors.redAccent.shade100
                      : Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        // Confirm button
        AnimatedOpacity(
          opacity: hasSelection ? 1.0 : 0.4,
          duration: const Duration(milliseconds: 200),
          child: _ControlButton(
            icon: Icons.check,
            label: 'CONFIRM',
            onPressed: (hasSelection && !isScoring)
                ? () {
                    handBloc.add(const HandSelectedTilesDiscarded());
                    bloc.add(const TilesWereDiscarded());
                  }
                : null,
            color: Colors.redAccent,
          ),
        ),
      ],
    );
  }
}

class _ControlButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  const _ControlButton({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onPressed == null;

    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(
        icon,
        size: 20,
        color: isDisabled ? color.withAlpha(80) : color,
      ),
      label: Text(
        label,
        style: GoogleFonts.outfit(
          color: isDisabled ? color.withAlpha(80) : color,
          fontSize: 13,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.1,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.white.withAlpha(20),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isDisabled ? color.withAlpha(20) : color.withAlpha(60),
            width: 1.5,
          ),
        ),
        elevation: 0,
      ),
    );
  }
}
