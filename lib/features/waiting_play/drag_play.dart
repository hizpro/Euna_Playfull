import 'package:flutter/material.dart';

import '../../core/theme/colors.dart';
import '../../widgets/characters/turtle_widget.dart';

const List<Color> _dragPalette = [
  EunaColors.skyBlue,
  EunaColors.sunnyYellow,
  EunaColors.coral,
  EunaColors.mint,
  EunaColors.lilac,
];

/// A small drag-and-drop surface: the child drags floating bubbles and stars
/// toward Turtle. There are no scores, no countdown, and no time estimate -
/// it is purely a calm finger-play surface.
class DragPlay extends StatefulWidget {
  const DragPlay({super.key});

  @override
  State<DragPlay> createState() => _DragPlayState();
}

class _DragPlayState extends State<DragPlay> {
  final List<_Draggable> _items = [];

  @override
  void initState() {
    super.initState();
    _seed();
  }

  void _seed() {
    final rng = DateTime.now().microsecondsSinceEpoch;
    for (var i = 0; i < 5; i++) {
      _items.add(_Draggable(
        id: i,
        position: Offset(40.0 + ((rng + i * 53) % 200).toDouble(), 30.0 + i * 30),
        color: _dragPalette[i % _dragPalette.length],
        isStar: i.isOdd,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 260,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Center(child: TurtleWidget(size: 90, yawning: false)),
          ),
          ..._items.map((d) {
            return Positioned(
              left: d.position.dx,
              top: d.position.dy,
              child: GestureDetector(
                onPanUpdate: (details) {
                  setState(() {
                    d.position += details.delta;
                  });
                },
                child: d.isStar ? _star(d.color) : _bubble(d.color),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _bubble(Color color) => Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color.withValues(alpha: 0.5),
          border: Border.all(color: color, width: 1.5),
        ),
      );

  Widget _star(Color color) => Icon(Icons.star, color: color, size: 36);
}

class _Draggable {
  _Draggable({
    required this.id,
    required this.position,
    required this.color,
    required this.isStar,
  });
  final int id;
  Offset position;
  final Color color;
  final bool isStar;
}
