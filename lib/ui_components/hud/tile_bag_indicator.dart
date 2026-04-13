import 'package:flamegame/data/models/tile_model.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TileBagIndicator extends StatelessWidget {
  final int remaining;
  final List<TileData> drawPile;
  final List<TileData> discardPile;

  const TileBagIndicator({
    super.key,
    required this.remaining,
    required this.drawPile,
    required this.discardPile,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showTileBag(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.brown.shade800.withAlpha(200),
              Colors.brown.shade900.withAlpha(220),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: Colors.brown.shade600.withAlpha(120),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.brown.shade900.withAlpha(100),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'BAG',
              style: GoogleFonts.outfit(
                color: Colors.brown.shade200,
                fontSize: 10,
                letterSpacing: 2.0,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  color: Colors.brown.shade200,
                  size: 22,
                ),
                const SizedBox(width: 6),
                Text(
                  '$remaining',
                  style: GoogleFonts.outfit(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showTileBag(BuildContext context) {
    final allTiles = [...drawPile, ...discardPile];
    
    // Grouping by letter and multipliers
    final groups = <String, List<TileData>>{};
    for (final tile in allTiles) {
      final key = '${tile.letter}_${tile.letterMult.label}_${tile.wordMult.label}';
      groups.putIfAbsent(key, () => []).add(tile);
    }
    
    // Sorting groups: Alphabetical by letter, then by multiplier value
    final sortedKeys = groups.keys.toList()
      ..sort((a, b) {
        final aParts = a.split('_');
        final bParts = b.split('_');
        final letterComp = aParts[0].compareTo(bParts[0]);
        if (letterComp != 0) return letterComp;
        return a.compareTo(b); // Fallback to string sort for multipliers
      });

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1A1A1A),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Colors.brown.shade700.withAlpha(120),
              width: 1.5,
            ),
          ),
          title: Row(
            children: [
              Icon(
                Icons.inventory_2_outlined,
                color: Colors.brown.shade300,
                size: 24,
              ),
              const SizedBox(width: 10),
              Text(
                'Tile Bag',
                style: GoogleFonts.outfit(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.brown.shade800.withAlpha(180),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${allTiles.length} tiles',
                  style: GoogleFonts.outfit(
                    color: Colors.brown.shade200,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: allTiles.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32.0),
                      child: Text(
                        'The bag is empty!',
                        style: GoogleFonts.outfit(
                          color: Colors.white54,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  )
                : SingleChildScrollView(
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: sortedKeys.map((key) {
                        final tiles = groups[key]!;
                        final tile = tiles.first;
                        final count = tiles.length;
                        final pts = tile.basePoints;
                        
                        final hasLMult = tile.letterMult != TileMultiplier.none;
                        final hasWMult = tile.wordMult != TileMultiplier.none;

                        return Container(
                          width: 64,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.brown.shade800,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: Colors.brown.shade600.withAlpha(150),
                              width: 1.5,
                            ),
                          ),
                          child: Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    tile.letter,
                                    style: GoogleFonts.outfit(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'x$count',
                                    style: GoogleFonts.outfit(
                                      color: Colors.amber.shade300,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    '${pts}pt',
                                    style: GoogleFonts.outfit(
                                      color: Colors.white38,
                                      fontSize: 10,
                                    ),
                                  ),
                                ],
                              ),
                              if (hasLMult || hasWMult)
                                Positioned(
                                  top: -12,
                                  right: -8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: hasWMult ? Colors.orange.shade800 : Colors.blue.shade800,
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(color: Colors.white24),
                                    ),
                                    child: Text(
                                      hasWMult ? tile.wordMult.label : tile.letterMult.label,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 8,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'CLOSE',
                style: GoogleFonts.outfit(
                  color: Colors.brown.shade300,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
