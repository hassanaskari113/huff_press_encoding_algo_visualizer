import 'package:flutter/material.dart';
import 'package:huff_press/models/huffman_node.dart';
import 'package:huff_press/models/merge_steps.dart';

class TreePainter extends CustomPainter {
  final HuffmanNode root;
  final int currentStep;
  final MergeSteps? highlightedStep;

  TreePainter({required this.root, required this.currentStep, this.highlightedStep});

  @override
  void paint(Canvas canvas, Size size) {
    final leafCount = _countLeaves(root);
    final initialOffset = (leafCount * 40).toDouble();
    _drawNode(canvas, root, size.width / 2, 60, initialOffset, 0);
  }

  int _countLeaves(HuffmanNode node) {
    if (node.isLeaf) return 1;
    int count = 0;
    if (node.left != null) count += _countLeaves(node.left!);
    if (node.right != null) count += _countLeaves(node.right!);
    return count;
  }

  void _drawNode(Canvas canvas, HuffmanNode node, double x, double y, double hOffset, int depth) {
    const double verticalSpacing = 80;
    final double leftX = x - hOffset;
    final double rightX = x + hOffset;
    final double childY = y + verticalSpacing;

    final linePaint = Paint()
      ..color = Color(0xFF6C7086)
      ..strokeWidth = 1.5;

    if (node.left != null) {
      canvas.drawLine(Offset(x, y), Offset(leftX, childY), linePaint);
      _drawNode(canvas, node.left!, leftX, childY, hOffset / 2, depth + 1);
    }

    if (node.right != null) {
      canvas.drawLine(Offset(x, y), Offset(rightX, childY), linePaint);
      _drawNode(canvas, node.right!, rightX, childY, hOffset / 2, depth + 1);
    }

    // Determine if this node is highlighted
    final isHighlighted =
        highlightedStep != null &&
        (identical(node, highlightedStep!.left) ||
            identical(node, highlightedStep!.right) ||
            identical(node, highlightedStep!.parent));

    final isLeaf = node.isLeaf;

    // Circle fill
    final circlePaint = Paint()
      ..color = isHighlighted
          ? Color(0xFF45475A)
          : isLeaf
          ? Color(0xFF313244)
          : Color(0xFF1E1E2E)
      ..style = PaintingStyle.fill;

    // Circle border
    final borderPaint = Paint()
      ..color = isHighlighted
          ? Color(0xFFF9E2AF)
          : isLeaf
          ? Color(0xFFCBA6F7)
          : Color(0xFF6C7086)
      ..style = PaintingStyle.stroke
      ..strokeWidth = isHighlighted ? 2.5 : 1.5;

    canvas.drawCircle(Offset(x, y), 24, circlePaint);
    canvas.drawCircle(Offset(x, y), 24, borderPaint);

    // Text
    final label = isLeaf ? (node.char == ' ' ? '·' : node.char!) : '';
    final freqText = '${node.frequency}';

    void drawText(String text, double offsetY, Color color, double fontSize) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(color: color, fontSize: fontSize, fontWeight: FontWeight.bold),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(x - tp.width / 2, offsetY - tp.height / 2));
    }

    if (isLeaf) {
      drawText(label, y - 7, isHighlighted ? Color(0xFFF9E2AF) : Color(0xFFCBA6F7), 12);
      drawText(freqText, y + 7, Color(0xFF6C7086), 10);
    } else {
      drawText(freqText, y, isHighlighted ? Color(0xFFF9E2AF) : Color(0xFF6C7086), 11);
    }
  }

  @override
  bool shouldRepaint(TreePainter oldDelegate) {
    return oldDelegate.currentStep != currentStep || oldDelegate.highlightedStep != highlightedStep;
  }
}
