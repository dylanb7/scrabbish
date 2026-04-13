import 'dart:ui';

import 'package:flamegame/game_state/bloc/spelldrifter_bloc.dart';
import 'package:flamegame/data/rules/move_resolution.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

class LevelSummaryOverlay extends StatelessWidget {
  const LevelSummaryOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SpelldrifterBloc, SpelldrifterState>(
      builder: (context, state) {
        final totalWords = state.playedWords.fold(
          0,
          (sum, move) => sum + move.length,
        );
        final topWord = _getTopWord(state.playedWords);

        return BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 800),
            curve: Curves.easeOutBack,
            builder: (context, value, child) {
              return Opacity(
                opacity: value.clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, 50 * (1 - value)),
                  child: child,
                ),
              );
            },
            child: Container(
              color: Colors.black.withAlpha(160),
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 40.0,
                      vertical: 20,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildHeader(),
                        const SizedBox(height: 30),
                        _buildMainStats(state),
                        const SizedBox(height: 40),
                        _buildDetailedStats(totalWords, topWord),
                        const SizedBox(height: 50),
                        _buildNextButton(context),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Icon(Icons.stars_rounded, color: Colors.amber.shade400, size: 80),
        const SizedBox(height: 10),
        Text(
          'LEVEL CLEAR',
          style: GoogleFonts.outfit(
            fontSize: 42,
            fontWeight: FontWeight.w900,
            color: Colors.amber.shade400,
            letterSpacing: 4,
          ),
        ),
      ],
    );
  }

  Widget _buildMainStats(SpelldrifterState state) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(20),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withAlpha(40)),
      ),
      child: Column(
        children: [
          Text(
            'TOTAL SCORE',
            style: GoogleFonts.outfit(
              color: Colors.white60,
              fontSize: 14,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${state.score}',
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 64,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            'Target: ${state.targetScore}',
            style: GoogleFonts.outfit(
              color: Colors.amber.shade200,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedStats(int totalWords, ScoredWord? topWord) {
    return Row(
      children: [
        Expanded(
          child: _StatTile(
            label: 'WORDS PLAYED',
            value: '$totalWords',
            icon: Icons.title,
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: _StatTile(
            label: 'BEST WORD',
            value: topWord?.wordData.str.toUpperCase() ?? 'N/A',
            subValue: topWord != null ? '${topWord.score} pts' : null,
            icon: Icons.emoji_events,
          ),
        ),
      ],
    );
  }

  Widget _buildNextButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 64,
      child: ElevatedButton(
        onPressed: () {
          context.read<SpelldrifterBloc>().add(const NextRoundRequested());
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.amber.shade400,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 8,
          shadowColor: Colors.amber.withAlpha(100),
        ),
        child: Text(
          'NEXT LEVEL',
          style: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }

  ScoredWord? _getTopWord(List<List<ScoredWord>> playedWords) {
    ScoredWord? top;
    for (final turn in playedWords) {
      for (final word in turn) {
        if (top == null || word.score > top.score) {
          top = word;
        }
      }
    }
    return top;
  }
}

class _StatTile extends StatelessWidget {
  final String label;
  final String value;
  final String? subValue;
  final IconData icon;

  const _StatTile({
    required this.label,
    required this.value,
    this.subValue,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withAlpha(15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withAlpha(20)),
      ),
      child: Column(
        children: [
          Icon(icon, color: Colors.white54, size: 24),
          const SizedBox(height: 12),
          Text(
            label,
            style: GoogleFonts.outfit(
              color: Colors.white54,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.outfit(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
          if (subValue != null)
            Text(
              subValue!,
              style: GoogleFonts.outfit(
                color: Colors.amber.shade200,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
    );
  }
}
