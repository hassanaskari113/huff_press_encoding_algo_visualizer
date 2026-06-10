class HuffmanNode {
  HuffmanNode({this.char, required this.frequency, this.left, this.right});
  String? char;
  HuffmanNode? left;
  HuffmanNode? right;
  int frequency;

  bool get isLeaf {
    if (left == null && right == null) {
      return true;
    }
    return false;
  }
}
