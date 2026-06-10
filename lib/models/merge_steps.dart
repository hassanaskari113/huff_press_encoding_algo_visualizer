import 'package:huff_press/models/huffman_node.dart';

class MergeSteps {
  MergeSteps({required this.left, required this.right, required this.parent});
  HuffmanNode left;
  HuffmanNode right;
  HuffmanNode parent;
}
